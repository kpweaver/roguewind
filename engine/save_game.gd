class_name SaveGame
extends RefCounted
## JSON persistence. Permadeath: the save is deleted on load and on death.

const PATH: String = "user://save.json"

static func to_dict(g: Game) -> Dictionary:
	var ms: Dictionary = {}
	for mid: String in g.maps:
		ms[mid] = (g.maps[mid] as GameMap).to_dict()
	var customs: Dictionary = {}
	for sid: String in DB.spells:
		if DB.spells[sid].get("custom", false):
			customs[sid] = DB.spells[sid]
	return {"version": 1, "seed": g.seed_value, "rng": str(g.rng.get_state()), "now": g.now, "next_pulse": g.next_pulse,
		"next_id": g.next_id, "quests": g.quests, "kills": g.kills, "anchor": g.anchor, "custom_n": g.custom_n,
		"region_layout": DB.region.get("layout_version", 1), "discovered_towns": g.discovered_towns,
		"roster_version": DB.region.get("roster_version", 0),
		"map": g.map.id, "maps": ms, "player": g.player.to_dict(), "log": g.log.slice(maxi(0, g.log.size() - 40)),
		"spells": customs, "journal": g.journal, "journal_log": g.journal_log, "journal_seen": g.journal_seen,
		"journal_done": g.journal_done, "topics": g.topics, "globals": g.globals,
		"timers": g.timers, "script_state": g.script_state, "disabled": g.disabled, "stash": g.stash, "area_key": g.area_key}

static func from_dict(o: Dictionary) -> Game:
	for sid: String in o.get("spells", {}):
		DB.spells[sid] = o["spells"][sid]
	var g := Game.new()
	g.seed_value = int(o["seed"])
	g.rng = Rng.new(g.seed_value)
	g.rng.set_state(int(str(o["rng"])))
	g.now = int(o["now"])
	g.next_pulse = int(o["next_pulse"])
	g.next_id = int(o["next_id"])
	g.quests = o["quests"]
	g.kills = o["kills"]
	g.discovered_towns = o.get("discovered_towns", {DB.meta["start_town"]: true})
	g.anchor = o["anchor"]
	g.custom_n = int(o["custom_n"])
	g.journal = o.get("journal", {})
	g.journal_log = o.get("journal_log", [])
	g.journal_seen = o.get("journal_seen", {})
	g.journal_done = o.get("journal_done", {})
	g.topics = o.get("topics", {})
	g.globals = o.get("globals", {})
	g.timers = o.get("timers", {})
	g.script_state = o.get("script_state", {})
	g.disabled = o.get("disabled", {})
	g.stash = o.get("stash", {})
	g.area_key = o.get("area_key", "")
	_remove_retired_state(g)
	var moved_maps: Dictionary = _moved_town_maps(o)
	for mid: String in o["maps"]:
		var loaded: GameMap = GameMap.from_dict(o["maps"][mid])
		loaded.id = moved_maps.get(mid, mid)
		for feature: Dictionary in loaded.features.values():
			var to: String = feature.get("to", "")
			if moved_maps.has(to):
				feature["to"] = moved_maps[to]
		g.maps[loaded.id] = loaded
		if loaded.kind == "local" and loaded.explored.has(1):
			var at: Vector2i = WorldGen.region_for_chunk(WorldGen.local_coords(loaded.id))
			var location: String = WorldGen.regional_map_location(at)
			if location == "" and not o.has("discovered_towns"):
				location = WorldGen.regional_town(at)
			if location != "":
				g.discovered_towns[location] = true
		if not o.has("discovered_towns") and loaded.explored.has(1):
			for label: Dictionary in loaded.labels:
				if DB.towns.has(label.get("town", "")):
					g.discovered_towns[label["town"]] = true
	var current_map: String = o["map"]
	g.map = g.maps[moved_maps.get(current_map, current_map)]
	var anchor_map: String = g.anchor.get("map", "")
	if moved_maps.has(anchor_map):
		g.anchor["map"] = moved_maps[anchor_map]
	for entries: Array in g.stash.values():
		for entry: Dictionary in entries:
			var stash_map: String = entry["map"]
			entry["map"] = moved_maps.get(stash_map, stash_map)
	g.player = Actor.from_dict(o["player"])
	g.map.actors.append(g.player)
	var prior_roster: int = int(o.get("roster_version", 0))
	var upgrade_roster: bool = prior_roster < int(DB.region.get("roster_version", 0))
	for loaded: GameMap in g.maps.values():
		if loaded.kind == "local" and WorldGen.local_elevation(loaded.id) == 0:
			var chunk: Vector2i = WorldGen.local_coords(loaded.id)
			var rebuilt: bool = WorldGen.upgrade_local_settlement(g, loaded, chunk, prior_roster)
			var wet: bool = upgrade_roster and prior_roster < 2 and not rebuilt and WorldGen.refresh_river(loaded, chunk)
			var raised: bool = WorldGen.ensure_lower_elevation(loaded, chunk)
			if (rebuilt or wet or raised) and g.anchor.get("map") == loaded.id \
					and not loaded.walkable(int(g.anchor["x"]), int(g.anchor["y"])):
				var near: Vector2i = loaded.free_near(int(g.anchor["x"]), int(g.anchor["y"]), maxi(loaded.w, loaded.h))
				g.anchor["x"] = near.x
				g.anchor["y"] = near.y
			WorldGen.ensure_town_stairs(loaded)
			WorldGen.ensure_dungeon_entrances(loaded, chunk)
			WorldGen.refresh_local_site_names(loaded, chunk)
		elif loaded.kind == "local" and WorldGen.local_elevation(loaded.id) == 1:
			WorldGen.refresh_upper_ramps(loaded, WorldGen.local_coords(loaded.id))
		elif DB.town_floors.has(loaded.id):
			WorldGen.ensure_town_stairs(loaded)
		elif loaded.depth > 0:
			_restore_dungeon_site(loaded)
			if upgrade_roster:
				var dungeon: Dictionary = DB.dungeons.get(loaded.id.get_slice(":", 0), {})
				WorldGen.populate_dungeon_residents(g, loaded, dungeon)
		if upgrade_roster and (loaded.kind != "local" or WorldGen.local_elevation(loaded.id) == 0):
			WorldGen.upgrade_town_roster(g, loaded, prior_roster)
		loaded.actors.assign(loaded.actors.filter(func(actor: Actor) -> bool:
			return actor.is_player or not DB.is_retired_actor(actor.def_id)))
	if upgrade_roster:
		WorldGen.relocate_old_town_contacts(g, prior_roster)
	var retired_terms: Array = DB.meta.get("retired_log_terms", [])
	g.log = o["log"].filter(func(entry: Array) -> bool:
		return not retired_terms.any(func(term: String) -> bool: return str(entry[0]).to_lower().contains(term)))
	_restore_coast_position(g)
	g._discover_settlement()
	g.update_fov()
	return g

