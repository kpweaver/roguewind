class_name Game
extends RefCounted
## The simulation. Owns world state and advances it with a deterministic
## integer-tick scheduler. Contains no presentation code: the UI (or a headless
## test) calls the act_* methods and reads state back.

const T := GameMap.T

var seed_value: int = 1
var rng: Rng
var player: Actor
var maps: Dictionary = {}
var map: GameMap
var now: int = 0
var next_pulse: int = Rules.TPS
var log: Array = []               # [text, colour]
var next_id: int = 1
var quests: Dictionary = {}       # id -> "active" | "done"
var discovered_towns: Dictionary = {}
var kills: Dictionary = {}
var journal: Dictionary = {}      # quest id -> highest stage reached
var journal_log: Array = []       # [{q, i, day}] in the order written
var journal_seen: Dictionary = {} # "quest:stage" -> true
var journal_done: Dictionary = {} # quest id -> true once a finishing stage is logged
var topics: Dictionary = {}       # topic id -> true once the player may ask about it
var globals: Dictionary = {}      # named numbers set by dialogue results
var timers: Dictionary = {}       # timer name -> tick at which it fires
var script_state: Dictionary = {} # script id -> {on, done, next}
var disabled: Dictionary = {}     # actor def id -> true while taken out of the world
var stash: Dictionary = {}        # actor def id -> [{map, a}] removed actors
var area_key: String = ""         # last map and area the player was seen in
var anchor: Dictionary = {}
var custom_n: int = 0
var game_over: bool = false
var death_msg: String = ""
var ui_request: Dictionary = {}
var fx: Array = []
var auto_best_attack: bool = true
var _dist: PackedInt32Array
var _dist_key: Vector3i = Vector3i(-1, -1, -1)

static func new_game(seed_v: int, build: Dictionary) -> Game:
	var g := Game.new()
	g.seed_value = seed_v
	g.rng = Rng.new(seed_v)
	var start_id: String = DB.meta["start_town"]
	if DB.region.is_empty():
		g.map = WorldGen.make_overworld(g)
	else:
		g.map = g.get_map(WorldGen.local_id(WorldGen.site_chunk(DB.region["towns"][start_id])))
	g.maps[g.map.id] = g.map
	g.player = CharGen.make_player(g, build)
	var td: Dictionary = WorldGen.town_layout(start_id)
	var st: Array = td.get("start", [int(td["w"]) / 2, int(td["h"]) / 2])
	var p: Vector2i = g.map.free_near(int(td["x"]) + int(st[0]), int(td["y"]) + int(st[1]), 4)
	g.player.x = p.x
	g.player.y = p.y
	g.map.actors.append(g.player)
	g._discover_settlement()
	for tid: String in DB.meta.get("start_topics", []):
		g.topics[tid] = true
	g.msg(DB.meta["intro"], "c0c0ff")
	g.update_fov()
	g.area_key = g.map.id + "|" + g.map.area_name(g.player.x, g.player.y)
	Scripting.fire(g, "start")
	return g

func msg(text: String, color: String = "c8c8c8") -> void:
	log.append([text, color])
	if log.size() > 400:
		log.remove_at(0)

func pmsg(a: Actor, text: String, color: String = "c8c8c8") -> void:
	if a.is_player or map.is_visible(a.x, a.y):
		msg(text, color)

func the(a: Actor) -> String:
	if a.is_player:
		return "you"
	if a.d.get("generic", false) or (a.kind == "creature" and not a.d.get("boss", false)):
		return "the " + a.name
	return a.name

func The(a: Actor) -> String:
	var s: String = the(a)
	return s.substr(0, 1).to_upper() + s.substr(1)

# ---------------------------------------------------------------- time
func seconds() -> float:
	return float(now) / Rules.TPS

func game_minutes() -> int:
	return 8 * 60 + int(seconds() * Rules.c("fTimeScale") / 60.0)

func hour() -> int:
	return (game_minutes() / 60) % 24

func day() -> int:
	return 1 + game_minutes() / 1440

func is_night() -> bool:
	return hour() < 6 or hour() >= 20

func clock() -> String:
	return "Day %d %02d:%02d" % [day(), hour(), game_minutes() % 60]

# ---------------------------------------------------------------- spawning / loot
func spawn(spec: String, m: GameMap, x: int, y: int) -> Actor:
	var a: Actor
	if spec.begins_with("npc:"):
		a = CharGen.make_npc(self, DB.npcs[spec.substr(4)])
	else:
		a = CharGen.make_creature(self, DB.creatures[spec])
	a.id = next_id
	next_id += 1
	a.x = x
	a.y = y
	a.home = Vector2i(x, y)
	a.next_tick = now + rng.range_i(0, 99)
	m.actors.append(a)
	return a

## Rolls a loot table. picks == 0: every entry rolls independently.
## picks > 0: that many random entries are tried.
func roll_table(table: Array, picks: int = 0) -> Array:
	var out: Array = []
	var entries: Array = table
	if picks > 0:
		entries = []
		for i: int in picks:
			entries.append(rng.pick(table))
	for e: Array in entries:
		if rng.roll100() < int(e[1]) or picks > 0 and e[0] == "gold":
			var n: int = rng.range_i(int(e[2]), int(e[3]))
			if n > 0:
				out.append(Item.make(str(e[0]), n))
	return out

