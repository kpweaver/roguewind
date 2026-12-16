extends SceneTree
## Headless test runner:  godot --headless --path . --script tests/run_tests.gd

var passed: int = 0
var failed: int = 0

func check(cond: bool, what: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  FAIL: ", what)

func near(a: float, b: float, what: String, eps: float = 0.01) -> void:
	check(absf(a - b) <= eps, "%s (got %s, want %s)" % [what, a, b])

func _init() -> void:
	DB.load_pack()
	for t: String in ["formulas", "scheduler", "progression", "chargen", "racial_powers", "birthsigns", "combat_stats", "magic", "world", "playthrough",
			"economy", "crafting", "dialogue", "scripting", "seyda_neen", "seyda_neen_layout", "reedbank_account", "harbor_watch", "region", "settlements", "highroad",
			"large_chunks", "town_floors", "elevation", "balmora", "entrance_preview", "dungeon_layout", "dungeon_loot", "acrobatics", "routes", "save_load", "determinism"]:
		print("== ", t)
		call("test_" + t)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func build(cls: String = "reaver", race: String = "dalesman") -> Dictionary:
	return {"name": "Tester", "race": race, "omen": "gull", "cls": cls}

func test_formulas() -> void:
	near(Rules.fatigue_term(100, 100), 1.25, "fatigue term full")
	near(Rules.fatigue_term(0, 100), 0.75, "fatigue term empty")
	near(Rules.fatigue_term(50, 100), 1.0, "fatigue term half")
	near(Rules.start_health(45, 50), 47.0, "start health floors")
	near(Rules.health_per_level(50), 5.0, "health per level")
	near(Rules.max_magicka(40, 1.0, 5), 60.0, "magicka with +0.5 mult")
	near(Rules.max_fatigue(40, 40, 40, 40), 160.0, "max fatigue")
	near(Rules.capacity(50), 250.0, "capacity")
	near(Rules.hit_chance(30, 40, 40, 1.25, 0, 0), 52.5, "hit chance")
	near(Rules.evasion(40, 40, 1.25, 0), 15.0, "evasion")
	near(Rules.strength_mult(50), 1.0, "strength 50 is x1")
	near(Rules.strength_mult(100), 1.5, "strength 100 is x1.5")
	near(Rules.weapon_damage(2, 12, 0.5), 7.0, "weapon damage by charge")
	near(Rules.armor_reduce(20, 20), 10.0, "armor halves at AR == damage")
	near(Rules.armor_reduce(10, 1000), 2.5, "armor min mult 0.25")
	near(Rules.armor_piece_rating(10, 30), 10.0, "armor rating at base skill")
	near(Rules.armor_piece_rating(10, 60), 20.0, "armor rating doubles at 60")
	near(Rules.unarmored_rating(100), 65.0, "unarmored 100")
	check(Rules.block_chance(5, 40, 40, 1.0, 90, 50, 50, 1.0) == 10, "block min 10")
	check(Rules.block_chance(100, 100, 50, 1.25, 10, 30, 30, 1.0) == 50, "block max 50")
	near(Rules.hand_damage(50, 1.0), 25.0, "hand to hand max")
	near(Rules.hand_damage(50, 0.0), 5.0, "hand to hand min")
	near(Rules.walk_speed(50, 0), 150.0, "walk speed")
	near(Rules.walk_speed(50, 1.0), 105.0, "walk speed encumbered")
	near(Rules.run_speed(50, 30, 0), 150.0 * 2.05, "run speed")
	near(Rules.sneak_speed(50, 0), 112.5, "sneak speed")
	near(Rules.skill_requirement(30, "major", false), 23.25, "major req")
	near(Rules.skill_requirement(30, "minor", false), 31.0, "minor req")
	near(Rules.skill_requirement(30, "misc", true), 31.0, "misc + spec req")
	check(Rules.attribute_multiplier(0) == 1 and Rules.attribute_multiplier(1) == 2 and Rules.attribute_multiplier(4) == 2, "mult 0-4")
	check(Rules.attribute_multiplier(5) == 3 and Rules.attribute_multiplier(7) == 3, "mult 5-7")
	check(Rules.attribute_multiplier(8) == 4 and Rules.attribute_multiplier(9) == 4 and Rules.attribute_multiplier(14) == 5, "mult 8+")
	# effect cost: ((min+max)*dur + area) * base / 40
	near(Rules.effect_cost(5, 10, 10, 1, 0, false), (20.0 * 1 + 1) * 5.0 / 40.0, "effect cost self", 0.001)
	near(Rules.effect_cost(5, 2, 20, 1, 0, true), ((22.0 + 1) * 5.0 / 40.0) * 1.5, "effect cost target x1.5", 0.001)
	near(Rules.spell_chance(30, 40, 40, 5, 0, 1.25), (60 + 8 + 4 - 5) * 1.25, "spell chance")
	near(Rules.fatigue_regen_per_sec(50, 0), 3.5, "fatigue regen")
	near(Rules.run_fatigue_per_sec(0.5), 6.0, "run fatigue")
	near(Rules.attack_fatigue(0, 20, 1.0), 7.0, "attack fatigue")
	check(Rules.barter_price(100, true, 0, 0) == 100 and Rules.barter_price(100, false, 0, 0) == 50, "barter neutral")
	check(Rules.barter_price(100, true, 40, 0) == 80, "barter buy with advantage")
	check(Rules.armor_weight_class("cuirass", 18) == "light_armor", "cuirass 18 light")
	check(Rules.armor_weight_class("cuirass", 27) == "medium_armor", "cuirass 27 medium")
	check(Rules.armor_weight_class("cuirass", 30) == "heavy_armor", "cuirass 30 heavy")
	check(Rules.armor_weight_class("helm", 3) == "light_armor" and Rules.armor_weight_class("helm", 5) == "heavy_armor", "helm classes")
	near(Rules.lockpick_chance(30, 40, 40, 1.0, 1.25, 20), (8 + 4 + 30) * 1.25 - 20, "lockpick")
	check(Rules.visible_ingredient_effects(14) == 0 and Rules.visible_ingredient_effects(45) == 3 and Rules.visible_ingredient_effects(99) == 4, "visible effects")
	check(Rules.SKILL_IDS.size() == 27, "27 skills")
	check(Rules.move_ticks(256) == 50 and Rules.move_ticks(128) == 100, "move ticks")
	check(Rules.attack_ticks(1.0, 1.0) == 100 and Rules.attack_ticks(2.0, 1.0) == 50 and Rules.attack_ticks(1.0, 0.0) == 50, "attack ticks")

func test_scheduler() -> void:
	_time_checks()
	var s := Scheduler.new()
	s.add("fast", 0)
	s.add("slow", 0)
	var counts: Dictionary = {"fast": 0, "slow": 0}
	var order: Array = []
	for i: int in 1000:
		var k: String = s.next()
		if s.now >= 10000:
			break
		counts[k] += 1
		if order.size() < 4:
			order.append(k)
		s.spend(k, 40 if k == "fast" else 100)
	check(counts["fast"] == 250 and counts["slow"] == 100, "fast acts 2.5x as often (%s)" % [counts])
	check(order[0] == "fast" and order[1] == "slow", "ties break by insertion order")
	s.add("late", 5)
	check(s.next() != "late" or s.now >= 5, "time never goes backwards")
	var before: int = s.now
	s.next()
	check(s.now >= before, "monotonic")

func test_progression() -> void:
	var g: Game = Game.new_game(7, build())
	var p: Actor = g.player
	check(int(p.skills["long_blade"]) == 30 + 5 + 10, "major + spec + race bonus = 45 (got %d)" % int(p.skills["long_blade"]))
	check(int(p.skills["alchemy"]) == 5, "misc skill starts at 5")
	check(int(p.skills["marksman"]) == 15, "minor non-spec = 15")
	check(int(p.attrs["str"]) == 50, "favoured attribute +10")
	var req: float = Progression.requirement(p, "long_blade")
	near(req, 46 * 0.75 * 0.8, "long blade requirement")
	var uses: int = 0
	while int(p.skills["long_blade"]) == 45 and uses < 1000:
		Progression.use_skill(g, p, "long_blade", "hit")
		uses += 1
	check(uses == int(ceil(req)), "skill rises after ceil(req) hits (%d vs %f)" % [uses, req])
	check(p.level_progress == 1 and int(p.attr_ups["str"]) == 1, "major increase counts toward level + attribute")
	var lp: int = p.level_progress
	Progression.skill_up(g, p, "alchemy")
	check(p.level_progress == lp and int(p.attr_ups["int"]) == 1, "misc increase counts for attribute only")
	for i: int in 9:
		Progression.skill_up(g, p, "long_blade")
	check(p.pending_levels == 1 and p.level_progress == 0, "10 major/minor increases grant a level")
	var m: Dictionary = Progression.multipliers(p)
	check(int(m["str"]) == 5 and int(m["int"]) == 2 and int(m["agi"]) == 1 and int(m["luc"]) == 1, "attribute multipliers %s" % [m])
	var hp0: float = p.base_hp
	var end0: int = int(p.attrs["end"])
	check(Progression.level_up(g, p, ["str", "end", "luc"]), "level up applies")
	check(p.level == 2 and int(p.attrs["str"]) == 55 and int(p.attrs["end"]) == end0 + 1, "attributes raised by multipliers")
	near(p.base_hp, hp0 + 0.1 * (end0 + 1), "health +10% endurance")
	check(p.attr_ups.is_empty(), "attribute counters reset")
	# no xp from kills
	var lvl: int = p.level
	var rat: Actor = g.spawn("mud_rat", g.map, p.x + 1, p.y)
	g.kill(rat, p)
	check(p.level == lvl and p.pending_levels == 0, "kills grant no experience")

func test_chargen() -> void:
	check(DB.class_ids.size() == 21, "all 21 playable preset classes are available")
	for rid: String in DB.race_ids:
		for cid: String in DB.class_ids:
			var g: Game = Game.new_game(3, {"name": "T", "race": rid, "omen": DB.omen_ids[0], "cls": cid})
			var p: Actor = g.player
			check(p.hp > 0 and p.max_fp() > 0 and p.skills.size() == 27, "build %s/%s valid" % [rid, cid])
			if rid != DB.race_ids[0]:
				break
			var cls: Dictionary = DB.classes[cid]
			check(p.majors.size() == 5 and p.minors.size() == 5 and p.fav_attrs.size() == 2, "%s has a full skill profile" % cid)
			for gear: String in cls["gear"]:
				check(p.find_item(gear.get_slice(":", 0)) != null, "%s receives %s" % [cid, gear])
	var archer: Actor = Game.new_game(3, build("archer")).player
	check(archer.weapon_skill() == "marksman" and archer.count_item("arrow_iron") >= 30, "Archer starts with a usable bow")
	var monk: Actor = Game.new_game(3, build("monk")).player
	check(monk.weapon() == null and monk.skill_kind("hand_to_hand") == "major", "Monk starts ready for unarmed combat")
	var g2: Game = Game.new_game(3, {"name": "T", "race": "varnic", "omen": "lantern", "cls": "kilnmage"})
	near(g2.player.max_mp(), g2.player.attr("int") * 2.0, "varnic + lantern = 2.0x Int magicka")
	check(g2.player.spells.has("ember_touch") and g2.player.spells.has("cinder_dart"), "starting spells")
	var sum: int = 0
	for rid: String in DB.race_ids:
		sum = 0
		for at: String in Rules.ATTRS:
			sum += int(DB.races[rid]["attrs"][at])
		check(sum == 310, "race %s attributes total 310 (got %d)" % [rid, sum])

func test_racial_powers() -> void:
	var g: Game = Game.new_game(5, {"race": "breton", "omen": "gull", "cls": "kilnmage"})
	var p: Actor = g.player
	near(p.max_mp(), p.attr("int") * 1.5, "Breton receives +0.5× Intelligence Magicka")
	near(p.resist("magicka"), 50, "Breton resists Magicka")
	check(p.spells.has("pw_dragon_skin") and Magic.cast(g, p, "pw_dragon_skin", p.x, p.y), "Breton can use Dragon Skin")
	near(p.eff("shield"), 35, "Dragon Skin grants Shield")
	check(not Magic.cast(g, p, "pw_dragon_skin", p.x, p.y), "Dragon Skin is limited to once per day")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
	var reloaded: Game = SaveGame.from_dict(saved)
	check(reloaded.player.race == "breton" and reloaded.player.has_eff("shield")
		and not Magic.cast(reloaded, reloaded.player, "pw_dragon_skin", p.x, p.y), "new race and power cooldown survive a v1 save")

	g = Game.new_game(5, {"race": "orc", "omen": "gull", "cls": "reaver"})
	p = g.player
	var agility: float = p.attr("agi")
	var fatigue: float = p.max_fp()
	near(p.resist("magicka"), 25, "Orc resists Magicka")
	check(p.spells.has("pw_berserk") and Magic.cast(g, p, "pw_berserk", p.x, p.y), "Orc can use Berserk")
	near(p.attr("agi"), agility - 15, "Orc Magicka resistance softens the 20-point Berserk Agility penalty")
	near(p.eff("fortify_attack"), 30, "Berserk increases Attack")
	near(p.max_fp(), fatigue + 35, "Berserk adds 50 maximum Fatigue and loses 15 from lower Agility")
	Magic.expire_all_timed(g, p)
	near(p.attr("agi"), agility, "Berserk expires")

func test_birthsigns() -> void:
	var g: Game = Game.new_game(5, {"race": "dalesman", "omen": "atronach", "cls": "kilnmage"})
	var p: Actor = g.player
	near(p.max_mp(), 3.0 * p.attr("int"), "Atronach receives +2× Intelligence Magicka")
	near(p.eff("spell_absorption"), 50, "Atronach spell absorption chance")
	p.mp = 0
	p.hp -= 10
	var injured_hp: float = p.hp
	check(g.act_rest(1, true) == 1 and p.hp > injured_hp and p.mp == 0, "Atronach rests and heals without restoring Magicka")
	Magic.apply_effects(g, null, p, [{"eff": "restore_magicka", "mag": 5}], "potion")
	near(p.mp, 5, "Stunted Magicka still allows Restore Magicka")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
	g = SaveGame.from_dict(saved)
	p = g.player
	check(p.omen == "atronach" and p.has_eff("stunted_magicka") and p.eff("spell_absorption") == 50,
		"Atronach abilities survive a v1 save")
	var foe: Actor = g.spawn("npc:hedge_witch", g.map, p.x + 1, p.y)
	foe.skills["destruction"] = 100
	g.map.set_t(foe.x, foe.y, GameMap.T.ROAD)
	var spell: Dictionary = DB.spells["cr_hex"]
	var hp_before: float = p.hp
	# Take the same seeded rolls as casting does to select one absorb and one miss.
	for should_absorb: bool in [true, false]:
		for rng_seed: int in range(1, 100):
			var rolls: Rng = Rng.new(rng_seed)
			rolls.unit() # cast success
			if rolls.chance(0.5) == should_absorb:
				g.rng = Rng.new(rng_seed)
				break
		foe.mp = float(spell["cost"])
		p.mp = p.max_mp() - 2
		check(Magic.cast(g, foe, "cr_hex", p.x, p.y), "incoming spell cast")
		if should_absorb:
			check(p.hp == hp_before and not p.has_eff("drain_attribute"), "absorption blocks both hostile effects")
			near(p.mp, p.max_mp(), "absorbed Magicka is capped at the maximum")
		else:
			check(p.hp < hp_before and p.has_eff("drain_attribute"), "failed absorption delivers both hostile effects")
			near(p.mp, p.max_mp() - 2, "failed absorption grants no Magicka")

	g = Game.new_game(5, {"race": "dalesman", "omen": "lord", "cls": "reaver"})
	p = g.player
	near(p.resist("fire"), -50, "The Lord increases incoming Fire Damage")
	p.skills["restoration"] = 100
	p.hp -= 25
	var mp_before: float = p.mp
	injured_hp = p.hp
	check(p.spells.has("blood_of_the_north") and Magic.cast(g, p, "blood_of_the_north", p.x, p.y),
		"The Lord grants a regular healing spell")
	Magic.tick_effects(g, p)
	near(p.hp, injured_hp + 6, "Blood of the North heals over time")
	near(p.mp, mp_before - 10, "Blood of the North costs Magicka")

	g = Game.new_game(5, {"race": "dalesman", "omen": "serpent", "cls": "reaver"})
	p = g.player
	p.skills["destruction"] = 100
	foe = g.spawn("mud_rat", g.map, p.x + 1, p.y)
	hp_before = p.hp
	injured_hp = foe.hp
	check(p.spells.has("star_curse") and Magic.cast(g, p, "star_curse", foe.x, foe.y), "The Serpent grants a touch spell")
	near(foe.hp, injured_hp - 3, "Star-Curse poisons the adjacent target")
	near(p.hp, hp_before - 1, "Star-Curse damages the caster")

func test_combat_stats() -> void:
	var g: Game = Game.new_game(11, build())
	var p: Actor = g.player
	var hits: int = 0
	var n: int = 4000
	var dummy: Actor = g.spawn("shore_crab", g.map, p.x + 1, p.y)
	dummy.aware = true
	var prof: Dictionary = Combat.profile(p)
	var expect: int = 0
	for i: int in n:
		p.fp = p.max_fp()
		dummy.hp = 99999.0
		dummy.fp = 200.0
		dummy.knocked_until = 0
		expect = Combat.to_hit(g, p, dummy, prof)
		var before: float = dummy.hp
		Combat._resolve(g, p, dummy, prof, 1.0, 0.0)
		if dummy.hp < before:
			hits += 1
		p.weapon().condition = float(p.weapon().d["health"])
	var rate: float = 100.0 * hits / n
	check(absf(rate - clampf(expect, 0, 100)) < 3.0, "hit rate %.1f%% matches formula %d%%" % [rate, expect])
	check(int(p.skills["long_blade"]) > 45, "weapon skill grew from use (%d)" % int(p.skills["long_blade"]))
	# time: dagger attacks more often than a warhammer
	check(Rules.attack_ticks(2.5, 1.0) * 2 < Rules.attack_ticks(1.0, 1.0), "fast weapons swing more than twice as often")
	# armor
	var ar0: float = p.armor_rating()
	p.unequip("cuirass")
	check(p.armor_rating() < ar0, "removing cuirass lowers AR")
	check(p.armor_skill_for("cuirass") == "unarmored", "empty slot uses Unarmored")

func test_magic() -> void:
	var g: Game = Game.new_game(5, build("kilnmage", "varnic"))
	var p: Actor = g.player
	var sp: Dictionary = DB.spells["cinder_dart"]
	check(sp["school"] == "destruction", "school derived from effects")
	check(int(sp["cost"]) == roundi(((3 + 12) * 1 + 1) * 5.0 / 40.0 * 1.5), "spell cost auto-calculated (%d)" % int(sp["cost"]))
	var foe: Actor = g.spawn("bone_thrall", g.map, p.x + 3, p.y)
	for x: int in range(p.x, p.x + 4):
		g.map.set_t(x, p.y, GameMap.T.ROAD)
	foe.hp = 5000.0
	foe.base_hp = 5000.0
	var mp0: float = p.mp
	var d0: int = int(p.skills["destruction"])
	var casts: int = 0
	for i: int in 60:
		p.mp = p.max_mp()
		p.fp = p.max_fp()
		if Magic.cast(g, p, "cinder_dart", foe.x, foe.y):
			casts += 1
	check(casts == 60 and foe.hp < 5000.0, "spells land and deal damage")
	check(int(p.skills["destruction"]) > d0, "destruction grows by casting")
	check(mp0 > 0.0, "has magicka")
	# resistance / weakness (bone thrall: weakness to fire 25)
	check(Rules.resisted(10, 0, 25) == 12.5 and Rules.resisted(10, 100, 0) == 0.0, "resist/weakness scaling")
	# duration effects expire in simulated seconds, not actions
	Magic.apply_effects(g, p, p, [{"eff": "shield", "min": 10, "max": 10, "dur": 5}], "test")
	var ar: float = p.armor_rating()
	for i: int in 5:
		Magic.tick_effects(g, p)
	check(p.armor_rating() < ar, "timed effect expires after its duration")
	# summon
	var n0: int = g.map.actors.size()
	Magic.apply_effects(g, p, p, [{"eff": "summon", "arg": "bone_thrall", "dur": 10}], "test")
	check(g.map.actors.size() == n0 + 1 and g.map.actors[g.map.actors.size() - 1].side == "ally", "summon creates an ally")

func test_world() -> void:
	var g: Game = Game.new_game(21, build())
	for did: String in DB.region["dungeons"]:
		var dd: Dictionary = DB.dungeons[did]
		var chunk: Vector2i = WorldGen.site_chunk(DB.region["dungeons"][did])
		var exterior: GameMap = g.get_map(WorldGen.local_id(chunk))
		var gate: Vector2i = WorldGen.TRAILHEAD + Vector2i(4, -4)
		var df: PackedInt32Array = exterior.distance_field(WorldGen.TRAILHEAD.x, WorldGen.TRAILHEAD.y, 9999)
		check(not WorldGen.in_town(exterior, gate.x, gate.y), "dungeon %s does not overwrite a settlement" % did)
		check(exterior.get_t(gate.x, gate.y) == GameMap.T.DOWN
			and exterior.feature_at(gate.x, gate.y).get("to") == did + ":1" and df[exterior.idx(gate.x, gate.y)] < 9999,
			"dungeon %s has a visible, reachable surface entrance" % did)
		for depth: int in range(1, int(dd["levels"]) + 1):
			var dm: GameMap = g.get_map("%s:%d" % [did, depth])
			var up := Vector2i(-1, -1)
			var down := Vector2i(-1, -1)
			for k: int in dm.features:
				if dm.features[k].get("type", "") == "stairs":
					if dm.tiles[k] == GameMap.T.UP:
						up = Vector2i(k % dm.w, k / dm.w)
					else:
						down = Vector2i(k % dm.w, k / dm.w)
			check(up.x >= 0, "%s:%d has a way up" % [did, depth])
			if depth == 1:
				check(dm.feature_at(up.x, up.y).get("to") == exterior.id, "%s exits into its own local chunk" % did)
			var ddf: PackedInt32Array = dm.distance_field(up.x, up.y, 9999)
			if depth < int(dd["levels"]):
				check(down.x >= 0 and ddf[dm.idx(down.x, down.y)] < 9999, "%s:%d way down reachable" % [did, depth])
			else:
				var boss: Actor = null
				for a: Actor in dm.actors:
					if a.boss:
						boss = a
				check(boss != null and ddf[dm.idx(boss.x, boss.y)] < 9999, "%s boss reachable" % did)
	for id: String in DB.region["towns"]:
		var m: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk(DB.region["towns"][id])))
		var residents: Array = DB.towns[id].get("outdoor", []).duplicate()
		for building: Dictionary in DB.towns[id]["buildings"]:
			residents.append_array(building["npcs"])
		for post: Dictionary in DB.towns[id].get("posts", []):
			residents.append(post["npc"])
		var actual: Array = []
		var occupied: Dictionary = {}
		for a: Actor in m.actors:
			if a.kind == "npc":
				actual.append(a.def_id)
				var pos := Vector2i(a.x, a.y)
				check(m.walkable(a.x, a.y) and not occupied.has(pos), "%s has a free, walkable home" % a.name)
				occupied[pos] = true
		residents.sort()
		actual.sort()
		check(actual == residents, "%s contains all %d configured residents" % [m.name, residents.size()])

