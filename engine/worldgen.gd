class_name WorldGen
extends RefCounted
## Seeded procedural generation: the overworld (with handcrafted settlements
## stamped from data) and dungeon interiors.

const T := GameMap.T
const OW_W: int = 144
const OW_H: int = 90
const UPPER_MAP: String = "overworld:upper"
const NATURAL: Array = [T.GRASS, T.TREE, T.SWAMP, T.REEDS, T.ASH, T.ROCK, T.SAND, T.SNOW, T.FIELD]
const CHUNKS_PER_TILE: int = 3
const AUTHORING_SIZE := Vector2i(56, 38)
const CHUNK_SIZE := Vector2i(80, 54)
const CENTER_CHUNK := Vector2i(1, 1)
const TRAILHEAD := CHUNK_SIZE / 2
const TOWN_TERRAIN: Dictionary = {
	"grass": T.GRASS, "road": T.ROAD, "sand": T.SAND, "swamp": T.SWAMP,
	"reeds": T.REEDS, "water": T.WATER, "tree": T.TREE, "bridge": T.BRIDGE,
}
const LANDMARK_GROUND: Dictionary = {"water": T.WATER, "reeds": T.REEDS, "rock": T.ROCK, "sand": T.SAND,
	"bridge": T.BRIDGE, "deep": T.DEEP}
const REGIONAL_TERRAIN: Dictionary = {
	"~": ["Open sea", "355e80", 0, 0, 0],
	":": ["Tidal flats", "7db8a9", 70, 24, 16],
	"=": ["Road", "d4b683", 35, 12, 6],
	".": ["Grassland", "83b568", 50, 17, 13],
	"f": ["Forest", "488f57", 65, 22, 22],
	"s": ["Marsh", "8b9857", 75, 26, 25],
	"&": ["Deep forest", "61ab73", 65, 22, 22],
	"%": ["Marsh", "a4ad5b", 75, 26, 25],
	";": ["Dry scrub", "be9262", 55, 19, 17],
	"n": ["Rocky hills", "b7a47d", 70, 24, 20],
	",": ["Ashland", "b3a5a2", 65, 23, 22],
	"^": ["Highlands", "b48875", 85, 28, 27],
	"#": ["Lava fields", "d57862", 90, 30, 30],
	"O": ["Volcanic crater", "d56d56", 95, 32, 32],
	"*": ["Snowfields", "c6e5f4", 80, 27, 18],
	"Y": ["Boreal pine", "77b4ab", 75, 25, 20],
}

static func region_origin() -> Vector2i:
	return coords(DB.region.get("origin", [0, 0]))

static func terrain_at(at: Vector2i) -> String:
	var rows: Array = DB.region.get("tiles", [])
	var pixel: Vector2i = at - region_origin()
	if pixel.y < 0 or pixel.y >= rows.size():
		return "~"
	var row: String = rows[pixel.y]
	return row[pixel.x] if pixel.x >= 0 and pixel.x < row.length() else "~"

static func travel_terrain_at(at: Vector2i) -> String:
	var terrain: String = terrain_at(at)
	if terrain != "~":
		for road: Array in DB.region.get("roads", []):
			if coords(road) == at:
				return "="
	return terrain

static func coords(raw: Array) -> Vector2i:
	return Vector2i(int(raw[0]), int(raw[1]))

static func local_id(chunk: Vector2i, z: int = 0) -> String:
	var base: String = "local:%d:%d" % [chunk.x, chunk.y]
	return base if z == 0 else "%s:%d" % [base, z]

static func local_elevation(id: String) -> int:
	return int(id.get_slice(":", 3))

static func local_coords(id: String) -> Vector2i:
	var parts: PackedStringArray = id.split(":")
	return Vector2i(int(parts[1]), int(parts[2]))

static func has_local_chunk(chunk: Vector2i) -> bool:
	return terrain_at(region_for_chunk(chunk)) != "~"

static func region_for_chunk(chunk: Vector2i) -> Vector2i:
	return Vector2i(floori(float(chunk.x) / CHUNKS_PER_TILE), floori(float(chunk.y) / CHUNKS_PER_TILE))

static func trail_edge(direction: Vector2i, size: Vector2i) -> Vector2i:
	var center: Vector2i = size / 2
	if direction.x != 0:
		return Vector2i(0 if direction.x < 0 else size.x - 1, center.y)
	return Vector2i(center.x, 0 if direction.y < 0 else size.y - 1)

static func authored_tile(pos: Vector2i, size: Vector2i = CHUNK_SIZE) -> Vector2i:
	return pos + (size - AUTHORING_SIZE) / 2

static func site_chunk(site: Dictionary) -> Vector2i:
	return coords(site["at"]) * CHUNKS_PER_TILE + coords(site.get("slot", [1, 1]))

static func local_road_exits(chunk: Vector2i) -> Array[Vector2i]:
	var exits: Array[Vector2i] = []
	for waypoints: Array in DB.region.get("local_roads", []):
		for i: int in range(1, waypoints.size()):
			var start: Vector2i = coords(waypoints[i - 1]) * CHUNKS_PER_TILE + CENTER_CHUNK
			var finish: Vector2i = coords(waypoints[i]) * CHUNKS_PER_TILE + CENTER_CHUNK
			var span: Vector2i = finish - start
			var direction: Vector2i = span.sign()
			var offset: Vector2i = chunk - start
			var distance: int = offset.x * direction.x + offset.y * direction.y
			var length: int = absi(span.x) + absi(span.y)
			if distance < 0 or distance > length or start + direction * distance != chunk:
				continue
			if distance > 0 and not exits.has(-direction):
				exits.append(-direction)
			if distance < length and not exits.has(direction):
				exits.append(direction)
	return exits

static func town_cells(site: Dictionary, markers_only: bool = false) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [coords(site["at"])]
	for district: Dictionary in site.get("districts", []):
		if markers_only and not district.get("map_marker", true):
			continue
		cells.append(coords(district["at"]))
	return cells

static func regional_town(at: Vector2i) -> String:
	return _regional_site_at(DB.region.get("towns", {}), at)

static func regional_map_location(at: Vector2i) -> String:
	return _regional_site_at(DB.region.get("map_locations", {}), at)

static func _regional_site_at(sites: Dictionary, at: Vector2i) -> String:
	for id: String in sites:
		if town_cells(sites[id]).has(at):
			return id
	return ""

static func town_layout(id: String, size: Vector2i = CHUNK_SIZE) -> Dictionary:
	return _settlement_layout(id, DB.region.get("towns", {}).get(id, {}), size)

static func _settlement_layout(id: String, site: Dictionary, size: Vector2i) -> Dictionary:
	var core: Dictionary = DB.towns[id]
	var town: Dictionary = core["districts"][site["layout"]].duplicate() if site.has("layout") else core.duplicate()
	if site.has("layout"):
		town["id"] = id
		town["name"] = site["name"]
	if site.has("offset"):
		var offset: Vector2i = authored_tile(coords(site["offset"]), size)
		town["x"] = offset.x
		town["y"] = offset.y
	return town

static func _local_settlement_site(town_site: Dictionary, chunk: Vector2i) -> Dictionary:
	if not town_site.is_empty() and chunk == site_chunk(town_site):
		return town_site
	for district: Dictionary in town_site.get("districts", []):
		if chunk == site_chunk(district):
			return district
	return {}