func give(a: Actor, it: Item) -> void:
	if it.type() == "gold":
		a.gold += it.count
	else:
		a.add_item(it)
	if a.is_player:
		Scripting.fire(self, "pickup", str(it.d.get("id", "")))

# ---------------------------------------------------------------- travel / fov
func get_map(map_id: String) -> GameMap:
	if not maps.has(map_id):
		var parts: PackedStringArray = map_id.split(":")
		if parts[0] == "local":
			var chunk: Vector2i = WorldGen.local_coords(map_id)
			maps[map_id] = WorldGen.make_upper_ledge(chunk) if WorldGen.local_elevation(map_id) == 1 else WorldGen.make_local(self, chunk)
		elif map_id == WorldGen.UPPER_MAP:
			maps[map_id] = WorldGen.make_upper_overworld(self)
		elif DB.town_floors.has(map_id):
			maps[map_id] = WorldGen.make_town_floor(self, DB.town_floors[map_id])
		else:
			var depth: int = int(parts[1])
			var fixed_seed: int = int(DB.region.get("dungeons", {}).get(parts[0], {}).get("fixed_seed", 0))
			var play_rng: Rng = rng
			rng = Rng.new(fixed_seed + depth if fixed_seed != 0 else seed_value ^ hash(map_id))
			maps[map_id] = WorldGen.make_dungeon(self, DB.dungeons[parts[0]], depth)
			rng = play_rng
		Scripting.on_map_created(self, maps[map_id])
	return maps[map_id]

func regional_position() -> Vector2i:
	if map.kind == "local":
		return WorldGen.region_for_chunk(WorldGen.local_coords(map.id))
	if DB.town_floors.has(map.id):
		var town: String = DB.town_floors[map.id]["town"]
		return WorldGen.coords(DB.region["towns"][town]["at"])
	if DB.region.is_empty():
		return Vector2i(-1, -1)
	var site: Dictionary = DB.region["dungeons"].get(map.id.get_slice(":", 0), {})
	if not site.is_empty():
		return WorldGen.coords(site["at"])
	# Legacy overland saves can join the region from the nearest settlement.
	var nearest := Vector2i(-1, -1)
	var distance: float = INF
	for id: String in DB.region["towns"]:
		var town: Dictionary = DB.towns[id]
		var d: float = Vector2(player.x - int(town["x"]) - int(town["w"]) / 2,
			player.y - int(town["y"]) - int(town["h"]) / 2).length_squared()
		if d < distance:
			distance = d
			nearest = WorldGen.coords(DB.region["towns"][id]["at"])
	return nearest

func current_settlement_name() -> String:
	if DB.town_floors.has(map.id):
		return DB.towns[DB.town_floors[map.id]["town"]]["name"]
	for label: Dictionary in map.labels:
		var id: String = label.get("town", "")
		if not DB.towns.has(id) or (int(label["w"]) == map.w and int(label["h"]) == map.h):
			continue
		var bounds := Rect2i(int(label["x"]), int(label["y"]), int(label["w"]), int(label["h"]))
		if bounds.has_point(Vector2i(player.x, player.y)):
			return DB.towns[id]["name"]
	return ""

func _discover_settlement() -> void:
	var id: String = ""
	if map.kind == "local":
		var at: Vector2i = regional_position()
		id = WorldGen.regional_town(at)
		if id == "":
			id = WorldGen.regional_map_location(at)
	elif map.kind == "overworld":
		for label: Dictionary in map.labels:
			if Rect2i(int(label["x"]), int(label["y"]), int(label["w"]), int(label["h"])).has_point(Vector2i(player.x, player.y)):
				id = str(label.get("town", ""))
				if id != "":
					break
	if id != "" and not discovered_towns.has(id):
		discovered_towns[id] = true
		var site: Dictionary = DB.towns[id] if DB.towns.has(id) else DB.region["map_locations"][id]
		msg("%s marked on your world map." % site["name"], "edcb77")

