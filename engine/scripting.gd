class_name Scripting
extends RefCounted
## Event triggers, timers and world commands for quests.
##
## Data lives in the pack's optional `scripts.json`; see PACK_FORMAT.md. A
## script is a rule: when its event happens and its conditions pass, its result
## commands run. Conditions and commands are the same ones dialogue uses
## (`Dialogue.check`, `Dialogue.run`); the commands that change the world are
## implemented here.

const EVENTS: Array[String] = ["start", "kill", "pickup", "use", "inspect", "activate", "enter", "journal", "talk", "attacked", "timer", "tick"]
const MAX_DEPTH: int = 8
static var _depth: int = 0

# ---------------------------------------------------------------- state
static func enabled(g: Game, id: String) -> bool:
	var st: Dictionary = g.script_state.get(id, {})
	if st.has("on"):
		return bool(st["on"])
	return bool(DB.scripts.get(id, {}).get("enabled", true))

static func set_enabled(g: Game, id: String, on: bool) -> void:
	var st: Dictionary = g.script_state.get(id, {})
	st["on"] = on
	if on:
		st.erase("done")
	g.script_state[id] = st

# ---------------------------------------------------------------- events
## Something happened. Runs every script listening for it. `target` is the id
## the event concerns (creature, item, quest, timer); `subject` is the actor
## involved, if any, and becomes the "speaker" for conditions and commands.
static func fire(g: Game, on: String, target: String = "", subject: Actor = null, extra: Dictionary = {}) -> void:
	if DB.scripts_order.is_empty() or _depth >= MAX_DEPTH:
		return
	_depth += 1
	for id: String in DB.scripts_order:
		var s: Dictionary = DB.scripts[id]
		if str(s.get("on", "")) != on or not enabled(g, id):
			continue
		var st: Dictionary = g.script_state.get(id, {})
		var repeat: bool = s.get("repeat", on == "tick")
		if st.get("done", false) and not repeat:
			continue
		if not _target_ok(s, on, target, extra):
			continue
		if on == "tick":
			if g.now < int(st.get("next", 0)):
				continue
			st["next"] = g.now + Rules.secs(float(s.get("every", 1)))
			g.script_state[id] = st
		var ok: bool = true
		for c: Dictionary in s.get("if", []):
			if not Dialogue.check(g, subject, c):
				ok = false
				break
		if not ok:
			continue
		st = g.script_state.get(id, {})
		st["done"] = true
		g.script_state[id] = st
		Dialogue.run(g, subject, s.get("result", []))
	_depth -= 1

static func _target_ok(s: Dictionary, on: String, target: String, extra: Dictionary) -> bool:
	var want: String = str(s.get("target", ""))
	if on == "journal" and s.has("stage") and int(s["stage"]) != int(extra.get("stage", -1)):
		return false
	if want == "":
		return true
	if on == "enter":
		var w: String = want.to_lower()
		for nm: String in extra.get("names", [target]):
			if nm.to_lower().begins_with(w):
				return true
		return false
	return want == target

## Once per simulated second: expire timers, notice area changes, run tick scripts.
static func pulse(g: Game) -> void:
	if g.game_over:
		return
	for nm: String in g.timers.keys():
		if g.now >= int(g.timers[nm]):
			g.timers.erase(nm)
			fire(g, "timer", nm)
	check_area(g)
	fire(g, "tick")

## Fires "enter" when the player's map or named area changes.
static func check_area(g: Game) -> void:
	var p: Actor = g.player
	var area: String = g.map.area_name(p.x, p.y)
	var key: String = g.map.id + "|" + area
	if key == g.area_key:
		return
	g.area_key = key
	var names: Array = [g.map.id, g.map.name, area]
	for l: Dictionary in g.map.labels:
		if p.x >= int(l["x"]) and p.y >= int(l["y"]) and p.x < int(l["x"]) + int(l["w"]) and p.y < int(l["y"]) + int(l["h"]):
			if l.has("town"):
				names.append(str(l["town"]))
	fire(g, "enter", area, null, {"names": names})

# ---------------------------------------------------------------- lookups
## Living actors with this definition id on every loaded map: [[map, actor], ...].
## The current map is searched first.
static func find(g: Game, def_id: String) -> Array:
	var out: Array = []
	if def_id == "player":
		return [[g.map, g.player]]
	var ms: Array = [g.map]
	for mid: String in g.maps:
		if g.maps[mid] != g.map:
			ms.append(g.maps[mid])
	for m: GameMap in ms:
		for a: Actor in m.actors:
			if a.def_id == def_id and not a.dead and not a.is_player:
				out.append([m, a])
	return out