static func make_local(g: Game, chunk: Vector2i) -> GameMap:
	var at: Vector2i = region_for_chunk(chunk)
	var terrain: String = terrain_at(at)
	var m := GameMap.new()
	m.id = local_id(chunk)
	m.name = REGIONAL_TERRAIN[terrain][0]
	m.kind = "local"
	var settlement: String = regional_town(at)
	var town_site: Dictionary = DB.region.get("towns", {}).get(settlement, {})
	var site: Dictionary = _local_settlement_site(town_site, chunk)
	# Keep generation independent of play order and the active simulation RNG.
	var play_rng: Rng = g.rng
	var chunk_seed: int = (chunk.x * 73856093) ^ (chunk.y * 19349663)
	g.rng = Rng.new(chunk_seed)
	var fill: int = {
		"s": T.SWAMP, "%": T.SWAMP, ":": T.SAND, ";": T.SAND,
		",": T.ASH, "^": T.ASH, "#": T.ASH, "O": T.ASH, "*": T.SNOW, "Y": T.SNOW,
	}.get(terrain, T.GRASS)
	m.setup(CHUNK_SIZE.x, CHUNK_SIZE.y, fill)
	var noise := FastNoiseLite.new()
	noise.seed = 67013
	noise.frequency = 0.12
	var terrain_origin: Vector2i = chunk * CHUNK_SIZE
	for y: int in m.h:
		for x: int in m.w:
			var n: float = noise.get_noise_2d(terrain_origin.x + x, terrain_origin.y + y)
			var tile: int = fill
			match terrain:
				"s", "%":
					tile = T.WATER if n < -0.25 else (T.REEDS if n > 0.28 else fill)
				"f", "&":
					tile = T.TREE if n > 0.0 else fill
				":":
					tile = T.WATER if n < -0.08 else fill
				";":
					tile = T.GRASS if n > 0.14 else fill
				"n":
					tile = T.ROCK if n > 0.12 else fill
				"*":
					tile = T.ROCK if n > 0.38 else fill
				"Y":
					tile = T.TREE if n > 0.0 else fill
				"^":
					tile = T.ROCK if n > 0.21 else fill
				"#":
					tile = T.ROCK if n > 0.1 else (T.LAVA if n < -0.44 else fill)
				"O":
					tile = T.LAVA if n < -0.32 else (T.ROCK if n > 0.21 else fill)
				_:
					tile = T.TREE if n > 0.34 and fill == T.GRASS else fill
			m.set_t(x, y, tile)
	var landmarks: Array[Dictionary] = []
	for landmark: Dictionary in DB.region.get("landmarks", []):
		if chunk != site_chunk(landmark):
			continue
		landmarks.append(landmark)
		_paint_ground(m, landmark.get("ground", []))
	var town: Dictionary = _settlement_layout(settlement, site, CHUNK_SIZE) if site.has("offset") else {}
	if not town.is_empty():
		m.name = town["name"]
		_paint_ground(m, site.get("ground", []))
		_stamp_town(g, m, town, false)
	_paint_rivers(m, chunk)
	_lay_local_roads(m, chunk, town)
	ensure_lower_elevation(m, chunk)
	ensure_town_stairs(m)
	ensure_dungeon_entrances(m, chunk)
	if not site.is_empty() and town.is_empty():
		m.name = site["name"]
		m.labels.append({"x": 0, "y": 0, "w": m.w, "h": m.h, "name": m.name, "town": settlement})
		var town_name: String = DB.towns[settlement]["name"]
		m.features[m.idx(TRAILHEAD.x, TRAILHEAD.y)] = {
			"type": "marker", "name": m.name, "text": town_name if m.name == town_name else "%s · %s" % [town_name, m.name]}
	elif not town.is_empty() and site == town_site:
		_place_wayshrine(m, settlement)
	for landmark: Dictionary in landmarks:
		_place_landmark(g, m, landmark)
	if not town.is_empty():
		_populate_town(g, m, town, {})
	var plant_rng := Rng.new(chunk_seed ^ 63247)
	if DB.has_outdoor_flora:
		_seed_local_flora(plant_rng, m, chunk, at)
	elif site.is_empty():
		_populate_plants(plant_rng, m, terrain)
	if site.is_empty():
		g.rng = Rng.new(chunk_seed ^ g.seed_value)
		_populate_local(g, m, terrain, at)
	g.rng = play_rng
	return m

static func elevation_site(chunk: Vector2i) -> Dictionary:
	for site: Dictionary in DB.region.get("elevation", []):
		if site_chunk(site) == chunk:
			return site
	return {}

static func make_upper_ledge(chunk: Vector2i) -> GameMap:
	var m := GameMap.new()
	m.id = local_id(chunk, 1)
	m.name = "Upper ledge"
	m.kind = "local"
	m.setup(CHUNK_SIZE.x, CHUNK_SIZE.y, T.VOID)
	var site: Dictionary = elevation_site(chunk)
	var origin: Vector2i = authored_tile(coords(site["offset"]))
	var rows: Array = site["ledge"]
	var terrain: Dictionary = {".": T.GRASS, ",": T.TRAIL, "^": T.ROCK}
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != " ":
				m.set_t(origin.x + x, origin.y + y, terrain[row[x]])
	_place_ramps(m, chunk, site, false)
	return m

static func refresh_upper_ramps(m: GameMap, chunk: Vector2i) -> void:
	var site: Dictionary = elevation_site(chunk)
	if not site.is_empty():
		_place_ramps(m, chunk, site, false)

## Retrofit the cliff into cached surface maps and keep anything it displaces reachable.
static func ensure_lower_elevation(m: GameMap, chunk: Vector2i) -> bool:
	var site: Dictionary = elevation_site(chunk)
	if site.is_empty():
		return false
	var size := Vector2i(m.w, m.h)
	var covered: Dictionary[int, bool] = {}
	for link: Dictionary in site["ramps"]:
		var foot: Vector2i = authored_tile(coords(link["lower"]), size)
		if m.feature_at(foot.x, foot.y).get("type") != "ramp":
			covered[m.idx(foot.x, foot.y)] = true
	if covered.is_empty():
		return false
	var old_tiles: PackedByteArray = m.tiles.duplicate()
	var origin: Vector2i = authored_tile(coords(site["offset"]), size)
	var rows: Array = site["ledge"]
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != " ":
				covered[m.idx(origin.x + x, origin.y + y)] = true
	for index: int in covered:
		m.tiles[index] = T.ROCK
	_relocate_hillside_contents(m, covered, old_tiles)
	_place_ramps(m, chunk, site, true)
	return true

static func _relocate_hillside_contents(m: GameMap, covered: Dictionary, old_tiles: PackedByteArray) -> void:
	var radius: int = maxi(m.w, m.h)
	for index: int in m.features.keys():
		if not covered.has(index):
			continue
		var pos := Vector2i(index % m.w, index / m.w)
		var near: Vector2i = _free_spot_near(m, pos, radius)
		if near.x < 0:
			continue
		var feature: Dictionary = m.features[index]
		m.features[m.idx(near.x, near.y)] = feature
		m.features.erase(index)
		if old_tiles[index] in [T.DOWN, T.UP]:
			m.set_t(near.x, near.y, old_tiles[index])
	for index: int in m.items.keys():
		if not covered.has(index):
			continue
		var near: Vector2i = m.free_near(index % m.w, index / m.w, radius)
		if near.x < 0:
			continue
		for item: Item in m.items[index]:
			m.add_item(near.x, near.y, item)
		m.items.erase(index)
	for actor: Actor in m.actors:
		if covered.has(m.idx(actor.x, actor.y)):
			var near: Vector2i = m.free_near(actor.x, actor.y, radius)
			actor.x = near.x
			actor.y = near.y
		if covered.has(m.idx(actor.home.x, actor.home.y)):
			actor.home = Vector2i(actor.x, actor.y)

static func _place_ramps(m: GameMap, chunk: Vector2i, site: Dictionary, up: bool) -> void:
	for link: Dictionary in site["ramps"]:
		var here: Vector2i = coords(link["lower"] if up else link["upper"])
		var destination: Array = link["upper"] if up else link["lower"]
		var step: Vector2i = coords(destination) - here
		var pos: Vector2i = authored_tile(here, Vector2i(m.w, m.h))
		m.set_t(pos.x, pos.y, T.RAMP_UP if up else T.RAMP_DOWN)
		m.features[m.idx(pos.x, pos.y)] = {"type": "ramp", "to": local_id(chunk, 1 if up else 0),
			"landing": destination, "step": [step.x, step.y], "name": "uphill ramp" if up else "downhill ramp"}

static func make_town_floor(g: Game, floor_def: Dictionary) -> GameMap:
	var m := GameMap.new()
	m.id = floor_def["id"]
	m.name = floor_def["name"]
	m.kind = "interior"
	var plan: Array = floor_def["plan"]
	m.setup(plan[0].length(), plan.size(), T.VOID)
	_stamp_town_floor(m, floor_def, Vector2i.ZERO)
	ensure_town_stairs(m)
	var play_rng: Rng = g.rng
	g.rng = Rng.new(m.id.hash())
	_populate_town_floor(g, m, floor_def, {})
	g.rng = play_rng
	return m

static func _stamp_town_floor(m: GameMap, floor_def: Dictionary, origin: Vector2i) -> void:
	var plan: Array = floor_def["plan"]
	var terrain: Dictionary = {"#": T.WALL, ".": T.PLANK, "+": T.DOOR, " ": T.VOID}
	for y: int in plan.size():
		for x: int in plan[y].length():
			m.set_t(origin.x + x, origin.y + y, terrain[plan[y][x]])
	_place_fixtures(m, origin, floor_def.get("fixtures", []))

## Older saves can have same-coordinate stairs in the original overworld.
static func make_upper_overworld(g: Game) -> GameMap:
	var m := GameMap.new()
	m.id = UPPER_MAP
	m.name = "Upper floors"
	m.kind = "overworld"
	m.setup(OW_W, OW_H, T.VOID)
	var play_rng: Rng = g.rng
	g.rng = Rng.new(m.id.hash())
	for floor_def: Dictionary in DB.town_floors.values():
		if not floor_def.has("legacy_origin"):
			continue
		var origin: Vector2i = coords(floor_def["legacy_origin"])
		_stamp_town_floor(m, floor_def, origin)
		var plan: Array = floor_def["plan"]
		m.labels.append({"x": origin.x, "y": origin.y, "w": plan[0].length(), "h": plan.size(),
			"name": floor_def["name"], "town": floor_def["town"]})
		var landing: Vector2i = origin + coords(floor_def["landing"])
		_place_town_stair(m, landing, "overworld", false)
		m.features[m.idx(landing.x, landing.y)]["same_xy"] = true
		_populate_town_floor(g, m, floor_def, {}, origin)
	g.rng = play_rng
	return m