func regional_step(direction: Vector2i) -> String:
	if not (map.kind in ["local", "overworld"]) or map.dark or can_rest() != "":
		return "You need a clear route out before traveling overland."
	if map.kind == "local" and WorldGen.local_elevation(map.id) != 0:
		return "Descend to the road before traveling overland."
	if absi(direction.x) + absi(direction.y) != 1:
		return "Choose a cardinal direction on the region map."
	var destination: Vector2i = regional_position() + direction
	var ground: String = WorldGen.terrain_at(destination)
	if ground == "~":
		return "The sea blocks your route."
	var terrain: Array = WorldGen.REGIONAL_TERRAIN[WorldGen.travel_terrain_at(destination)]
	var fatigue: float = float(terrain[3]) * (1.0 + player.enc_ratio() * 0.5)
	if player.enc_ratio() > 1.0 or player.fp <= fatigue:
		return "You are too laden or tired to travel. Rest or lighten your load."
	advance_journey(int(terrain[2]))
	if game_over:
		return "You perish on the journey."
	player.fp -= fatigue
	var chunk: Vector2i = destination * WorldGen.CHUNKS_PER_TILE + WorldGen.CENTER_CHUNK
	var settlement: bool = WorldGen.regional_town(destination) != ""
	var wildlife: Array = [] if settlement else WorldGen.regional_wildlife(ground, destination, player.level)
	if not wildlife.is_empty() and rng.roll100() < int(terrain[4]):
		var encounter_chunk: Vector2i = chunk - direction
		var encounter_map: GameMap = get_map(WorldGen.local_id(encounter_chunk))
		var arrival: Vector2i = encounter_map.free_near(encounter_map.w / 2, encounter_map.h / 2)
		travel(encounter_map.id, "", arrival)
		var foe_at: Vector2i = map.free_near(arrival.x + direction.x * 5, arrival.y + direction.y * 5)
		if foe_at.x >= 0:
			var enemy: Actor = spawn(rng.pick(wildlife), map, foe_at.x, foe_at.y)
			enemy.aware = true
			enemy.last_seen = arrival
		msg("Wildlife interrupts your journey. You leave the trail.", "ff9060")
		return "encounter"
	var dest: GameMap = get_map(WorldGen.local_id(chunk))
	travel(dest.id, "", dest.free_near(dest.w / 2, dest.h / 2, 30))
	return ""

func advance_journey(minutes: int) -> void:
	var end: int = now + Rules.secs(float(minutes * 60) / Rules.c("fTimeScale"))
	# Walking uses up effect durations and still ticks poison and healing.
	while next_pulse <= end and not game_over and player.effects.any(func(e: Dictionary) -> bool: return int(e["left"]) >= 0):
		now = next_pulse
		next_pulse += Rules.TPS
		Magic.tick_effects(self, player)
	if game_over:
		return
	now = end
	next_pulse = now + Rules.TPS
	player.next_tick = now
	Scripting.pulse(self)

func town_arrival(id: String) -> void:
	var dest: GameMap = get_map(WorldGen.local_id(WorldGen.site_chunk(DB.region["towns"][id])))
	var town: Dictionary = WorldGen.town_layout(id, Vector2i(dest.w, dest.h))
	var start: Vector2i = WorldGen.coords(town.get("start", [int(town["w"]) / 2, int(town["h"]) / 2]))
	var pos: Vector2i = dest.free_near(int(town["x"]) + start.x, int(town["y"]) + start.y, 20)
	travel(dest.id, "", pos)

func guided_journey(origin: String, destination: String, provider: String = "") -> void:
	if WorldGen.regional_town(regional_position()) != origin:
		return
	for guide: Dictionary in DB.travel_services(origin):
		if not guide["routes"].has(destination) or (provider != "" and guide["npc"] != provider):
			continue
		var fare: int = int(guide["routes"][destination])
		if player.gold >= fare:
			player.gold -= fare
			advance_journey(int(guide.get("minutes", 55)))
			if not game_over:
				town_arrival(destination)
		return

func shrine_passage() -> void:
	var here: Vector2i = regional_position()
	var best: String = ""
	var distance: float = INF
	for id: String in DB.region.get("sanctuaries", []):
		var d: float = here.distance_squared_to(WorldGen.coords(DB.region["towns"][id]["at"]))
		if d < distance:
			best = id
			distance = d
	if best != "":
		var dest: GameMap = get_map(WorldGen.local_id(WorldGen.site_chunk(DB.region["towns"][best])))
		var shrine: Vector2i = WorldGen.authored_tile(WorldGen.coords(DB.region["sanctuaries"][best]),
			Vector2i(dest.w, dest.h))
		travel(dest.id, "", dest.free_near(shrine.x, shrine.y, 10))

func travel(map_id: String, from_id: String, pos: Vector2i = Vector2i(-1, -1)) -> void:
	var dest: GameMap = get_map(map_id)
	var followers: Array[Actor] = []
	for a: Actor in map.actors:
		if a.side == "ally" and not a.dead and maxi(absi(a.x - player.x), absi(a.y - player.y)) <= 3:
			followers.append(a)
	map.actors.erase(player)
	for a: Actor in followers:
		map.actors.erase(a)
	if pos.x < 0:
		for k: int in dest.features:
			var f: Dictionary = dest.features[k]
			if f.get("type", "") == "stairs" and f.get("to", "") == from_id:
				pos = Vector2i(k % dest.w, k / dest.w)
				if f.get("town_floor", false):
					pos = dest.free_near(pos.x, pos.y)
				break
	if pos.x < 0:
		pos = dest.free_near(dest.w / 2, dest.h / 2, 30)
	map = dest
	player.x = pos.x
	player.y = pos.y
	map.actors.append(player)
	_discover_settlement()
	for a: Actor in map.actors:
		if not a.is_player:
			a.next_tick = maxi(a.next_tick, now + rng.range_i(20, 120))
	for a: Actor in followers:
		if a.summon_until >= 0 and now >= a.summon_until:
			continue
		var fp: Vector2i = map.free_near(pos.x, pos.y, 3)
		if fp.x < 0:
			continue
		a.x = fp.x
		a.y = fp.y
		map.actors.append(a)
	var settlement: String = current_settlement_name()
	if settlement != "":
		msg("You enter %s." % settlement, "ffff80")
	update_fov()
	Scripting.check_area(self)