func test_seyda_neen() -> void:
	var td: Dictionary = DB.towns["gulls_rest"]
	var building_names: Array = []
	var resident_ids: Array = td.get("outdoor", []).duplicate()
	for post: Dictionary in td.get("posts", []):
		resident_ids.append(post["npc"])
	for b: Dictionary in td["buildings"]:
		building_names.append(str(b["name"]))
		resident_ids.append_array(b.get("npcs", []))
	var wanted_buildings: Array = ["Census and Excise Office", "Census and Excise Warehouse", "Arrille's Tradehouse", "Lighthouse",
		"Draren Thiralas' House", "Eldafire's House", "Erene Llenim's Shack", "Fargoth's House", "Fine-Mouth's Shack",
		"Foryn Gilnith's Shack", "Indrele Rathryon's Shack", "Terurise Girvayne's House", "Vodunius Nuccius' House"]
	check(building_names.size() == wanted_buildings.size() and wanted_buildings.all(func(n: String) -> bool: return building_names.has(n)),
		"Seyda Neen has all 13 canonical interiors")
	var resident_names: Array = []
	for id: String in resident_ids:
		var nm: String = str(DB.npcs[id]["name"])
		if not resident_names.has(nm):
			resident_names.append(nm)
	var wanted_residents: Array = ["Adraria Vandacia", "Albecius Colollius", "Arrille", "Darvame Hleran", "Draren Thiralas", "Eldafire",
		"Elone", "Erene Llenim", "Fargoth", "Fine-Mouth", "Foryn Gilnith", "Ganciele Douar", "Hrisskar Flat-Foot",
		"Indrele Rathryon", "Raflod the Braggart", "Sellus Gravius", "Socucius Ergalla", "Tandram Andalen", "Teleri Helvi",
		"Teruise Girvayne", "Thavere Vedrano", "Tolvise Othralen", "Vodunius Nuccius"]
	check(wanted_residents.all(func(n: String) -> bool: return resident_names.has(n)), "Seyda Neen has every named vanilla resident")

	# Honest/spare branch, including the corpse, tax money, ring and healing potions.
	var g: Game = Game.new_game(57, build())
	var body_at := Vector2i(-1, -1)
	for k: int in g.map.features:
		if str(g.map.features[k].get("event", "")) == "processus_body":
			body_at = Vector2i(k % g.map.w, k / g.map.w)
	check(body_at.x >= 0, "Processus' searchable body is placed near Seyda Neen")
	g.player.x = body_at.x
	g.player.y = body_at.y
	g.act_interact()
	check(int(g.journal.get("mv_deadtaxman", 0)) == 10 and g.topics.has("murder_processus"), "searching Processus starts Death of a Taxman")
	g.act_take_from_container(g.ui_request.get("container", {}))
	g.ui_request = {}
	check(g.player.count_item("seyda_neen_tax_record") == 1 and g.player.gold >= 290, "Processus carries the Tax Record and 200 gold")
	var actors: Dictionary = {}
	for a: Actor in g.map.actors:
		actors[a.def_id] = a
	var r: Dictionary = Dialogue.ask(g, actors["socucius_ergalla"], "murder_processus")
	check((r["choices"] as Array).size() == 2 and int(g.journal["mv_deadtaxman"]) == 20, "Socucius asks about the tax money")
	Dialogue.ask(g, actors["socucius_ergalla"], "murder_processus", 1)
	check(int(g.journal["mv_deadtaxman"]) == 48 and g.player.gold == 90, "returning the 200 gold opens the murder inquiry")
	Dialogue.ask(g, actors["eldafire"], "murder_processus")
	Dialogue.ask(g, actors["thavere_vedrano"], "murder_processus")
	Dialogue.ask(g, actors["thavere_vedrano"], "seen_anger")
	check(int(g.journal["mv_deadtaxman"]) == 60, "residents and Thavere identify Foryn as the suspect")
	Dialogue.ask(g, actors["foryn_gilnith"], "murder_processus")
	Dialogue.ask(g, actors["foryn_gilnith"], "murder_processus", 5)
	check(int(g.journal["mv_deadtaxman"]) == 80 and g.player.count_item("processus_ring") == 1, "sparing Foryn yields Processus' ring")
	var potions: int = g.player.count_item("potion_mending_strong")
	Dialogue.ask(g, actors["thavere_vedrano"], "processus_ring")
	check(int(g.journal["mv_deadtaxman"]) == 90 and g.player.count_item("processus_ring") == 0 \
		and g.player.count_item("potion_mending_strong") == potions + 2, "Thavere exchanges the ring for two healing potions")

	# Justice branch and the promised 500-gold reward.
	var g2: Game = Game.new_game(58, build())
	var actors2: Dictionary = {}
	for a: Actor in g2.map.actors:
		actors2[a.def_id] = a
	Dialogue.set_journal(g2, "mv_deadtaxman", 60)
	Dialogue.ask(g2, actors2["foryn_gilnith"], "murder_processus")
	Dialogue.ask(g2, actors2["foryn_gilnith"], "murder_processus", 6)
	check(actors2["foryn_gilnith"].side == "hostile" and int(g2.journal["mv_deadtaxman"]) == 85 and g2.player.bounty == 0,
		"condemning Foryn makes him attack without charging the player with assault")
	g2.kill(actors2["foryn_gilnith"], g2.player)
	var before_reward: int = g2.player.gold
	Dialogue.ask(g2, actors2["socucius_ergalla"], "murder_processus")
	check(int(g2.journal["mv_deadtaxman"]) == 100 and g2.player.gold == before_reward + 500, "Socucius pays 500 gold after Foryn is killed")

func test_harbor_watch() -> void:
	var g: Game = Game.new_game(72, build())
	var fargoth: Actor = Scripting.find(g, "fisher_tull")[0][1]
	var hrisskar: Actor = Scripting.find(g, "hrisskar_flat_foot")[0][1]
	check(fargoth.name == "Fargoth" and hrisskar.name == "Hrisskar Flat-Foot", "the harbor quests use the existing town residents")
	var places: Dictionary = {}
	for k: int in g.map.features:
		places[g.map.features[k].get("event", "")] = Vector2i(k % g.map.w, k / g.map.w)
	var cache: Vector2i = places["beacon_cache"]
	check(g.map.feature_at(cache.x, cache.y).is_empty(), "the cache is hidden before using the lookout")
	Dialogue.ask(g, fargoth, "bell_ring")
	_take_named_loot(g, places["freight_box"], "bell_ring")
	Dialogue.ask(g, fargoth, "bell_ring")
	check(g.journal_done.has("bell_ring") and g.player.count_item("scroll_wayshrine") == 1, "returning the ring pays out once")
	Dialogue.ask(g, hrisskar, "beacon_oil")
	var lookout: Vector2i = places["harbor_watch"]
	g.player.x = lookout.x
	g.player.y = lookout.y
	g.act_interact()
	check(int(g.journal["beacon_oil"]) == 10, "daylight observation does not reveal the cache")
	g.act_rest(13)
	g.act_interact()
	check(int(g.journal["beacon_oil"]) == 20 and not g.map.feature_at(cache.x, cache.y).is_empty(),
		"night watch reveals the hatch")
	_take_named_loot(g, cache, "beacon_oil")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
	for retired_id: String in ["copper_jori", "runa_vane"]:
		var old_npc: Dictionary = fargoth.to_dict()
		old_npc["def_id"] = retired_id
		saved["maps"][g.map.id]["actors"].append(old_npc)
	var resumed: Game = SaveGame.from_dict(saved)
	var resumed_fargoth: Actor = Scripting.find(resumed, "fisher_tull")[0][1]
	check(Scripting.find(resumed, "copper_jori").is_empty() and Scripting.find(resumed, "runa_vane").is_empty(),
		"loading a prior harbor quest save removes the duplicate quest givers")
	Dialogue.ask(resumed, resumed_fargoth, "beacon_oil")
	Dialogue.ask(resumed, resumed_fargoth, "beacon_oil", 1)
	check(int(resumed.journal["beacon_oil"]) == 110 and resumed.player.count_item("beacon_oil") == 0,
		"Fargoth can take the oil to Thavere after resuming the quest")