static func _populate_town_floor(g: Game, m: GameMap, floor_def: Dictionary, existing: Dictionary, origin: Vector2i = Vector2i.ZERO) -> void:
	for post: Dictionary in floor_def.get("posts", []):
		if _has_saved_resident(existing, post["npc"]):
			continue
		var pos: Vector2i = origin + coords(post["at"])
		pos = _resident_spot(m, Rect2i(pos - Vector2i(2, 2), Vector2i(5, 5)), pos, false)
		if pos.x >= 0:
			g.spawn("npc:" + str(post["npc"]), m, pos.x, pos.y)

## Upgrade populated maps while retaining the actor state of the prior service slots.
static func upgrade_town_roster(g: Game, m: GameMap, saved_roster: int) -> void:
	var layout: Dictionary = DB.town_floors.get(m.id, {})
	var town: String = layout.get("town", "")
	if m.kind == "local":
		var chunk: Vector2i = local_coords(m.id)
		town = regional_town(region_for_chunk(chunk))
		var site: Dictionary = _local_settlement_site(DB.region.get("towns", {}).get(town, {}), chunk)
		if not site.has("offset"):
			return
		layout = _settlement_layout(town, site, Vector2i(m.w, m.h))
		var bounds: Dictionary = _town_room(m, town, layout["name"])
		if bounds.is_empty() or int(bounds["w"]) == m.w:
			return
		for field: String in ["x", "y", "w", "h"]:
			layout[field] = bounds[field]
	elif layout.is_empty():
		return
	var town_site: Dictionary = DB.region.get("towns", {}).get(town, {})
	if saved_roster >= int(town_site.get("roster_version", 0)):
		return
	var existing: Dictionary = {}
	for actor: Actor in m.actors:
		existing[actor.def_id] = int(existing.get(actor.def_id, 0)) + 1
	var aliases: Dictionary = layout.get("legacy_residents", {}).duplicate(true)
	for actor: Actor in m.actors:
		if actor.kind != "npc":
			continue
		var options: Array = aliases.get(actor.def_id, [])
		while not options.is_empty():
			var replacement: String = options.pop_front()
			if existing.has(replacement):
				continue
			actor.def_id = replacement
			actor.d = DB.npcs[replacement]
			existing[replacement] = 1
			break
		if actor.d.has("job"):
			actor.name = actor.d["name"]
	var play_rng: Rng = g.rng
	g.rng = Rng.new(m.id.hash())
	if m.kind == "local":
		_stamp_town_patches(m, layout, false)
		_place_town_fixtures(m, layout)
		_populate_town(g, m, layout, existing, town_site.get("roster_additions", []))
	else:
		_populate_town_floor(g, m, layout, existing)
	g.rng = play_rng

static func relocate_old_town_contacts(g: Game, saved_roster: int) -> void:
	for site: Dictionary in DB.region.get("towns", {}).values():
		if saved_roster >= int(site.get("rebuild_before_roster", 0)):
			continue
		var main: GameMap = g.maps.get(local_id(site_chunk(site)))
		if main == null:
			continue
		for old: Actor in main.actors.duplicate():
			var district: String = site.get("relocate_npcs", {}).get(old.def_id, "")
			if district == "":
				continue
			for area: Dictionary in site["districts"]:
				if area.get("layout") != district:
					continue
				var destination: GameMap = g.get_map(local_id(site_chunk(area)))
				for fresh: Actor in destination.actors:
					if fresh.def_id != old.def_id:
						continue
					old.x = fresh.x
					old.y = fresh.y
					old.home = fresh.home
					main.actors.erase(old)
					destination.actors.erase(fresh)
					destination.actors.append(old)
					break
				break

static func ensure_town_stairs(m: GameMap) -> void:
	if DB.town_floors.has(m.id):
		var current: Dictionary = DB.town_floors[m.id]
		var parent_id: String = _town_floor_parent(current)
		var parent_z: int = int(DB.town_floors.get(parent_id, {}).get("z", 0))
		_place_town_stair(m, coords(current["landing"]), parent_id, parent_z > int(current["z"]))
	for next: Dictionary in DB.town_floors.values():
		if _town_floor_parent(next) != m.id:
			continue
		var link: Dictionary = next["from"]
		var pos: Vector2i = coords(link["at"])
		if not link.has("floor"):
			var room: Dictionary = {}
			for label: Dictionary in m.labels:
				if label.get("town") == next["town"] and label["name"] == link["building"]:
					room = label
					break
				if label.get("town") == next["town"] and label["name"] == link.get("former_building"):
					room = label
			if room.is_empty():
				continue
			pos += Vector2i(int(room["x"]), int(room["y"]))
		var current_z: int = int(DB.town_floors.get(m.id, {}).get("z", 0))
		_place_town_stair(m, pos, next["id"], int(next["z"]) > current_z)

static func _town_floor_parent(floor_def: Dictionary) -> String:
	if floor_def["from"].has("floor"):
		return floor_def["from"]["floor"]
	if DB.region.is_empty():
		return "overworld"
	return local_id(site_chunk(DB.region["towns"][floor_def["town"]]))

static func _place_town_stair(m: GameMap, pos: Vector2i, target: String, up: bool) -> void:
	if not m.walkable(pos.x, pos.y):
		return
	var existing: Dictionary = m.features.get(m.idx(pos.x, pos.y), {})
	if not existing.is_empty() and existing.get("to") != target:
		return
	m.set_t(pos.x, pos.y, T.UP if up else T.DOWN)
	m.features[m.idx(pos.x, pos.y)] = {"type": "stairs", "to": target, "town_floor": true,
		"name": "stairs up" if up else "stairs down"}

## Install layouts in older saves that cached a placeholder or a wilderness chunk.
static func upgrade_local_settlement(g: Game, m: GameMap, chunk: Vector2i, saved_roster: int) -> bool:
	var id: String = regional_town(region_for_chunk(chunk))
	var site: Dictionary = _local_settlement_site(DB.region.get("towns", {}).get(id, {}), chunk)
	var rebuild: bool = saved_roster < int(site.get("rebuild_before_roster", 0))
	if not rebuild and not site.get("upgrade", false):
		return false
	for label: Dictionary in m.labels:
		if not rebuild and label.get("town") == id and label["w"] < m.w:
			return false
	var size := Vector2i(m.w, m.h)
	var town: Dictionary = _settlement_layout(id, site, size)
	var center: int = m.idx(m.w / 2, m.h / 2)
	if site.has("layout") or rebuild:
		m.labels = m.labels.filter(func(label: Dictionary) -> bool: return label.get("town") != id)
		var marker: Dictionary = m.features.get(center, {})
		if marker.get("type") == "marker" and marker.get("name") == town["name"]:
			m.features.erase(center)
	var old_tiles: PackedByteArray = m.tiles.duplicate()
	var play_rng: Rng = g.rng
	g.rng = Rng.new((chunk.x * 73856093) ^ (chunk.y * 19349663))
	m.name = town["name"]
	_paint_ground(m, site.get("ground", []))
	_stamp_town(g, m, town, false)
	_paint_rivers(m, chunk)
	_lay_local_roads(m, chunk, town)
	if not rebuild:
		_populate_town(g, m, town, {})
	g.rng = play_rng
	if int(DB.region["towns"][id].get("roster_version", 0)) < 2:
		# Earlier layouts allow items to keep their original tiles when a new harbor is installed.
		for index: int in m.features.keys() + m.items.keys():
			if not GameMap.INFO[m.tiles[index]][2] or old_tiles[index] in [T.DOWN, T.UP]:
				m.tiles[index] = old_tiles[index]
	_relocate_blocked_tiles(m, old_tiles)
	if not site.has("layout"):
		_place_wayshrine(m, id)
	return true

static func _place_wayshrine(m: GameMap, town: String) -> void:
	var sanctuaries: Dictionary = DB.region.get("sanctuaries", {})
	if not sanctuaries.has(town):
		return
	var shrine: Vector2i = authored_tile(coords(sanctuaries[town]), Vector2i(m.w, m.h))
	var target: int = m.idx(shrine.x, shrine.y)
	for index: int in m.features.keys():
		if index != target and m.features[index].get("name") == "wayshrine":
			m.features.erase(index)
	m.set_t(shrine.x, shrine.y, T.ROAD)
	m.features[target] = {"type": "altar", "name": "wayshrine"}

static func refresh_river(m: GameMap, chunk: Vector2i) -> bool:
	var old: PackedByteArray = m.tiles.duplicate()
	if not _paint_rivers(m, chunk):
		return false
	_lay_local_roads(m, chunk, {})
	_relocate_blocked_tiles(m, old)
	return true

static func _relocate_blocked_tiles(m: GameMap, old: PackedByteArray) -> void:
	var covered: Dictionary[int, bool] = {}
	for index: int in old.size():
		if not GameMap.INFO[m.tiles[index]][2] and GameMap.INFO[old[index]][2]:
			covered[index] = true
	_relocate_hillside_contents(m, covered, old)