func sight_radius() -> int:
	var r: float
	if map.dark:
		r = 2.0
	elif is_night():
		r = 5.0
	else:
		r = 16.0
	var light: Item = player.equip.get("light", null)
	var bonus: float = 0.0
	if light != null:
		bonus = float(light.d["radius"])
	bonus = maxf(bonus, player.eff("light") / 6.0)
	bonus = maxf(bonus, player.eff("night_eye") / 6.0)
	if map.dark or is_night():
		r += bonus
	r -= player.eff("blind") / 10.0
	return clampi(int(r), 1, 18)

func update_fov() -> void:
	map.compute_fov(player.x, player.y, sight_radius())

func dist_to_player() -> PackedInt32Array:
	var key := Vector3i(player.x, player.y, map.get_instance_id() % 100000)
	if key != _dist_key:
		_dist = map.distance_field(player.x, player.y, 40)
		_dist_key = key
	return _dist

# ---------------------------------------------------------------- main loop
## Run the world until it is the player's turn again (or the game ends).
func run() -> void:
	var guard: int = 0
	while not game_over and guard < 200000:
		guard += 1
		var a: Actor = _next_actor()
		if a == null:
			return
		if next_pulse <= a.next_tick:
			now = next_pulse
			next_pulse += Rules.TPS
			_pulse()
			continue
		now = maxi(now, a.next_tick)
		if a.is_player:
			if a.is_helpless(now) and not game_over:
				spend(a, Rules.act("aWaitSeconds"))
				continue
			update_fov()
			return
		AI.take_turn(self, a)
		if a.next_tick <= now:
			spend(a, Rules.act("aWaitSeconds"))

func _next_actor() -> Actor:
	var best: Actor = null
	for a: Actor in map.actors:
		if a.dead:
			continue
		if best == null or a.next_tick < best.next_tick or (a.next_tick == best.next_tick and a.id < best.id):
			best = a
	return best

func spend(a: Actor, ticks: int) -> void:
	a.next_tick = now + maxi(1, ticks)
	a.staggered = 0

## Once per simulated second: effects, regeneration, perception.
func _pulse() -> void:
	for a: Actor in map.actors.duplicate():
		if a.dead:
			continue
		Magic.tick_effects(self, a)
		if a.dead:
			continue
		if a.fp < a.max_fp():
			a.fp = minf(a.max_fp(), a.fp + Rules.fatigue_regen_per_sec(a.attr("end"), a.enc_ratio()))
		if a.summon_until >= 0 and now >= a.summon_until:
			pmsg(a, "%s fades away." % The(a), "a0a0ff")
			a.dead = true
			map.actors.erase(a)
			continue
		for it: Item in a.equip.values():
			if not it.ench.is_empty() and it.ench.has("max_charge") and it.charge < float(it.ench["max_charge"]):
				it.charge = minf(float(it.ench["max_charge"]), it.charge + Rules.c("fMagicItemRechargePerSecond"))
	if not player.dead:
		_perception()
		Scripting.pulse(self)

func _perception() -> void:
	var observers_near: bool = false
	var noticed: bool = false
	for a: Actor in map.actors:
		if a.is_player or a.dead or a.side == "ally" or a.is_helpless(now):
			continue
		var d: int = maxi(absi(a.x - player.x), absi(a.y - player.y))
		var sight: int = int(a.d.get("sight", 9))
		if d > sight or not map.los(a.x, a.y, player.x, player.y):
			if a.aware:
				a.mem["unseen"] = int(a.mem.get("unseen", 0)) + 1
				if int(a.mem["unseen"]) > 12:
					a.aware = false
			continue
		var dist_units: float = d * Rules.c("aTileUnits")
		var st: float = 0.0
		if player.sneaking:
			var boots: Item = player.equip.get("boots", null)
			var bw: float = boots.weight() if boots != null else 0.0
			st = Rules.sneak_term(player.skill("sneak") + bw * Rules.c("fSneakBootMult"), player.attr("agi"),
				player.attr("luc"), player.fterm(), dist_units, 0.0, false)
		st += player.eff("chameleon")
		if player.has_eff("invisibility"):
			st += 100.0
		var to_p := Vector2i(signi(player.x - a.x), signi(player.y - a.y))
		var facing: bool = a.aware or (to_p.x * a.facing.x + to_p.y * a.facing.y) > 0
		var obs: float = Rules.observer_term(a.skill("sneak"), a.attr("agi"), a.attr("luc"), a.eff("blind"), a.fterm(), facing)
		if d <= 4:
			observers_near = true
		if rng.roll100() < int(st - obs):
			continue
		noticed = true
		a.mem["unseen"] = 0
		a.last_seen = Vector2i(player.x, player.y)
		if not a.aware:
			a.aware = true
			# Whatever it was idling at, it reacts within the reaction time.
			a.next_tick = mini(a.next_tick, now + Rules.act("aReactionSeconds"))
			if a.side == "hostile" and map.is_visible(a.x, a.y):
				msg("%s notices you!" % The(a), "ff8060")
	player.detected = noticed
	if player.sneaking and observers_near and not noticed:
		Progression.use_skill(self, player, "sneak", "avoid")