func _take_named_loot(g: Game, pos: Vector2i, id: String) -> void:
	g.player.x = pos.x
	g.player.y = pos.y
	g.act_interact()
	var container: Dictionary = g.ui_request.get("container", {})
	g.ui_request = {}
	for it: Item in container.get("items", []):
		if it.id() == id:
			g.act_take_from_container(container, it)
			break

func test_region() -> void:
	var g: Game = Game.new_game(99, build())
	var start_id: String = g.map.id
	var start_tile: Vector2i = g.regional_position()
	var g2: Game = Game.new_game(100, build())
	var sites: Dictionary = DB.region["towns"]
	check(DB.region["tiles"].size() == 40 and str(DB.region["tiles"][0]).length() == 56, "world map uses the expanded 56×40 grid")
	var northwest := Vector2i(-6, -17)
	var cold_chunk: Vector2i = northwest * WorldGen.CHUNKS_PER_TILE + WorldGen.CENTER_CHUNK
	check(WorldGen.region_for_chunk(cold_chunk) == northwest and WorldGen.has_local_chunk(cold_chunk),
		"negative chunk coordinates resolve to the snowy northwest")
	var cold_ground: GameMap = g.get_map(WorldGen.local_id(cold_chunk))
	check(WorldGen.terrain_at(northwest) == "*" and cold_ground.tiles.has(GameMap.T.SNOW), "snowfields produce snowy local terrain")
	check(WorldGen.travel_terrain_at(start_tile + Vector2i.RIGHT) == "=" and WorldGen.terrain_at(start_tile + Vector2i.RIGHT) == "%",
		"coastal roads reduce regional travel costs while retaining the underlying marsh")
	var former_farm := Vector2i(12, 10)
	var grass_chunk: Vector2i = former_farm * WorldGen.CHUNKS_PER_TILE + WorldGen.CENTER_CHUNK
	var grassland: GameMap = g.get_map(WorldGen.local_id(grass_chunk))
	check(WorldGen.terrain_at(former_farm) == "." and grassland.tiles.has(GameMap.T.GRASS)
		and not grassland.tiles.has(GameMap.T.FIELD) and grassland.walkable(WorldGen.TRAILHEAD.x, WorldGen.TRAILHEAD.y),
		"former farmland generates grassland and keeps a walkable trailhead")
	check(WorldGen.terrain_at(start_tile + Vector2i.LEFT) == "~"
		and WorldGen.terrain_at(start_tile + Vector2i(-1, 1)) == "~"
		and WorldGen.terrain_at(start_tile + Vector2i.DOWN) == ":",
		"both Seyda Neen cells open directly onto the harbor")
	check(start_tile - WorldGen.region_origin() == Vector2i(25, 34)
		and WorldGen.terrain_at(Vector2i(16, -2)) == "O",
		"the calibrated map places the harbor and volcanic center on their reference cells")
	check(WorldGen.terrain_at(Vector2i(16, -18)) == "n" and WorldGen.terrain_at(Vector2i(16, -13)) == "~"
		and WorldGen.terrain_at(Vector2i(31, 2)) == "n" and WorldGen.terrain_at(Vector2i(27, 2)) == "~"
		and WorldGen.terrain_at(Vector2i(32, 1)) == ":",
		"northern and eastern islands have rocky land, open channels and tidal flats")
	var island := Vector2i(31, 2) * WorldGen.CHUNKS_PER_TILE + WorldGen.CENTER_CHUNK
	var rocky_ground: GameMap = g.get_map(WorldGen.local_id(island))
	check(rocky_ground.tiles.has(GameMap.T.ROCK) and rocky_ground.tiles.has(GameMap.T.GRASS)
		and not rocky_ground.tiles.has(GameMap.T.ASH), "rocky islands generate grassy ridges")
	check(WorldGen.town_cells(sites["gulls_rest"]) == [Vector2i(11, 15), Vector2i(11, 16)], "Seyda Neen has a north–south footprint")
	check(WorldGen.town_cells(sites["harrowmead"]) == [Vector2i(13, 13), Vector2i(13, 14)], "Pelagiad has a north–south footprint")
	check(WorldGen.town_cells(sites["caldwick"]) == [Vector2i(10, 8), Vector2i(9, 8), Vector2i(11, 8), Vector2i(10, 9)],
		"Balmora's footprint forms a T")
	check(g.discovered_towns.keys() == ["gulls_rest"], "only the starting settlement is known")
	var district: Dictionary = sites["harrowmead"]["districts"][0]
	var district_id: String = WorldGen.local_id(WorldGen.site_chunk(district))
	g.get_map(district_id)
	check(not g.discovered_towns.has("harrowmead"), "generating a district does not discover the town")
	g.travel(district_id, "")
	check(g.discovered_towns.has("harrowmead") and g.map.name == district["name"], "visiting a district discovers the settlement")
	var rediscovered: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	check(rediscovered.discovered_towns == g.discovered_towns, "settlement discoveries persist across saves")
	g.town_arrival("gulls_rest")
	check(g.map.tiles == g2.map.tiles and start_tile == g2.regional_position(), "settlement and regional coordinates are fixed across seeds")
	var before_dungeon: int = g.rng.get_state()
	check(g.get_map("wreckers_grotto:1").tiles != g2.get_map("wreckers_grotto:1").tiles
		and g.rng.get_state() == before_dungeon, "dungeons vary between runs without using the simulation RNG")
	var chunk: Vector2i = WorldGen.local_coords(start_id) + Vector2i(0, -1)
	var local_id: String = WorldGen.local_id(chunk)
	var rng_before: int = g.rng.get_state()
	check(g.get_map(local_id).tiles == g2.get_map(local_id).tiles and g.rng.get_state() == rng_before,
		"wilderness terrain is fixed across runs without consuming the simulation RNG")
	g.player.x = WorldGen.TRAILHEAD.x
	g.player.y = 0
	g.act_move(0, -1)
	check(g.map.id == local_id and g.player.y == g.map.h - 1 and g.regional_position() == start_tile,
		"crossing a seam enters one of the nine local chunks in the same region tile")
	g.act_move(0, 1)
	check(g.map.id == start_id and g.player.y == 0, "returning over the seam preserves the original town")
	var time: int = g.game_minutes()
	var fatigue: float = g.player.fp
	var encounter_seed: int = 1
	while Rng.new(encounter_seed).roll100() >= 6:
		encounter_seed += 1
	g.rng = Rng.new(encounter_seed)
	var travel_result: String = g.regional_step(Vector2i.RIGHT)
	check(travel_result == "encounter" and g.regional_position() == start_tile + Vector2i.RIGHT
		and g.game_minutes() >= time + 35 and g.player.fp < fatigue, "regional walking spends time and fatigue and can be interrupted")
	check(g.regional_step(Vector2i.RIGHT).contains("clear route"), "an encounter blocks immediate further regional travel")
	var saved: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	check(saved.map.id == g.map.id and saved.regional_position() == g.regional_position() and saved.maps.has(start_id),
		"regional location and visited chunks survive a save")
	g2.guided_journey("gulls_rest", "caldwick")
	check(g2.map.name == "Balmora" and g2.player.gold == 55 and g2.player.fp == g2.player.max_fp(),
		"guided travel charges the fare and avoids fatigue and encounters")
	var legacy: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g2)))
	var old_balmora: String = WorldGen.local_id(WorldGen.site_chunk({"at": [12, 10]}))
	legacy.erase("region_layout")
	legacy["maps"][old_balmora] = legacy["maps"][g2.map.id]
	legacy["maps"].erase(g2.map.id)
	legacy["map"] = old_balmora
	var migrated: Game = SaveGame.from_dict(legacy)
	check(migrated.map.name == "Balmora" and migrated.regional_position() == Vector2i(10, 8),
		"saved Balmora relocates without resetting its local map")
	g.town_arrival("gulls_rest")
	Magic.apply_effect(g, g.player, g.player, {"eff": "shrine_passage"}, "test", g.player.x, g.player.y)
	check(g.map.name == "Pelagiad" and g.map.feature_at(g.player.x, g.player.y).get("name") == "wayshrine",
		"wayshrine magic lands at the nearest sanctuary")
	var ald_ruhn: Dictionary = DB.region["map_locations"]["ald_ruhn"]
	var district_chunk: Vector2i = WorldGen.site_chunk(ald_ruhn["districts"][0])
	var location_id: String = WorldGen.local_id(district_chunk)
	var wilderness: GameMap = g.get_map(location_id)
	check(not g.discovered_towns.has("ald_ruhn"), "generating a map location does not discover its footprint")
	g.travel(location_id, "", wilderness.free_near(WorldGen.TRAILHEAD.x, WorldGen.TRAILHEAD.y, 30))
	check(g.discovered_towns.has("ald_ruhn"), "visiting one location cell discovers its footprint")
	g.town_arrival("gulls_rest")
	var older: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
	older["discovered_towns"].erase("ald_ruhn")
	check(SaveGame.from_dict(older).discovered_towns.has("ald_ruhn"), "older saves discover location cells already explored")
	var submerged := Vector2i(10, -17) * WorldGen.CHUNKS_PER_TILE + WorldGen.CENTER_CHUNK
	var submerged_id: String = WorldGen.local_id(submerged)
	var coast_save: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
	coast_save["maps"][submerged_id] = coast_save["maps"][coast_save["map"]].duplicate(true)
	coast_save["map"] = submerged_id
	var rescued: Game = SaveGame.from_dict(coast_save)
	check(WorldGen.terrain_at(rescued.regional_position()) != "~" and rescued.map.id != submerged_id
		and rescued.maps.has(submerged_id), "older saves leave submerged cells with the cached chunk intact")

func test_settlements() -> void:
	var g: Game = Game.new_game(65, build())
	var sites: Dictionary = DB.region["towns"]
	var pelagiad: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk(sites["harrowmead"])))
	var fort_names: Array = pelagiad.labels.map(func(label: Dictionary) -> String: return label["name"])
	check(fort_names.has("Fort Pelagiad") and fort_names.has("Halfway Tavern") and fort_names.has("Guard Tower"),
		"Pelagiad has a fort, tower, and working tavern in its northern chunk")
	var district: Dictionary = sites["harrowmead"]["districts"][0]
	var south: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk(district)))
	check(south.labels.any(func(label: Dictionary) -> bool: return label["name"] == "Farmhouse")
		and south.actors.size() == 4, "Pelagiad's southern chunk has four named residents")
	var hla_id: String = WorldGen.local_id(WorldGen.site_chunk(sites["hla_oad"]))
	var old := GameMap.new()
	old.id = hla_id
	old.kind = "local"
	old.name = "Marsh"
	old.setup(WorldGen.CHUNK_SIZE.x, WorldGen.CHUNK_SIZE.y, GameMap.T.GRASS)
	var cache_spot := Vector2i(5, 28)
	old.add_item(cache_spot.x, cache_spot.y, Item.make("bread"))
	g.maps[old.id] = old
	g.travel(old.id, "", cache_spot)
	g = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	var hla: GameMap = g.map
	check(hla.id == hla_id and hla.name == "Hla Oad" and hla.items_at(cache_spot.x, cache_spot.y).size() == 1
		and hla.walkable(g.player.x, g.player.y), "an explored harbor gets the new settlement and keeps the player and saved loot")
	g = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	hla = g.map
	var boatmasters: Array = hla.actors.filter(func(a: Actor) -> bool: return a.def_id == "baleni_salavel")
	check(boatmasters.size() == 1, "loading an upgraded harbor keeps a single Baleni Salavel")
	if boatmasters.size() != 1:
		return
	var boatmaster: Actor = boatmasters[0]
	check(boatmaster.name == "Baleni Salavel" and boatmaster.d.get("job") == "Shipmaster",
		"Hla Oad's ferry operator uses the verified name and job")
	var east: Vector2i = WorldGen.trail_edge(Vector2i.RIGHT, Vector2i(hla.w, hla.h))
	check(hla.distance_field(east.x, east.y, 9999)[hla.idx(boatmaster.x, boatmaster.y)] < 9999,
		"the inland road reaches Hla Oad's dock")
	check(not g.discovered_towns.has("gnaar_mok"), "Gnaar Mok starts undiscovered")
	var before: int = g.game_minutes()
	var fatigue: float = g.player.fp
	g.player.gold = 12
	g.guided_journey("hla_oad", "gnaar_mok")
	check(g.map == hla and g.player.gold == 12 and g.game_minutes() == before, "a short fare leaves the player at the dock")
	g.player.gold = 100
	g.guided_journey("hla_oad", "gnaar_mok")
	check(g.map.name == "Gnaar Mok" and g.discovered_towns.has("gnaar_mok")
		and g.game_minutes() == before + 240 and g.player.gold == 87 and g.player.fp == fatigue,
		"a boat trip discovers Gnaar Mok after charging the fare and travel time")
	g.guided_journey("gnaar_mok", "hla_oad")
	check(g.map == hla and g.player.gold == 71, "the return boat lands at Hla Oad's dock")
	var prior: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
	prior.erase("roster_version")
	for actor: Dictionary in prior["maps"][hla.id]["actors"]:
		if actor["def_id"] == "baleni_salavel":
			actor["def_id"] = "boatmaster"
			actor["name"] = "Boatmaster"
			actor["gold"] = 99
	var upgraded: Game = SaveGame.from_dict(prior)
	var upgraded_boat: Array = upgraded.map.actors.filter(func(a: Actor) -> bool: return a.def_id == "baleni_salavel")
	check(upgraded_boat.size() == 1 and upgraded_boat[0].name == "Baleni Salavel" and upgraded_boat[0].gold == 99,
		"an older boatmaster keeps his saved purse and takes on the verified name and service")
	var totals: Dictionary = {"harrowmead": 24, "hla_oad": 19, "gnaar_mok": 20}
	for town: String in totals:
		var maps: Array = [WorldGen.local_id(WorldGen.site_chunk(sites[town]))]
		for area: Dictionary in sites[town].get("districts", []):
			maps.append(WorldGen.local_id(WorldGen.site_chunk(area)))
		for floor_def: Dictionary in DB.town_floors.values():
			if floor_def["town"] == town:
				maps.append(floor_def["id"])
		var names: Dictionary = {}
		var count: int = 0
		for map_id: String in maps:
			for actor: Actor in g.get_map(map_id).actors:
				if actor.kind == "npc":
					count += 1
					if actor.d.has("job"):
						names[actor.name] = true
		check(count == totals[town] and names.size() == count,
			"%s has all %d verified residents with distinct display names and job labels" % [town, totals[town]])
	for shop: Array in [["harrowmead", "mebestian_ence", "bread"], ["harrowmead", "tide_priest", "marsh_lily"],
			["hla_oad", "trasteve", "bread"], ["gnaar_mok", "hinald", "ring_copper"]]:
		var market: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk(sites[shop[0]])))
		var merchants: Array = market.actors.filter(func(a: Actor) -> bool: return a.def_id == shop[1])
		if merchants.size() != 1:
			check(false, "%s is placed at the market" % shop[1])
			continue
		var merchant: Actor = merchants[0]
		Social.restock(g, merchant)
		check(merchant.d["services"].has("barter") and merchant.stock.any(func(item: Item) -> bool:
			return item.d["id"] == shop[2]), "%s offers stock appropriate to the shop" % merchant.name)