static func _paint_rivers(m: GameMap, chunk: Vector2i) -> bool:
	var painted: bool = false
	for river: Dictionary in DB.region.get("rivers", []):
		var start: Vector2i = site_chunk(river["start"])
		var finish: Vector2i = site_chunk(river["end"])
		if chunk.x != start.x or chunk.y < start.y or chunk.y > finish.y:
			continue
		var size := Vector2i(m.w, m.h)
		var center: int = authored_tile(Vector2i(int(river["channel"]), 0), size).x
		var bridge_rows: Array[int] = []
		for bridge: Dictionary in river.get("bridges", []):
			if chunk == site_chunk(bridge):
				for row: int in bridge["rows"]:
					bridge_rows.append(authored_tile(Vector2i(0, row), size).y)
		var end_y: int = m.h - 1
		if chunk.y == finish.y:
			end_y = authored_tile(Vector2i(0, int(river.get("end_row", AUTHORING_SIZE.y / 2))), size).y
		var start_y: int = m.h / 2 if chunk.y == start.y else 0
		var width: int = int(river["width"])
		for y: int in range(start_y, end_y + 1):
			# Match the bend at either side of a seam, even when the chunks have different heights.
			var along: float = (float(chunk.y) + float(y) / (m.h - 1)) * AUTHORING_SIZE.y
			var left: int = center + roundi(sin(along * 0.10) * 1.5 + sin(along * 0.053)) - width / 2
			for x: int in range(left, left + width):
				m.set_t(x, y, T.BRIDGE if bridge_rows.has(y) else T.DEEP)
		painted = true
	return painted

static func _paint_ground(m: GameMap, patches: Array) -> void:
	var size := Vector2i(m.w, m.h)
	for patch: Dictionary in patches:
		var area := Rect2i(authored_tile(coords(patch["at"]), size), coords(patch["size"]))
		match patch.get("extend"):
			"west": area = Rect2i(1, area.position.y, area.end.x - 1, area.size.y)
			"east": area.size.x = m.w - 1 - area.position.x
			"west_shore": area = Rect2i(1, 1, area.end.x - 1, m.h - 2)
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				m.set_t(x, y, LANDMARK_GROUND[patch["tile"]])

static func ensure_dungeon_entrances(m: GameMap, chunk: Vector2i) -> void:
	var sites: Dictionary = DB.region.get("dungeons", {})
	var entrances: Dictionary = {}
	for index: int in m.features:
		var feature: Dictionary = m.features[index]
		var target: String = feature.get("to", "")
		var id: String = target.get_slice(":", 0)
		if feature.get("type") == "stairs" and target == id + ":1" and DB.dungeons.has(id):
			entrances[id] = index
	for id: String in entrances:
		if sites.has(id) and chunk == site_chunk(sites[id]):
			continue
		var old_index: int = entrances[id]
		m.features.erase(old_index)
		if m.tiles[old_index] == T.DOWN:
			m.tiles[old_index] = T.ROAD
	for id: String in sites:
		if chunk != site_chunk(sites[id]):
			continue
		if entrances.has(id):
			m.features[entrances[id]]["name"] = DB.dungeons[id]["name"]
			continue
		var center := Vector2i(m.w / 2, m.h / 2)
		var gate: Vector2i = center + Vector2i(4, -4)
		if m.features.has(m.idx(gate.x, gate.y)) or m.actor_at(gate.x, gate.y) != null:
			gate = _free_spot_near(m, gate, 4)
		if gate.x >= 0:
			_road(m, center, gate, T.TRAIL)
			m.set_t(gate.x, gate.y, T.DOWN)
			m.features[m.idx(gate.x, gate.y)] = {"type": "stairs", "to": id + ":1", "name": DB.dungeons[id]["name"]}
	_place_surface_entrances(m, DB.surface_entrances.get(chunk, []))

static func _place_surface_entrances(m: GameMap, sites: Array) -> void:
	if sites.is_empty():
		return
	var names: Dictionary[String, bool] = {}
	for feature: Dictionary in m.features.values():
		if feature.get("type") == "dungeon_entrance":
			names[feature["name"]] = true
	var center := Vector2i(m.w / 2, m.h / 2)
	var reachable: PackedInt32Array = m.distance_field(center.x, center.y, 9999)
	for site: Dictionary in sites:
		var name: String = site["name"]
		if names.has(name):
			continue
		var position_seed: int = hash(name)
		var preferred := center + Vector2i(position_seed % 23 - 11, (position_seed >> 8) % 19 - 9)
		var gate := Vector2i(-1, -1)
		var best: int = 999999
		for y: int in range(1, m.h - 1):
			for x: int in range(1, m.w - 1):
				var pos := Vector2i(x, y)
				var distance: int = pos.distance_squared_to(preferred)
				var index: int = m.idx(x, y)
				var tile: int = m.tiles[index]
				if distance >= best or reachable[index] == 9999 or not m.walkable(x, y) \
						or tile in [T.WATER, T.ROAD, T.HIGHROAD, T.BRIDGE, T.UP, T.DOWN, T.PLANK] \
						or m.features.has(index) or m.items.has(index) or m.actor_at(x, y) != null:
					continue
				gate = pos
				best = distance
		if gate.x >= 0:
			m.set_t(gate.x, gate.y, T.DOWN)
			m.features[m.idx(gate.x, gate.y)] = {"type": "dungeon_entrance", "name": name}

static func refresh_local_site_names(m: GameMap, chunk: Vector2i) -> void:
	var size := Vector2i(m.w, m.h)
	var center: Vector2i = size / 2
	for landmark: Dictionary in DB.region.get("landmarks", []):
		if chunk != site_chunk(landmark):
			continue
		var pos: Vector2i = authored_tile(coords(landmark["pos"]), size) if landmark.has("pos") else center
		var marker: Dictionary = m.feature_at(pos.x, pos.y)
		if marker.get("type") == "marker":
			if landmark.has("area_name"):
				m.name = landmark["area_name"]
			elif m.name == marker.get("name"):
				m.name = REGIONAL_TERRAIN[terrain_at(region_for_chunk(chunk))][0]
			marker["name"] = landmark["name"]
			marker["text"] = landmark["text"]
	var town_id: String = regional_town(region_for_chunk(chunk))
	if town_id == "":
		return
	for district: Dictionary in DB.region["towns"][town_id].get("districts", []):
		if chunk != site_chunk(district):
			continue
		var town_name: String = DB.towns[town_id]["name"]
		m.name = district["name"]
		for label: Dictionary in m.labels:
			if label.get("town") == town_id and label.get("w") == m.w and label.get("h") == m.h:
				label["name"] = m.name
		var marker: Dictionary = m.feature_at(center.x, center.y)
		if marker.get("type") == "marker":
			marker["name"] = m.name
			marker["text"] = town_name if m.name == town_name else "%s · %s" % [town_name, m.name]

static func _town_entrance(town: Dictionary, edge: Vector2i) -> Vector2i:
	var bounds := Rect2i(int(town["x"]), int(town["y"]), int(town["w"]), int(town["h"]))
	return edge.clamp(bounds.position, bounds.end - Vector2i.ONE)

static func _lay_local_roads(m: GameMap, chunk: Vector2i, town: Dictionary) -> void:
	var size := Vector2i(m.w, m.h)
	var highroad_exits: Array[Vector2i] = local_road_exits(chunk)
	for direction: Vector2i in GameMap.DIRS.slice(0, 4):
		var edge: Vector2i = trail_edge(direction, size)
		if not has_local_chunk(chunk + direction):
			for i: int in (m.h if direction.x != 0 else m.w):
				m.set_t(edge.x if direction.x != 0 else i, edge.y if direction.y != 0 else i, T.DEEP)
			continue
		var start: Vector2i = TRAILHEAD if town.is_empty() else _town_entrance(town, edge)
		var surface: int = T.HIGHROAD if highroad_exits.has(direction) else T.TRAIL
		var seed: int = hash(Vector3i(chunk.x, chunk.y, GameMap.DIRS.find(direction))) ^ 104729
		_curve_road(m, start, edge, direction, surface, seed)

static func _curve_road(m: GameMap, start: Vector2i, edge: Vector2i, direction: Vector2i, surface: int, seed: int) -> void:
	var length: float = start.distance_to(edge)
	var samples: int = maxi(1, ceili(length))
	var sideways := Vector2(-direction.y, direction.x)
	var amplitude: float = minf(length * 0.34, 12.0) * (1.0 if seed & 1 else -1.0)
	var phase: float = float((seed >> 1) % 12) * TAU / 12.0
	var preferred: Array[Vector2i] = []
	var alternate: Array[Vector2i] = []
	var water := Vector2i.ZERO
	for i: int in range(1, samples + 1):
		var t: float = float(i) / samples
		# Taper the bend so the road meets the crossing and the junction squarely.
		var taper: float = sin(PI * t)
		var drift: float = amplitude * taper * taper * (0.8 + 0.2 * sin(TAU * t + phase))
		var line: Vector2 = Vector2(start).lerp(Vector2(edge), t)
		var a := Vector2i((line + sideways * drift).round())
		var b := Vector2i((line - sideways * drift).round())
		preferred.append(a)
		alternate.append(b)
		water.x += int(m.get_t(a.x, a.y) in [T.WATER, T.BRIDGE])
		water.y += int(m.get_t(b.x, b.y) in [T.WATER, T.BRIDGE])
	var previous: Vector2i = start
	_pave(m, start.x, start.y, surface)
	for point: Vector2i in alternate if water.y < water.x else preferred:
		_road(m, previous, point, surface)
		previous = point