# ---------------------------------------------------------------- player actions
func end_turn() -> void:
	run()

func act_wait() -> void:
	spend(player, Rules.act("aWaitSeconds"))
	run()

func act_move(dx: int, dy: int) -> void:
	var nx: int = player.x + dx
	var ny: int = player.y + dy
	var step := Vector2i(dx, dy)
	var ramp: Dictionary = map.feature_at(player.x, player.y)
	if ramp.get("type") == "ramp" and WorldGen.coords(ramp["step"]) == step:
		_walk_ramp(ramp, step)
		return
	if not map.inb(nx, ny) and map.kind == "local" and WorldGen.local_elevation(map.id) == 0:
		_cross_chunk(Vector2i(nx, ny))
		return
	player.facing = step
	var other: Actor = map.actor_at(nx, ny)
	if other == null and Combat.reach_tiles(player) >= 2:
		var far: Actor = map.actor_at(nx + dx, ny + dy)
		if far != null and far.side == "hostile" and map.walkable(nx, ny):
			other = far
	if other != null:
		if other.side == "hostile":
			Combat.melee(self, player, other)
			run()
		elif other.side == "ally":
			other.x = player.x
			other.y = player.y
			_step_player(nx, ny)
			run()
		else:
			ui_request = {"type": "talk", "actor": other}
		return
	var t: int = map.get_t(nx, ny)
	if t == T.DOOR:
		_open_door(nx, ny)
		return
	if not map.walkable(nx, ny):
		return
	if player.enc_ratio() > 1.0:
		msg("You are overburdened and cannot move.", "ff8060")
		return
	_step_player(nx, ny)
	run()

func _walk_ramp(ramp: Dictionary, step: Vector2i) -> void:
	player.facing = step
	if player.enc_ratio() > 1.0:
		msg("You are overburdened and cannot move.", "ff8060")
		return
	var dest: GameMap = get_map(ramp["to"])
	var pos: Vector2i = WorldGen.authored_tile(WorldGen.coords(ramp["landing"]), Vector2i(dest.w, dest.h))
	if not dest.walkable(pos.x, pos.y) or dest.actor_at(pos.x, pos.y) != null:
		msg("The ramp landing is blocked.", "d0b580")
		return
	_spend_walk(dest.cost_mult(pos.x, pos.y))
	travel(dest.id, map.id, pos)
	_arrive(pos.x, pos.y)
	run()

func _cross_chunk(next: Vector2i) -> void:
	var step := Vector2i(signi(next.x - clampi(next.x, 0, map.w - 1)), signi(next.y - clampi(next.y, 0, map.h - 1)))
	if step.x != 0 and step.y != 0 or player.enc_ratio() > 1.0:
		return
	var chunk: Vector2i = WorldGen.local_coords(map.id) + step
	if not WorldGen.has_local_chunk(chunk):
		return
	var dest: GameMap = get_map(WorldGen.local_id(chunk))
	var from_size := Vector2i(map.w, map.h)
	var dest_size := Vector2i(dest.w, dest.h)
	var along_edge: Vector2i = (next - from_size / 2) * Vector2i(1 - absi(step.x), 1 - absi(step.y))
	var pos: Vector2i = WorldGen.trail_edge(-step, dest_size) + along_edge
	if not dest.walkable(pos.x, pos.y) or dest.actor_at(pos.x, pos.y) != null:
		return
	spend(player, Rules.act("aInteractSeconds"))
	travel(dest.id, map.id, pos)
	run()

func _step_player(nx: int, ny: int) -> void:
	player.x = nx
	player.y = ny
	_spend_walk(map.cost_mult(nx, ny))
	_arrive(nx, ny)
	if map.kind == "overworld":
		_discover_settlement()

func _spend_walk(cost: float) -> void:
	var ticks: int = int(Rules.move_ticks(player.move_speed()) * cost)
	var dt: float = float(ticks) / Rules.TPS
	var enc: float = player.enc_ratio()
	if player.sneaking:
		player.fp -= Rules.sneak_fatigue_per_sec(enc) * dt
	elif player.running:
		player.fp -= Rules.run_fatigue_per_sec(enc) * dt
		Progression.use_skill(self, player, "athletics", "run_second", dt)
		if player.fp <= 0.0:
			player.fp = 0.0
			player.running = false
			msg("You are too exhausted to run.", "ff8060")
	spend(player, ticks)

func _arrive(nx: int, ny: int) -> void:
	var here: Array = map.items_at(nx, ny)
	if here.size() == 1:
		msg("You see %s here." % (here[0] as Item).label(), "909090")
	elif here.size() > 1:
		msg("You see several things here.", "909090")
	var f: Dictionary = map.feature_at(nx, ny)
	if not f.is_empty():
		match str(f["type"]):
			"stairs": msg("There is a %s here (%s)." % ["passage", f.get("name", "")], "909090")
			"chest", "container", "lookout": msg("You see the %s here." % str(f.get("name", f["type"])), "909090")
			"altar": msg("There is an altar here.", "909090")
			"fixture":
				if f.has("id"):
					msg("You see %s. Press Enter to examine it." % f["name"], "909090")

