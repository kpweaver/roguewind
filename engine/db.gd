class_name DB
extends RefCounted
## Content database. Loads a content pack (a directory of JSON files).
## The engine never hardcodes setting-specific names; swap the pack to reskin.

static var pack_dir: String = ""
static var meta: Dictionary = {}
static var effects: Dictionary = {}
static var items: Dictionary = {}
static var creatures: Dictionary = {}
static var npcs: Dictionary = {}
static var spells: Dictionary = {}
static var races: Dictionary = {}
static var omens: Dictionary = {}
static var classes: Dictionary = {}
static var factions: Dictionary = {}
static var towns: Dictionary = {}
static var town_floors: Dictionary = {}
static var region: Dictionary = {}
static var outdoor_flora: Dictionary[Vector2i, Dictionary] = {}
static var has_outdoor_flora: bool = false
static var dungeons: Dictionary = {}
static var dungeon_loot: Dictionary = {}
static var surface_entrances: Dictionary[Vector2i, Array] = {}
static var quests: Dictionary = {}
static var tables: Dictionary = {}
static var dialogue: Dictionary = {}     # topic id -> topic (optional pack file)
static var dialogue_order: Array = []    # topic ids in pack order
static var journal: Dictionary = {}      # quest id -> {name, entries} (optional pack file)
static var scripts: Dictionary = {}      # script id -> rule (optional pack file)
static var scripts_order: Array = []     # script ids in pack order
static var race_ids: Array = []
static var omen_ids: Array = []
static var class_ids: Array = []

static func load_pack(dir: String = "res://content/saltreach") -> void:
	Rules.load_rules()
	pack_dir = dir
	meta = Rules.read_json(dir + "/meta.json")
	effects = _index(dir + "/effects.json")
	items = _index(dir + "/items.json")
	creatures = _index(dir + "/creatures.json")
	npcs = _index(dir + "/npcs.json")
	var roster_file: String = dir + "/resident_rosters.json"
	if FileAccess.file_exists(roster_file):
		_load_resident_rosters(Rules.read_json(roster_file))
	spells = _index(dir + "/spells.json")
	races = _index(dir + "/races.json")
	omens = _index(dir + "/omens.json")
	classes = _index(dir + "/classes.json")
	factions = _index(dir + "/factions.json")
	towns = _index(dir + "/towns.json")
	var floor_file: String = dir + "/town_floors.json"
	town_floors = _index(floor_file) if FileAccess.file_exists(floor_file) else {}
	region = Rules.read_json(dir + "/region.json") if FileAccess.file_exists(dir + "/region.json") else {}
	if region.has("tiles"):
		# Older packs use a double quote for farmland.
		var rows: Array = region["tiles"]
		for y: int in rows.size():
			var row: String = rows[y]
			rows[y] = row.replace("\"", ".")
	dungeons = _index(dir + "/dungeons.json")
	var loot_file: String = dir + "/dungeon_loot.json"
	dungeon_loot = Rules.read_json(loot_file) if FileAccess.file_exists(loot_file) else {}
	surface_entrances.clear()
	var entrance_file: String = dir + "/entrances.json"
	if FileAccess.file_exists(entrance_file):
		for site: Dictionary in Rules.read_json(entrance_file):
			if site.has("deferred"):
				continue
			var chunk: Vector2i = WorldGen.site_chunk(site)
			if not surface_entrances.has(chunk):
				surface_entrances[chunk] = []
			surface_entrances[chunk].append(site)
	quests = _index(dir + "/quests.json")
	tables = Rules.read_json(dir + "/tables.json")
	outdoor_flora.clear()
	var flora_file: String = dir + "/outdoor_flora.json"
	has_outdoor_flora = FileAccess.file_exists(flora_file)
	if has_outdoor_flora:
		for cell: Dictionary in Rules.read_json(flora_file):
			outdoor_flora[WorldGen.coords(cell["at"])] = cell["plants"]
	dialogue = {}
	dialogue_order = []
	journal = {}
	if FileAccess.file_exists(dir + "/dialogue.json"):
		set_dialogue(Rules.read_json(dir + "/dialogue.json"))
	if FileAccess.file_exists(dir + "/journal.json"):
		journal = _index(dir + "/journal.json")
	set_scripts(Rules.read_json(dir + "/scripts.json") if FileAccess.file_exists(dir + "/scripts.json") else [])
	race_ids = _ids(dir + "/races.json")
	omen_ids = _ids(dir + "/omens.json")
	class_ids = _ids(dir + "/classes.json")
	for id: String in spells:
		finalize_spell(spells[id])