## Resolves a place to [map, Vector2i], or [] if it cannot be found.
## "player", "here" (the subject), "actor:<id>", "town:<id>" or [map_id, x, y].
static func place(g: Game, where: Variant, subject: Actor = null) -> Array:
	if where is Array:
		var arr: Array = where
		if arr.size() < 3:
			return []
		var mid: String = str(arr[0])
		if not g.maps.has(mid) and mid != WorldGen.UPPER_MAP and not DB.dungeons.has(mid.split(":")[0]):
			return []
		return [g.get_map(mid), Vector2i(int(arr[1]), int(arr[2]))]
	var w: String = str(where)
	if w == "player" or (w == "here" and subject == null):
		return [g.map, Vector2i(g.player.x, g.player.y)]
	if w == "here":
		for mid: String in g.maps:
			if (g.maps[mid] as GameMap).actors.has(subject):
				return [g.maps[mid], Vector2i(subject.x, subject.y)]
		return [g.map, Vector2i(subject.x, subject.y)]
	if w.begins_with("actor:"):
		var found: Array = find(g, w.substr(6))
		if found.is_empty():
			return []
		return [found[0][0], Vector2i((found[0][1] as Actor).x, (found[0][1] as Actor).y)]
	if w.begins_with("town:") and DB.towns.has(w.substr(5)):
		var town_id: String = w.substr(5)
		var map_id: String = "overworld"
		if not DB.region.is_empty():
			map_id = WorldGen.local_id(WorldGen.site_chunk(DB.region["towns"][town_id]))
		var destination: GameMap = g.get_map(map_id)
		var td: Dictionary = WorldGen.town_layout(town_id, Vector2i(destination.w, destination.h))
		var st: Array = td.get("start", [int(td["w"]) / 2, int(td["h"]) / 2])
		return [destination, Vector2i(int(td["x"]) + int(st[0]), int(td["y"]) + int(st[1]))]
	return []

static func _spec(id: String) -> String:
	if id.begins_with("npc:"):
		return id
	return "npc:" + id if DB.npcs.has(id) and not DB.creatures.has(id) else id

static func _known(id: String) -> bool:
	return DB.creatures.has(id) or DB.npcs.has(id.trim_prefix("npc:"))

# ---------------------------------------------------------------- disabling
## Takes every actor with this id out of the world until `enable` is called.
static func disable(g: Game, def_id: String) -> void:
	g.disabled[def_id] = true
	for pair: Array in find(g, def_id):
		_stash(g, pair[0], pair[1])

static func _stash(g: Game, m: GameMap, a: Actor) -> void:
	m.actors.erase(a)
	var list: Array = g.stash.get(a.def_id, [])
	list.append({"map": m.id, "a": a.to_dict()})
	g.stash[a.def_id] = list

static func enable(g: Game, def_id: String) -> void:
	g.disabled.erase(def_id)
	for rec: Dictionary in g.stash.get(def_id, []):
		if not g.maps.has(str(rec["map"])):
			continue
		var m: GameMap = g.maps[str(rec["map"])]
		var a: Actor = Actor.from_dict(rec["a"])
		var pos: Vector2i = m.free_near(a.x, a.y, 4)
		if pos.x >= 0:
			a.x = pos.x
			a.y = pos.y
		a.next_tick = g.now + g.rng.range_i(20, 120)
		m.actors.append(a)
	g.stash.erase(def_id)

## A freshly generated map may contain actors that were disabled earlier.
static func on_map_created(g: Game, m: GameMap) -> void:
	if g.disabled.is_empty():
		return
	for a: Actor in m.actors.duplicate():
		if g.disabled.has(a.def_id) and not a.is_player:
			_stash(g, m, a)