## How many tiles away the player can land a jump right now.
func jump_range() -> int:
	return Rules.jump_range(player.skill("acrobatics"), player.enc_ratio())

## Why the player cannot jump to a tile, or "" when the jump is possible.
func jump_block(x: int, y: int) -> String:
	if Rules.SKILLS["acrobatics"].get("disabled", false):
		return "You cannot jump."
	if player.enc_ratio() > 1.0:
		return "You are overburdened and cannot jump."
	var dist: int = maxi(absi(x - player.x), absi(y - player.y))
	if dist < 2:
		return "That is only a step away."
	var reach: int = jump_range()
	if dist > reach:
		return "That is too far to jump (your reach is %d)." % reach
	if not map.is_visible(x, y):
		return "You cannot see where you would land."
	if not map.walkable(x, y):
		return "You cannot land there."
	if map.actor_at(x, y) != null:
		return "Someone is standing there."
	var path: Array[Vector2i] = map.line(player.x, player.y, x, y)
	for i: int in path.size() - 1:
		if not map.jumpable(path[i].x, path[i].y):
			return "Something is in the way."
	if player.fp < Rules.jump_fatigue(player.enc_ratio(), dist):
		return "You are too tired to jump that far."
	return ""

## Leap in a straight line to a visible tile, passing over anything low in between.
func act_jump(x: int, y: int) -> bool:
	var why: String = jump_block(x, y)
	if why != "":
		msg(why, "ff8060")
		return false
	var dist: int = maxi(absi(x - player.x), absi(y - player.y))
	player.facing = Vector2i(signi(x - player.x), signi(y - player.y))
	player.fp -= Rules.jump_fatigue(player.enc_ratio(), dist)
	player.x = x
	player.y = y
	Progression.use_skill(self, player, "acrobatics", "jump", float(dist))
	msg("You leap %d paces." % dist)
	spend(player, Rules.jump_ticks(dist))
	_arrive(x, y)
	run()
	return true

func _open_door(x: int, y: int) -> void:
	var f: Dictionary = map.feature_at(x, y)
	if not f.is_empty() and (int(f.get("lock", 0)) > 0 or str(f.get("trap", "")) != ""):
		if not Thievery.open_secured(self, f, "door"):
			run()
			return
	map.set_t(x, y, T.DOOR_OPEN)
	map.features.erase(map.idx(x, y))
	msg("You open the door.")
	spend(player, Rules.act("aDoorSeconds"))
	run()

func act_close_door() -> void:
	for dv: Vector2i in GameMap.DIRS:
		var x: int = player.x + dv.x
		var y: int = player.y + dv.y
		if map.get_t(x, y) == T.DOOR_OPEN and map.actor_at(x, y) == null and map.items_at(x, y).is_empty():
			map.set_t(x, y, T.DOOR)
			msg("You close the door.")
			spend(player, Rules.act("aDoorSeconds"))
			run()
			return
	msg("There is no open door beside you.")

func act_toggle_run() -> void:
	player.running = not player.running
	if player.running:
		player.sneaking = false
	msg("You %s." % ("start running" if player.running else "slow to a walk"))

func act_toggle_sneak() -> void:
	player.sneaking = not player.sneaking
	if player.sneaking:
		player.running = false
	msg("You %s." % ("begin to sneak" if player.sneaking else "stop sneaking"))

func act_pickup(it: Item = null) -> void:
	var here: Array = map.items_at(player.x, player.y)
	if here.is_empty():
		var f: Dictionary = map.feature_at(player.x, player.y)
		if f.get("type", "") in ["chest", "container", "plant"]:
			act_interact()
			return
		msg("There is nothing here to pick up.")
		return
	if it == null:
		it = here[0]
	map.take_item(player.x, player.y, it)
	give(player, it)
	msg("You pick up %s." % it.label())
	spend(player, Rules.act("aPickupSeconds"))
	run()

func act_drop(it: Item, n: int = -1) -> void:
	if n < 0:
		n = it.count
	var d: Item = player.remove_item(it, n)
	map.add_item(player.x, player.y, d)
	msg("You drop %s." % d.label())
	spend(player, Rules.act("aPickupSeconds"))
	run()

func act_equip(it: Item) -> void:
	if player.is_equipped(it):
		for slot: String in player.equip.keys():
			if player.equip[slot] == it:
				if it.d.get("bound", false):
					msg("You cannot put that down.")
					return
				player.unequip(slot)
		msg("You remove %s." % it.name())
	else:
		if it.slot() == "":
			msg("You cannot equip that.")
			return
		player.equip_item(it)
		msg("You equip %s." % it.name())
	player.clamp_stats()
	spend(player, Rules.act("aEquipSeconds"))
	run()

