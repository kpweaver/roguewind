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
	for t: String in ["formulas", "scheduler", "progression", "chargen", "racial_powers", "birthsigns", "combat_stats", "magic", "world", "seyda_neen", "playthrough",
			"economy", "crafting", "dialogue", "scripting", "reedbank_account", "acrobatics", "routes", "save_load", "determinism"]:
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
	var m: GameMap = g.map
	var df: PackedInt32Array = m.distance_field(g.player.x, g.player.y, 9999)
	for did: String in DB.dungeons:
		var dd: Dictionary = DB.dungeons[did]
		check(df[m.idx(int(dd["x"]), int(dd["y"]))] < 9999, "dungeon %s reachable overland" % did)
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
			var ddf: PackedInt32Array = dm.distance_field(up.x, up.y, 9999)
			if depth < int(dd["levels"]):
				check(down.x >= 0 and ddf[dm.idx(down.x, down.y)] < 9999, "%s:%d way down reachable" % [did, depth])
			else:
				var boss: Actor = null
				for a: Actor in dm.actors:
					if a.boss:
						boss = a
				check(boss != null and ddf[dm.idx(boss.x, boss.y)] < 9999, "%s boss reachable" % did)
	var npcs: int = 0
	for a: Actor in m.actors:
		if a.kind == "npc":
			npcs += 1
			check(m.walkable(a.x, a.y), "npc %s stands on walkable ground" % a.name)
	check(npcs >= 20, "settlements are populated (%d)" % npcs)

func test_seyda_neen() -> void:
	var town: Dictionary = DB.towns["gulls_rest"]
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
			var at: Vector2i = origin + Vector2i(int(entry[0]), int(entry[1]))
			var creature: Actor = m.actor_at(at.x, at.y)
			check(creature != null and creature.def_id == entry[2] and creature.side == "hostile"
				and distances[m.idx(at.x, at.y)] < 9999, "%s occupies a reachable coastal habitat" % entry[2])

	var g: Game = Game.new_game(21, build())
	var ground: GameMap = g.map
	for b: Dictionary in town["buildings"]:
		if not b.has("upper"):
			continue
		var story: Dictionary = b["upper"]
		var stair: Vector2i = origin + Vector2i(int(b["x"]) + int(story["stairs"][0]), int(b["y"]) + int(story["stairs"][1]))
		g.player.x = stair.x
		g.player.y = stair.y
		g.act_interact()
		check(g.map.id == WorldGen.UPPER_MAP and g.map.kind == "overworld"
			and g.map.area_name(g.player.x, g.player.y) == story["name"], "%s leads to its own upper floor" % b["name"])
		var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.to_dict(g)))
		g = SaveGame.from_dict(saved)
		check(g.map.id == WorldGen.UPPER_MAP and g.map.feature_at(stair.x, stair.y).get("same_xy", false),
			"%s stair survives saving upstairs" % b["name"])
		g.act_interact()
		check(g.map.id == ground.id and Vector2i(g.player.x, g.player.y) == stair,
			"%s returns to the original ground-floor stair" % b["name"])

## A simple bot plays: walks to the first dungeon and fights through it.
func test_playthrough() -> void:
	var g: Game = Game.new_game(42, build())
	var p: Actor = g.player
	p.running = true
	var dd: Dictionary = DB.dungeons["wreckers_grotto"]
	var steps: int = 0
	var t0: int = g.now
	while not g.game_over and steps < 3000 and g.map.id == "overworld":
		steps += 1
		if not _bot_step(g, Vector2i(int(dd["x"]), int(dd["y"]))):
			break
		if p.x == int(dd["x"]) and p.y == int(dd["y"]):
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
	var town: Dictionary = DB.towns["gulls_rest"]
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
	g.act_interact()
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
	var tradehouse: Dictionary = town["buildings"][1]
	var stair: Array = tradehouse["upper"]["stairs"]
	g.player.x = int(town["x"]) + int(tradehouse["x"]) + int(stair[0])
	g.player.y = int(town["y"]) + int(tradehouse["y"]) + int(stair[1])
	g.act_interact()
	var witness: Actor = _quest_actor(g, "reedbank_partner")
	check(g.map.id == WorldGen.UPPER_MAP and witness != null and Dialogue.topics_for(g, witness).has("reedbank_last_round"),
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
	var saved_scripts: Dictionary = DB.scripts
	var saved_script_order: Array = DB.scripts_order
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
	DB.scripts = saved_scripts
	DB.scripts_order = saved_script_order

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