static func _load_resident_rosters(data: Dictionary) -> void:
	var templates: Dictionary = npcs.duplicate()
	for id: String in data.get("profiles", {}):
		var profile: Dictionary = data["profiles"][id]
		var base: Dictionary = templates.get(profile.get("base", ""), {}).duplicate()
		base.merge(profile, true)
		templates[id] = base
	for resident: Dictionary in data["residents"]:
		var npc: Dictionary = templates[resident["profile"]].duplicate()
		if npc.get("id") != resident["id"] or npc.get("name") != resident["name"]:
			npc.erase("greet")
			npc.erase("topics")
		npc["id"] = resident["id"]
		npc["name"] = resident["name"]
		npc["job"] = resident["job"]
		npcs[npc["id"]] = npc

static func is_retired_story_id(id: String) -> bool:
	for prefix: String in DB.meta.get("retired_story_prefixes", []):
		if id.begins_with(prefix):
			return true
	return false

static func is_retired_actor(id: String) -> bool:
	return id in DB.meta.get("retired_npcs", []) or id in DB.meta.get("retired_creatures", [])

static func travel_services(origin: String) -> Array:
	var entry: Variant = region.get("guides", {}).get(origin, [])
	return entry if entry is Array else [entry]

static func dungeon_is_open(id: String) -> bool:
	return meta.get("dungeons_open", true) or id in meta.get("open_dungeons", [])

## Installs a list of dialogue topics, keeping their order.
static func set_dialogue(topics: Array) -> void:
	dialogue = {}
	dialogue_order = []
	for t: Dictionary in topics:
		dialogue[t["id"]] = t
		dialogue_order.append(t["id"])

static func set_scripts(rules: Array) -> void:
	scripts = {}
	scripts_order = []
	for s: Dictionary in rules:
		scripts[s["id"]] = s
		scripts_order.append(s["id"])

static func _index(path: String) -> Dictionary:
	var out: Dictionary = {}
	var arr: Array = Rules.read_json(path)
	for e: Dictionary in arr:
		out[e["id"]] = e
	return out

static func _ids(path: String) -> Array:
	var out: Array = []
	var arr: Array = Rules.read_json(path)
	for e: Dictionary in arr:
		out.append(e["id"])
	return out

## Normalise one spell effect entry and return its magicka cost.
static func spell_effect_cost(e: Dictionary) -> float:
	var ed: Dictionary = effects[e["eff"]]
	var mn: float = float(e.get("min", e.get("mag", 1)))
	var mx: float = float(e.get("max", e.get("mag", mn)))
	return Rules.effect_cost(float(ed["cost"]), mn, mx, float(e.get("dur", 1)), float(e.get("area", 0)),
		str(e.get("range", "self")) == "target", not ed.get("no_mag", false), not ed.get("no_dur", false))

## Fills in cost and school (school of the costliest effect) if absent.
static func finalize_spell(sp: Dictionary) -> void:
	var total: float = 0.0
	var best: float = -1.0
	var school: String = "restoration"
	for e: Dictionary in sp["effects"]:
		var cst: float = spell_effect_cost(e)
		total += cst
		if cst > best:
			best = cst
			school = effects[e["eff"]]["school"]
	if not sp.has("cost"):
		sp["cost"] = maxi(1, roundi(total))
	sp["school"] = school

static func effect_label(e: Dictionary) -> String:
	var ed: Dictionary = effects[e["eff"]]
	var s: String = ed["name"]
	var arg: String = e.get("arg", "")
	if arg != "":
		if Rules.ATTR_NAMES.has(arg):
			s += " " + Rules.ATTR_NAMES[arg]
		elif Rules.SKILLS.has(arg):
			s += " " + Rules.SKILLS[arg]["name"]
		elif creatures.has(arg):
			s += " " + creatures[arg]["name"]
		elif items.has(arg):
			var item_name: String = items[arg]["name"]
			if e["eff"] in ["bound_weapon", "bound_item"] and item_name.begins_with("Bound "):
				s = item_name
			else:
				s += " " + item_name
	if not ed.get("no_mag", false):
		var mn: float = float(e.get("min", e.get("mag", 1)))
		var mx: float = float(e.get("max", e.get("mag", mn)))
		s += " %d" % int(mn) if mn == mx else " %d-%d" % [int(mn), int(mx)]
	if not ed.get("no_dur", false) and float(e.get("dur", 1)) > 1:
		s += " for %ds" % int(e.get("dur", 1))
	if e.has("range") and e["range"] != "self":
		s += " on " + str(e["range"])
	if float(e.get("area", 0)) > 0:
		s += " (%d ft)" % int(e["area"])
	return s