static func _place_landmark(g: Game, m: GameMap, landmark: Dictionary) -> void:
	var sign_at: Vector2i = authored_tile(coords(landmark["pos"])) if landmark.has("pos") else TRAILHEAD
	if m.features.has(m.idx(sign_at.x, sign_at.y)):
		sign_at = _free_spot_near(m, sign_at, 4)
	if sign_at.x >= 0:
		_road(m, TRAILHEAD, sign_at, T.TRAIL)
		m.name = landmark.get("area_name", m.name)
		m.features[m.idx(sign_at.x, sign_at.y)] = {
			"type": "marker", "name": landmark["name"], "text": landmark["text"]}
	for resident: Dictionary in landmark.get("npcs", []):
		var home: Vector2i = authored_tile(coords(resident["pos"]))
		if not m.walkable(home.x, home.y) or m.features.has(m.idx(home.x, home.y)) or m.actor_at(home.x, home.y) != null:
			home = _free_spot_near(m, home, 4)
		if home.x >= 0:
			var actor: Actor = g.spawn("npc:" + str(resident["id"]), m, home.x, home.y)
			actor.home = home

static func regional_biome(terrain: String) -> String:
	return {"s": "swamp", "%": "swamp", ":": "sand", ",": "ash", "^": "ash", "#": "ash", "O": "ash"}.get(terrain, "grass")

static func regional_wildlife(terrain: String, at: Vector2i, level: int) -> Array:
	var creatures: Array = DB.tables["wild"][regional_biome(terrain)]
	var start: Vector2i = coords(DB.region["towns"][DB.meta["start_town"]]["at"])
	var limit: int = maxi(2, level)
	if at.distance_to(start) < 4.0:
		limit = 2
	return creatures.filter(func(id: String) -> bool: return int(DB.creatures[id]["level"]) <= limit)

static func _populate_local(g: Game, m: GameMap, terrain: String, at: Vector2i) -> void:
	var creatures: Array = regional_wildlife(terrain, at, g.player.level if g.player != null else 1)
	if creatures.is_empty():
		return
	for i: int in 5:
		var p := Vector2i(g.rng.range_i(2, m.w - 3), g.rng.range_i(2, m.h - 3))
		if not m.walkable(p.x, p.y) or p.distance_to(TRAILHEAD) < 10.0 or m.features.has(m.idx(p.x, p.y)) \
				or m.get_t(p.x, p.y) in [T.WATER, T.ROAD, T.HIGHROAD, T.TRAIL, T.BRIDGE] or m.actor_at(p.x, p.y) != null:
			continue
		g.spawn(g.rng.pick(creatures), m, p.x, p.y)

static func _seed_local_flora(rng: Rng, m: GameMap, chunk: Vector2i, at: Vector2i) -> void:
	var plants: Dictionary = DB.outdoor_flora.get(at, {})
	var styles: Dictionary = DB.tables["plants"]
	var slot: Vector2i = chunk - at * CHUNKS_PER_TILE
	var slot_index: int = slot.y * CHUNKS_PER_TILE + slot.x
	var slots: int = CHUNKS_PER_TILE * CHUNKS_PER_TILE
	for id: String in plants:
		var style: Dictionary = styles[id]
		var water: bool = style.get("water", false)
		var source_count: int = plants[id]
		# Boost sparse land plants so they remain findable on the larger outdoor maps.
		var abundance: int = mini(36, source_count * 3)
		if water:
			abundance = mini(3, ceili(source_count / 12.0))
		elif style.get("rare", false):
			abundance = mini(slots, source_count)
		var offset: int = ("%s:%s" % [id, at]).hash()
		var count: int = abundance / slots + int(posmod(slot_index - offset, slots) < abundance % slots)
		for i: int in count:
			for attempt: int in 24:
				var p := Vector2i(rng.range_i(2, m.w - 3), rng.range_i(2, m.h - 3))
				var tile: int = m.get_t(p.x, p.y)
				var index: int = m.idx(p.x, p.y)
				var suitable: bool = tile == T.WATER if water else tile in [T.SWAMP, T.REEDS, T.SAND, T.GRASS, T.ASH]
				if not suitable or m.features.has(index) or m.items.has(index) or in_town(m, p.x, p.y) \
						or m.actor_at(p.x, p.y) != null or p == TRAILHEAD:
					continue
				m.features[index] = {"type": "plant", "item": id, "name": style.get("name", DB.items[id]["name"])}
				break

static func _populate_plants(rng: Rng, m: GameMap, terrain: String) -> void:
	var tables: Dictionary = DB.tables["flora"]
	var styles: Dictionary = DB.tables.get("plants", {})
	var biome: String = regional_biome(terrain)
	for i: int in maxi(25, m.w * m.h / 75):
		var p := Vector2i(rng.range_i(2, m.w - 3), rng.range_i(2, m.h - 3))
		var tile: int = m.get_t(p.x, p.y)
		var index: int = m.idx(p.x, p.y)
		if not tile in [T.SWAMP, T.REEDS, T.SAND, T.GRASS, T.ASH] or m.features.has(index):
			continue
		var habitat: String = "swamp" if tile == T.REEDS else biome
		var pool: Array = tables.get(habitat, [])
		if pool.is_empty():
			continue
		var id: String = rng.pick(pool)
		var style: Dictionary = styles.get(id, {})
		if style.is_empty():
			m.add_item(p.x, p.y, Item.make(id))
		else:
			m.features[index] = {"type": "plant", "item": id, "name": style.get("name", DB.items[id]["name"])}

static func make_overworld(g: Game) -> GameMap:
	var m := GameMap.new()
	m.id = "overworld"
	m.name = DB.meta["region"]
	m.kind = "overworld"
	m.setup(OW_W, OW_H, T.GRASS)
	var noise := FastNoiseLite.new()
	noise.seed = g.seed_value & 0x7fffffff
	noise.frequency = 0.07
	var noise2 := FastNoiseLite.new()
	noise2.seed = (g.seed_value + 977) & 0x7fffffff
	noise2.frequency = 0.15
	for y: int in OW_H:
		for x: int in OW_W:
			var n: float = noise.get_noise_2d(x, y)
			var n2: float = noise2.get_noise_2d(x, y)
			var coast: float = minf(x - 6.0 - n * 5.0, (OW_H - 5.0 - n * 4.0) - y)
			var t: int = T.GRASS
			if coast < 0.0:
				t = T.DEEP
			elif coast < 2.0:
				t = T.WATER
			elif coast < 5.0:
				t = T.SAND
			elif y < 3 + int(n2 * 2.0) or x > OW_W - 4:
				t = T.ROCK
			else:
				var swampy: float = (y - 46.0) / 20.0 - (x - 66.0) / 30.0 + n
				var ashy: float = (x - 96.0) / 24.0 + (y - 36.0) / 22.0 + n
				if swampy > 0.6 and x < 96:
					t = T.SWAMP
					if n2 > 0.35:
						t = T.WATER
					elif n2 < -0.4:
						t = T.REEDS
					elif n2 > 0.2 and n > 0.1:
						t = T.TREE
				elif ashy > 1.5:
					t = T.ASH
					if n2 > 0.4:
						t = T.ROCK
					elif n2 < -0.55:
						t = T.LAVA
				else:
					if n2 > 0.3 or (n > 0.35 and n2 > 0.0):
						t = T.TREE
					elif n2 < -0.6:
						t = T.ROCK
			m.set_t(x, y, t)
	var anchors: Dictionary = {}
	for tid: String in DB.towns:
		anchors[tid] = _stamp_town(g, m, DB.towns[tid])
	var town_ids: Array = DB.towns.keys()
	for i: int in range(1, town_ids.size()):
		_road(m, anchors[town_ids[i - 1]], anchors[town_ids[i]])
	for did: String in DB.dungeons:
		var dd: Dictionary = DB.dungeons[did]
		var p := Vector2i(int(dd["x"]), int(dd["y"]))
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				m.set_t(p.x + dx, p.y + dy, T.ROAD)
		m.set_t(p.x, p.y, T.DOWN)
		m.features[m.idx(p.x, p.y)] = {"type": "stairs", "to": did + ":1", "name": dd["name"]}
		var best: Vector2i = anchors[town_ids[0]]
		for tid: String in anchors:
			var a: Vector2i = anchors[tid]
			if (a - p).length_squared() < (best - p).length_squared():
				best = a
		_road(m, p + Vector2i(0, 1), best)
	_populate_wild(g, m)
	return m

