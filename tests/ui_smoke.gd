extends SceneTree
## Drives the real UI headlessly and dumps the character buffer as text.
## godot --headless --path . --script tests/ui_smoke.gd

func dump(ui: Control, title: String) -> void:
	ui.call("_draw_to_term")
	var t: Term = ui.get("term")
	var map_layer: Term = ui.get("map_term")
	var map_drawn: bool = ui.get("map_drawn")
	print("---------------- ", title)
	for y: int in t.rows:
		var line: String = ""
		for x: int in t.cols:
			var i: int = y * t.cols + x
			if map_drawn and x < map_layer.cols and y < map_layer.rows and t.ch[i] == " " and t.bg[i] == Color.BLACK:
				line += map_layer.ch[y * map_layer.cols + x]
			else:
				line += t.ch[i]
		print(line.rstrip(" "))

func _init() -> void:
	var ui: Control = (load("res://ui/main.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
	if not check_terminal_font(ui) or not check_terminal_grid(ui, 40):
		quit(1)
		return
	dump(ui, "title")
	ui.call("new_character")
	dump(ui, "character creation")
	(ui.get("build") as Dictionary)["name"] = "Smoke"
	ui.call("chargen_input", "Down")
	ui.call("chargen_input", "Enter")
	dump(ui, "race menu")
	ui.call("menu_input", "j") # Orc is the tenth race.
	ui.call("chargen_input", "Down")
	ui.call("chargen_input", "Right")
	ui.call("chargen_input", "Down")
	ui.call("chargen_input", "Enter")
	dump(ui, "class menu")
	ui.call("menu_input", "PageDown")
	dump(ui, "class menu page 2")
	ui.call("menu_input", "d") # Nightblade is on the second page.
	ui.call("chargen_input", "Down")
	ui.call("chargen_input", "Enter")
	dump(ui, "birthsign menu")
	ui.call("menu_input", "k") # The Atronach is the eleventh birthsign.
	dump(ui, "character creation filled")
	ui.call("chargen_input", "Down")
	ui.call("chargen_input", "Enter")
	var g: Game = ui.get("g")
	if g == null or g.player.race != "orc" or g.player.omen != "atronach" or g.player.cls_name != "Nightblade":
		push_error("Could not create an Orc Nightblade born under The Atronach")
		quit(1)
		return
	dump(ui, "play")
	if not check_timing_sidebar(ui):
		quit(1)
		return
	var ground_id: String = g.map.id
	var loft: String = "interior:tradehouse_loft"
	var landing := Vector2i(-1, -1)
	for index: int in g.map.features:
		if g.map.features[index].get("to") == loft:
			landing = Vector2i(index % g.map.w, index / g.map.w)
			break
	if landing.x < 0:
		push_error("The tradehouse has no stairs to its loft")
		quit(1)
		return
	var start := Vector2i(g.player.x, g.player.y)
	g.player.x = landing.x
	g.player.y = landing.y
	g.update_fov()
	ui.call("play_input", ">")
	if g.map.id != loft or g.map.area_name(g.player.x, g.player.y) != "Tradehouse loft":
		push_error("Tradehouse stair controls could not reach the loft")
		quit(1)
		return
	dump(ui, "tradehouse loft")
	ui.call("play_input", "<")
	if g.map.id != ground_id or Vector2i(g.player.x, g.player.y) != landing:
		push_error("Tradehouse stair controls could not return to the ground floor")
		quit(1)
		return
	g.player.x = start.x
	g.player.y = start.y
	g.update_fov()
	for k: String in ["l", "l", "j", "D", "s", "'", ".", "Tab", "L"]:
		ui.call("play_input", k)
	ui.call("auto_finish")
	ui.call("play_input", "0")
	ui.call("auto_finish")
	ui.call("click_map", Vector2i(g.player.x + 2, g.player.y))
	ui.call("auto_finish")
	for k: String in ["d", "w", "W", "T", "q", "r", "e", "a"]:
		ui.call("play_input", k)
		if (ui.get("screen") as String) == "menu":
			dump(ui, "item command " + k)
		ui.call("close_all_menus")
	ui.call("play_input", "Escape")
	dump(ui, "game menu")
	ui.call("close_all_menus")
	ui.call("show_page", Callable(ui, "draw_messages"))
	dump(ui, "draw_messages")
	ui.set("screen", "play")
	for scr: String in ["inventory_menu", "magic_menu", "journal_menu", "alchemy_menu", "rest_menu", "levelup_menu"]:
		ui.call(scr)
		dump(ui, scr)
		ui.call("close_all_menus")
	for pg: String in ["draw_character", "draw_help", "draw_world_map", "draw_effects"]:
		ui.call("show_page", Callable(ui, pg))
		dump(ui, pg)
		ui.set("screen", "play")
	var from: Vector2i = g.regional_position()
	var departure: int = g.game_minutes()
	ui.call("play_input", "M")
	if ui.get("screen") != "region":
		push_error("The map key did not open regional travel")
		quit(1)
		return
	if not check_settlement_visibility(ui, g):
		quit(1)
		return
	dump(ui, "regional travel")
	var region_rows: int = maxi(40, (DB.region["tiles"] as Array).size() + 6)
	if not check_terminal_grid(ui, region_rows):
		quit(1)
		return
	root.size = Vector2i(1000, 600)
	await process_frame
	if not check_terminal_grid(ui, region_rows):
		quit(1)
		return
	ui.call("key_pressed", "Right")
	if g.regional_position() != from + Vector2i.RIGHT or g.game_minutes() < departure + 35:
		push_error("The regional travel key did not advance the journey")
		quit(1)
		return
	if ui.get("screen") == "region":
		ui.call("key_pressed", "Enter")
	ui.call("_draw_to_term")
	if not check_terminal_grid(ui, 40):
		quit(1)
		return
	g.town_arrival("gulls_rest")
	if not check_chunk_edges(ui, g) or not check_collectibles_key(ui, g) or not check_boat_menu(ui, g) \
			or not check_town_floor_keys(ui, g) or not check_ramp_keys(ui, g) or not check_location_titles(ui, g):
		quit(1)
		return
	for a: Actor in g.map.actors:
		if a.kind == "npc" and a.d.has("services"):
			ui.call("talk_menu", a)
			if a.def_id == "trader_mirelle":
				dump(ui, "talk " + a.name)
				ui.call("trade_menu", a, true)
				dump(ui, "buy")
			if (a.d["services"] as Array).has("training"):
				ui.call("train_menu", a)
			if (a.d["services"] as Array).has("spells"):
				ui.call("spells_menu", a)
			if (a.d["services"] as Array).has("spellmaking"):
				ui.call("spellmaking_menu", a)
				ui.call("enchant_menu", a)
			ui.call("close_all_menus")
	ui.call("start_fire")
	ui.call("start_target", "Look", Callable())
	dump(ui, "target")
	ui.set("screen", "play")
	ui.call("start_jump")
	dump(ui, "jump target")
	ui.set("screen", "play")
	g.town_arrival("gulls_rest")
	if not smoke_reedbank(ui, g):
		push_error("Could not discover or report the Reedbank death through the game UI")
		quit(1)
		return
	ui.call("close_all_menus")
	if not check_loot_menu(ui):
		quit(1)
		return
	print("UI SMOKE OK")
	quit(0)

func smoke_reedbank(ui: Control, g: Game) -> bool:
	var body_cell: int = -1
	for k: int in g.map.features:
		if g.map.features[k].get("id") == "reedbank_body":
			body_cell = k
			break
	if body_cell < 0:
		return false
	g.player.x = body_cell % g.map.w
	g.player.y = body_cell / g.map.w
	g.update_fov()
	ui.call("play_input", "Enter")
	ui.call("journal_menu")
	dump(ui, "Reedbank journal")
	var term: Term = ui.get("term")
	var displayed: String = "".join(term.ch)
	if not displayed.contains("Day 1  The Reedbank Account") or not displayed.contains("Landing."):
		return false
	ui.call("close_all_menus")
	var clerk: Actor = Scripting.find(g, "reedbank_clerk")[0][1]
	ui.call("talk_menu", clerk)
	ui.call("_draw_to_term")
	var menus: Array = ui.get("menus")
	var keys: Dictionary = menus.back().get("keymap", {})
	for key: String in keys:
		if keys[key]["t"] == "The Reedbank death":
			ui.call("menu_input", key)
			dump(ui, "Reedbank report to Customs")
			return g.journal.get("reedbank_account", 0) == 20
	return false

func check_loot_menu(ui: Control) -> bool:
	var game: Game = ui.get("g")
	var player: Actor = game.player
	var bread: int = player.count_item("bread")
	var torches: int = player.count_item("torch")
	var gold: int = player.gold
	var pos := Vector2i(player.x, player.y)
	var container: Dictionary = {"type": "container", "name": "crate", "persistent": true,
		"items": [Item.make("bread"), Item.make("torch"), Item.make("bread", 2), Item.make("gold", 7)]}
	game.map.features[game.map.idx(pos.x, pos.y)] = container
	ui.call("play_input", "Enter")
	if ui.get("screen") != "menu":
		push_error("Searching a crate did not open a loot menu")
		return false
	dump(ui, "container loot")
	ui.call("menu_input", "Down")
	ui.call("menu_input", "Enter")
	ui.call("menu_input", "Escape")
	if player.count_item("torch") != torches + 1 or player.count_item("bread") != bread \
			or container["items"].size() != 2 or ui.get("screen") != "play":
		push_error("Taking the selected stack or leaving the rest behind failed")
		return false
	ui.call("play_input", "g")
	ui.call("_draw_to_term")
	var menu: Dictionary = (ui.get("menus") as Array).back()
	var first_row: int = menu["rows"].find_key("1")
	var span: Vector2i = menu["span"]
	ui.call("mouse_pressed", Vector2i(span.x + 3, first_row), MOUSE_BUTTON_LEFT)
	if player.count_item("bread") != bread + 3 or container["items"].size() != 1:
		push_error("Clicking a loot row did not take the combined stack")
		return false
	ui.call("_draw_to_term")
	ui.call("menu_input", "Tab")
	if player.gold != gold + 7 or not container["items"].is_empty() or ui.get("screen") != "play":
		push_error("Take all did not empty the crate and return to the map")
		return false
	return true

func check_timing_sidebar(ui: Control) -> bool:
	ui.call("_draw_to_term")
	var term: Term = ui.get("term")
	var side: int = ui.get_script().get_script_constant_map()["SIDE_X"]
	var rows: Array[String] = []
	for y: int in term.rows:
		rows.append("".join(term.ch.slice(y * term.cols + side, (y + 1) * term.cols)).rstrip(" "))
	var g: Game = ui.get("g")
	var step: int = Rules.move_ticks(g.player.move_speed())
	var swing: int = Combat.swing_ticks(g.player, Rules.swing_charge(g.player.swing))
	var costs: String = "Move %d  Swing %d  Cast %d" % [step, swing, Rules.act("aCastSeconds")]
	if not rows.any(func(row: String) -> bool: return row.begins_with("Turn ") and row.ends_with(")")) \
			or not rows.has(costs) or not rows.has("Seyda Neen") \
			or not rows.any(func(row: String) -> bool: return row.begins_with("Collectibles")):
		push_error("The timing, settlement, and collectibles readouts must all fit in the sidebar")
		return false
	return true

func check_terminal_font(ui: Control) -> bool:
	var constants: Dictionary = ui.get_script().get_script_constant_map()
	var font: Font = constants["TERMINAL_FONT"]
	if font.get_font_name() != "Source Code Pro":
		push_error("The terminal must use the bundled Source Code Pro font")
		return false
	for glyph: String in ["@", "~", "□", "↑", "→", "↓", "←", "┌", "─", "┘", "é"]:
		if not font.has_char(glyph.unicode_at(0)):
			push_error("Source Code Pro is missing the terminal glyph " + glyph)
			return false
	var terrain_atlas: Texture2D = constants["TERRAIN_ATLAS"]
	var atlas_regions: Dictionary = ui.get("cp437_regions")
	if terrain_atlas.get_size() != Vector2(192, 192) or atlas_regions.size() != 256:
		push_error("The regional atlas must cover all 256 CP437 cells")
		return false
	var variants: Dictionary = constants["REGION_TERRAIN_GLYPHS"]
	for terrain: String in WorldGen.REGIONAL_TERRAIN:
		var display: String = ui.call("_region_display_terrain", terrain)
		if str(variants.get(display, "")).is_empty():
			push_error("The world map needs a glyph for terrain " + terrain)
			return false
		for glyph: String in variants[display]:
			if not atlas_regions.has(glyph):
				push_error("Terrain glyph is missing from the CP437 atlas: " + glyph)
				return false
	return true

func check_terminal_grid(ui: Control, expected_rows: int) -> bool:
	var cell: Vector2 = ui.get("cell")
	var term: Term = ui.get("term")
	var native_cell := Vector2(16, 24)
	var native_size: Vector2 = Vector2(112, expected_rows) * native_cell
	var expected_scale: float = minf(ui.size.x / native_size.x, ui.size.y / native_size.y)
	if term.rows != expected_rows or cell.x <= 0 or not cell.is_equal_approx(native_cell * expected_scale):
		push_error("The terminal must fit this view's native cell dimensions uniformly")
		return false
	var origin: Vector2 = ui.get("origin")
	var at := Vector2i(8, 5)
	var center: Vector2 = origin + (Vector2(at) + Vector2(0.5, 0.5)) * cell
	if ui.call("_cell_at", center) != at or ui.call("_cell_at", origin - cell * 0.5) != Vector2i(-1, -1):
		push_error("Mouse coordinates did not align with the scaled terminal grid")
		return false
	return true

func check_settlement_visibility(ui: Control, g: Game) -> bool:
	ui.call("_draw_to_term")
	var term: Term = ui.get("term")
	var map_offset: Vector2i = Vector2i(2, 3) - WorldGen.region_origin()
	var known: Vector2i = Vector2i(11, 16) + map_offset
	var unknown: Vector2i = Vector2i(11, -1) + map_offset
	var cell: Vector2 = ui.get("cell")
	var origin: Vector2 = ui.get("origin")
	var known_pointer: Vector2 = origin + (Vector2(known) + Vector2(0.5, 0.5)) * cell
	var unknown_pointer: Vector2 = origin + (Vector2(unknown) + Vector2(0.5, 0.5)) * cell
	var normal: String = "".join(term.ch)
	if normal.contains("Seyda Neen") or normal.contains("Solstheim") or normal.contains("Ald-ruhn"):
		push_error("Location names should appear only as floating hover labels")
		return false
	if normal.contains("Road") or normal.contains("Farmland"):
		push_error("The world map should show terrain without road or farmland labels")
		return false
	if ui.call("_world_label_at", known_pointer) != "Seyda Neen" or ui.call("_world_label_at", unknown_pointer) != "":
		push_error("Hovering should name discovered locations only during play")
		return false
	var motion := InputEventMouseMotion.new()
	motion.position = known_pointer
	ui.call("_unhandled_input", motion)
	if ui.call("_world_label_at", ui.get("world_pointer")) != "Seyda Neen":
		push_error("Mouse motion did not target the settlement label")
		return false
	ui.call("_clear_world_pointer")
	if ui.call("_world_label_at", ui.get("world_pointer")) != "":
		push_error("The location tooltip should clear when the pointer leaves")
		return false
	term.clear()
	ui.call("draw_region", true)
	var footprints: int = 0
	for sites: Dictionary in [DB.region["towns"], DB.region["map_locations"]]:
		for site: Dictionary in sites.values():
			for at: Vector2i in WorldGen.town_cells(site, true):
				var pos: Vector2i = at + map_offset
				if term.ch[pos.y * term.cols + pos.x] != "□":
					push_error("The reference preview is missing a footprint marker")
					return false
				footprints += 1
	if footprints != 101 or ui.call("_world_label_at", unknown_pointer) != "Ald-ruhn":
		push_error("The preview must show 101 reference cells with hover names")
		return false
	var last_row := Vector2i(55, 39) + Vector2i(2, 3)
	var sea_index: int = last_row.y * term.cols + last_row.x
	if term.rows <= last_row.y or not "~≈".contains(term.ch[sea_index]) or term.text_cells[sea_index] != 0:
		push_error("The expanded region is cropped at the bottom")
		return false
	var sea_glyphs: Dictionary = {}
	for y: int in range(3, last_row.y + 1):
		var index: int = y * term.cols + last_row.x
		var glyph: String = term.ch[index]
		if glyph != normal[index]:
			push_error("Revealing the footprints reshuffled the terrain glyphs")
			return false
		sea_glyphs[glyph] = true
	if not sea_glyphs.has("~") or not sea_glyphs.has("≈"):
		push_error("The open sea did not render with both CP437 wave glyphs")
		return false
	var road := Vector2i(11, 14)
	var road_cell: Vector2i = road + map_offset
	var road_index: int = road_cell.y * term.cols + road_cell.x
	var ground: String = ui.call("_region_display_terrain", WorldGen.terrain_at(road))
	var ground_glyph: String = ui.call("_region_terrain_glyph", ground, road)
	if normal[road_index] != ground_glyph or term.ch[road_index] != ground_glyph:
		push_error("The world map should draw the terrain beneath a road")
		return false
	if normal.contains("Rocky hills") or not normal.contains("Highlands"):
		push_error("The world map should have one Highlands entry")
		return false
	if g.discovered_towns.size() != 1 or not g.discovered_towns.has("gulls_rest"):
		push_error("Showing the test overlay changed the player's discoveries")
		return false
	return true

func check_chunk_edges(ui: Control, g: Game) -> bool:
	var home: String = g.map.id
	var original := Vector2i(g.player.x, g.player.y)
	var trail: Vector2i = WorldGen.trail_edge(Vector2i.UP, Vector2i(g.map.w, g.map.h))
	g.player.x = trail.x
	g.player.y = trail.y + 1
	g.update_fov()
	ui.call("_draw_to_term")
	var term: Term = ui.get("term")
	var map_layer: Term = ui.get("map_term")
	var origin: Vector2i = ui.call("cam")
	var screen_at: Vector2i = trail - origin
	var index: int = screen_at.y * map_layer.cols + screen_at.x
	if map_layer.ch[index] != "↑" or map_layer.bg[index] == Color.BLACK:
		push_error("The north trail lacks a visible chunk edge and crossing arrow")
		return false
	var constants: Dictionary = ui.get_script().get_script_constant_map()
	var zoom: float = constants["MAP_ZOOM"]
	if map_layer.cols >= g.map.w or map_layer.rows >= g.map.h:
		push_error("The zoomed viewport must exclude at least one edge on each axis")
		return false
	var ui_origin: Vector2 = ui.get("origin")
	var cell: Vector2 = ui.get("cell")
	var motion := InputEventMouseMotion.new()
	motion.position = ui_origin + (Vector2(screen_at) + Vector2(0.5, 0.5)) * cell * zoom
	ui.call("_unhandled_input", motion)
	if ui.get("hover") != trail:
		push_error("The local pointer did not hit the enlarged map tile")
		return false
	motion.position = ui_origin + Vector2(constants["SIDE_X"] + 0.5, 2.5) * cell
	ui.call("_unhandled_input", motion)
	if ui.get("hover") != Vector2i(-1, -1):
		push_error("The sidebar must stay outside the zoomed map's hit area")
		return false
	g.player.y = trail.y
	g.update_fov()
	ui.call("_draw_to_term")
	if not "".join(term.ch).contains("Step north to cross"):
		push_error("The player cannot see how to cross from the trail end")
		return false
	ui.call("play_input", "Up")
	if g.map.id == home:
		push_error("Stepping through the marked north edge did not change chunks")
		return false
	var west: Vector2i = g.regional_position()
	while WorldGen.terrain_at(west + Vector2i.LEFT) != "~":
		west += Vector2i.LEFT
	var coastal_chunk: Vector2i = west * WorldGen.CHUNKS_PER_TILE + Vector2i(0, WorldGen.CENTER_CHUNK.y)
	g.travel(WorldGen.local_id(coastal_chunk), "", Vector2i(1, WorldGen.TRAILHEAD.y))
	ui.call("_draw_to_term")
	if not "".join(term.ch).contains("West edge · open water"):
		push_error("The coast is not identified as open water")
		return false
	g.travel(home, "", original)
	return true

func check_collectibles_key(ui: Control, g: Game) -> bool:
	var home: String = g.map.id
	var original := Vector2i(g.player.x, g.player.y)
	var coast: Vector2i = WorldGen.site_chunk({"at": [11, 14]})
	g.travel(WorldGen.local_id(coast), "", WorldGen.TRAILHEAD)
	ui.call("_draw_to_term")
	var term: Term = ui.get("term")
	var buffer: String = "".join(term.ch)
	var style: Dictionary = DB.tables["plants"]["ampoule_pod"]
	var label: String = style["name"]
	var i: int = buffer.find(label)
	var ok: bool = (buffer.contains("Collectibles · [Enter/g] harvest") and i >= 2
		and term.ch[i - 2] == style["glyph"] and term.fg[i - 2] == Term.col(style["color"]))
	if not ok:
		push_error("The local key should show Draggle-Tail with the same glyph and color as the map")
	g.travel(home, "", original)
	return ok

func check_boat_menu(ui: Control, g: Game) -> bool:
	var home: String = g.map.id
	var original := Vector2i(g.player.x, g.player.y)
	for route: Array in [["hla_oad", "baleni_salavel", "Baleni Salavel", "Gnaar Mok (13 gold)", "Hla Oad"],
			["gnaar_mok", "valveli_arelas", "Valveli Arelas", "Hla Oad (16 gold)", "Gnaar Mok"]]:
		g.town_arrival(route[0])
		var operators: Array = g.map.actors.filter(func(a: Actor) -> bool: return a.def_id == route[1])
		if operators.size() != 1:
			push_error("Expected one %s at the dock" % route[2])
			return false
		ui.call("talk_menu", operators[0])
		ui.call("_draw_to_term")
		var term: Term = ui.get("term")
		var body: String = "".join(term.ch)
		ui.call("close_all_menus")
		if not (body.contains(route[2]) and body.contains("Shipmaster")
				and body.contains("Take a boat to " + route[3]) and not body.contains("Take a boat to " + route[4])):
			push_error("%s should be named and offer the route from the current dock" % route[2])
			return false
	g.travel(home, "", original)
	return true

func check_town_floor_keys(ui: Control, g: Game) -> bool:
	var home: String = g.map.id
	var original := Vector2i(g.player.x, g.player.y)
	g.town_arrival("harrowmead")
	var street: String = g.map.id
	for index: int in g.map.features:
		if g.map.features[index].get("to") != "interior:fort_pelagiad_lower":
			continue
		var pos := Vector2i(index % g.map.w, index / g.map.w)
		g.player.x = pos.x
		g.player.y = pos.y
		if ui.call("describe", pos.x, pos.y).contains("closed"):
			break
		ui.call("play_input", ">")
		if g.map.id != "interior:fort_pelagiad_lower":
			break
		ui.call("play_input", "<")
		if g.map.id == street:
			g.travel(home, "", original)
			return true
		break
	push_error("The fort stairs should be open and respond to > and <")
	return false

func check_ramp_keys(ui: Control, g: Game) -> bool:
	var home: String = g.map.id
	var original := Vector2i(g.player.x, g.player.y)
	var site: Dictionary = DB.region["elevation"][0]
	var chunk: Vector2i = WorldGen.site_chunk(site)
	var foot: Vector2i = WorldGen.authored_tile(WorldGen.coords(site["ramps"][0]["lower"]))
	var landing: Vector2i = WorldGen.authored_tile(WorldGen.coords(site["ramps"][0]["upper"]))
	g.travel(WorldGen.local_id(chunk), "", foot + Vector2i.DOWN)
	ui.call("_draw_to_term")
	var camera: Vector2i = ui.call("cam")
	var map_term: Term = ui.get("map_term")
	var cell: Vector2i = foot - camera
	if map_term.ch[cell.y * map_term.cols + cell.x] != "▲":
		push_error("The uphill ramp should be drawn as a triangle")
		return false
	ui.call("play_input", "Up")
	ui.call("_draw_to_term")
	var term: Term = ui.get("term")
	if not "".join(term.ch).contains("Walk north to climb"):
		push_error("Standing on the ramp should show the direction of ascent")
		return false
	ui.call("play_input", "Up")
	ui.call("play_input", "Right")
	ui.call("_draw_to_term")
	camera = ui.call("cam")
	cell = landing - camera
	var terrain_below: Vector2i = foot - camera
	if g.map.id != WorldGen.local_id(chunk, 1) or not "".join(term.ch).contains("Z +1") \
			or map_term.ch[cell.y * map_term.cols + cell.x] != "▼" \
			or map_term.ch[terrain_below.y * map_term.cols + terrain_below.x] != ".":
		push_error("Walking up the ramp should reveal the upper elevation and its downhill triangle")
		return false
	ui.call("play_input", "Left")
	ui.call("play_input", "Down")
	if g.map.id != WorldGen.local_id(chunk):
		push_error("Walking downhill should return to the surface")
		return false
	g.travel(home, "", original)
	return true

func check_location_titles(ui: Control, g: Game) -> bool:
	var home: String = g.map.id
	var original := Vector2i(g.player.x, g.player.y)
	g.town_arrival("caldwick")
	ui.call("_draw_to_term")
	var term: Term = ui.get("term")
	var side: int = int(ui.get_script().get_script_constant_map()["SIDE_X"])
	var start: int = 13 * term.cols + side
	var length: int = term.cols - side
	if not "".join(term.ch).substr(start, length).begins_with("Balmora"):
		push_error("The sidebar should name Balmora inside the settlement")
		return false
	var hillside: Dictionary = DB.region["elevation"][0]
	g.travel(WorldGen.local_id(WorldGen.site_chunk(hillside)), "", WorldGen.TRAILHEAD)
	ui.call("_draw_to_term")
	if not "".join(term.ch).substr(start, length).strip_edges().is_empty():
		push_error("The yellow location header should be blank outside a settlement")
		return false
	g.travel(home, "", original)
	return true