func test_town_floors() -> void:
	var g: Game = Game.new_game(65, build())
	g.town_arrival("harrowmead")
	var street: GameMap = g.map
	var saved_dungeons: bool = DB.meta.get("dungeons_open", true)
	DB.meta["dungeons_open"] = false
	for target: String in ["interior:halfway_tavern_upper", "interior:fort_pelagiad_lower"]:
		var def: Dictionary = DB.town_floors[target]
		var stairs_out: int = -1
		for k: int in street.features:
			if street.features[k].get("to") == target:
				stairs_out = k
				break
		check(stairs_out >= 0 and street.tiles[stairs_out] == (GameMap.T.UP if int(def["z"]) > 0 else GameMap.T.DOWN),
			"%s has stairs facing the correct direction" % def["name"])
		if stairs_out < 0:
			continue
		var out := Vector2i(stairs_out % street.w, stairs_out / street.w)
		g.player.x = out.x
		g.player.y = out.y
		g.act_interact()
		var landing: Vector2i = WorldGen.coords(def["landing"])
		check(g.map.id == target and Vector2i(g.player.x, g.player.y) == landing
			and g.regional_position() == Vector2i(13, 13), "stairs enter the planned Pelagiad floor while dungeons are closed")
		if g.map.id != target:
			continue
		check(g.regional_step(Vector2i.RIGHT).contains("clear route"), "regional walking requires leaving the interior")
		g.map.add_item(landing.x, landing.y, Item.make("bread"))
		var restored: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
		check(restored.map.id == target and restored.map.items_at(landing.x, landing.y).size() == 1,
			"a save preserves the interior location and dropped items")
		restored.act_interact()
		check(restored.map.id == street.id and Vector2i(restored.player.x, restored.player.y) == out,
			"the return stairs lead to the ground-floor stair that was used")
		g.act_interact()
	DB.meta["dungeons_open"] = saved_dungeons
	for label: Dictionary in street.labels:
		if label["name"] == "Fort Pelagiad":
			label["name"] = "Fighters Guild"
	for k: int in street.features.keys():
		if street.features[k].get("town_floor", false):
			street.features.erase(k)
			street.tiles[k] = GameMap.T.PLANK
	var older: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	check(older.map.features.values().any(func(f: Dictionary) -> bool:
		return f.get("to") == "interior:fort_pelagiad_lower"), "older cached Pelagiad gains access through its existing building")

func test_elevation() -> void:
	var site: Dictionary = DB.region["elevation"][0]
	var chunk: Vector2i = WorldGen.site_chunk(site)
	var lower_id: String = WorldGen.local_id(chunk)
	var upper_id: String = WorldGen.local_id(chunk, 1)
	var g: Game = Game.new_game(99, build())
	g.town_arrival("harrowmead")
	g.player.x = g.map.w - 1
	g.player.y = g.map.h / 2
	g.act_move(1, 0)
	check(g.map.id == lower_id, "walking east from Pelagiad reaches the hillside on the surface")
	var surface: GameMap = g.get_map(lower_id)
	var first: Dictionary = site["ramps"][0]
	var second: Dictionary = site["ramps"][1]
	var foot: Vector2i = WorldGen.authored_tile(WorldGen.coords(first["lower"]))
	var landing: Vector2i = WorldGen.authored_tile(WorldGen.coords(first["upper"]))
	var other_landing: Vector2i = WorldGen.authored_tile(WorldGen.coords(second["upper"]))
	var other_foot: Vector2i = WorldGen.authored_tile(WorldGen.coords(second["lower"]))
	var route: PackedInt32Array = surface.distance_field(0, surface.h / 2, 9999)
	check(route[surface.idx(foot.x, foot.y)] < 9999 and route[surface.idx(other_foot.x, other_foot.y)] < 9999,
		"both ramp feet are reachable from the road")
	check(surface.get_t(foot.x, foot.y) == GameMap.T.RAMP_UP and not surface.walkable(landing.x, landing.y),
		"the uphill ramp is walkable beside the solid cliff")
	check(surface.get_t(foot.x - 1, foot.y) == GameMap.T.RAMP_UP
		and surface.get_t(foot.x + 1, foot.y) == GameMap.T.RAMP_UP
		and surface.get_t(other_foot.x, other_foot.y - 1) == GameMap.T.RAMP_UP,
		"both ledge approaches have neighboring walkable slope tiles")
	g.travel(lower_id, "", foot + Vector2i.DOWN)
	g.act_move(0, -1)
	check(g.map.id == lower_id and Vector2i(g.player.x, g.player.y) == foot, "the player can stand at the foot of the ramp")
	var time: int = g.now
	g.act_move(0, -1)
	check(g.map.id == upper_id and Vector2i(g.player.x, g.player.y) == landing and g.now > time,
		"walking north over the ramp shifts one tile and one elevation in a movement turn")
	check(g.regional_position() == WorldGen.coords(site["at"]) and g.regional_step(Vector2i.LEFT).contains("Descend"),
		"the ledge retains its regional position and requires descent before overland travel")
	var upper: GameMap = g.map
	check(upper.get_t(landing.x, landing.y) == GameMap.T.RAMP_DOWN and upper.get_t(foot.x, foot.y) == GameMap.T.VOID,
		"the downhill ramp sits beside the open edge of the ledge")
	check(upper.get_t(landing.x - 1, landing.y) == GameMap.T.RAMP_DOWN
		and upper.get_t(landing.x + 1, landing.y) == GameMap.T.RAMP_DOWN,
		"the upper lip has the same continuous downhill band")
	upper.explored.fill(1)
	var walk: Array[Vector2i] = upper.find_path(landing.x, landing.y, upper.idx(other_landing.x, other_landing.y))
	check(not walk.is_empty(), "the upper pathfinder can route between the two ramp landings")
	for pos: Vector2i in walk:
		g.act_move(pos.x - g.player.x, pos.y - g.player.y)
	check(g.map == upper and Vector2i(g.player.x, g.player.y) == other_landing, "the alternate ramp is reachable on foot")
	g.act_move(1, -1)
	check(g.map == upper and Vector2i(g.player.x, g.player.y) == other_landing, "the upper edge blocks a step off the ramp axis")
	var blocker: Actor = g.spawn("mud_rat", surface, other_foot.x, other_foot.y)
	g.act_move(1, 0)
	check(g.map == upper, "an occupied ramp landing blocks descent")
	surface.actors.erase(blocker)
	upper.add_item(other_landing.x, other_landing.y, Item.make("bread"))
	var saved: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	check(saved.map.id == upper_id and saved.map.items_at(other_landing.x, other_landing.y).size() == 1,
		"saving on the upper ledge preserves its elevation and items")
	saved.act_move(1, 0)
	check(saved.map.id == lower_id and Vector2i(saved.player.x, saved.player.y) == other_foot,
		"walking east returns down the alternate ramp after a reload")
	check(saved.maps[upper_id].items_at(other_landing.x, other_landing.y).size() == 1
		and saved.map.items_at(other_foot.x, other_foot.y).is_empty(), "item placement is independent on each elevation")
	var old := GameMap.new()
	old.id = lower_id
	old.name = "Grassland"
	old.kind = "local"
	old.setup(WorldGen.AUTHORING_SIZE.x, WorldGen.AUTHORING_SIZE.y, GameMap.T.GRASS)
	var old_cliff: Vector2i = WorldGen.coords(first["upper"])
	old.add_item(old_cliff.x, old_cliff.y, Item.make("bread"))
	old.features[old.idx(old_cliff.x, old_cliff.y)] = {"type": "plant", "item": "heather", "name": "Heather"}
	saved.maps[lower_id] = old
	saved.travel(lower_id, "", old_cliff)
	saved.maps.erase(upper_id)
	var upgraded: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(saved))))
	var old_foot: Vector2i = WorldGen.coords(first["lower"])
	check(upgraded.map.get_t(old_foot.x, old_foot.y) == GameMap.T.RAMP_UP
		and upgraded.map.walkable(upgraded.player.x, upgraded.player.y)
		and upgraded.map.items.size() == 1 and upgraded.map.features.values().any(func(f: Dictionary) -> bool:
			return f.get("item") == "heather"), "an older cached chunk gains ramps and keeps displaced contents reachable")
	upgraded.player.x = old_foot.x
	upgraded.player.y = old_foot.y
	upgraded.act_move(0, -1)
	upgraded.act_move(0, 1)
	check(upgraded.map.id == lower_id and Vector2i(upgraded.player.x, upgraded.player.y) == old_foot,
		"ramp coordinates round-trip between old surface dimensions and the enlarged upper chunk")

func test_balmora() -> void:
	var g: Game = Game.new_game(102, build())
	var sites: Dictionary = DB.region["towns"]
	var balmora: Dictionary = sites["caldwick"]
	var center: Vector2i = WorldGen.site_chunk(balmora)
	var core: GameMap = g.get_map(WorldGen.local_id(center))
	var record_counts: Dictionary = {"caldwick": 96, "caldera": 37, "moonmoth_legion_fort": 13}
	for id: String in record_counts:
		var represented: Dictionary = {}
		var blocks: Array = [sites[id]] + sites[id].get("districts", [])
		for block: Dictionary in blocks:
			var m: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk(block)))
			for actor: Actor in m.actors:
				if actor.kind == "npc":
					represented[actor.def_id] = int(represented.get(actor.def_id, 0)) + 1
					check(m.walkable(actor.x, actor.y) and actor.d.has("job"), "%s has a walkable post and a job" % actor.name)
			for feature: Dictionary in m.features.values():
				if feature.get("type") == "corpse":
					represented[feature["resident"]] = 1
		check(represented.size() == record_counts[id] and represented.values().all(func(n: int) -> bool: return n == 1),
			"%s represents all %d source NPC records once" % [DB.towns[id]["name"], record_counts[id]])
	for id: String in ["ralen_hlaalo", "balyn_omavel_dead"]:
		check(g.maps.values().any(func(m: GameMap) -> bool:
			return m.features.values().any(func(f: Dictionary) -> bool: return f.get("resident") == id)),
			"%s is represented as a body" % DB.npcs[id]["name"])
	var river_north: GameMap = g.get_map(WorldGen.local_id(center + Vector2i.UP))
	var depth: int = 0
	for x: int in core.w:
		if core.get_t(x, 0) == GameMap.T.DEEP and river_north.get_t(x, river_north.h - 1) == GameMap.T.DEEP:
			depth += 1
	check(depth == 5 and core.tiles.count(GameMap.T.BRIDGE) >= 15, "the Odai crosses chunk seams and has city bridges")
	g.town_arrival("caldwick")
	check(g.current_settlement_name() == "Balmora", "arriving in the center identifies Balmora as a settlement")
	var purse: int = g.player.gold
	g.guided_journey("caldwick", "caldera", "masalinie_merian")
	check(g.current_settlement_name() == "Caldera" and g.player.gold == purse - 10, "Masalinie offers guild travel to Caldera")
	g.guided_journey("caldera", "caldwick", "emelia_duronia")
	check(g.map == core and g.player.gold == purse - 20, "Emelia offers the return guild connection")
	var g_old: Game = Game.new_game(102, build())
	var old := GameMap.new()
	old.id = core.id
	old.kind = "local"
	old.name = "Balmora"
	old.setup(core.w, core.h, GameMap.T.GRASS)
	old.labels.append({"x": 22, "y": 15, "w": 36, "h": 22, "town": "caldwick", "name": "Balmora"})
	var steward: Actor = g_old.spawn("npc:steward_caul", old, 29, 24)
	steward.gold = 321
	g_old.maps[old.id] = old
	g_old.travel(old.id, "", Vector2i(27, 26))
	var prior: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g_old)))
	prior["roster_version"] = 1
	var updated: Game = SaveGame.from_dict(prior)
	var west: GameMap = updated.get_map(WorldGen.local_id(WorldGen.site_chunk(balmora["districts"][0])))
	var stewards: Array = west.actors.filter(func(a: Actor) -> bool: return a.def_id == "steward_caul")
	check(updated.map.id == core.id and updated.map.tiles.count(GameMap.T.BRIDGE) >= 15,
		"an older Balmora keeps the current chunk while adopting the new city layout")
	var shrine: Vector2i = WorldGen.authored_tile(WorldGen.coords(DB.region["sanctuaries"]["caldwick"]))
	check(updated.map.feature_at(shrine.x, shrine.y).get("name") == "wayshrine",
		"the rebuilt city has a usable wayshrine at its current arrival point")
	check(stewards.size() == 1 and stewards[0].id == steward.id and stewards[0].gold == 321
		and not updated.map.actors.any(func(a: Actor) -> bool: return a.def_id == "steward_caul"),
		"saved council contacts move to their district without losing state or duplicating")