## Use / consume an item. Returns a UI request type if a sub-screen is needed.
func act_use(it: Item) -> void:
	Scripting.fire(self, "use", str(it.d.get("id", "")))
	match it.type():
		"potion":
			msg("You drink %s." % it.name(), "e0a0c0")
			var effs: Array = []
			for e: Dictionary in it.d["effects"]:
				var c: Dictionary = e.duplicate()
				c["range"] = "self"
				effs.append(c)
			Magic.apply_effects(self, player, player, effs, it.name())
			player.remove_item(it, 1)
			spend(player, Rules.act("aUseItemSeconds"))
		"ingredient":
			Crafting.eat(self, it)
			spend(player, Rules.act("aUseItemSeconds"))
		"scroll":
			ui_request = {"type": "cast_item", "item": it}
			return
		"book":
			Progression.read_book(self, it)
			spend(player, Rules.act("aReadSeconds"))
		"apparatus":
			ui_request = {"type": "alchemy"}
			return
		"tool":
			if it.d["tool"] == "hammer":
				ui_request = {"type": "repair", "item": it}
			else:
				msg("Walk into a lock or trap to use that.")
			return
		"soulgem":
			if it.soul > 0:
				ui_request = {"type": "recharge", "item": it}
			else:
				msg("The soul gem is empty. Cast Soul Trap to capture a soul.")
			return
		_:
			if it.slot() != "":
				if not it.ench.is_empty() and it.ench.get("mode", "") == "use" and player.is_equipped(it):
					ui_request = {"type": "cast_item", "item": it}
					return
				act_equip(it)
				return
			msg("You can't think of a use for %s." % it.name())
			return
	run()

func act_interact() -> void:
	var f: Dictionary = map.feature_at(player.x, player.y)
	if f.is_empty():
		msg("There is nothing here to use.")
		return
	match str(f["type"]):
		"ramp":
			msg("Walk along the slope to change elevation.")
		"corpse":
			msg("You find the body of %s." % DB.npcs[f["resident"]]["name"])
		"dungeon_entrance":
			msg("%s is closed." % f["name"], "d0b580")
		"stairs":
			var from_id: String = map.id
			var to_id: String = f["to"]
			var from_legacy_stairs: bool = f.get("same_xy", false)
			var landing := Vector2i(-1, -1)
			if from_legacy_stairs:
				landing = get_map(to_id).free_near(player.x, player.y, 1)
				if landing.x < 0:
					msg("The stair landing is blocked.")
					return
			if not from_legacy_stairs and not f.get("town_floor", false) and map.get_t(player.x, player.y) == T.DOWN \
					and not DB.dungeon_is_open(to_id.get_slice(":", 0)):
				msg("%s is closed." % f.get("name", "The entrance"), "d0b580")
				return
			if not f.get("town_floor", false) and map.kind in ["overworld", "local"] and to_id.ends_with(":1"):
				# Legacy and regional portals can both reach the same saved dungeon.
				var dungeon: GameMap = get_map(to_id)
				for k: int in dungeon.features:
					if dungeon.tiles[k] == T.UP:
						dungeon.features[k]["to"] = from_id
						break
				msg("You enter %s." % f["name"])
			spend(player, Rules.act("aInteractSeconds"))
			travel(to_id, from_id, landing)
			run()
		"fixture":
			msg("You see %s." % f["name"])
			if f.has("id"):
				Scripting.fire(self, "inspect", str(f["id"]))
			spend(player, Rules.act("aInteractSeconds"))
			run()
		"chest", "container":
			_search_container(f)
		"altar":
			ui_request = {"type": "altar"}
		"plant":
			var it: Item = Item.make(f["item"])
			map.features.erase(map.idx(player.x, player.y))
			give(player, it)
			msg("You harvest %s." % it.label(), "a9d087")
			spend(player, Rules.act("aPickupSeconds"))
			run()
		"lookout":
			Scripting.fire(self, "activate", str(f["event"]))
			spend(player, Rules.act("aInteractSeconds"))
			run()
		"marker":
			msg(str(f["text"]))

func _search_container(container: Dictionary) -> void:
	if not Thievery.open_secured(self, container, str(container.get("name", "container"))):
		run()
		return
	if not container.get("opened", false):
		container["opened"] = true
		var stacks: Array[Item] = []
		for it: Item in container["items"]:
			Item.add_to_stacks(stacks, it)
		container["items"] = stacks
		var event: String = container.get("event", "")
		container.erase("event")
		if event != "":
			Scripting.fire(self, "activate", event)
		spend(player, Rules.act("aInteractSeconds"))
		run()
	if game_over or not is_same(map.feature_at(player.x, player.y), container):
		return
	if container["items"].is_empty() and not container.get("persistent", false):
		map.features.erase(map.idx(player.x, player.y))
	if ui_request.is_empty():
		ui_request = {"type": "loot", "container": container}

## Take the selected stack, or all remaining stacks when no item is supplied.
func act_take_from_container(container: Dictionary, item: Item = null) -> void:
	if game_over or not is_same(map.feature_at(player.x, player.y), container) \
			or not container.get("opened", false) or int(container.get("lock", 0)) > 0 or container.get("trap", "") != "":
		return
	var stock: Array = container["items"]
	if stock.is_empty() or (item != null and not stock.has(item)):
		return
	var found: Array = stock.duplicate() if item == null else [item]
	for it: Item in found:
		stock.erase(it)
	if stock.is_empty() and not container.get("persistent", false):
		map.features.erase(map.idx(player.x, player.y))
	for it: Item in found:
		var label: String = it.label()
		give(player, it)
		if item != null:
			msg("You take %s." % label, "ffff80")
	if item == null:
		msg("You empty the %s." % str(container.get("name", "container")), "ffff80")
	spend(player, Rules.act("aPickupSeconds"))
	run()