static func _stamp_town(g: Game, m: GameMap, td: Dictionary, populate: bool = true) -> Vector2i:
	var ox: int = int(td["x"])
	var oy: int = int(td["y"])
	var tw: int = int(td["w"])
	var th: int = int(td["h"])
	var paving: int = LANDMARK_GROUND.get(td.get("paving", ""), T.ROAD)
	var ground: int = TOWN_TERRAIN.get(td.get("ground", ""), T.VOID)
	for y: int in th:
		for x: int in tw:
			var edge: bool = x == 0 or y == 0 or x == tw - 1 or y == th - 1
			if td.get("walled", false) and edge:
				m.set_t(ox + x, oy + y, T.WALL)
			else:
				var tile: int = paving if ((x * 7 + y * 13) % 5 != 0) else T.GRASS
				m.set_t(ox + x, oy + y, ground if ground != T.VOID else tile)
	m.labels.append({"x": ox, "y": oy, "w": tw, "h": th, "name": td["name"], "town": td["id"]})
	_stamp_town_patches(m, td, true)
	for b: Dictionary in td["buildings"]:
		var bx: int = ox + int(b["x"])
		var by: int = oy + int(b["y"])
		var bw: int = int(b["w"])
		var bh: int = int(b["h"])
		var wall: int = T.WALL if b.get("stone", false) else T.WOOD_WALL
		for y: int in bh:
			for x: int in bw:
				var edge: bool = x == 0 or y == 0 or x == bw - 1 or y == bh - 1
				m.set_t(bx + x, by + y, wall if edge else T.PLANK)
		var door := Vector2i(bx + bw / 2, by + bh - 1)
		match str(b["door"]):
			"n": door = Vector2i(bx + bw / 2, by)
			"e": door = Vector2i(bx + bw - 1, by + bh / 2)
			"w": door = Vector2i(bx, by + bh / 2)
		m.set_t(door.x, door.y, T.DOOR)
		m.labels.insert(0, {"x": bx, "y": by, "w": bw, "h": bh, "name": b["name"], "town": td["id"]})
		if b.get("altar", false):
			m.features[m.idx(bx + 2, by + 2)] = {"type": "altar", "name": "altar"}
	_place_town_fixtures(m, td)
	ensure_town_stairs(m)
	if populate:
		_populate_town(g, m, td, {})
	for c: Dictionary in td.get("containers", []):
		var cx: int = ox + int(c["x"])
		var cy: int = oy + int(c["y"])
		var contents: Array = []
		for spec: String in c.get("items", []):
			var parts: PackedStringArray = spec.split(":")
			contents.append(Item.make(parts[0], int(parts[1]) if parts.size() > 1 else 1))
		m.features[m.idx(cx, cy)] = {"type": c.get("type", "container"), "name": c["name"], "items": contents,
			"lock": int(c.get("lock", 0)), "trap": str(c.get("trap", "")), "event": str(c.get("event", "")),
			"hidden": bool(c.get("hidden", false))}
		if c.has("resident"):
			m.features[m.idx(cx, cy)]["resident"] = c["resident"]
		if c.get("persistent", false):
			m.features[m.idx(cx, cy)]["persistent"] = true
		if c.has("glyph"):
			m.features[m.idx(cx, cy)]["glyph"] = c["glyph"]
	return Vector2i(ox, oy) + coords(td.get("anchor", [tw / 2, th / 2]))

static func _stamp_town_patches(m: GameMap, town: Dictionary, paint: bool) -> void:
	var origin := Vector2i(int(town["x"]), int(town["y"]))
	for patch: Dictionary in town.get("patches", []):
		var area := Rect2i(origin.x + int(patch["x"]), origin.y + int(patch["y"]), int(patch["w"]), int(patch["h"]))
		if paint:
			for y: int in range(area.position.y, area.end.y):
				for x: int in range(area.position.x, area.end.x):
					m.set_t(x, y, TOWN_TERRAIN[patch["terrain"]])
		if patch.has("name") and _town_room(m, town["id"], patch["name"]).is_empty():
			var index: int = m.labels.find(_town_room(m, town["id"], town["name"]))
			m.labels.insert(index, {"x": area.position.x, "y": area.position.y, "w": area.size.x, "h": area.size.y,
				"name": patch["name"], "town": town["id"]})

static func _place_town_fixtures(m: GameMap, town: Dictionary) -> void:
	var origin := Vector2i(int(town["x"]), int(town["y"]))
	_place_fixtures(m, origin, town.get("fixtures", []))
	for b: Dictionary in town["buildings"]:
		var room: Dictionary = _town_room(m, town["id"], b["name"])
		if not room.is_empty():
			_place_fixtures(m, Vector2i(int(room["x"]), int(room["y"])), b.get("fixtures", []))

static func _place_fixtures(m: GameMap, origin: Vector2i, fixtures: Array) -> void:
	for entry: Array in fixtures:
		var at := origin + Vector2i(int(entry[0]), int(entry[1]))
		if not m.walkable(at.x, at.y) or not m.feature_at(at.x, at.y).is_empty():
			continue
		var fixture: Dictionary = {"type": "fixture", "glyph": entry[2], "name": entry[3]}
		if entry.size() > 4:
			fixture["id"] = entry[4]
		m.features[m.idx(at.x, at.y)] = fixture

static func _populate_town(g: Game, m: GameMap, td: Dictionary, existing: Dictionary, additions: Array = []) -> void:
	var ox: int = int(td["x"])
	var oy: int = int(td["y"])
	var tw: int = int(td["w"])
	var th: int = int(td["h"])
	var grounds := Rect2i(ox + 1, oy + 1, tw - 2, th - 2)
	for b: Dictionary in td["buildings"]:
		var label: Dictionary = _town_room(m, td["id"], b["name"])
		if label.is_empty() and b.has("former_name"):
			label = _town_room(m, td["id"], b["former_name"])
			if not label.is_empty():
				label["name"] = b["name"]
		var room: Rect2i = grounds if label.is_empty() else Rect2i(int(label["x"]) + 1,
			int(label["y"]) + 1, int(label["w"]) - 2, int(label["h"]) - 2)
		var k: int = 0
		for nid: String in b["npcs"]:
			var pos: Vector2i = room.position + Vector2i(1 + (k * 3) % maxi(1, room.size.x - 2),
				1 + k % maxi(1, room.size.y - 2))
			k += 1
			if not _needs_resident(existing, nid, additions):
				continue
			pos = _resident_spot(m, room, pos, label.is_empty())
			if pos.x >= 0:
				g.spawn("npc:" + nid, m, pos.x, pos.y)
	for placed: Dictionary in td.get("posts", []):
		if not _needs_resident(existing, placed["npc"], additions):
			continue
		var pos: Vector2i = Vector2i(ox, oy) + coords(placed["at"])
		pos = _resident_spot(m, Rect2i(pos - Vector2i(2, 2), Vector2i(5, 5)), pos, true)
		if pos.x >= 0:
			var resident: Actor = g.spawn("npc:" + str(placed["npc"]), m, pos.x, pos.y)
			resident.home = pos
	for nid: String in td.get("outdoor", []):
		if not _needs_resident(existing, nid, additions):
			continue
		var pos := Vector2i(-1, -1)
		for attempt: int in 40:
			var px: int = ox + g.rng.range_i(2, tw - 3)
			var py: int = oy + g.rng.range_i(2, th - 3)
			if m.get_t(px, py) in [T.ROAD, T.GRASS, T.SAND] and m.actor_at(px, py) == null:
				pos = Vector2i(px, py)
				break
		if pos.x < 0:
			pos = _resident_spot(m, grounds, grounds.get_center(), true)
		if pos.x >= 0:
			var a2: Actor = g.spawn("npc:" + nid, m, pos.x, pos.y)
			a2.home = pos

	for entry: Array in td.get("encounters", []):
		if not _needs_resident(existing, entry[2], additions):
			continue
		var preferred := Vector2i(ox + int(entry[0]), oy + int(entry[1]))
		var pos: Vector2i = _resident_spot(m, Rect2i(preferred - Vector2i.ONE, Vector2i(3, 3)), preferred, false)
		if pos.x >= 0:
			g.spawn(str(entry[2]), m, pos.x, pos.y)

static func _town_room(m: GameMap, town: String, name: String) -> Dictionary:
	for label: Dictionary in m.labels:
		if label.get("town") == town and label["name"] == name:
			return label
	return {}

static func _needs_resident(existing: Dictionary, id: String, additions: Array) -> bool:
	return (additions.is_empty() or id in additions) and not _has_saved_resident(existing, id)

static func _has_saved_resident(existing: Dictionary, id: String) -> bool:
	var count: int = int(existing.get(id, 0))
	if count == 0:
		return false
	existing[id] = count - 1
	return true

static func _resident_spot(m: GameMap, area: Rect2i, preferred: Vector2i, outdoors: bool) -> Vector2i:
	var best := Vector2i(-1, -1)
	var distance: float = INF
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var tile: int = m.get_t(x, y)
			if outdoors and tile not in [T.ROAD, T.GRASS, T.SAND]:
				continue
			if not m.walkable(x, y) or m.features.has(m.idx(x, y)) or m.actor_at(x, y) != null:
				continue
			var pos := Vector2i(x, y)
			var candidate: int = pos.distance_squared_to(preferred)
			if candidate < distance:
				best = pos
				distance = candidate
	return best