func test_highroad() -> void:
	var g: Game = Game.new_game(99, build())
	var size: Vector2i = WorldGen.CHUNK_SIZE
	var checked: Dictionary = {}
	for road: Array in DB.region["local_roads"]:
		for i: int in range(1, road.size()):
			var at: Vector2i = WorldGen.site_chunk({"at": road[i - 1]})
			var finish: Vector2i = WorldGen.site_chunk({"at": road[i]})
			var direction: Vector2i = (finish - at).sign()
			while at != finish:
				var next: Vector2i = at + direction
				var exterior: GameMap = g.get_map(WorldGen.local_id(at))
				var neighbor: GameMap = g.get_map(WorldGen.local_id(next))
				var depart: Vector2i = WorldGen.trail_edge(direction, size)
				var arrive: Vector2i = WorldGen.trail_edge(-direction, size)
				check(exterior.get_t(depart.x, depart.y) in [GameMap.T.HIGHROAD, GameMap.T.BRIDGE]
					and neighbor.get_t(arrive.x, arrive.y) in [GameMap.T.HIGHROAD, GameMap.T.BRIDGE],
					"highroad crosses seam at %s toward %s" % [at, next])
				checked[at] = true
				checked[next] = true
				at = next
	for at: Vector2i in checked:
		var exterior: GameMap = g.get_map(WorldGen.local_id(at))
		var exits: Array[Vector2i] = WorldGen.local_road_exits(at)
		var entry: Vector2i = WorldGen.trail_edge(exits[0], size)
		var distances: PackedInt32Array = exterior.distance_field(entry.x, entry.y, 9999)
		for direction: Vector2i in exits.slice(1):
			var edge: Vector2i = WorldGen.trail_edge(direction, size)
			check(distances[exterior.idx(edge.x, edge.y)] < 9999, "highroad continues through %s" % at)
	var crossing: Vector2i = WorldGen.site_chunk({"at": [10, 10]})
	var river: GameMap = g.get_map(WorldGen.local_id(crossing))
	var road_bends: bool = false
	for index: int in river.tiles.size():
		if river.tiles[index] == GameMap.T.HIGHROAD and absi(index % river.w - river.w / 2) >= 5:
			road_bends = true
			break
	check(road_bends, "the Odai highroad bends away from the line between the two crossings")
	for landmark: Dictionary in DB.region["landmarks"]:
		var exterior: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk(landmark)))
		var sign_at: Vector2i = WorldGen.authored_tile(WorldGen.coords(landmark["pos"])) if landmark.has("pos") else WorldGen.TRAILHEAD
		check(exterior.feature_at(sign_at.x, sign_at.y).get("name") == landmark["name"],
			"%s has a readable sign" % landmark["name"])
		var biome_name: String = WorldGen.REGIONAL_TERRAIN[WorldGen.terrain_at(WorldGen.coords(landmark["at"]))][0]
		check(exterior.name == landmark.get("area_name", biome_name),
			"%s keeps its landmark title or falls back to the terrain" % landmark["name"])
		for resident: Dictionary in landmark.get("npcs", []):
			var home: Vector2i = WorldGen.authored_tile(WorldGen.coords(resident["pos"]))
			var actor: Actor = exterior.actor_at(home.x, home.y)
			check(actor != null and actor.def_id == resident["id"], "%s has its configured resident" % landmark["name"])
	var low: Array = WorldGen.regional_wildlife(".", Vector2i(10, 9), 1)
	var high: Array = WorldGen.regional_wildlife(".", Vector2i(10, 9), 5)
	check(low.has("mud_rat") and not low.has("ash_boar") and high.has("ash_boar"),
		"inland wildlife pools expand with character level")
	var coast: Array = WorldGen.regional_wildlife("%", Vector2i(12, 15), 5)
	check(coast.has("marsh_hopper") and not coast.has("bog_strider"), "the starting coast keeps its wildlife cap")
	var mine_site: Dictionary = DB.region["dungeons"]["stonevein_mine"]
	var mine: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk(mine_site)))
	var gate: Vector2i = WorldGen.TRAILHEAD + Vector2i(4, -4)
	mine.features.erase(mine.idx(gate.x, gate.y))
	mine.set_t(gate.x, gate.y, GameMap.T.GRASS)
	var former_site: Vector2i = WorldGen.site_chunk({"at": [11, 11], "slot": [0, 1]})
	var old_surface: GameMap = g.get_map(WorldGen.local_id(former_site))
	old_surface.set_t(gate.x, gate.y, GameMap.T.DOWN)
	old_surface.features[old_surface.idx(gate.x, gate.y)] = {"type": "stairs", "to": "stonevein_mine:1"}
	var mine_floor: GameMap = g.get_map("stonevein_mine:1")
	var up: int = mine_floor.tiles.find(GameMap.T.UP)
	mine_floor.features[up]["to"] = old_surface.id
	var fork_id: String = WorldGen.local_id(WorldGen.site_chunk({"at": [10, 11]}))
	g.maps[fork_id].name = "Fork in the road"
	var loaded: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	check(loaded.maps[fork_id].name != "Fork in the road"
		and loaded.maps[fork_id].feature_at(WorldGen.TRAILHEAD.x, WorldGen.TRAILHEAD.y).get("name") == "Fork in the road",
		"saved route signs retain their text without becoming chunk titles")
	var entrance: Dictionary = loaded.maps[mine.id].feature_at(gate.x, gate.y)
	check(entrance.get("to") == "stonevein_mine:1" and entrance.get("name") == "Shulk Egg Mine"
		and loaded.maps[old_surface.id].get_t(gate.x, gate.y) != GameMap.T.DOWN
		and loaded.maps[mine_floor.id].features[up].get("to") == mine.id,
		"an older save uses the renamed mine entrance and returns to its new surface chunk")

func test_large_chunks() -> void:
	var g: Game = Game.new_game(99, build())
	var newest: GameMap = g.map
	var wide := Vector2i(newest.w, newest.h)
	var old: Vector2i = WorldGen.AUTHORING_SIZE
	var previous := GameMap.new()
	previous.id = WorldGen.local_id(WorldGen.local_coords(newest.id) + Vector2i.RIGHT)
	previous.kind = "local"
	previous.setup(old.x, old.y, GameMap.T.GRASS)
	g.maps[previous.id] = previous
	g.player.x = wide.x - 1
	g.player.y = wide.y / 2
	g.act_move(1, 0)
	check(g.map == previous and Vector2i(g.player.x, g.player.y) == Vector2i(0, old.y / 2),
		"an enlarged chunk joins the center crossing of an older chunk")
	g.act_move(-1, 0)
	check(g.map == newest and Vector2i(g.player.x, g.player.y) == Vector2i(wide.x - 1, wide.y / 2),
		"returning from an older chunk enters at the far edge of the enlarged chunk")

	var at := Vector2i(11, 14)
	var coast: String = WorldGen.local_id(WorldGen.site_chunk({"at": [11, 14]}))
	var coast_map: GameMap = g.get_map(coast)
	var other: Game = Game.new_game(127, build())
	var other_coast: GameMap = other.get_map(coast)
	var plants: Dictionary = {}
	for index: int in coast_map.features:
		var feature: Dictionary = coast_map.features[index]
		if feature.get("type") == "plant":
			plants[feature["item"]] = index
	check(coast_map.features == other_coast.features, "plant locations and ingredients are seed-independent")
	var found: Dictionary = {}
	for y: int in WorldGen.CHUNKS_PER_TILE:
		for x: int in WorldGen.CHUNKS_PER_TILE:
			var chunk: Vector2i = at * WorldGen.CHUNKS_PER_TILE + Vector2i(x, y)
			for feature: Dictionary in g.get_map(WorldGen.local_id(chunk)).features.values():
				if feature.get("type") == "plant":
					found[feature["item"]] = true
	var bitter_coast: Array = ["ampoule_pod", "bunglers_bane", "coda_flower", "glowcap", "hypha_facia", "saltcap", "spore_pod"]
	check(found.size() == bitter_coast.size() and bitter_coast.all(func(id: String) -> bool: return found.has(id)),
		"outdoor chunks north of Seyda Neen grow all and only their verified Bitter Coast ingredients")
	var river: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk({"at": [10, 10]})))
	var inland_flora: Array = river.features.values().filter(func(f: Dictionary) -> bool: return f.get("type") == "plant")
	check(not inland_flora.is_empty() and inland_flora.all(func(f: Dictionary) -> bool:
		return f["item"] in ["comberry", "corkbulb_root", "heather", "willow_anther"]),
		"the Odai crossing uses its inland flora")
	check(plants.has("ampoule_pod"), "Draggle-Tail can be harvested near Seyda Neen")
	if not plants.has("ampoule_pod"):
		return
	var harvest: int = plants["ampoule_pod"]
	var pos := Vector2i(harvest % coast_map.w, harvest / coast_map.w)
	g.travel(coast, "", pos)
	var before: int = g.player.count_item("ampoule_pod")
	g.act_interact()
	g.act_interact()
	check(g.player.count_item("ampoule_pod") == before + 1 and g.map.feature_at(pos.x, pos.y).is_empty(),
		"harvesting gives one ingredient and removes the plant")
	var restored: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	check(restored.map.feature_at(pos.x, pos.y).is_empty() and restored.player.count_item("ampoule_pod") == before + 1
		and restored.maps[previous.id].w == old.x, "older chunk dimensions and the harvest survive a save")

## A simple bot plays: crosses a local seam, walks to the first dungeon and fights.
func test_entrance_preview() -> void:
	var g: Game = Game.new_game(23, build())
	var catalogued: int = 0
	var marked: int = 0
	for chunk: Vector2i in DB.surface_entrances:
		var exterior: GameMap = g.get_map(WorldGen.local_id(chunk))
		var local: Dictionary = {}
		for index: int in exterior.features:
			var feature: Dictionary = exterior.features[index]
			if feature.get("type") == "dungeon_entrance" and exterior.tiles[index] == GameMap.T.DOWN:
				local[feature["name"]] = index
		for site: Dictionary in DB.surface_entrances[chunk]:
			catalogued += 1
			if local.has(site["name"]):
				marked += 1
	check(marked == catalogued and catalogued > 0, "all %d catalogued entrances render as > on local chunks" % catalogued)
	var known: GameMap = g.get_map(WorldGen.local_id(WorldGen.site_chunk(DB.region["dungeons"]["sedge_barrow"])))
	var gate: Vector2i = WorldGen.TRAILHEAD + Vector2i(4, -4)
	g.travel(known.id, "", gate)
	g.act_interact()
	check(g.map == known and not g.maps.has("sedge_barrow:1") and str(g.log.back()[0]).contains("closed"),
		"another authored dungeon remains closed without generating any floors")
	check(DB.dungeons.keys().filter(func(id: String) -> bool: return DB.dungeon_is_open(id)) == ["wreckers_grotto"],
		"only Addamasartus is enabled in the standard pack")
	var approach: String = WorldGen.local_id(WorldGen.site_chunk(DB.region["dungeons"]["wreckers_grotto"]))
	g.travel(approach, "", gate)
	g.act_interact()
	if g.map.id == "wreckers_grotto:1":
		var stairs: int = g.map.tiles.find(GameMap.T.DOWN)
		g.player.x = stairs % g.map.w
		g.player.y = stairs / g.map.w
		g.act_interact()
		check(g.map.id == "wreckers_grotto:2", "the second Addamasartus floor is open too")
		if g.map.id == "wreckers_grotto:2":
			g.act_interact()
			stairs = g.map.tiles.find(GameMap.T.UP)
			g.player.x = stairs % g.map.w
			g.player.y = stairs / g.map.w
			g.act_interact()
			check(g.map.id == approach and Vector2i(g.player.x, g.player.y) == gate,
				"Addamasartus return stairs lead back to the surface entrance")
	else:
		check(false, "Addamasartus can be entered from its existing surface marker")
	var sample: Vector2i = DB.surface_entrances.keys()[0]
	var exterior: GameMap = g.get_map(WorldGen.local_id(sample))
	for index: int in exterior.features:
		if exterior.features[index].get("type") == "dungeon_entrance":
			g.travel(exterior.id, "", Vector2i(index % exterior.w, index / exterior.w))
			g.act_interact()
			check(g.map == exterior and str(g.log.back()[0]).contains("closed"),
				"a catalogued entrance can be inspected but cannot be entered")
			break
	for tile: int in [GameMap.T.ROAD, GameMap.T.HIGHROAD, GameMap.T.BRIDGE]:
		check(GameMap.INFO[tile][0] == "=", "paved roads and bridges all use =")

func test_dungeon_layout() -> void:
	for seed: int in [7, 42, 81]:
		var g: Game = Game.new_game(seed, build())
		for depth: int in [1, 2]:
			var m: GameMap = g.get_map("wreckers_grotto:%d" % depth)
			var floors: int = 0
			var narrow: int = 0
			var roomy: int = 0
			for y: int in range(1, m.h - 1):
				for x: int in range(1, m.w - 1):
					if not m.walkable(x, y):
						continue
					floors += 1
					var across: bool = m.walkable(x - 1, y) and m.walkable(x + 1, y)
					var along: bool = m.walkable(x, y - 1) and m.walkable(x, y + 1)
					if across and not m.walkable(x, y - 1) and not m.walkable(x, y + 1) \
							or along and not m.walkable(x - 1, y) and not m.walkable(x + 1, y):
						narrow += 1
					if across and along and GameMap.DIRS.slice(4).all(func(d: Vector2i) -> bool:
						return m.walkable(x + d.x, y + d.y)):
						roomy += 1
			check(narrow >= 20 and roomy >= 90 and floors < m.tiles.size() * 0.4,
				"Addamasartus seed %d floor %d has separated rooms and narrow corridors" % [seed, depth])
			var up: int = m.tiles.find(GameMap.T.UP)
			var reachable: PackedInt32Array = m.distance_field(up % m.w, up / m.w, 9999)
			check(reachable.count(9999) + floors == m.tiles.size(), "all cave rooms connect to the entrance")

func test_dungeon_loot() -> void:
	var entries: Array = [{"item": "bread", "level": 1}, {"item": "steel_dagger", "level": 5}]
	var lists: Dictionary = {
		"tiered": {"entries": entries},
		"all": {"all_levels": true, "entries": entries},
		"nested": {"entries": [{"list": "tiered", "level": 1}]},
		"empty": {"chance_none": 100, "entries": entries},
		"shared": {"chance_none": 50, "entries": entries},
		"each": {"chance_none": 50, "each": true, "entries": entries},
	}
	var rng := Rng.new(34)
	check(DungeonLoot.draw(lists, "tiered", 0, 1, rng).is_empty(), "a list with no eligible entries gives nothing")
	check(DungeonLoot.draw(lists, "tiered", 4, 1, rng)[0].d["id"] == "bread"
		and DungeonLoot.draw(lists, "nested", 9, 1, rng)[0].d["id"] == "steel_dagger",
		"highest eligible tiers and nested lists resolve at the player's level")
	check(DungeonLoot.draw(lists, "empty", 99, 1, rng).is_empty(), "chance none can suppress a fully eligible list")
	var found: Dictionary = {}
	var partial: bool = false
	var shared_stacks: bool = true
	for i: int in 40:
		found[DungeonLoot.draw(lists, "all", 10, 1, rng)[0].d["id"]] = true
		var shared: Array[Item] = DungeonLoot.draw(lists, "shared", 5, 4, rng)
		shared_stacks = shared_stacks and (shared.is_empty() or (shared.size() == 1 and shared[0].count == 4))
		var separate: Array[Item] = DungeonLoot.draw(lists, "each", 5, 4, rng)
		partial = partial or (separate.size() > 0 and separate.size() < 4)
	check(found.size() == 2 and shared_stacks and partial, "all-tier and per-item flags preserve their different outcomes")

	var fixture: Dictionary = {
		"sedge_barrow": ["skull_of_llevule_andrano", "dagger_of_judgement"],
		"wight_barrow": ["mentors_ring", "ashes_of_lord_brinne"],
		"undervault_kesh": ["resonator"],
	}
	for seed: int in [7, 81, 192]:
		var g: Game = Game.new_game(seed, build())
		for site: String in fixture:
			var levels: int = int(DB.dungeons[site]["levels"])
			for floor_number: int in range(1, levels + 1):
				var m: GameMap = g.get_map("%s:%d" % [site, floor_number])
				var start: int = m.tiles.find(GameMap.T.UP)
				var sought: int = m.tiles.find(GameMap.T.DOWN)
				var counts: Dictionary = {}
				for pos: int in m.features:
					for item: Item in m.features[pos].get("items", []):
						if item.d["id"] in fixture[site]:
							counts[item.d["id"]] = int(counts.get(item.d["id"], 0)) + item.count
							sought = pos
				var expected: int = fixture[site].size() if floor_number == levels else 0
				check(counts.size() == expected and counts.values().all(func(n: int) -> bool: return n == 1),
					"%s puts each verified find only on its deepest floor" % m.id)
				m.explored.fill(1)
				check(sought >= 0 and not m.find_path(start % m.w, start / m.w, sought).is_empty(),
					"%s has a route to the stairs or final cache without a locked door" % m.id)

	var low: Game = Game.new_game(37, build())
	var high: Game = Game.new_game(37, build())
	high.player.level = 12
	var first: GameMap = low.get_map("wreckers_grotto:1")
	var last: GameMap = high.get_map("wreckers_grotto:1")
	check(first.tiles == last.tiles and first.features.keys() == last.features.keys(),
		"player level changes loot without reshuffling the layout or prop positions")
	var mine: GameMap = low.get_map("stonevein_mine:1")
	check(mine.features.values().any(func(f: Dictionary) -> bool:
		return f.get("name") in ["egg sack", "crate"] and f.get("persistent", false)),
		"procedural mine supplies use persistent container features")
	var target: GameMap = low.get_map("wight_barrow:2")
	for index: int in target.features:
		var cache: Dictionary = target.features[index]
		if not cache.get("items", []).any(func(it: Item) -> bool: return it.d["id"] == "mentors_ring"):
			continue
		var p := Vector2i(index % target.w, index / target.w)
		low.travel(target.id, "", p)
		low.act_interact()
		check(low.ui_request.get("type") == "loot" and target.items_at(p.x, p.y).is_empty(),
			"opening a chest shows its contents without dropping any items")
		var ring: Item = cache["items"].filter(func(it: Item) -> bool: return it.id() == "mentors_ring")[0]
		low.ui_request = {}
		low.act_take_from_container(cache, ring)
		low.act_take_from_container(cache, ring)
		var restored: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(low))))
		check(restored.player.count_item("mentors_ring") == 1 and restored.player.count_item("ashes_of_lord_brinne") == 0
			and restored.map.tiles == target.tiles, "the chosen item and the generated floor persist in the save")
		restored.act_interact()
		var remaining: Dictionary = restored.ui_request.get("container", {})
		check(remaining.get("items", []).any(func(it: Item) -> bool: return it.id() == "ashes_of_lord_brinne"),
			"unclaimed items stay in the container across saves")
		restored.ui_request = {}
		restored.act_take_from_container(remaining)
		restored.act_interact()
		check(restored.ui_request.get("container", {}).get("items", [null]).is_empty()
			and restored.player.count_item("mentors_ring") == 1 and restored.player.count_item("ashes_of_lord_brinne") == 1,
			"take all empties the container without duplicating fixed loot when reopened")
		return
	check(false, "Samarys has an accessible Mentor's Ring cache")