func can_rest() -> String:
	for a: Actor in map.actors:
		if a.side == "hostile" and not a.dead and maxi(absi(a.x - player.x), absi(a.y - player.y)) < 12 \
				and (a.aware or map.is_visible(a.x, a.y)):
			return "You cannot rest with enemies nearby."
	if map.kind == "overworld" and WorldGen.in_town(map, player.x, player.y) and map.get_t(player.x, player.y) != T.PLANK:
		return ""
	return ""

## Rest (sleep) for whole hours. Returns hours actually rested.
func act_rest(hours: int, safe: bool = false) -> int:
	var why: String = can_rest()
	if why != "":
		msg(why, "ff8060")
		return 0
	var done: int = 0
	var per_hour_ticks: int = int(3600.0 / Rules.c("fTimeScale") * Rules.TPS)
	for h: int in hours:
		done += 1
		now += per_hour_ticks
		next_pulse = now + Rules.TPS
		player.hp = minf(player.max_hp(), player.hp + Rules.rest_health_per_hour(player.attr("end")))
		if not player.has_eff("stunted_magicka"):
			player.mp = minf(player.max_mp(), player.mp + Rules.rest_magicka_per_hour(player.attr("int")))
		player.fp = player.max_fp()
		for a: Actor in map.actors:
			Magic.expire_all_timed(self, a)
			if not a.is_player:
				a.hp = minf(a.max_hp(), a.hp + 0.1 * a.attr("end"))
				a.mp = a.max_mp()
		if not safe and map.dark and rng.chance(0.08):
			var table: Array = []
			for a: Actor in map.actors:
				if a.side == "hostile" and not a.dead:
					table.append(a)
			if not table.is_empty():
				var w: Actor = rng.pick(table)
				var p: Vector2i = map.free_near(player.x + rng.range_i(-4, 4), player.y + rng.range_i(-4, 4), 4)
				if p.x >= 0:
					w.x = p.x
					w.y = p.y
					w.aware = true
					msg("Your rest is interrupted!", "ff6060")
					break
	for a: Actor in map.actors:
		a.next_tick = now + (0 if a.is_player else rng.range_i(10, 150))
	msg("You rest for %d hour%s." % [done, "" if done == 1 else "s"], "a0d0ff")
	if player.pending_levels > 0:
		ui_request = {"type": "levelup"}
	update_fov()
	return done

# ---------------------------------------------------------------- damage / death
func hurt(target: Actor, amount: float, attacker: Actor, verb: String = "") -> void:
	if target.dead or amount <= 0.0:
		return
	target.hp -= amount
	if attacker != null and attacker != target:
		provoke(target, attacker)
	if target.hp <= 0.0:
		kill(target, attacker, verb)

func provoke(target: Actor, attacker: Actor) -> void:
	if target.is_player:
		return
	target.aware = true
	target.mem["unseen"] = 0
	if attacker.is_player or attacker.side == "ally":
		Scripting.fire(self, "attacked", target.def_id, target)
		if target.side == "neutral":
			target.side = "hostile"
			if target.kind == "npc":
				Social.crime(self, int(Rules.c("iCrimeAttack")), target)
		elif target.side == "ally" and attacker.is_player:
			target.side = "hostile"

func kill(a: Actor, killer: Actor, _verb: String = "") -> void:
	if a.dead:
		return
	a.dead = true
	if a.is_player:
		game_over = true
		death_msg = "Slain by %s on %s, at level %d." % [killer.name if killer != null and killer != a else "misadventure", clock(), a.level]
		msg("You die...", "ff2020")
		return
	pmsg(a, "%s %s." % [The(a), "is destroyed" if a.d.get("undead", false) or a.d.get("construct", false) else "dies"], "ffd060")
	map.actors.erase(a)
	kills[a.def_id] = int(kills.get(a.def_id, 0)) + 1
	Scripting.fire(self, "kill", a.def_id, a)
	if a.summon_until >= 0:
		return
	var by_player: bool = killer != null and (killer.is_player or killer.side == "ally")
	if by_player and a.kind == "npc" and not a.d.get("hostile", false):
		Social.crime(self, int(Rules.c("iCrimeKilling")), a)
	if by_player and a.has_eff("soul_bind") and int(a.d.get("soul", 0)) > 0:
		Crafting.capture_soul(self, a)
	for it: Item in a.inv:
		if not it.d.get("bound", false):
			map.add_item(a.x, a.y, it)
	if a.gold > 0 and a.d.get("hostile", false):
		map.add_item(a.x, a.y, Item.make("gold", a.gold))
	if a.d.has("loot"):
		for it: Item in roll_table(DB.tables["loot"][a.d["loot"]]):
			map.add_item(a.x, a.y, it)