static func _road(m: GameMap, a: Vector2i, b: Vector2i, surface: int = T.ROAD) -> void:
	var x: int = a.x
	var y: int = a.y
	var guard: int = 0
	while (x != b.x or y != b.y) and guard < 1000:
		guard += 1
		var dx: int = signi(b.x - x)
		var dy: int = signi(b.y - y)
		if dx != 0 and (dy == 0 or absi(b.x - x) * 2 >= absi(b.y - y) or (x + y) % 3 == 0):
			x += dx
		else:
			y += dy
		_pave(m, x, y, surface)
		_pave(m, x + 1, y, surface)

static func _pave(m: GameMap, x: int, y: int, surface: int = T.ROAD) -> void:
	var t: int = m.get_t(x, y)
	if t == T.WALL:
		m.set_t(x, y, T.DOOR_OPEN)
	elif surface == T.TRAIL:
		if t in [T.TREE, T.ROCK, T.LAVA]:
			m.set_t(x, y, T.TRAIL)
	elif t in NATURAL or t in [T.LAVA, T.ROAD, T.TRAIL]:
		m.set_t(x, y, surface)
	elif t == T.WATER or t == T.DEEP:
		m.set_t(x, y, T.BRIDGE)

static func in_town(m: GameMap, x: int, y: int, margin: int = 0) -> bool:
	for l: Dictionary in m.labels:
		if x >= int(l["x"]) - margin and y >= int(l["y"]) - margin and x < int(l["x"]) + int(l["w"]) + margin \
				and y < int(l["y"]) + int(l["h"]) + margin:
			return true
	return false

static func biome_at(m: GameMap, x: int, y: int) -> String:
	match m.get_t(x, y):
		T.SAND: return "sand"
		T.SWAMP, T.REEDS, T.WATER: return "swamp"
		T.ASH: return "ash"
		T.GRASS, T.ROAD: return "grass"
	return ""

static func _populate_wild(g: Game, m: GameMap) -> void:
	var placed: int = 0
	var tries: int = 0
	while placed < 60 and tries < 4000:
		tries += 1
		var x: int = g.rng.range_i(2, m.w - 3)
		var y: int = g.rng.range_i(2, m.h - 3)
		if not m.walkable(x, y) or in_town(m, x, y, 10) or m.actor_at(x, y) != null:
			continue
		var b: String = biome_at(m, x, y)
		if b == "" or not DB.tables["wild"].has(b):
			continue
		var cid: String = g.rng.pick(DB.tables["wild"][b])
		# keep the dangerous things away from the landing
		var start: Dictionary = DB.towns[DB.meta["start_town"]]
		var dist: float = Vector2(x - float(start["x"]), y - float(start["y"])).length()
		if float(DB.creatures[cid]["level"]) > 2.0 + dist / 14.0:
			continue
		g.spawn(cid, m, x, y)
		placed += 1
	placed = 0
	tries = 0
	while placed < 160 and tries < 6000:
		tries += 1
		var x2: int = g.rng.range_i(2, m.w - 3)
		var y2: int = g.rng.range_i(2, m.h - 3)
		if not m.walkable(x2, y2) or in_town(m, x2, y2, 0):
			continue
		var b2: String = biome_at(m, x2, y2)
		if b2 == "" or not DB.tables["flora"].has(b2) or m.get_t(x2, y2) == T.ROAD:
			continue
		m.add_item(x2, y2, Item.make(g.rng.pick(DB.tables["flora"][b2])))
		placed += 1

# ---------------------------------------------------------------- dungeons
static func make_dungeon(g: Game, dd: Dictionary, depth: int) -> GameMap:
	var m := GameMap.new()
	m.id = "%s:%d" % [dd["id"], depth]
	m.name = "%s, level %d" % [dd["name"], depth]
	m.kind = dd["type"]
	m.depth = depth
	m.dark = true
	var levels: int = int(dd["levels"])
	var floor_t: int = T.FLOOR
	var wall_t: int = T.WALL
	match str(dd["type"]):
		"cave":
			floor_t = T.CAVE_FLOOR; wall_t = T.CAVE_WALL
		"ruin":
			floor_t = T.BRASS_FLOOR; wall_t = T.BRASS_WALL
		"shrine":
			floor_t = T.SHRINE_FLOOR; wall_t = T.SHRINE_WALL
	m.setup(64, 40, wall_t)
	var spots: Array[Vector2i] = _carve_rooms(g, m, floor_t, depth, dd["type"] == "cave")
	var start: Vector2i = spots[0]
	var df: PackedInt32Array = m.distance_field(start.x, start.y, 9999)
	var far: Vector2i = start
	var far_d: int = 0
	for room: Vector2i in spots:
		var dist: int = df[m.idx(room.x, room.y)]
		if dist > far_d and dist < 9999:
			far_d = dist
			far = room
	_clear_required_path(m, df, far)
	m.set_t(start.x, start.y, T.UP)
	var up_to: String = "overworld" if depth == 1 else "%s:%d" % [dd["id"], depth - 1]
	var site: Dictionary = DB.region.get("dungeons", {}).get(dd["id"], {})
	if depth == 1 and not site.is_empty():
		up_to = local_id(site_chunk(site))
	m.features[m.idx(start.x, start.y)] = {"type": "stairs", "to": up_to, "name": "way up"}
	if depth < levels:
		m.set_t(far.x, far.y, T.DOWN)
		m.features[m.idx(far.x, far.y)] = {"type": "stairs", "to": "%s:%d" % [dd["id"], depth + 1], "name": "way down"}
	else:
		var boss: Actor = g.spawn(str(dd["boss"]), m, far.x, far.y)
		boss.boss = true
		var cp: Vector2i = _reward_spot(m, df, far)
		_clear_required_path(m, df, cp)
		var chest: Dictionary = _make_dungeon_container(g, m, dd, cp, depth + 2, true)
		var fixed: Array = dd.get("fixed_loot", []).duplicate()
		if not fixed.has(dd["relic"]):
			fixed.append(dd["relic"])
		for item: String in fixed:
			chest["items"].append(Item.make(item))
		if dd.get("fixed_loot", []).is_empty():
			chest["lock"] = 20 + 15 * levels
		else:
			chest["lock"] = 0
			chest["trap"] = ""
		m.features[m.idx(cp.x, cp.y)] = chest
	# Spread optional containers through different rooms.
	var stock_rooms: Array[Vector2i] = spots.duplicate()
	for i: int in mini(spots.size(), g.rng.range_i(2, 4)):
		var s2: Vector2i = g.rng.pick(stock_rooms)
		stock_rooms.erase(s2)
		var cp2: Vector2i = _free_spot_near(m, s2, 3)
		if cp2.x >= 0 and df[m.idx(cp2.x, cp2.y)] < 9999:
			m.features[m.idx(cp2.x, cp2.y)] = _make_dungeon_container(g, m, dd, cp2, depth)
	populate_dungeon_residents(g, m, dd)
	var table: Array = DB.tables["spawn"][dd["table"]]
	var count: int = int(dd.get("wildlife_count", 5 + depth * 2 + g.rng.range_i(0, 3)))
	var tries: int = 0
	while count > 0 and tries < 400:
		tries += 1
		var e: Array = g.rng.pick(table)
		if int(e[1]) > depth - 1 and not (levels == 1):
			continue
		var s3: Vector2i = g.rng.pick(spots)
		if (s3 - start).length() < 8.0:
			continue
		var p: Vector2i = m.free_near(s3.x + g.rng.range_i(-2, 2), s3.y + g.rng.range_i(-2, 2), 3)
		if p.x < 0 or m.features.has(m.idx(p.x, p.y)):
			continue
		g.spawn(str(e[0]), m, p.x, p.y)
		count -= 1
	if dd["type"] == "cave":
		for i: int in 8:
			var s4: Vector2i = g.rng.pick(spots)
			var p2: Vector2i = _free_spot_near(m, s4, 4)
			if p2.x >= 0:
				m.add_item(p2.x, p2.y, Item.make(g.rng.pick(DB.tables["flora"]["cave"])))
	return m

## Populate verified residents on the assigned floor of either a new or a saved layout.
static func populate_dungeon_residents(g: Game, m: GameMap, dungeon: Dictionary) -> void:
	var residents: Array = dungeon.get("residents", [])
	if residents.is_empty():
		return
	var origin: int = m.tiles.find(T.UP)
	if origin < 0:
		return
	var dist: PackedInt32Array = m.distance_field(origin % m.w, origin / m.w, 9999)
	var sites: Array[Vector2i] = []
	for y: int in range(1, m.h - 1):
		for x: int in range(1, m.w - 1):
			var index: int = m.idx(x, y)
			if dist[index] < 6 or dist[index] >= 9999 or not m.walkable(x, y) or m.features.has(index):
				continue
			if m.walkable(x - 1, y) and m.walkable(x + 1, y) and m.walkable(x, y - 1) and m.walkable(x, y + 1) \
					and m.actor_at(x, y) == null:
				sites.append(Vector2i(x, y))
	var play_rng: Rng = g.rng
	g.rng = Rng.new(g.seed_value ^ hash(m.id) ^ 8941)
	for entry: Array in residents:
		var id: String = entry[1]
		if int(entry[0]) != m.depth or sites.is_empty() or g.disabled.has(id) or int(g.kills.get(id, 0)) > 0:
			continue
		if m.actors.any(func(actor: Actor) -> bool: return actor.def_id == id):
			continue
		var pos: Vector2i = g.rng.pick(sites)
		sites.erase(pos)
		g.spawn("npc:" + id, m, pos.x, pos.y)
	g.rng = play_rng

