extends SceneTree
## Renders the game window: godot --path . --script tests/screenshot.gd -- <out.png> [--world-footprints]

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else "user://shot.png"
	var ui: Control = (load("res://ui/main.tscn") as PackedScene).instantiate()
	root.add_child(ui)
	await process_frame
	ui.set("build", {"name": "Veyra", "race": "cindermarked", "omen": "lantern", "cls": "kilnmage"})
	ui.call("start_game")
	if "--world-footprints" in args:
		ui.set("region_preview", true)
		ui.call("show_page", Callable(ui, "draw_world_map"))
	else:
		for k: String in ["l", "l", "l", "j", "j"]:
			ui.call("play_input", k)
	for i: int in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var result: Error = root.get_texture().get_image().save_png(out)
	quit(0 if result == OK else 1)