func test_seyda_neen_layout() -> void:
	var town: Dictionary = WorldGen.town_layout("gulls_rest")
	var origin := Vector2i(int(town["x"]), int(town["y"]))
	check(town["buildings"].size() == 13, "all 13 buildings listed in the catalogue are present")
	for seed_v: int in [3, 21, 42, 101]:
		var g: Game = Game.new_game(seed_v, build())
		var m: GameMap = g.map
		var distances: PackedInt32Array = m.distance_field(g.player.x, g.player.y, 9999)
		check(m.area_name(g.player.x, g.player.y) == "Customs Landing", "seed %d begins at the landing" % seed_v)
		for b: Dictionary in town["buildings"]:
			var interior: Vector2i = origin + Vector2i(int(b["x"]) + 2, int(b["y"]) + 2)
			check(m.area_name(interior.x, interior.y) == b["name"]
				and distances[m.idx(interior.x, interior.y)] < 9999, "%s is walkable from the landing (seed %d)" % [b["name"], seed_v])
		for entry: Array in town["encounters"]:
			var pos := origin + Vector2i(int(entry[0]), int(entry[1]))
			var chosen: Array[Actor] = m.actors.filter(func(a: Actor) -> bool:
				return a.def_id == entry[2] and Vector2i(a.x, a.y).distance_to(pos) < 2.0)
			check(chosen.size() == 1 and chosen[0].side == "hostile"
				and distances[m.idx(chosen[0].x, chosen[0].y)] < 9999, "%s occupies a reachable coastal habitat" % entry[2])

	for floor_id: String in ["interior:tradehouse_loft", "interior:lighthouse_lantern_floor"]:
		var g: Game = Game.new_game(21, build())
		var ground_id: String = g.map.id
		var stair: Vector2i = _stair_to(g.map, floor_id)
		check(stair.x >= 0, "%s has a ground-floor stair" % floor_id)
		if stair.x < 0:
			continue
		g.player.x = stair.x
		g.player.y = stair.y
		var before: int = g.now
		g.act_interact()
		check(g.map.id == floor_id and g.now - before == Rules.act("aInteractSeconds"),
			"ascending to %s spends the named interaction cost" % floor_id)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
		g = SaveGame.from_dict(saved)
		check(g.map.id == floor_id and g.map.feature_at(g.player.x, g.player.y).get("town_floor", false),
			"%s stair survives saving upstairs" % floor_id)
		g.act_interact()
		check(g.map.id == ground_id and Vector2i(g.player.x, g.player.y) == stair,
			"%s returns to the original ground-floor stair" % floor_id)

func _stair_to(m: GameMap, target: String) -> Vector2i:
	for index: int in m.features:
		if m.features[index].get("to") == target:
			return Vector2i(index % m.w, index / m.w)
	return Vector2i(-1, -1)

func test_playthrough() -> void:
	var g: Game = Game.new_game(42, build())
	var p: Actor = g.player
	p.running = true
	var t0: int = g.now
	g.player.x = WorldGen.TRAILHEAD.x
	g.player.y = 0
	g.act_move(0, -1)
	var exterior: String = WorldGen.local_id(WorldGen.site_chunk(DB.region["dungeons"]["wreckers_grotto"]))
	g.travel(exterior, "")
	var gate: Vector2i = WorldGen.TRAILHEAD + Vector2i(4, -4)
	var steps: int = 0
	while not g.game_over and steps < 3000 and g.map.id == exterior:
		steps += 1
		if not _bot_step(g, gate):
			break
		if Vector2i(p.x, p.y) == gate:
			g.act_interact()
	check(g.map.id == "wreckers_grotto:1" or g.game_over, "bot reached the grotto (%s after %d steps)" % [g.map.id, steps])
	check(g.now > t0, "time advanced (%s)" % g.clock())
	check(int(p.skills["athletics"]) >= 35 or float(p.progress.get("athletics", 0)) > 0.0, "athletics trained by running")
	var kills0: int = 0
	for k: String in g.kills:
		kills0 += int(g.kills[k])
	steps = 0
	p.running = false
	while not g.game_over and steps < 1500:
		steps += 1
		p.hp = maxf(p.hp, 40.0)  # keep the bot alive: we are testing the loop, not balance
		var foe: Actor = null
		var bd: int = 999
		for a: Actor in g.map.actors:
			if a.side == "hostile" and not a.dead:
				var d: int = maxi(absi(a.x - p.x), absi(a.y - p.y))
				if d < bd:
					bd = d
					foe = a
		if foe == null:
			break
		if not _bot_step(g, Vector2i(foe.x, foe.y)):
			g.act_wait()
	var kills1: int = 0
	for k: String in g.kills:
		kills1 += int(g.kills[k])
	check(kills1 > kills0, "bot fought and killed in the dungeon (%d kills, %d turns)" % [kills1 - kills0, steps])
	print("  log tail: ", g.log[g.log.size() - 1][0])

func _bot_step(g: Game, goal: Vector2i) -> bool:
	var p: Actor = g.player
	var df: PackedInt32Array = g.map.distance_field(goal.x, goal.y, 9999)
	var best := Vector2i(0, 0)
	var bv: int = df[g.map.idx(p.x, p.y)]
	if bv == 9999:
		# goal tile itself may be blocked by an actor: fall back to greedy
		best = Vector2i(signi(goal.x - p.x), signi(goal.y - p.y))
	else:
		for dv: Vector2i in GameMap.DIRS:
			if not g.map.inb(p.x + dv.x, p.y + dv.y):
				continue
			var v: int = df[g.map.idx(p.x + dv.x, p.y + dv.y)]
			if v < bv:
				bv = v
				best = dv
	if best == Vector2i(0, 0):
		return false
	var before := Vector3i(p.x, p.y, g.now)
	g.act_move(best.x, best.y)
	g.ui_request = {}
	if Vector3i(p.x, p.y, g.now) == before:
		g.act_wait()
	return true

func test_economy() -> void:
	var g: Game = Game.new_game(9, build("factor"))
	var p: Actor = g.player
	var merchant: Actor = null
	for a: Actor in g.map.actors:
		if a.def_id == "trader_mirelle":
			merchant = a
	check(merchant != null, "merchant exists")
	Social.restock(g, merchant)
	check(merchant.stock.size() > 5, "merchant has stock")
	var it: Item = merchant.stock[0]
	var buy: int = Social.price(g, merchant, 100, true)
	var sell: int = Social.price(g, merchant, 100, false)
	check(buy > sell, "buy price above sell price (%d / %d)" % [buy, sell])
	p.gold = 1000
	check(Social.buy(g, merchant, it, 1), "can buy")
	var d0: int = Social.disposition(g, merchant)
	for i: int in 30:
		Social.persuade(g, merchant, "admire")
	check(Social.disposition(g, merchant) != d0, "persuasion moves disposition")
	var trainer: Actor = null
	for a: Actor in g.map.actors:
		if a.def_id == "old_brann":
			trainer = a
	var s0: int = int(p.skills["block"])
	p.gold = 5000
	check(Social.train(g, trainer, "block") and int(p.skills["block"]) == s0 + 1, "training raises a skill")
	# quests + factions
	var hesk: Actor = null
	for a: Actor in g.map.actors:
		if a.def_id == "warden_hesk":
			hesk = a
	Social.join_or_advance(g, "reach_wardens")
	check(Social.quest_for(g, hesk).get("id") == "q_wreckers", "the open dungeon offers its existing job")
	Social.quest_talk(g, hesk)
	check(g.quests.get("q_wreckers", "") == "active", "quest accepted")
	g.kills["wrecker_chief"] = 1
	Social.quest_talk(g, hesk)
	check(g.quests["q_wreckers"] == "done" and int(p.faction_rep["reach_wardens"]) == 10, "quest completed and rewarded")

func test_crafting() -> void:
	var g: Game = Game.new_game(13, build("wayfarer", "fenwalker"))
	var p: Actor = g.player
	p.skills["alchemy"] = 80
	var a: Item = Item.make("marsh_lily", 5)
	var b: Item = Item.make("sedge_root", 5)
	p.inv.append(a)
	p.inv.append(b)
	check(Crafting.shared_effects([a, b]).has("restore_health|"), "shared effect detected")
	var pot: Item = Crafting.brew(g, [a, b])
	check(pot != null and pot.type() == "potion", "potion brewed")
	check(a.count == 4, "ingredients consumed")
	# security
	p.add_item(Item.make("lockpick_master"))
	p.skills["security"] = 90
	var f: Dictionary = {"type": "chest", "lock": 30, "trap": "", "items": []}
	var tries: int = 0
	while int(f["lock"]) > 0 and tries < 50:
		Thievery.open_secured(g, f, "chest")
		tries += 1
	check(int(f["lock"]) == 0, "lock picked")
	check(int(p.skills["security"]) >= 90, "security intact")
	# enchanting
	var gem: Item = Item.make("soulgem_common")
	gem.soul = 100
	gem.soul_name = "test"
	p.inv.append(gem)
	var ring: Item = Item.make("ring_silver")
	p.inv.append(ring)
	p.skills["enchant"] = 100
	var ok: bool = false
	for i: int in 5:
		if not p.inv.has(gem):
			gem = Item.make("soulgem_common")
			gem.soul = 100
			p.inv.append(gem)
		ok = Crafting.enchant(g, ring, gem, "use", [{"eff": "restore_health", "min": 5, "max": 5, "dur": 1}])
		if ok:
			break
	check(ok and not ring.ench.is_empty(), "item enchanted")
	# repair
	var sw: Item = Item.make("iron_longsword")
	sw.condition = 100.0
	p.inv.append(sw)
	p.skills["armorer"] = 90
	var h: Item = Item.make("hammer_master")
	p.inv.append(h)
	for i: int in 5:
		Crafting.repair(g, h, sw)
	check(sw.condition > 100.0, "repair restores condition")

func _quest_actor(g: Game, id: String) -> Actor:
	var found: Array = Scripting.find(g, id)
	return null if found.is_empty() else found[0][1]

func test_reedbank_account() -> void:
	const CASE := "reedbank_account"
	var g: Game = Game.new_game(21, build())
	var at := Vector2i(-1, -1)
	for k: int in g.map.features:
		if g.map.features[k].get("id") == "reedbank_body":
			at = Vector2i(k % g.map.w, k / g.map.w)
	var distances: PackedInt32Array = g.map.distance_field(g.player.x, g.player.y, 9999)
	check(at.x >= 0 and g.map.area_name(at.x, at.y) == "Reedbank"
		and distances[g.map.idx(at.x, at.y)] < 9999, "the collector can be found on the overworld")
	if at.x < 0:
		return
	var clerk: Actor = _quest_actor(g, "reedbank_clerk")
	check(clerk != null and not Dialogue.topics_for(g, clerk).has("reedbank_case"), "the case is unavailable before discovery")
	g.player.x = at.x + 1
	g.player.y = at.y
	g.act_move(-1, 0)
	check(not g.journal.has(CASE), "walking onto the body does not take its evidence")
	var before: int = g.now
	g.act_interact()
	check(g.now - before == Rules.act("aInteractSeconds"), "examining a fixture spends the named interaction cost")
	g.act_interact()
	check(int(g.journal.get(CASE, 0)) == 10 and g.player.count_item("reedbank_counterfoil") == 1,
		"examining the body logs discovery and grants one copy of the evidence")
	var original: String = JSON.stringify(SaveGame.to_dict(g))
	g = SaveGame.from_dict(JSON.parse_string(original))
	g.act_interact()
	check(g.player.count_item("reedbank_counterfoil") == 1 and g.journal_log.size() == 1, "discovery persists without duplicate rewards")
	clerk = _quest_actor(g, "reedbank_clerk")
	Dialogue.ask(g, clerk, "reedbank_case")
	check(int(g.journal[CASE]) == 20 and g.player.count_item("reedbank_counterfoil") == 0, "Customs logs the report and takes the evidence")
	var loft: String = "interior:tradehouse_loft"
	var stair: Vector2i = _stair_to(g.map, loft)
	check(stair.x >= 0, "the tradehouse has a stair to the loft")
	if stair.x < 0:
		return
	g.player.x = stair.x
	g.player.y = stair.y
	g.act_interact()
	var witness: Actor = _quest_actor(g, "reedbank_partner")
	check(g.map.id == loft and witness != null and Dialogue.topics_for(g, witness).has("reedbank_last_round"),
		"the widow is reachable through the tradehouse stairs and has a lead")
	Dialogue.ask(g, witness, "reedbank_last_round")
	check(int(g.journal[CASE]) == 30 and g.topics.has("reedbank_second_receipt"), "the widow's testimony points to the warehouse")
	g.act_interact()
	var before_confrontation: String = JSON.stringify(SaveGame.to_dict(g))
	var suspect: Actor = _quest_actor(g, "reedbank_suspect")
	check(g.map.area_name(suspect.x, suspect.y) == "Census and Excise Warehouse", "the suspect is in the warehouse")
	var confession: Dictionary = Dialogue.ask(g, suspect, "reedbank_second_receipt")
	check(int(g.journal[CASE]) == 40 and confession["choices"].size() == 2, "the confession presents arrest and mercy")
	var after_confession: String = JSON.stringify(SaveGame.to_dict(g))

	g = SaveGame.from_dict(JSON.parse_string(after_confession))
	suspect = _quest_actor(g, "reedbank_suspect")
	var reopened: Dictionary = Dialogue.ask(g, suspect, "reedbank_second_receipt")
	check(reopened["choices"].size() == 2, "a saved confession retains both choices")
	Dialogue.ask(g, suspect, "reedbank_second_receipt", 1)
	check(int(g.journal[CASE]) == 50 and g.map.area_name(suspect.x, suspect.y) == "Census and Excise Office",
		"surrender sends the suspect to Customs alive")
	clerk = _quest_actor(g, "reedbank_clerk")
	var gold: int = g.player.gold
	Dialogue.ask(g, clerk, "reedbank_case")
	Dialogue.ask(g, clerk, "reedbank_case")
	check(int(g.journal[CASE]) == 100 and g.journal_done.has(CASE) and g.player.gold == gold + 90
		and _quest_actor(g, "reedbank_suspect") == null, "Customs records custody and pays exactly once")
	g = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	Dialogue.ask(g, _quest_actor(g, "reedbank_clerk"), "reedbank_case")
	check(g.journal_done.has(CASE) and g.player.gold == gold + 90 and _quest_actor(g, "reedbank_suspect") == null,
		"custody persists and the payment cannot be collected again after loading")

	g = SaveGame.from_dict(JSON.parse_string(after_confession))
	gold = g.player.gold
	Dialogue.ask(g, _quest_actor(g, "reedbank_suspect"), "reedbank_second_receipt", 2)
	Dialogue.ask(g, _quest_actor(g, "reedbank_clerk"), "reedbank_case")
	check(int(g.journal[CASE]) == 110 and g.journal_done.has(CASE) and g.player.gold == gold
		and _quest_actor(g, "reedbank_suspect") == null and g.kills.get("reedbank_suspect", 0) == 0,
		"mercy lets the suspect go without killing him or collecting payment")

	g = SaveGame.from_dict(JSON.parse_string(before_confrontation))
	g.kill(_quest_actor(g, "reedbank_suspect"), g.player)
	Dialogue.ask(g, _quest_actor(g, "reedbank_clerk"), "reedbank_case")
	check(int(g.journal[CASE]) == 120 and g.journal_done.has(CASE), "the case can be reported after the suspect dies before confessing")

	g = SaveGame.from_dict(JSON.parse_string(before_confrontation))
	g.provoke(_quest_actor(g, "reedbank_suspect"), g.player)
	Dialogue.ask(g, _quest_actor(g, "reedbank_clerk"), "reedbank_case")
	check(int(g.journal[CASE]) == 120 and g.kills.get("reedbank_suspect", 0) == 0, "a failed confrontation can be reported without a killing")

	g = SaveGame.from_dict(JSON.parse_string(after_confession))
	g.kill(_quest_actor(g, "reedbank_suspect"), g.player)
	check(int(g.journal[CASE]) == 60, "a death after confession leaves a reportable outcome")
	Dialogue.ask(g, _quest_actor(g, "reedbank_clerk"), "reedbank_case")
	check(int(g.journal[CASE]) == 130 and g.journal_done.has(CASE), "Customs files the confession without an arrest")