static func _clear_required_path(m: GameMap, dist: PackedInt32Array, goal: Vector2i) -> void:
	var pos: Vector2i = goal
	var remaining: int = dist[m.idx(pos.x, pos.y)]
	if remaining == 9999:
		return
	while remaining > 0:
		if m.get_t(pos.x, pos.y) == T.DOOR:
			m.features.erase(m.idx(pos.x, pos.y))
		remaining -= 1
		for direction: Vector2i in GameMap.DIRS:
			var adjacent: Vector2i = pos + direction
			if m.inb(adjacent.x, adjacent.y) and dist[m.idx(adjacent.x, adjacent.y)] == remaining:
				pos = adjacent
				break

static func _reward_spot(m: GameMap, dist: PackedInt32Array, lair: Vector2i) -> Vector2i:
	var best: int = m.w * m.w + m.h * m.h
	var target: Vector2i = lair
	for y: int in m.h:
		for x: int in m.w:
			var pos := Vector2i(x, y)
			var index: int = m.idx(x, y)
			var d: int = pos.distance_squared_to(lair)
			if d < best and dist[index] < 9999 and m.walkable(x, y) \
					and not m.features.has(index) and m.actor_at(x, y) == null:
				best = d
				target = pos
	return target

static func _free_spot_near(m: GameMap, c: Vector2i, r: int) -> Vector2i:
	for rr: int in range(1, r + 3):
		for dy: int in range(-rr, rr + 1):
			for dx: int in range(-rr, rr + 1):
				var x: int = c.x + dx
				var y: int = c.y + dy
				var t: int = m.get_t(x, y)
				if m.walkable(x, y) and t != T.UP and t != T.DOWN and t != T.DOOR_OPEN \
						and not m.features.has(m.idx(x, y)) and m.actor_at(x, y) == null:
					return Vector2i(x, y)
	return Vector2i(-1, -1)

static func _make_dungeon_container(g: Game, m: GameMap, dd: Dictionary, pos: Vector2i, depth: int, reward: bool = false) -> Dictionary:
	var profile: Dictionary = DB.dungeon_loot.get("profiles", {}).get(dd.get("loot_profile", dd["type"]), {})
	if profile.is_empty():
		var legacy: Dictionary = {"type": "chest", "name": "chest", "lock": 0, "trap": "",
			"items": g.roll_table(DB.tables["chest"][dd["type"]], 2 + depth / 2)}
		_secure_dungeon_container(g, dd, depth, legacy)
		return legacy
	var stock: Dictionary = profile["reward"] if reward else g.rng.pick(profile["containers"])
	var shape: String = stock["shape"]
	var style: Dictionary = DB.dungeon_loot["shapes"][shape]
	var items: Array[Item] = []
	var player_level: int = g.player.level if g.player != null else 1
	var loot_rng := Rng.new(g.seed_value ^ m.id.hash() ^ hash(pos))
	for slot: Dictionary in stock["stock"]:
		items.append_array(DungeonLoot.draw(DB.dungeon_loot["lists"], slot["list"], player_level, int(slot["count"]), loot_rng))
	var container: Dictionary = {"type": "container", "name": shape, "glyph": style["glyph"],
		"items": items, "lock": 0, "trap": "", "persistent": true}
	if style.get("secured", false):
		_secure_dungeon_container(g, dd, depth, container)
	return container

static func _secure_dungeon_container(g: Game, dd: Dictionary, depth: int, container: Dictionary) -> void:
	var lvl: int = int(dd["min_level"])
	if g.rng.chance(0.55):
		container["lock"] = clampi(g.rng.range_i(5, 20) + lvl * 6 + depth * 8, 5, 95)
	if g.rng.chance(0.25):
		container["trap"] = g.rng.pick(["trap_fire", "trap_frost", "trap_poison", "trap_drain"])

static func _carve_rooms(g: Game, m: GameMap, floor_t: int, depth: int, cave: bool) -> Array[Vector2i]:
	var rooms: Array[Rect2i] = []
	for attempt: int in 180:
		if rooms.size() >= (10 if cave else 11):
			break
		var large: bool = cave and rooms.size() % 4 == 0
		var rw: int = g.rng.range_i(11, 14) if large else g.rng.range_i(6 if cave else 4, 10)
		var rh: int = g.rng.range_i(8, 10) if large else g.rng.range_i(5 if cave else 3, 8 if cave else 6)
		var rx: int = g.rng.range_i(2, m.w - rw - 3)
		var ry: int = g.rng.range_i(2, m.h - rh - 3)
		var r := Rect2i(rx, ry, rw, rh)
		var ok: bool = true
		for o: Rect2i in rooms:
			if r.grow(3).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)
	var centers: Array[Vector2i] = []
	for r: Rect2i in rooms:
		var center: Vector2i = r.get_center()
		centers.append(center)
		var corners: Array[int] = [0, 0, 0, 0]
		if cave:
			for i: int in corners.size():
				corners[i] = g.rng.range_i(1, 3)
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				var corner: int = int(x >= center.x) + 2 * int(y >= center.y)
				var inset: int = mini(x - r.position.x, r.end.x - x - 1) + mini(y - r.position.y, r.end.y - y - 1)
				if inset >= corners[corner]:
					m.set_t(x, y, floor_t)
	_connect_rooms(g, m, centers, floor_t)
	if cave:
		return centers
	# doors where a corridor pierces a room's wall ring
	for r: Rect2i in rooms:
		var ring: Rect2i = r.grow(1)
		for y: int in range(ring.position.y, ring.end.y):
			for x: int in range(ring.position.x, ring.end.x):
				var on_ring: bool = x == ring.position.x or y == ring.position.y or x == ring.end.x - 1 or y == ring.end.y - 1
				if not on_ring or m.get_t(x, y) != floor_t:
					continue
				var horiz: bool = not m.walkable(x - 1, y) and not m.walkable(x + 1, y)
				var vert: bool = not m.walkable(x, y - 1) and not m.walkable(x, y + 1)
				if (horiz or vert) and g.rng.chance(0.6):
					m.set_t(x, y, T.DOOR)
					if g.rng.chance(0.12 + 0.04 * depth):
						var f: Dictionary = {"type": "door", "name": "door", "lock": clampi(g.rng.range_i(10, 30) + depth * 10, 5, 90), "trap": ""}
						if g.rng.chance(0.2):
							f["trap"] = g.rng.pick(["trap_fire", "trap_frost", "trap_drain"])
						m.features[m.idx(x, y)] = f
	return centers

static func _connect_rooms(g: Game, m: GameMap, rooms: Array[Vector2i], floor_t: int) -> void:
	var links: Array[Vector3i] = []
	for a: int in rooms.size():
		for b: int in range(a + 1, rooms.size()):
			var offset: Vector2i = (rooms[a] - rooms[b]).abs()
			links.append(Vector3i(a, b, offset.x + offset.y))
	links.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.z < b.z)
	var connected: Dictionary[int, bool] = {0: true}
	var used: Dictionary[Vector3i, bool] = {}
	# Connect the nearest unjoined room each time, so the paths branch from existing rooms.
	for i: int in range(1, rooms.size()):
		for link: Vector3i in links:
			if connected.has(link.x) == connected.has(link.y):
				continue
			_corridor(g, m, rooms[link.x], rooms[link.y], floor_t)
			connected[link.x] = true
			connected[link.y] = true
			used[link] = true
			break
	# Add local loops while leaving some side branches as dead ends.
	var shortcuts: int = 2
	for link: Vector3i in links:
		if used.has(link):
			continue
		if _corridor(g, m, rooms[link.x], rooms[link.y], floor_t) == 0:
			continue
		shortcuts -= 1
		if shortcuts == 0:
			break

static func _corridor(g: Game, m: GameMap, a: Vector2i, b: Vector2i, floor_t: int) -> int:
	var first: Vector2i
	var second: Vector2i
	var offset: Vector2i = (b - a).abs()
	if g.rng.chance(0.5):
		var bend: int = (a.x + b.x) / 2 if offset.x >= 4 and offset.y >= 2 else b.x
		first = Vector2i(bend, a.y)
		second = Vector2i(bend, b.y)
	else:
		var bend: int = (a.y + b.y) / 2 if offset.y >= 4 and offset.x >= 2 else b.y
		first = Vector2i(a.x, bend)
		second = Vector2i(b.x, bend)
	return _dig_corridor_leg(m, a, first, floor_t) + _dig_corridor_leg(m, first, second, floor_t) \
		+ _dig_corridor_leg(m, second, b, floor_t)

static func _dig_corridor_leg(m: GameMap, from: Vector2i, to: Vector2i, floor_t: int) -> int:
	var pos: Vector2i = from
	var step: Vector2i = (to - from).sign()
	var carved: int = 0
	while pos != to:
		pos += step
		if not m.walkable(pos.x, pos.y):
			m.set_t(pos.x, pos.y, floor_t)
			carved += 1
	return carved
