extends SceneTree
## Drives the real UI headlessly and dumps the character buffer as text.
## godot --headless --path . --script tests/ui_smoke.gd

func dump(ui: Control, title: String) -> void:
	ui.call("_draw_to_term")
	var t: Term = ui.get("term")
	print("---------------- ", title)
	for y: int in t.rows:
		var line: String = ""
		for x: int in t.cols:
			line += t.ch[y * t.cols + x]
		print(line.rstrip(" "))

func _init() -> void:
	var ui: Control = (load("res://ui/main.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await process_frame
	await process_frame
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
	var town: Dictionary = DB.towns["gulls_rest"]
	var origin := Vector2i(int(town["x"]), int(town["y"]))
	var tradehouse: Dictionary = town["buildings"][1]
	var stair: Array = tradehouse["upper"]["stairs"]
	var landing: Vector2i = origin + Vector2i(int(tradehouse["x"]) + int(stair[0]), int(tradehouse["y"]) + int(stair[1]))
	var start := Vector2i(g.player.x, g.player.y)
	g.player.x = landing.x
	g.player.y = landing.y
	g.update_fov()
	ui.call("play_input", ">")
	if g.map.id != WorldGen.UPPER_MAP or g.map.area_name(g.player.x, g.player.y) != "Tradehouse loft":
		push_error("Tradehouse stair controls could not reach the loft")
		quit(1)
		return
	dump(ui, "tradehouse loft")
	ui.call("play_input", "<")
	if g.map.id != "overworld" or Vector2i(g.player.x, g.player.y) != landing:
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
	if not smoke_reedbank(ui, g):
		push_error("Could not discover or report the Reedbank death through the game UI")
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