func test_dialogue() -> void:
	# Fixture data only: the engine is tested against made-up topics, not the pack's.
	var saved_d: Dictionary = DB.dialogue
	var saved_o: Array = DB.dialogue_order
	var saved_j: Dictionary = DB.journal
	var g: Game = Game.new_game(31, build())
	var nid: String = ""
	for id: String in DB.npcs:
		if DB.npcs[id].has("faction") and not DB.npcs[id].get("hostile", false):
			nid = id
			break
	var npc: Actor = g.spawn("npc:" + nid, g.map, g.player.x + 1, g.player.y)
	var fid: String = DB.npcs[nid]["faction"]
	var item_id: String = DB.items.keys()[0]
	DB.journal = {"t_errand": {"id": "t_errand", "name": "Test Errand", "entries": [
		{"index": 10, "text": "I agreed to run an errand."},
		{"index": 100, "text": "The errand is done.", "finished": true}]}}
	DB.set_dialogue([
		{"id": "t_greet", "type": "greeting", "entries": [
			{"npc": "nobody_at_all", "text": "Wrong speaker."},
			{"if": [{"journal": "t_errand", "op": ">=", "v": 100}], "text": "Back again, %PCName?"},
			{"faction": fid, "text": "Welcome. Ask me about the errand."}]},
		{"id": "t_errand_topic", "name": "errand", "entries": [
			{"if": [{"choice": 1}], "text": "Good. Take this.", "result": [["journal", "t_errand", 10], ["give", item_id, 2], ["set", "t_flag", 3]]},
			{"if": [{"choice": 2}], "text": "Then we are done here.", "result": [["disp", -10], ["goodbye"]]},
			{"if": [{"journal": "t_errand", "op": ">=", "v": 100}], "text": "Nothing more to do."},
			{"if": [{"journal": "t_errand", "op": ">=", "v": 10}, {"item": item_id, "op": ">=", "v": 2}],
				"text": "You brought it. Well done.", "result": [["take", item_id, 2], ["gold", 50], ["journal", "t_errand", 100], ["topic", "t_secret"]]},
			{"if": [{"journal": "t_errand", "op": ">=", "v": 10}], "text": "Come back when you have it."},
			{"text": "Will you run it?", "result": [["choice", [["Yes.", 1], ["No.", 2]]]]}]},
		{"id": "t_secret", "name": "hidden matter", "entries": [{"text": "Now you may hear it."}]},
		{"id": "t_members", "name": "members only", "always": true, "entries": [{"pc_faction": fid, "pc_rank": 0, "text": "For members."}]},
	])
	var opening: Dictionary = Dialogue.greeting(g, npc)
	check(opening.get("text", "") == "Welcome. Ask me about the errand.", "greeting picks first matching entry")
	check(g.topics.has("t_errand_topic"), "topic named in speech becomes known")
	check(Dialogue.topics_for(g, npc) == ["t_errand_topic"], "only known, matching topics are offered")
	var r: Dictionary = Dialogue.ask(g, npc, "t_errand_topic")
	check((r["choices"] as Array).size() == 2 and r["text"] == "Will you run it?", "fallback entry offers choices")
	var had: int = g.player.count_item(item_id)
	r = Dialogue.ask(g, npc, "t_errand_topic", 1)
	check(r["text"] == "Good. Take this." and int(g.journal.get("t_errand", 0)) == 10, "choice answer sets journal stage")
	check(g.player.count_item(item_id) == had + 2 and int(g.globals.get("t_flag", 0)) == 3, "results give items and set globals")
	check(g.journal_log.size() == 1, "journal entry logged once")
	Dialogue.set_journal(g, "t_errand", 10)
	check(g.journal_log.size() == 1, "repeated stage is not logged twice")
	var gold0: int = g.player.gold
	r = Dialogue.ask(g, npc, "t_errand_topic")
	check(r["text"] == "You brought it. Well done." and g.player.gold == gold0 + 50, "conditions on journal and items")
	check(g.player.count_item(item_id) == had and g.journal_done.has("t_errand"), "items taken and quest finished")
	check(Dialogue.topics_for(g, npc).has("t_secret"), "result unlocks a topic")
	Dialogue.set_journal(g, "t_errand", 10)
	check(int(g.journal["t_errand"]) == 100, "journal stage never moves backwards")
	check(Dialogue.ask(g, npc, "t_errand_topic")["text"] == "Nothing more to do.", "later stage changes the reply")
	check(str(Dialogue.greeting(g, npc)["text"]) == "Back again, %s?" % g.player.name, "placeholders are filled in")
	check(not Dialogue.topics_for(g, npc).has("t_members"), "faction-gated topic hidden from outsiders")
	g.player.faction_ranks[fid] = 0
	check(Dialogue.topics_for(g, npc).has("t_members"), "faction-gated topic shown to members")
	var d0: int = Social.disposition(g, npc)
	r = Dialogue.ask(g, npc, "t_errand_topic", 2)
	check(r["goodbye"] and Social.disposition(g, npc) < d0, "goodbye and disposition results")
	var lines: Array = Dialogue.journal_lines(g)
	check(lines.size() == 2 and lines[1]["text"] == "The errand is done." and lines[0]["finished"], "journal lines in order")
	var g2: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	check(int(g2.journal["t_errand"]) == 100 and g2.topics.has("t_secret") and g2.journal_log.size() == 2, "journal and topics survive save/load")
	DB.dialogue = saved_d
	DB.dialogue_order = saved_o
	DB.journal = saved_j

func test_scripting() -> void:
	# Fixture data only, as in test_dialogue.
	var saved_d: Dictionary = DB.dialogue
	var saved_o: Array = DB.dialogue_order
	var saved_j: Dictionary = DB.journal
	var saved_s: Dictionary = DB.scripts
	var saved_so: Array = DB.scripts_order
	var cid: String = DB.creatures.keys()[0]
	var cid2: String = DB.creatures.keys()[1]
	var item_id: String = "pearl" if DB.items.has("pearl") else str(DB.items.keys()[0])
	var nid: String = ""
	for id: String in DB.npcs:
		if not DB.npcs[id].get("hostile", false) and (DB.npcs[id].get("services", []) as Array).has("barter"):
			nid = id
			break
	DB.journal = {"s_hunt": {"id": "s_hunt", "name": "Test Hunt", "entries": [
		{"index": 10, "text": "Started."}, {"index": 20, "text": "Killed it."},
		{"index": 30, "text": "Found it."}, {"index": 100, "text": "Done.", "finished": true}]}}
	DB.set_scripts([
		{"id": "s_start", "on": "start", "result": [["set", "began", 1], ["disable", cid2]]},
		{"id": "s_kill", "on": "kill", "target": cid, "if": [{"journal": "s_hunt", "op": "=", "v": 10}],
			"result": [["journal", "s_hunt", 20]]},
		{"id": "s_pick", "on": "pickup", "target": item_id, "result": [["journal", "s_hunt", 30]]},
		{"id": "s_stage", "on": "journal", "target": "s_hunt", "stage": 30, "result": [["add", "chained", 1], ["timer", "t_wait", 1]]},
		{"id": "s_timer", "on": "timer", "target": "t_wait", "result": [["set", "rang", 1]]},
		{"id": "s_tick", "on": "tick", "every": 2, "enabled": false, "result": [["add", "ticks", 1]]},
		{"id": "s_talk", "on": "talk", "target": nid, "result": [["local", "met", 5]]},
		{"id": "s_hit", "on": "attacked", "target": nid, "result": [["set", "struck", 1]]},
		{"id": "s_enter", "on": "enter", "target": "jump_", "result": [["set", "entered", 1]]},
		{"id": "s_branch", "on": "use", "result": [["if", [{"global": "began"}], [["set", "branch", 1]], [["set", "branch", 2]]]]},
	])
	DB.set_dialogue([
		{"id": "s_greet", "type": "greeting", "entries": [
			{"if": [{"talked": 1}], "text": "You again."},
			{"text": "A stranger."}]},
		{"id": "s_no", "type": "refusal", "entries": [
			{"service": "barter", "if": [{"npc": "disp", "op": "<", "v": 200}], "text": "Not to you."}]},
		{"id": "s_adm", "type": "admire_fail", "entries": [{"text": "Spare me."}]},
		{"id": "s_adm2", "type": "admire_success", "entries": [{"text": "How kind."}]},
		{"id": "s_filters", "name": "filters", "always": true, "entries": [
			{"pc_race": "no_such_race", "text": "wrong race"},
			{"sex": "f", "text": "speaker is f"},
			{"if": [{"local": "met", "op": "=", "v": 5}, {"pc": "race:" + build()["race"]}, {"world": "hour", "op": ">=", "v": 0}],
				"text": "locals and pc race work"},
			{"text": "fallback"}]},
	])
	var g: Game = Game.new_game(77, build())
	var p: Actor = g.player
	check(float(g.globals.get("began", 0)) == 1.0, "start event runs")
	check(Scripting.find(g, cid2).is_empty() and g.disabled.has(cid2), "disable removes actors from the world")
	# kill trigger, gated on the journal
	var c1: Actor = g.spawn(cid, g.map, p.x + 1, p.y)
	g.kill(c1, p)
	check(int(g.journal.get("s_hunt", 0)) == 0, "kill trigger waits for its condition")
	Dialogue.set_journal(g, "s_hunt", 10)
	var c2: Actor = g.spawn(cid, g.map, p.x + 1, p.y)
	g.kill(c2, p)
	check(int(g.journal.get("s_hunt", 0)) == 20, "kill trigger advances the journal")
	var c3: Actor = g.spawn(cid, g.map, p.x + 1, p.y)
	g.kill(c3, p)
	check(g.journal_log.size() == 2, "a trigger fires once unless it repeats")
	# pickup trigger chains into a journal trigger, which starts a timer
	g.give(p, Item.make(item_id))
	check(int(g.journal.get("s_hunt", 0)) == 30, "pickup trigger advances the journal")
	check(float(g.globals.get("chained", 0)) == 1.0 and g.timers.has("t_wait"), "journal stage trigger runs and starts a timer")
	check(Dialogue.check(g, null, {"timer": "t_wait"}), "timer condition sees a running timer")
	g.now += Rules.secs(3600.0)
	Scripting.pulse(g)
	check(float(g.globals.get("rang", 0)) == 1.0 and not g.timers.has("t_wait"), "timer fires its script when it expires")
	# tick scripts can be started and stopped
	Scripting.pulse(g)
	check(float(g.globals.get("ticks", 0)) == 0.0, "a disabled script does not run")
	Dialogue.run(g, null, [["start", "s_tick"]])
	Scripting.pulse(g)
	Scripting.pulse(g)
	check(float(g.globals.get("ticks", 0)) == 1.0, "tick script respects its interval")
	g.now += Rules.secs(2.0)
	Scripting.pulse(g)
	check(float(g.globals.get("ticks", 0)) == 2.0, "tick script repeats")
	Dialogue.run(g, null, [["stop", "s_tick"]])
	g.now += Rules.secs(5.0)
	Scripting.pulse(g)
	check(float(g.globals.get("ticks", 0)) == 2.0 and Dialogue.check(g, null, {"script": "s_tick", "op": "=", "v": 0}), "stopped script stays stopped")
	# talk event, talked-before filter, locals and the new filters
	var npc: Actor = g.spawn("npc:" + nid, g.map, p.x + 1, p.y + 1)
	check(Dialogue.greeting(g, npc)["text"] == "A stranger.", "first greeting")
	check(Dialogue.greeting(g, npc)["text"] == "You again.", "talked-before condition")
	check(float(npc.locals.get("met", 0)) == 5.0, "talk event sets a local variable")
	check(Dialogue.ask(g, npc, "s_filters")["text"] == "locals and pc race work", "local, pc race and world conditions")
	npc.sex = "f"
	check(Dialogue.ask(g, npc, "s_filters")["text"] == "speaker is f", "speaker sex filter")
	check(Dialogue.check(g, npc, {"same": "race", "op": "=", "v": 1 if npc.race == p.race else 0}), "same-race condition")
	check(Dialogue.check(g, npc, {"distance": nid, "op": "<=", "v": 2}) and Dialogue.check(g, npc, {"alive": nid, "op": ">=", "v": 1}), "distance and alive conditions")
	# refusal and persuasion responses
	check(Dialogue.response(g, npc, "refusal", "barter")["text"] == "Not to you.", "service refusal")
	check(Dialogue.response(g, npc, "refusal", "training").is_empty(), "refusal is per service")
	Social.persuade(g, npc, "admire")
	var last: String = str(g.log[g.log.size() - 1][0])
	check(last.contains("Spare me.") or last.contains("How kind."), "persuasion outcome is spoken (%s)" % last)
	# world commands
	var had: int = Scripting.find(g, cid).size()
	Dialogue.run(g, npc, [["spawn", cid, "here", 2], ["place", item_id, 1, "player"], ["side", nid, "ally"]])
	check(Scripting.find(g, cid).size() == had + 2, "spawn command")
	check(not g.map.items_at(p.x, p.y).is_empty() and npc.side == "ally", "place and side commands")
	Dialogue.run(g, npc, [["kill", cid]])
	check(Scripting.find(g, cid).is_empty(), "kill command")
	Dialogue.run(g, null, [["enable", cid2]])
	check(not g.disabled.has(cid2), "enable clears the disabled flag")
	npc.side = "neutral"
	g.provoke(npc, p)
	check(float(g.globals.get("struck", 0)) == 1.0, "attacked event")
	g.act_use(Item.make(item_id))
	check(float(g.globals.get("branch", 0)) == 1.0, "if command takes the matching branch")
	Dialogue.run(g, null, [["greet", nid]])
	check(g.ui_request.get("type", "") == "talk", "greet command opens a conversation")
	g.ui_request = {}
	# enter event and cross-map move
	var m := GameMap.new()
	m.setup(8, 8, GameMap.T.FLOOR)
	m.id = "jump_room"
	m.name = "Jump Room"
	g.maps[m.id] = m
	Dialogue.run(g, null, [["move", nid, ["jump_room", 3, 3]]])
	check(m.actors.has(npc) and not g.map.actors.has(npc), "move command carries an actor to another map")
	Dialogue.run(g, null, [["teleport", "jump_room", 2, 2]])
	check(g.map == m and float(g.globals.get("entered", 0)) == 1.0, "teleport moves the player and fires the enter event")
	# state survives a save
	npc.locals["kept"] = 3.0
	g.timers["later"] = g.now + 500
	var g2: Game = SaveGame.from_dict(JSON.parse_string(JSON.stringify(SaveGame.to_dict(g))))
	var kept: bool = false
	for a: Actor in g2.map.actors:
		if a.def_id == nid and float(a.locals.get("kept", 0)) == 3.0 and a.talked == 2 and a.sex == "f":
			kept = true
	check(kept and g2.timers.has("later") and g2.script_state.has("s_kill") and g2.stash.size() == g.stash.size(), "scripting state survives save and load")
	DB.dialogue = saved_d
	DB.dialogue_order = saved_o
	DB.journal = saved_j
	DB.scripts = saved_s
	DB.scripts_order = saved_so