# ---------------------------------------------------------------- commands
## Runs one world command. Returns false if the verb is not one of ours.
static func command(g: Game, subject: Actor, r: Array) -> bool:
	var p: Actor = g.player
	match str(r[0]):
		"spawn":
			var where: Array = place(g, r[2] if r.size() > 2 else "player", subject)
			if where.is_empty() or not _known(str(r[1])):
				return true
			for i: int in (int(r[3]) if r.size() > 3 else 1):
				var pos: Vector2i = (where[0] as GameMap).free_near((where[1] as Vector2i).x, (where[1] as Vector2i).y, 5)
				if pos.x >= 0:
					g.spawn(_spec(str(r[1])), where[0], pos.x, pos.y)
		"disable":
			disable(g, str(r[1]))
		"enable":
			enable(g, str(r[1]))
		"move":
			var dest: Array = place(g, r[2], subject)
			if dest.is_empty():
				return true
			for pair: Array in find(g, str(r[1])):
				var a: Actor = pair[1]
				var pos: Vector2i = (dest[0] as GameMap).free_near((dest[1] as Vector2i).x, (dest[1] as Vector2i).y, 5)
				if pos.x < 0:
					continue
				(pair[0] as GameMap).actors.erase(a)
				a.x = pos.x
				a.y = pos.y
				a.home = pos
				a.next_tick = maxi(a.next_tick, g.now + 1)
				(dest[0] as GameMap).actors.append(a)
		"kill":
			for pair: Array in find(g, str(r[1])):
				if pair[0] == g.map:
					g.kill(pair[1], null)
				else:
					(pair[1] as Actor).dead = true
					(pair[0] as GameMap).actors.erase(pair[1])
					g.kills[str(r[1])] = int(g.kills.get(str(r[1]), 0)) + 1
					fire(g, "kill", str(r[1]), pair[1])
		"side":
			for pair: Array in find(g, str(r[1])):
				(pair[1] as Actor).side = str(r[2])
				if str(r[2]) == "hostile":
					(pair[1] as Actor).aware = true
		"teleport":
			var dest: Array = place(g, r[1] if r.size() == 2 else [r[1], r[2], r[3]], subject)
			if dest.is_empty():
				return true
			var m: GameMap = dest[0]
			var pos: Vector2i = m.free_near((dest[1] as Vector2i).x, (dest[1] as Vector2i).y, 6)
			if m == g.map:
				if pos.x >= 0:
					p.x = pos.x
					p.y = pos.y
					g.update_fov()
			else:
				g.travel(m.id, "", pos)
		"place":
			var where: Array = place(g, r[3] if r.size() > 3 else "player", subject)
			if not where.is_empty() and DB.items.has(str(r[1])):
				(where[0] as GameMap).add_item((where[1] as Vector2i).x, (where[1] as Vector2i).y, Item.make(str(r[1]), int(r[2]) if r.size() > 2 else 1))
		"reveal":
			for feature: Dictionary in g.map.features.values():
				if str(feature.get("event", "")) == str(r[1]):
					feature["hidden"] = false
		"lock", "unlock":
			var where: Array = place(g, r[1], subject)
			if where.is_empty():
				return true
			var m: GameMap = where[0]
			var at: Vector2i = where[1]
			var f: Dictionary = m.feature_at(at.x, at.y)
			if str(r[0]) == "unlock":
				if not f.is_empty():
					f["lock"] = 0
			elif not f.is_empty():
				f["lock"] = int(r[2]) if r.size() > 2 else 50
			elif m.get_t(at.x, at.y) == GameMap.T.DOOR:
				m.features[m.idx(at.x, at.y)] = {"type": "door", "lock": int(r[2]) if r.size() > 2 else 50}
		"local":
			_local_owner(g, subject, r).locals[str(r[1])] = float(r[2])
		"local_add":
			var o: Actor = _local_owner(g, subject, r)
			o.locals[str(r[1])] = float(o.locals.get(str(r[1]), 0)) + float(r[2])
		"timer":
			g.timers[str(r[1])] = g.now + Rules.secs(float(r[2]) * 3600.0)
		"timer_stop":
			g.timers.erase(str(r[1]))
		"start":
			set_enabled(g, str(r[1]), true)
		"stop":
			set_enabled(g, str(r[1]), false)
		"greet":
			var found: Array = find(g, str(r[1])) if r.size() > 1 else []
			var who: Actor = subject if found.is_empty() else found[0][1]
			if who != null and not who.dead and not who.is_player and g.map.actors.has(who):
				g.ui_request = {"type": "talk", "actor": who}
		"bounty":
			p.bounty = maxi(0, p.bounty + int(r[1]))
		"damage":
			for pair: Array in find(g, str(r[1])):
				if pair[0] == g.map:
					g.hurt(pair[1], float(r[2]), null)
		"heal":
			for pair: Array in find(g, str(r[1])):
				(pair[1] as Actor).hp = minf((pair[1] as Actor).max_hp(), (pair[1] as Actor).hp + float(r[2]))
		"forget_spell":
			p.spells.erase(str(r[1]))
		"expel":
			p.faction_ranks.erase(str(r[1]))
		"if":
			var ok: bool = true
			for c: Dictionary in r[1]:
				if not Dialogue.check(g, subject, c):
					ok = false
					break
			if ok:
				Dialogue.run(g, subject, r[2])
			elif r.size() > 3:
				Dialogue.run(g, subject, r[3])
		_:
			return false
	return true

## Local variables belong to the subject, or to the actor named as a fourth argument.
static func _local_owner(g: Game, subject: Actor, r: Array) -> Actor:
	if r.size() > 3:
		var found: Array = find(g, str(r[3]))
		if not found.is_empty():
			return found[0][1]
	return subject if subject != null else g.player