static func _remove_retired_state(g: Game) -> void:
	for state: Dictionary in [g.journal, g.journal_seen, g.journal_done, g.topics, g.globals, g.timers, g.script_state]:
		for key: String in state.keys():
			if DB.is_retired_story_id(key):
				state.erase(key)
	g.journal_log = g.journal_log.filter(func(entry: Dictionary) -> bool:
		return not DB.is_retired_story_id(entry["q"]))
	for state: Dictionary in [g.disabled, g.stash, g.kills]:
		for key: String in state.keys():
			if DB.is_retired_actor(key):
				state.erase(key)

static func _restore_dungeon_site(m: GameMap) -> void:
	var id: String = m.id.get_slice(":", 0)
	if not DB.dungeons.has(id):
		return
	m.name = "%s, level %d" % [DB.dungeons[id]["name"], m.depth]
	var site: Dictionary = DB.region.get("dungeons", {}).get(id, {})
	if m.depth == 1 and not site.is_empty():
		for index: int in m.features:
			if m.tiles[index] == GameMap.T.UP and m.features[index].get("type") == "stairs":
				m.features[index]["to"] = WorldGen.local_id(WorldGen.site_chunk(site))

static func _restore_coast_position(g: Game) -> void:
	if g.map.kind != "local" or DB.region.is_empty():
		return
	var here: Vector2i = g.regional_position()
	if WorldGen.terrain_at(here) != "~":
		return
	# A coastline update can leave a cached chunk in open sea.
	var origin: Vector2i = WorldGen.region_origin()
	var nearest := Vector2i.ZERO
	var distance: float = INF
	var rows: Array = DB.region["tiles"]
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] == "~":
				continue
			var at: Vector2i = origin + Vector2i(x, y)
			var candidate: int = here.distance_squared_to(at)
			if candidate < distance:
				nearest = at
				distance = candidate
	if distance < INF:
		var chunk: Vector2i = nearest * WorldGen.CHUNKS_PER_TILE + WorldGen.CENTER_CHUNK
		g.travel(WorldGen.local_id(chunk), "")

static func _moved_town_maps(save_data: Dictionary) -> Dictionary:
	var remapped: Dictionary = {}
	if int(save_data.get("region_layout", 1)) >= int(DB.region.get("layout_version", 1)):
		return remapped
	for id: String in DB.region.get("legacy_town_anchors", {}):
		var site: Dictionary = DB.region["towns"][id]
		var current_chunk: Vector2i = WorldGen.site_chunk(site)
		var delta: Vector2i = WorldGen.coords(DB.region["legacy_town_anchors"][id]) - WorldGen.coords(site["at"])
		var old_id: String = WorldGen.local_id(current_chunk + delta * WorldGen.CHUNKS_PER_TILE)
		var old_map: Dictionary = save_data["maps"].get(old_id, {})
		if not old_map.get("labels", []).any(func(label: Dictionary) -> bool: return label.get("town") == id):
			continue
		var new_id: String = WorldGen.local_id(current_chunk)
		remapped[old_id] = new_id
		# Keep any previously explored wilderness at the destination accessible.
		if save_data["maps"].has(new_id):
			remapped[new_id] = old_id
	return remapped

static func save(g: Game, path: String = PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(g)))
	return true

static func exists(path: String = PATH) -> bool:
	return FileAccess.file_exists(path)

static func load_game(path: String = PATH) -> Game:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var o: Variant = JSON.parse_string(f.get_as_text())
	if o == null:
		return null
	return from_dict(o)

static func delete(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