func test_routes() -> void:
	var m := GameMap.new()
	m.setup(9, 5, GameMap.T.FLOOR)
	for y: int in 5:
		m.set_t(4, y, GameMap.T.WALL)
	m.set_t(4, 3, GameMap.T.DOOR)
	m.explored.fill(1)
	var route: Array[Vector2i] = m.find_path(1, 1, m.idx(7, 1))
	check(not route.is_empty() and route[route.size() - 1] == Vector2i(7, 1), "a route reaches its goal")
	check(route.has(Vector2i(4, 3)), "the route goes through the door")
	var ok: bool = true
	var at := Vector2i(1, 1)
	for step: Vector2i in route:
		ok = ok and maxi(absi(step.x - at.x), absi(step.y - at.y)) == 1
		at = step
	check(ok, "each step of a route is one tile")
	m.features[m.idx(4, 3)] = {"type": "door", "lock": 40}
	check(not m.passable(4, 3) and m.find_path(1, 1, m.idx(7, 1)).is_empty(), "a locked door blocks a route")
	var to_door: Array[Vector2i] = m.find_path(1, 1, m.idx(4, 3))
	check(not to_door.is_empty() and to_door[to_door.size() - 1] == Vector2i(4, 3), "a route can end at a locked door")
	m.features.erase(m.idx(4, 3))
	check(m.find_path(1, 1, GameMap.GOAL_FRONTIER).is_empty(), "nothing to explore on a fully known map")
	m.explored[m.idx(8, 4)] = 0
	var fr: Array[Vector2i] = m.find_path(1, 1, GameMap.GOAL_FRONTIER)
	check(not fr.is_empty() and maxi(absi(fr[fr.size() - 1].x - 8), absi(fr[fr.size() - 1].y - 4)) == 1, "exploring heads for unseen ground")
	check(m.find_path(1, 1, m.idx(8, 4)).is_empty(), "no route to a place never seen")
	m.features[m.idx(7, 0)] = {"type": "stairs", "to": "x"}
	var st: Array[Vector2i] = m.find_path(1, 1, GameMap.GOAL_STAIRS)
	check(not st.is_empty() and st[st.size() - 1] == Vector2i(7, 0), "the nearest known stairs are found")

func test_acrobatics() -> void:
	check(Rules.jump_range(0, 0.0) == 2 and Rules.jump_range(100, 0.0) == 5, "jump reach runs from 2 to 5 tiles")
	check(Rules.jump_range(50, 0.0) == 3, "jump reach at 50 Acrobatics is 3")
	check(Rules.jump_range(100, 1.0) == 2, "a full load halves the reach")
	check(Rules.jump_range(100, 1.1) == 0, "no jumping when overburdened")
	near(Rules.jump_fatigue(0.5, 3), 15.0, "jump fatigue is per tile")
	check(Rules.jump_ticks(3) == Rules.secs(1.25), "jump time grows with distance")
	var g: Game = Game.new_game(11, build())
	var p: Actor = g.player
	var m := GameMap.new()
	m.setup(12, 5, GameMap.T.FLOOR)
	m.id = "jump_test"
	m.actors = [p]
	g.map = m
	p.x = 1
	p.y = 2
	m.set_t(2, 2, GameMap.T.LAVA)
	m.set_t(1, 0, GameMap.T.WALL)
	m.set_t(3, 3, GameMap.T.WALL)
	m.compute_fov(p.x, p.y, 20)
	p.skills["acrobatics"] = 50
	p.fp = p.max_fp()
	p.progress["acrobatics"] = 0.0
	check(g.jump_range() >= 2, "player has a jump reach (%d)" % g.jump_range())
	check(g.jump_block(2, 2) != "", "cannot jump a single step")
	check(g.jump_block(1, 2 + g.jump_range() + 1) != "", "cannot jump past the reach")
	var reach: int = g.jump_range()
	check(g.jump_block(1 + reach + 1, 2) != "", "cannot jump beyond reach along a row")
	m.set_t(4, 2, GameMap.T.DEEP)
	check(g.jump_block(4, 2) != "", "cannot land in deep water")
	m.set_t(4, 2, GameMap.T.FLOOR)
	var fp0: float = p.fp
	var t0: int = g.now
	check(g.act_jump(3, 2), "jump over lava succeeds")
	check(p.x == 3 and p.y == 2, "player lands on the far side")
	near(fp0 - p.fp, Rules.jump_fatigue(p.enc_ratio(), 2), "jump spends fatigue", 0.5 + Rules.fatigue_regen_per_sec(p.attr("end"), p.enc_ratio()) * 2.0)
	check(g.now - t0 >= Rules.jump_ticks(2), "jump takes time (%d ticks)" % (g.now - t0))
	near(float(p.progress["acrobatics"]), 0.15 * 2, "jump trains Acrobatics per tile")
	m.set_t(4, 2, GameMap.T.WALL)
	m.compute_fov(p.x, p.y, 20)
	check(not g.act_jump(5, 2), "a wall blocks the jump")
	check(p.x == 3, "blocked jump does not move the player")
	m.set_t(4, 2, GameMap.T.FLOOR)
	m.compute_fov(p.x, p.y, 20)
	var foe: Actor = g.spawn("rat", m, 4, 2) if DB.creatures.has("rat") else null
	if foe == null:
		foe = g.spawn(str(DB.creatures.keys()[0]), m, 4, 2)
	check(g.jump_block(5, 2) == "", "can jump over a creature (%s)" % g.jump_block(5, 2))
	foe.x = 5
	check(g.jump_block(5, 2) != "", "cannot land on a creature")
	foe.dead = true
	p.fp = 1.0
	check(g.jump_block(5, 2) != "", "too tired to jump")
	p.fp = p.max_fp()
	check(Rules.jump_range(p.skill("acrobatics"), 1.01) == 0, "overburdened reach is zero")

func test_save_load() -> void:
	var g: Game = Game.new_game(77, build())
	for i: int in 20:
		g.act_move(1, 0)
		g.ui_request = {}
	g.get_map("wreckers_grotto:1")
	var path: String = "user://test_save.json"
	check(SaveGame.save(g, path), "save written")
	var g2: Game = SaveGame.load_game(path)
	check(g2 != null, "save loads")
	if g2 != null:
		check(g2.player.x == g.player.x and g2.player.y == g.player.y and g2.now == g.now, "position and time restored")
		check(g2.maps.size() == g.maps.size() and g2.map.actors.size() == g.map.actors.size(), "maps and actors restored")
		check(g2.player.inv.size() == g.player.inv.size() and g2.player.equip.size() == g.player.equip.size(), "inventory restored")
		g2.act_wait()
		check(g2.now > g.now, "loaded game keeps running")
	SaveGame.delete(path)
	g = Game.new_game(77, build("nightblade"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
	g2 = SaveGame.from_dict(saved)
	check(int(saved["version"]) == 1 and g2.player.cls_name == "Nightblade", "new class round-trips on save format v1")
	check(g2.player.majors == g.player.majors and g2.player.minors == g.player.minors and g2.player.fav_attrs == g.player.fav_attrs,
		"saved Nightblade skill profile and favored attributes are preserved")

func test_determinism() -> void:
	var sig: Array = []
	for run_i: int in 2:
		var g: Game = Game.new_game(1234, build())
		for i: int in 150:
			g.act_move([1, 0, -1, 1][i % 4], [0, 1, 0, -1][(i / 3) % 4])
			g.ui_request = {}
		var s: String = "%d|%d|%d|%d|%d" % [g.now, g.player.x, g.player.y, int(g.player.hp * 100), g.rng.roll100()]
		sig.append(s)
	check(sig[0] == sig[1], "same seed and inputs give identical results (%s vs %s)" % [sig[0], sig[1]])

## Swings an actor lands on a helpless target in `span` ticks of game time.
func _swings_in(g: Game, weapon_speed: float, span: int) -> int:
	var p: Actor = g.player
	var wid: String = ""
	for id: String in DB.items:
		var d: Dictionary = DB.items[id]
		if str(d.get("type", "")) == "weapon" and not d.get("ranged", false) and is_equal_approx(float(d["speed"]), weapon_speed):
			wid = id
			break
	if wid == "":
		return -1
	var w: Item = Item.make(wid)
	p.add_item(w)
	p.equip_item(w)
	p.quick_attack = false
	var m := GameMap.new()
	m.setup(5, 3, GameMap.T.FLOOR)
	m.id = "time_test"
	g.map = m
	p.x = 1
	p.y = 1
	p.next_tick = g.now
	var dummy: Actor = g.spawn(str(DB.creatures.keys()[0]), m, 2, 1)
	m.actors = [p, dummy]
	dummy.side = "hostile"
	var end: int = g.now + span
	var n: int = 0
	while g.now < end and not g.game_over:
		dummy.hp = 100000.0
		dummy.dead = false
		dummy.knocked_until = end + 100000
		p.fp = p.max_fp()
		p.hp = p.max_hp()
		g.act_move(1, 0)
		n += 1
	return n

func _time_checks() -> void:
	check(Rules.TURN == 100 and Rules.secs(1.0) == Rules.TURN, "a turn is 100 units, one simulated second")
	near(Rules.turns(250), 2.5, "ticks convert to turns")
	check(Rules.attack_ticks(2.5, 1.0) == 40 and Rules.attack_ticks(1.0, 1.0) == 100, "a speed 2.5 weapon swings in 40 units, speed 1.0 in 100")
	check(Rules.attack_ticks(1.0, 0.0) == 50, "a quick jab takes half a full swing")
	check(Rules.vary_ticks(100, 0.0, 0.1) == 90 and Rules.vary_ticks(100, 1.0, 0.1) == 110 and Rules.vary_ticks(100, 0.5, 0.1) == 100,
		"cost spread stays within its bounds")
	check(Rules.vary_ticks(1, 0.0, 0.5) >= 1, "a varied cost never reaches zero")
	check(Rules.act("aCastSeconds") == Rules.secs(Rules.c("aCastSeconds")), "named action costs come from the constants")
	var fast: int = _swings_in(Game.new_game(21, build()), 2.5, 1000)
	var slow: int = _swings_in(Game.new_game(21, build()), 1.0, 1000)
	check(fast == 25 and slow == 10, "in ten turns a 40-unit weapon swings 25 times and a 100-unit weapon 10 (%d, %d)" % [fast, slow])
	_swing_checks()

func _swing_checks() -> void:
	# three swing strengths
	check(Rules.SWINGS.size() == 3 and is_equal_approx(Rules.swing_charge(0), 0.0) and is_equal_approx(Rules.swing_charge(2), 1.0),
		"quick, normal and full swings run from no charge to full charge")
	check(Rules.attack_ticks(1.0, Rules.swing_charge(1)) == 75, "a normal swing takes three quarters of a full one")
	near(Rules.weapon_damage(2.0, 10.0, Rules.swing_charge(1)), 6.0, "a normal swing does the middle of the damage range")
	var a := Actor.new()
	check(a.swing == 2 and not a.quick_attack, "swings are full by default")
	a.quick_attack = true
	check(a.swing == 0, "the old quick flag selects the quick swing")
	# stagger
	check(Rules.stagger_ticks(0) == 20 and Rules.stagger_ticks(40) == 10 and Rules.stagger_ticks(50) == 0 and Rules.stagger_ticks(90) == 0,
		"a blow costs its victim 20 units, to 50 at most between its actions")
	var g: Game = Game.new_game(33, build())
	var p: Actor = g.player
	var m := GameMap.new()
	m.setup(24, 3, GameMap.T.FLOOR)
	m.id = "swing_test"
	g.map = m
	p.x = 1
	p.y = 1
	var dummy: Actor = g.spawn(str(DB.creatures.keys()[0]), m, 2, 1)
	m.actors = [p, dummy]
	dummy.side = "hostile"
	var staggered: bool = false
	var capped: bool = true
	for i: int in 60:
		dummy.hp = 100000.0
		dummy.dead = false
		dummy.knocked_until = -1
		p.fp = p.max_fp()
		var before: int = dummy.next_tick
		var had: int = dummy.staggered
		Combat.melee(g, p, dummy)
		if dummy.staggered > had:
			staggered = true
			if dummy.next_tick - maxi(before, g.now) != dummy.staggered - had:
				capped = false
		if dummy.staggered > Rules.act("aStaggerMaxSeconds"):
			capped = false
	check(staggered, "a blow that draws blood delays its victim")
	check(capped, "the delay matches the stagger and stays under its cap")
	g.spend(dummy, 100)
	check(dummy.staggered == 0, "acting clears the stagger count")
	# reach and range
	check(Rules.reach_tiles(1.0) == 1 and Rules.reach_tiles(1.8) == 2, "a long weapon reaches two tiles")
	check(Rules.bow_range(10.0) == 9 and Rules.bow_range(20.0) == 11 and Rules.bow_range(100.0) == 12, "stronger bows carry farther, to a limit")
	check(Rules.spell_range(0.0) == 6 and Rules.spell_range(16.0) == 8 and Rules.spell_range(10000.0) == 12, "stronger spells fly farther, to a limit")
	check(Magic.range_tiles([{"eff": "x", "range": "self"}]) == 0, "a spell with no ranged effect has no range")
	check(Magic.range_tiles([{"eff": "x", "range": "target", "min": 4, "max": 4, "dur": 4}]) == 8, "a ranged effect's range comes from its strength")
	check(Magic.range_tiles([{"eff": "x", "range": "target", "min": 4, "max": 4, "dur": 4, "tiles": 10}]) == 10, "an effect may set its own range")
	var effs: Array = []
	for sid: String in DB.spells:
		for e: Dictionary in DB.spells[sid]["effects"]:
			if str(e.get("range", "")) == "target" and effs.is_empty():
				effs = [e]
	if not effs.is_empty():
		m.actors = [p]
		g.fx.clear()
		Magic.deliver(g, p, effs, 22, 1, "test")
		var reach: int = Magic.range_tiles(effs)
		var landed: int = -1
		for f: Dictionary in g.fx:
			if f["type"] == "bolt":
				landed = (f["to"] as Vector2i).x - p.x
		check(landed == reach, "a spell stops at the end of its range (%d of %d)" % [landed, reach])
