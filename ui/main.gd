extends Control
## Presentation layer. Reads simulation state from Game and turns key presses
## into Game.act_* calls. Nothing in engine/ depends on this file.

const COLS: int = 112
const ROWS: int = 40
const MAP_W: int = 78
const MAP_H: int = 31
const MAP_ZOOM: float = 1.375
const MAP_VIEW := Vector2i(56, 22)
const SIDE_X: int = 79
const LOG_Y: int = 32
const T := GameMap.T
const SETTLEMENT_MARKER: String = "□"
const SETTLEMENT_GOLD: String = "f5cd73"
const TERMINAL_FONT: Font = preload("res://ui/fonts/SourceCodePro-Regular.ttf")
const TERRAIN_ATLAS: Texture2D = preload("res://ui/fonts/Milazzo_CP437_12x12.png")
const ATLAS_COLUMNS: int = 16
const ATLAS_TILE_SIZE := Vector2i(12, 12)
# CP437 in atlas order, including the DOS graphics at 0x01–0x1F.
const CP437_GLYPHS: String = (
	"␀☺☻♥♦♣♠•◘○◙♂♀♪♫☼►◄↕‼¶§▬↨↑↓→←∟↔▲▼"
	+ " !\"#$%&'()*+,-./0123456789:;<=>?"
	+ "@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_"
	+ "`abcdefghijklmnopqrstuvwxyz{|}~⌂"
	+ "ÇüéâäàåçêëèïîìÄÅÉæÆôöòûùÿÖÜ¢£¥₧ƒ"
	+ "áíóúñÑªº¿⌐¬½¼¡«»░▒▓│┤╡╢╖╕╣║╗╝╜╛┐"
	+ "└┴┬├─┼╞╟╚╔╩╦╠═╬╧╨╤╥╙╘╒╓╫╪┘┌█▄▌▐▀"
	+ "αßΓπΣσµτΦΘΩδ∞φε∩≡±≥≤⌠⌡÷≈°∙·√ⁿ²■\u00a0"
)
const CELL_SIZE := Vector2(16, 24)
const REGION_MAP_CORNER := Vector2i(2, 3)
const LOCAL_FONT_SIZE: int = 22
const WORLD_FONT_SIZE: int = 19
const REGION_TERRAIN_GLYPHS: Dictionary[String, String] = {
	"~": "~~~~~~~≈", ":": "≈≈≈≡",
	".": "πππ╥", ";": "╓╓╓⌠",
	"f": "♣♣♣↑", "&": "♣♣♣♠", "s": "╫╫╫╥", "%": "╫╫╫╥",
	",": "∙", "^": "▲", "#": "###▓",
	"O": "Θ", "*": "▒▒▒▲", "Y": "♠♠♠↑",
}
const SEA_INK := Color("#2b4672")
const LOCAL_TERRAIN_GLYPHS: Dictionary[int, String] = {
	T.GRASS: "\"\"\"\"\"\"\"'", T.SWAMP: ",,,,,,,;",
	T.TREE: "TTT♣", T.REEDS: "|||||||╨",
	T.SAND: ".......·", T.ROCK: "^^^^^^^▒", T.SNOW: "*******+",
}
const TERRAIN_BACKGROUND_DARKEN: float = 0.83
const FRAME_EDGES: Dictionary = {
	"─": [Vector2.LEFT, Vector2.RIGHT], "│": [Vector2.UP, Vector2.DOWN],
	"┌": [Vector2.RIGHT, Vector2.DOWN], "┐": [Vector2.LEFT, Vector2.DOWN],
	"└": [Vector2.RIGHT, Vector2.UP], "┘": [Vector2.LEFT, Vector2.UP],
}
const EDGE_LABELS: Dictionary = {
	Vector2i.UP: ["North", "↑"], Vector2i.RIGHT: ["East", "→"],
	Vector2i.DOWN: ["South", "↓"], Vector2i.LEFT: ["West", "←"],
}

## Key name -> action. Follows the usual roguelike layout; see draw_help for the
## table shown to the player. keys.json in the user data folder overrides entries.
const DEFAULT_KEYS: Dictionary = {
	# movement: numpad, arrows, vi keys
	"KP 8": "n", "KP 2": "s", "KP 4": "w", "KP 6": "e", "KP 7": "nw", "KP 9": "ne", "KP 1": "sw", "KP 3": "se",
	"Up": "n", "Down": "s", "Left": "w", "Right": "e", "Home": "nw", "PageUp": "ne", "End": "sw", "PageDown": "se",
	"k": "n", "j": "s", "h": "w", "l": "e", "y": "nw", "u": "ne", "b": "sw", "n": "se",
	# Shift + direction: keep going that way
	"Shift+KP 8": "go_n", "Shift+KP 2": "go_s", "Shift+KP 4": "go_w", "Shift+KP 6": "go_e",
	"Shift+KP 7": "go_nw", "Shift+KP 9": "go_ne", "Shift+KP 1": "go_sw", "Shift+KP 3": "go_se",
	"Shift+Up": "go_n", "Shift+Down": "go_s", "Shift+Left": "go_w", "Shift+Right": "go_e",
	"Shift+Home": "go_nw", "Shift+PageUp": "go_ne", "Shift+End": "go_sw", "Shift+PageDown": "go_se",
	"K": "go_n", "J": "go_s", "H": "go_w", "L": "go_e", "Y": "go_nw", "U": "go_ne", "B": "go_sw", "N": "go_se",
	"KP 5": "wait", "5": "wait", ".": "wait", "KP 0": "explore", "0": "explore", "G": "travel", "_": "travel",
	"<": "stairs", ">": "stairs", "Enter": "interact", "o": "interact", "c": "close",
	# items
	"g": "pickup", ",": "pickup", "i": "inventory", "d": "drop", "w": "wield", "W": "wear", "T": "take_off",
	"q": "quaff", "r": "read", "e": "eat", "a": "apply",
	# fighting and magic
	"Tab": "autofight", "f": "fire", "z": "magic", "m": "magic", "Z": "recast", "'": "attack_mode", "v": "jump",
	# modes particular to these rules
	"s": "sneak", "D": "run", "R": "rest", "p": "pickpocket", "A": "alchemy",
	# information
	"x": "look", "X": "map", "M": "map", "@": "character", "C": "character", "E": "effects", "Q": "journal",
	"P": "messages", "Ctrl+p": "messages", "?": "help", "S": "save_quit", "Escape": "game_menu"}
const DIRV: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "w": Vector2i(-1, 0), "e": Vector2i(1, 0),
	"nw": Vector2i(-1, -1), "ne": Vector2i(1, -1), "sw": Vector2i(-1, 1), "se": Vector2i(1, 1)}

var term: Term
var map_term := Term.new(MAP_VIEW.x, MAP_VIEW.y)
var map_drawn: bool = false
var cell: Vector2 = CELL_SIZE
var grid_scale: float = 1.0
var cp437_regions: Dictionary[String, Rect2] = {}
var origin: Vector2 = Vector2.ZERO
var keys: Dictionary = {}

var g: Game
var screen: String = "menu"         # play | menu | page | prompt | target | dead | dir
var menus: Array = []               # stack of menu dictionaries
var page_draw: Callable
var prompt: Dictionary = {}
var cursor: Vector2i = Vector2i.ZERO
var target_cb: Callable
var target_label: String = ""
var dir_cb: Callable
var last_spell: String = ""
var hover: Vector2i = Vector2i(-1, -1)
var world_labels: Dictionary[Vector2i, String] = {}
var world_pointer := Vector2(-1, -1)
var fx_frames: Array = []
var fx_time: float = 0.0
var build: Dictionary = {}
var haggle: int = 0
var cg_open: bool = false           # the character creation sheet is underneath any menu
var cg_field: int = 0
var cg_preview: Actor
var auto: Dictionary = {}           # a journey in progress: {mode: path | dir | explore, ...}
var auto_time: float = 0.0
var seen_now: int = 0               # game time when the screen was last brought up to date
var last_cost: int = 0              # ticks the player's last action took

func _ready() -> void:
	DB.load_pack()
	term = Term.new(COLS, ROWS)
	for i: int in CP437_GLYPHS.length():
		var at := Vector2i(i % ATLAS_COLUMNS, i / ATLAS_COLUMNS)
		cp437_regions[CP437_GLYPHS[i]] = Rect2(Vector2(at * ATLAS_TILE_SIZE), Vector2(ATLAS_TILE_SIZE))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_window().mouse_exited.connect(_clear_world_pointer)
	keys = DEFAULT_KEYS.duplicate()
	var f := FileAccess.open("user://keys.json", FileAccess.READ)
	if f != null:
		var o: Variant = JSON.parse_string(f.get_as_text())
		if o is Dictionary:
			for k: String in o:
				keys[k] = o[k]
	get_tree().set_auto_accept_quit(false)
	resized.connect(_fit)
	_fit()
	title_menu()

func _fit() -> void:
	var grid_pixels: Vector2 = CELL_SIZE * Vector2(term.cols, term.rows)
	grid_scale = minf(size.x / grid_pixels.x, size.y / grid_pixels.y)
	cell = CELL_SIZE * grid_scale
	origin = ((size - grid_pixels * grid_scale) * 0.5).floor()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if g != null and not g.game_over:
			SaveGame.save(g)
		get_tree().quit()

func _process(delta: float) -> void:
	if fx_frames.is_empty():
		if not auto.is_empty():
			auto_time += delta
			if auto_time > 0.025:
				auto_time = 0.0
				_auto_step()
		return
	fx_time += delta
	if fx_time > 0.035:
		fx_time = 0.0
		fx_frames.pop_front()
		queue_redraw()

# ================================================================= drawing
func _draw() -> void:
	_draw_to_term()
	_paint()
	if _is_world_view():
		_paint_world_label()

func _is_world_view() -> bool:
	return screen == "region" or (screen == "page" and page_draw == Callable(self, "draw_world_map"))

func _draw_to_term() -> void:
	var next_rows: int = maxi(ROWS, (DB.region.get("tiles", []) as Array).size() + 6) if _is_world_view() else ROWS
	if term.rows != next_rows:
		term = Term.new(COLS, next_rows)
		_fit()
	term.clear()
	map_drawn = false
	match screen:
		"play", "target", "dir":
			draw_play()
		"menu":
			if g != null and menus.size() > 0 and menus[menus.size() - 1].get("overlay", false):
				draw_play()
			draw_menu()
		"page":
			page_draw.call()
		"region":
			draw_world_map()
		"chargen":
			draw_chargen()
		"prompt":
			draw_prompt()
		"dead":
			draw_dead()

func _paint() -> void:
	if grid_scale <= 0.0:
		return
	var world_view: bool = _is_world_view()
	var uses_terrain_atlas: bool = world_view and not DB.region.is_empty()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if uses_terrain_atlas else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	var native_font_size: int = WORLD_FONT_SIZE if world_view else LOCAL_FONT_SIZE
	var font_size: int = maxi(1, roundi(native_font_size * grid_scale))
	if map_drawn:
		var map_font_size: int = maxi(1, roundi(LOCAL_FONT_SIZE * grid_scale * MAP_ZOOM))
		_paint_grid(map_term, cell * MAP_ZOOM, map_font_size, false, false)
	_paint_grid(term, cell, font_size, world_view, uses_terrain_atlas)

func _paint_grid(buffer: Term, tile_size: Vector2, font_size: int, world_view: bool, uses_terrain_atlas: bool) -> void:
	var text_advance: float = minf(tile_size.x, TERMINAL_FONT.get_char_size("M".unicode_at(0), font_size).x)
	var glyph_inset: float = (tile_size.x - text_advance) * 0.5
	var baseline: float = (tile_size.y - TERMINAL_FONT.get_height(font_size)) * 0.5 + TERMINAL_FONT.get_ascent(font_size)
	var frame_width: float = maxf(1.0, roundf(grid_scale))
	var canvas: RID = get_canvas_item()
	for y: int in buffer.rows:
		var text_start: int = -1
		var text_left: float = 0.0
		for x: int in buffer.cols:
			var i: int = y * buffer.cols + x
			var rect := Rect2(origin + Vector2(x * tile_size.x, y * tile_size.y), tile_size)
			var glyph: String = buffer.ch[i]
			if buffer.bg[i] != Color.BLACK:
				var fill_rect: Rect2 = rect
				if world_view and glyph == SETTLEMENT_MARKER:
					fill_rect.size.y = tile_size.x
					fill_rect.position.y += (tile_size.y - tile_size.x) * 0.5
				draw_rect(fill_rect, buffer.bg[i])
			var glyph_x: float = rect.position.x + glyph_inset
			if buffer.text_cells[i] != 0:
				if text_start < 0:
					text_start = x
					text_left = rect.position.x
				glyph_x = text_left + (x - text_start) * text_advance
			else:
				text_start = -1
			if glyph == " ":
				continue
			var atlas_symbol: bool = uses_terrain_atlas or (
				map_drawn and glyph.unicode_at(0) >= 128 and glyph not in FRAME_EDGES)
			if atlas_symbol and buffer.text_cells[i] == 0 and cp437_regions.has(glyph):
				draw_texture_rect_region(TERRAIN_ATLAS, rect, cp437_regions[glyph], buffer.fg[i])
			elif glyph in FRAME_EDGES and buffer.text_cells[i] == 0:
				var center: Vector2 = rect.get_center()
				for direction: Vector2 in FRAME_EDGES[glyph]:
					draw_line(center, center + direction * tile_size * 0.5, buffer.fg[i], frame_width)
			else:
				var glyph_origin := Vector2(glyph_x, rect.position.y + baseline).round()
				TERMINAL_FONT.draw_char(canvas, glyph_origin, glyph.unicode_at(0), font_size, buffer.fg[i])

func _world_label_at(pointer: Vector2) -> String:
	return world_labels.get(_cell_at(pointer), "")

func _paint_world_label() -> void:
	var label: String = _world_label_at(world_pointer)
	if label.is_empty():
		return
	var font_size: int = maxi(10, roundi(WORLD_FONT_SIZE * grid_scale))
	var padding := Vector2(8, 4)
	var text_size: Vector2 = TERMINAL_FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var box_size: Vector2 = (text_size + padding * 2.0).ceil().min(size)
	var tile: Vector2 = origin + Vector2(_cell_at(world_pointer)) * cell
	var left: float = tile.x + cell.x + 4.0
	var top: float = tile.y - box_size.y - 4.0
	if top < 0.0:
		top = tile.y + cell.y + 4.0
	var box_pos: Vector2 = Vector2(left, top).clamp(Vector2.ZERO, size - box_size).floor()
	var box := Rect2(box_pos, box_size)
	draw_rect(box, Term.col("121319"))
	draw_rect(box, Term.col("8a7a50"), false, 1.0)
	var text_pos: Vector2 = box_pos + padding + Vector2(0, TERMINAL_FONT.get_ascent(font_size))
	draw_string(TERMINAL_FONT, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, maxf(1.0, box_size.x - 2.0 * padding.x), font_size, Term.col(SETTLEMENT_GOLD))

func cam() -> Vector2i:
	var offset := Vector2i(g.player.x, g.player.y) - MAP_VIEW / 2
	var bounds := Vector2i(g.map.w, g.map.h)
	if screen == "target":
		offset = offset.clamp(cursor - MAP_VIEW + Vector2i.ONE, cursor)
	return offset.clamp(Vector2i.ZERO, (bounds - MAP_VIEW).max(Vector2i.ZERO))

func draw_play() -> void:
	map_drawn = true
	map_term.clear()
	var m: GameMap = g.map
	var c: Vector2i = cam()
	var below: GameMap = null
	var below_offset := Vector2i.ZERO
	if m.kind == "local" and WorldGen.local_elevation(m.id) == 1:
		below = g.maps.get(WorldGen.local_id(WorldGen.local_coords(m.id)))
		if below != null:
			below_offset = Vector2i(below.w - m.w, below.h - m.h) / 2
	var edges: Dictionary = _chunk_edges(m)
	var exits: Dictionary = {}
	for direction: Vector2i in edges:
		var trail_end: Vector2i = WorldGen.trail_edge(direction, Vector2i(m.w, m.h))
		if edges[direction] and m.walkable(trail_end.x, trail_end.y):
			exits[trail_end] = EDGE_LABELS[direction][1]
	var rad: float = g.sight_radius()
	var dim_light: bool = m.dark or g.is_night()
	for sy: int in MAP_VIEW.y:
		for sx: int in MAP_VIEW.x:
			var x: int = c.x + sx
			var y: int = c.y + sy
			if not m.inb(x, y):
				continue
			var k: int = m.idx(x, y)
			if m.tiles[k] == T.VOID and below != null:
				var ground := Vector2i(x, y) + below_offset
				if below.inb(ground.x, ground.y) and below.explored[below.idx(ground.x, ground.y)] == 1:
					var tile: int = below.get_t(ground.x, ground.y)
					var info_below: Array = GameMap.INFO[T.TRAIL if tile in [T.RAMP_UP, T.RAMP_DOWN] else tile]
					map_term.put(sx, sy, info_below[0], Term.col(info_below[1]).darkened(0.74))
				continue
			if m.explored[k] == 0:
				continue
			var info: Array = GameMap.INFO[m.tiles[k]]
			var glyph: String = info[0]
			if m.kind == "local" and LOCAL_TERRAIN_GLYPHS.has(m.tiles[k]):
				var glyphs: String = LOCAL_TERRAIN_GLYPHS[m.tiles[k]]
				glyph = glyphs[hash(Vector2i(x, y)) % glyphs.length()]
			var color: Color = Term.col(info[1])
			var back: Color = Color.BLACK
			var vis: bool = m.visible[k] == 1
			var f: Dictionary = m.feature_at(x, y)
			if not edges.is_empty() and (x == 0 or y == 0 or x == m.w - 1 or y == m.h - 1):
				back = Term.col("192e36") if m.walkable(x, y) else Term.col("202940")
			var exit: String = exits.get(Vector2i(x, y), "")
			if f.is_empty() and exit != "":
				glyph = exit
				color = Term.col("8cf2df")
			elif not f.is_empty():
				match str(f["type"]):
					"chest":
						glyph = "="
						color = Term.col("e0b040")
					"corpse":
						glyph = "%"
						color = Term.col("a67e73")
					"container", "lookout":
						glyph = f.get("glyph", "%" if f["type"] == "container" else "^")
						color = Term.col("857966" if f.get("opened", false) and f.get("items", []).is_empty() else "d0b580")
					"marker":
						glyph = "!"
						color = Term.col("d0b580")
					"plant":
						var style: Dictionary = DB.tables["plants"][f["item"]]
						glyph = style["glyph"]
						color = Term.col(style["color"])
					"altar":
						glyph = "_"
						color = Term.col("80e0ff")
					"fixture":
						glyph = f["glyph"]
						color = Term.col("c7a980")
					"door":
						color = Term.col("ff6040") if int(f.get("lock", 0)) > 0 else color
			if vis:
				var its: Array = m.items.get(k, [])
				if not its.is_empty():
					var top: Item = its[its.size() - 1]
					glyph = top.glyph()
					color = Term.col(top.color())
				if dim_light:
					var d: float = Vector2(x - g.player.x, y - g.player.y).length()
					color = color.darkened(clampf(d / maxf(rad, 1.0), 0.0, 1.0) * 0.55)
			else:
				color = color.darkened(0.68)
			map_term.put(sx, sy, glyph, color, back if vis else back.darkened(0.6))
	for a: Actor in m.actors:
		if a.dead:
			continue
		var sx2: int = a.x - c.x
		var sy2: int = a.y - c.y
		if sx2 < 0 or sy2 < 0 or sx2 >= MAP_VIEW.x or sy2 >= MAP_VIEW.y:
			continue
		var seen: bool = m.is_visible(a.x, a.y)
		if not seen and g.player.eff("detect_life") > 0.0 and Vector2(a.x - g.player.x, a.y - g.player.y).length() * 6.0 <= g.player.eff("detect_life"):
			map_term.put(sx2, sy2, "?", Term.col("a040a0"))
			continue
		if not seen:
			continue
		var col: Color = Term.col(a.color)
		var back: Color = map_term.bg[sy2 * map_term.cols + sx2]
		if a.side == "hostile" and not a.aware:
			back = Term.col("202838")
		if a.is_helpless(g.now):
			back = Term.col("404010")
		if a.side == "ally":
			back = Term.col("103018")
		map_term.put(sx2, sy2, a.glyph, col, back)
	if not fx_frames.is_empty():
		for cellfx: Array in fx_frames[0]:
			var p: Vector2i = cellfx[0]
			map_term.put(p.x - c.x, p.y - c.y, cellfx[1], Term.col(cellfx[2]))
	if screen == "target":
		var tx: int = cursor.x - c.x
		var ty: int = cursor.y - c.y
		if tx >= 0 and ty >= 0 and tx < MAP_VIEW.x and ty < MAP_VIEW.y:
			var i: int = ty * map_term.cols + tx
			map_term.bg[i] = Term.col("806000")
			if map_term.ch[i] == " ":
				map_term.ch[i] = "X"
				map_term.fg[i] = Term.col("ffff00")
	for y: int in ROWS:
		term.put(MAP_W, y, "|", Term.col("303038"))
	for x: int in MAP_W:
		term.put(x, MAP_H, "-", Term.col("303038"))
	draw_sidebar(edges)
	draw_log()

func _chunk_edges(m: GameMap) -> Dictionary:
	var edges: Dictionary = {}
	if m.kind == "local" and WorldGen.local_elevation(m.id) == 0:
		var chunk: Vector2i = WorldGen.local_coords(m.id)
		for direction: Vector2i in EDGE_LABELS:
			edges[direction] = WorldGen.has_local_chunk(chunk + direction)
	return edges

func _ramp_hint(ramp: Dictionary) -> String:
	var direction: Array = EDGE_LABELS[WorldGen.coords(ramp["step"])]
	var up: bool = WorldGen.local_elevation(ramp["to"]) > WorldGen.local_elevation(g.map.id)
	return "Walk %s to %s" % [str(direction[0]).to_lower(), "climb" if up else "descend"]

func draw_sidebar(edges: Dictionary) -> void:
	var p: Actor = g.player
	var x: int = SIDE_X
	var w: int = COLS - SIDE_X - 1
	var key_top: int = _draw_collectibles_key(x, 32, w)
	var y: int = 0
	term.text(x, y, p.name, "ffffff", w)
	y += 1
	term.text(x, y, "%s %s  Lv %d" % [DB.races[p.race]["name"], p.cls_name, p.level], "a0a0a0", w)
	y += 2
	term.bar(x, y, w, p.hp / p.max_hp(), "c03030", " Health  %d/%d" % [int(ceil(p.hp)), int(p.max_hp())])
	y += 1
	term.bar(x, y, w, p.mp / maxf(1.0, p.max_mp()), "3050c0", " Magicka %d/%d" % [int(p.mp), int(p.max_mp())])
	y += 1
	term.bar(x, y, w, maxf(0.0, p.fp) / p.max_fp(), "308030", " Fatigue %d/%d" % [int(p.fp), int(p.max_fp())])
	y += 2
	var enc: float = p.enc_ratio()
	term.text(x, y, "Armor %d   Load %d/%d" % [int(p.armor_rating()), int(p.carried()), int(p.capacity())], "ff6060" if enc > 1.0 else "c0c0c0", w)
	y += 1
	term.text(x, y, "Gold %d%s" % [p.gold, ("   Bounty %d" % p.bounty) if p.bounty > 0 else ""], "e0c040", w)
	y += 1
	var wp: Item = p.weapon()
	var wtxt: String = "fists"
	if wp != null:
		wtxt = "%s %d%%" % [wp.name(), int(wp.cond_ratio() * 100)]
	term.text(x, y, "Wield: " + wtxt, "c0c0c0", w)
	y += 1
	var modes: Array = []
	modes.append("Run" if p.running else "Walk")
	if p.sneaking:
		modes = ["Sneak:" + ("SEEN" if p.detected else "hidden")]
	modes.append(Rules.SWINGS[p.swing].capitalize())
	if p.pending_levels > 0:
		modes.append("LEVEL UP: rest")
	term.text(x, y, " ".join(modes), "ffff60" if p.pending_levels > 0 else ("80c0ff" if p.sneaking else "a0a0a0"), w)
	y += 1
	term.text(x, y, "Level progress %d/10" % p.level_progress, "707070", w)
	y += 2
	var settlement: String = g.current_settlement_name()
	if settlement != "":
		term.text(x, y, settlement, "ffff80", w)
	y += 1
	var time_label: String = g.clock() + ("  (night)" if g.is_night() else "")
	if g.map.kind == "local" and not WorldGen.elevation_site(WorldGen.local_coords(g.map.id)).is_empty():
		var z: int = WorldGen.local_elevation(g.map.id)
		time_label += "  ·  Z %s%d" % ["+" if z > 0 else "", z]
	term.text(x, y, time_label, "a0a0c0", w)
	y += 1
	# Time in turns (100 units each) and what the last action cost.
	term.text(x, y, "Turn %.1f  (+%d)" % [Rules.turns(g.now), last_cost], "a0a0c0", w)
	y += 1
	var step: int = Rules.move_ticks(p.move_speed())
	term.text(x, y, "Move %s  Swing %d  Cast %d" % [str(step) if step < 100 * Rules.TPS else "-",
		Combat.swing_ticks(p, Rules.swing_charge(p.swing)), Rules.act("aCastSeconds")], "808090", w)
	y += 2
	var size_in_tiles := Vector2i(g.map.w, g.map.h)
	var position_on_map := Vector2i(p.x, p.y)
	var underfoot: Dictionary = g.map.feature_at(p.x, p.y)
	if underfoot.get("type") == "ramp":
		term.text(x, y, _ramp_hint(underfoot), "dfc999", w)
		y += 1
	for direction: Vector2i in edges:
		var trail_end: Vector2i = WorldGen.trail_edge(direction, size_in_tiles)
		var offset: Vector2i = position_on_map - trail_end
		var distance: int = absi(offset.x if direction.x != 0 else offset.y)
		if distance > 2:
			continue
		var label: Array = EDGE_LABELS[direction]
		if not edges[direction]:
			term.text(x, y, "%s edge · open water" % label[0], "8bacd3", w)
		elif position_on_map == trail_end:
			term.text(x, y, "%s Step %s to cross" % [label[1], str(label[0]).to_lower()], "8cf2df", w)
		else:
			term.text(x, y, "%s edge · %s marks the trail" % [label[0], label[1]], "8cf2df", w)
		y += 1
	var shown: Dictionary = {}
	for e: Dictionary in p.effects:
		if int(e["left"]) < 0 and str(e.get("src", "")) == "ability":
			continue
		var lbl: String = DB.effect_label({"eff": e["eff"], "arg": e.get("arg", ""), "mag": int(e["mag"])})
		if int(e["left"]) >= 0:
			lbl += " %ds" % int(e["left"])
		if shown.has(lbl) or y > 24 or y >= key_top:
			continue
		shown[lbl] = true
		term.text(x, y, lbl, "ff80a0" if DB.effects[e["eff"]].get("harmful", false) else "80c0ff", w)
		y += 1
	y = maxi(y + 1, 20)
	for a: Actor in g.map.actors:
		if a.is_player or a.dead or not g.map.is_visible(a.x, a.y) or y > 30 or y >= key_top - 1:
			continue
		var frac: float = a.hp / a.max_hp()
		var state: String = "unhurt"
		if frac < 0.25:
			state = "nearly dead"
		elif frac < 0.5:
			state = "badly hurt"
		elif frac < 0.75:
			state = "wounded"
		elif frac < 1.0:
			state = "scratched"
		var colr: String = "ff8060" if a.side == "hostile" else ("80ff80" if a.side == "ally" else "c0c0c0")
		term.put(x, y, a.glyph, Term.col(a.color))
		var extra: String = ""
		if a.side == "hostile":
			extra = " (%s%s)" % [state, "" if a.aware else ", unaware"]
		term.text(x + 2, y, a.name + extra, colr, w - 2)
		y += 1
	if hover.x >= 0:
		var lines: PackedStringArray = Term.wrap(describe(hover.x, hover.y), w)
		for i: int in mini(lines.size(), 4):
			term.text(x, 33 + i, lines[i], "909090", w)
	term.text(x, ROWS - 1, "? keys   Esc menu", "505050", w)

func _draw_collectibles_key(x: int, bottom: int, width: int) -> int:
	if g.map.kind != "local":
		return bottom + 1
	var available: Dictionary[String, bool] = {}
	for feature: Dictionary in g.map.features.values():
		if feature.get("type") == "plant":
			available[feature["item"]] = true
	var styles: Dictionary = DB.tables.get("plants", {})
	var entries: Array[Dictionary] = []
	var offset := Vector2i.ZERO
	for id: String in styles:
		if not available.has(id):
			continue
		var style: Dictionary = styles[id]
		var label: String = str(style.get("name", DB.items[id]["name"])).left(width - 2)
		var length: int = label.length() + 2
		if offset.x + length > width:
			offset = Vector2i(0, offset.y + 1)
		entries.append({"pos": offset, "label": label, "style": style})
		offset.x += length + 3
	var top: int = bottom
	if not entries.is_empty():
		top -= offset.y + 1
	var prompt_text: String = "g to pick up" if entries.is_empty() else "[Enter/g] harvest"
	term.text(x, top, "Collectibles · " + prompt_text, "a0a0b0", width)
	for entry: Dictionary in entries:
		var pos: Vector2i = entry["pos"] + Vector2i(x, top + 1)
		var style: Dictionary = entry["style"]
		term.put(pos.x, pos.y, style["glyph"], Term.col(style["color"]))
		term.text(pos.x + 2, pos.y, entry["label"], "c8c8c8")
	return top

func draw_log() -> void:
	var lines: Array = []
	var i: int = g.log.size() - 1
	var maxl: int = ROWS - LOG_Y
	while i >= 0 and lines.size() < maxl:
		var wrapped: PackedStringArray = Term.wrap(str(g.log[i][0]), MAP_W - 1)
		for j: int in range(wrapped.size() - 1, -1, -1):
			lines.push_front([wrapped[j], g.log[i][1], i])
		i -= 1
	while lines.size() > maxl:
		lines.pop_front()
	var y: int = LOG_Y
	for l: Array in lines:
		var colr: Color = Term.col(l[1])
		if int(l[2]) < g.log.size() - 4:
			colr = colr.darkened(0.45)
		for k: int in str(l[0]).length():
			term.put(k, y, str(l[0])[k], colr, Color.BLACK, true)
		y += 1
	if screen == "target":
		term.fill(0, MAP_H, MAP_W, 1)
		term.text(0, MAP_H, "%s  [dir keys: move, Shift: far, Tab: next foe, Enter: confirm, Esc: cancel]  %s" % [target_label, describe(cursor.x, cursor.y)], "ffff60", MAP_W)
	elif screen == "dir":
		term.fill(0, MAP_H, MAP_W, 1)
		term.text(0, MAP_H, target_label + "  [choose a direction, Esc: cancel]", "ffff60", MAP_W)

func describe(x: int, y: int) -> String:
	var m: GameMap = g.map
	if not m.inb(x, y) or m.explored[m.idx(x, y)] == 0:
		return ""
	var parts: Array = []
	if m.is_visible(x, y):
		var a: Actor = m.actor_at(x, y)
		if a != null:
			var s: String = a.name
			if not a.is_player:
				s += " (lv %d, %s; move %d, swing %d-%d)" % [a.level, a.side, Rules.move_ticks(a.move_speed()),
					Combat.swing_ticks(a, 0.0), Combat.swing_ticks(a, 1.0)]
				var w: Item = a.weapon()
				if w != null:
					s += ", wielding " + w.name()
			parts.append(s)
		for it: Item in m.items_at(x, y):
			parts.append(it.label())
	var tile: int = m.get_t(x, y)
	var f: Dictionary = m.feature_at(x, y)
	if not f.is_empty():
		if f["type"] == "ramp":
			parts.append("%s · %s" % [f["name"], _ramp_hint(f)])
			return ", ".join(parts)
		var fs: String = str(f.get("name", f["type"]))
		if f.get("opened", false) and f.get("items", []).is_empty():
			fs += " (empty)"
		if int(f.get("lock", 0)) > 0:
			fs += " (locked %d)" % int(f["lock"])
		if f["type"] == "dungeon_entrance" or (
				f["type"] == "stairs" and not f.get("town_floor", false) and not f.get("same_xy", false) and tile == T.DOWN
				and not DB.dungeon_is_open(str(f["to"]).get_slice(":", 0))):
			fs += " (closed)"
		parts.append(fs)
	if tile in [T.DOOR, T.DOOR_OPEN]:
		var area: String = m.area_name(x, y)
		if area != m.name:
			parts.append(area)
	var names: Dictionary = {T.FLOOR: "floor", T.WALL: "wall", T.DOOR: "closed door", T.DOOR_OPEN: "open door", T.WATER: "shallows",
		T.DEEP: "deep water", T.GRASS: "grass", T.TREE: "tree", T.SWAMP: "Bitter Coast swamp", T.ROAD: "road", T.SAND: "mudflat", T.ASH: "ashland",
		T.ROCK: "rock", T.DOWN: "way down", T.UP: "way up", T.REEDS: "reeds", T.BRIDGE: "bridge", T.LAVA: "lava",
		T.WOOD_WALL: "timber wall", T.PLANK: "plank floor", T.SNOW: "snow", T.FIELD: "field",
		T.HIGHROAD: "highroad", T.TRAIL: "trail"}
	parts.append(str(names.get(tile, "ground")))
	return ", ".join(parts)

# ================================================================= menus
## entry: {t: text, c: colour, f: Callable (selectable if present), r: right text, d: description line}
func open_menu(title: String, entries: Array, opts: Dictionary = {}) -> void:
	var m: Dictionary = {"title": title, "entries": entries, "page": 0, "body": opts.get("body", ""),
		"overlay": opts.get("overlay", false), "on_close": opts.get("on_close", Callable()),
		"rebuild": opts.get("rebuild", Callable()), "footer": opts.get("footer", ""),
		"style": opts.get("style", ""), "sel": 0, "status": opts.get("status", ""), "asked": opts.get("asked", "")}
	menus.append(m)
	screen = "menu"
	queue_redraw()

func close_menu() -> void:
	if menus.is_empty():
		return
	var m: Dictionary = menus.pop_back()
	if (m["on_close"] as Callable).is_valid():
		(m["on_close"] as Callable).call()
	if menus.is_empty():
		screen = "play" if g != null else "menu"
		if cg_open and g == null:
			_cg_back()
		elif g == null:
			title_menu()
		else:
			after_action()
	else:
		refresh_menu()
	queue_redraw()

func close_all_menus() -> void:
	menus.clear()
	screen = "play"
	queue_redraw()

func refresh_menu() -> void:
	if menus.is_empty():
		return
	var m: Dictionary = menus[menus.size() - 1]
	if (m["rebuild"] as Callable).is_valid():
		var res: Dictionary = (m["rebuild"] as Callable).call()
		m["entries"] = res.get("entries", m["entries"])
		m["body"] = res.get("body", m["body"])
		m["title"] = res.get("title", m["title"])
		m["status"] = res.get("status", m["status"])
		m["asked"] = res.get("asked", m["asked"])
	queue_redraw()

const MENU_KEYS: String = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"

func _menu_layout(m: Dictionary) -> Dictionary:
	var body_lines: PackedStringArray = Term.wrap(str(m["body"]), COLS - 8) if str(m["body"]) != "" else PackedStringArray()
	var top: int = 3 + body_lines.size() + (1 if body_lines.size() > 0 else 0)
	var per_page: int = ROWS - top - 2
	# build rows, each entry takes 1 or 2 lines
	var pages: Array = [[]]
	var used: int = 0
	for e: Dictionary in m["entries"]:
		var need: int = 2 if e.has("d") else 1
		if used + need > per_page:
			pages.append([])
			used = 0
		(pages[pages.size() - 1] as Array).append(e)
		used += need
	return {"body": body_lines, "top": top, "pages": pages}

func draw_menu() -> void:
	if menus.is_empty():
		return
	var m: Dictionary = menus[menus.size() - 1]
	if m["style"] == "talk":
		draw_talk(m)
		return
	if m["style"] == "loot":
		draw_loot(m)
		return
	var lay: Dictionary = _menu_layout(m)
	var pages: Array = lay["pages"]
	m["page"] = clampi(int(m["page"]), 0, pages.size() - 1)
	var x0: int = 2
	var wd: int = COLS - 4
	if m["overlay"]:
		x0 = 4
		wd = MAP_W - 8
		term.fill(x0 - 2, 0, wd + 4, ROWS, Term.col("0a0a10"))
	term.text(x0, 1, str(m["title"]), "ffff80", wd)
	var y: int = 3
	for l: String in lay["body"]:
		term.text(x0, y, l, "c0c0e0", wd)
		y += 1
	y = int(lay["top"])
	var ki: int = 0
	m["keymap"] = {}
	m["rows"] = {}
	m["span"] = Vector2i(x0, x0 + wd)
	for e: Dictionary in pages[int(m["page"])]:
		var selectable: bool = e.has("f")
		var tx: int = x0
		if selectable and ki < MENU_KEYS.length():
			var key: String = MENU_KEYS[ki]
			(m["keymap"] as Dictionary)[key] = e
			(m["rows"] as Dictionary)[y] = key
			if e.has("d"):
				(m["rows"] as Dictionary)[y + 1] = key
			term.text(x0, y, key + ")", "e0c040")
			tx = x0 + 3
			ki += 1
		term.text(tx, y, str(e.get("t", "")), str(e.get("c", "d0d0d0" if selectable else "9090a0")), wd - 3)
		if e.has("r"):
			var r: String = str(e["r"])
			term.text(x0 + wd - r.length(), y, r, str(e.get("rc", "a0a0a0")))
		y += 1
		if e.has("d"):
			term.text(tx + 2, y, str(e["d"]), "707080", wd - 5)
			y += 1
	var foot: String = str(m["footer"])
	if pages.size() > 1:
		foot = "Page %d/%d  [PgUp/PgDn]  " % [int(m["page"]) + 1, pages.size()] + foot
	term.text(x0, ROWS - 1, foot + "  [Esc] back", "606070", wd)

# ---------------------------------------------------------------- conversation window
const TALK_KEYS: String = "123456789abcdefghijklmnopqrstuvwxyz"
const TALK_W: int = MAP_W - 4

## A framed conversation box over the map: speaker in the top border, what was
## said in the body with known topics picked out, numbered replies below.
func draw_talk(m: Dictionary) -> void:
	var inner: int = TALK_W - 4
	var body: PackedStringArray = Term.wrap(str(m["body"]), inner)
	var asked: String = str(m["asked"])
	var picks: Array = []
	for e: Dictionary in m["entries"]:
		if e.has("f"):
			picks.append(e)
	var head: int = body.size() + (2 if asked != "" else 0)
	var per_page: int = clampi(ROWS - 8 - head, 3, TALK_KEYS.length())
	var page_n: int = maxi(1, ceili(float(picks.size()) / per_page))
	m["page"] = clampi(int(m["page"]), 0, page_n - 1)
	var from: int = int(m["page"]) * per_page
	var count: int = mini(per_page, picks.size() - from)
	m["sel"] = clampi(int(m["sel"]), 0, maxi(0, count - 1))
	var hgt: int = head + count + 5
	var x0: int = (MAP_W - TALK_W) / 2
	var y0: int = maxi(0, (ROWS - hgt) / 2)
	var back: Color = Term.col("0c0c14")
	_draw_menu_frame(Rect2i(x0, y0, TALK_W, hgt), back)
	_talk_text(x0 + 2, y0, "[ %s ]" % str(m["title"]), "ffff80", back)
	var status: String = str(m["status"])
	if status != "":
		_talk_text(x0 + 2, y0 + hgt - 1, " %s " % status, "a09870", back)
	var foot: String = " [Esc] leave "
	if page_n > 1:
		foot = " Page %d/%d [PgUp/PgDn] " % [int(m["page"]) + 1, page_n] + foot
	_talk_text(x0 + TALK_W - 2 - foot.length(), y0 + hgt - 1, foot, "707080", back)
	var y: int = y0 + 2
	if asked != "":
		_talk_text(x0 + 2, y, ("> " + asked).left(inner), "707890", back)
		y += 2
	var known: Array = []
	if g != null:
		for tid: String in DB.dialogue_order:
			if g.topics.has(tid) and DB.dialogue[tid].get("type", "topic") == "topic":
				known.append(str(DB.dialogue[tid].get("name", tid)).to_lower())
	for l: String in body:
		_talk_text(x0 + 2, y, l, "d8d8e8", back)
		var low: String = l.to_lower()
		for nm: String in known:
			var at: int = low.find(nm)
			while at >= 0:
				_talk_text(x0 + 2 + at, y, l.substr(at, nm.length()), "60d0e0", back)
				at = low.find(nm, at + nm.length())
		y += 1
	y += 1
	m["keymap"] = {}
	m["rows"] = {}
	m["span"] = Vector2i(x0, x0 + TALK_W)
	var shown: Array = []
	for i: int in count:
		var e: Dictionary = picks[from + i]
		var key: String = TALK_KEYS[i]
		(m["keymap"] as Dictionary)[key] = e
		(m["rows"] as Dictionary)[y] = key
		shown.append(key)
		var row_back: Color = Term.col("26263a") if i == int(m["sel"]) else back
		if i == int(m["sel"]):
			term.fill(x0 + 1, y, TALK_W - 2, 1, row_back)
			_talk_text(x0 + 1, y, ">", "ffff80", row_back)
		_talk_text(x0 + 2, y, "[%s]" % key, "e0c040", row_back)
		_talk_text(x0 + 6, y, str(e.get("t", "")).left(inner - 4), str(e.get("c", "d0d0d0")), row_back)
		y += 1
	m["shown"] = shown

func _talk_text(x: int, y: int, s: String, hex: String, back: Color) -> void:
	term.text(x, y, s, hex, -1, back)

func _draw_menu_frame(bounds: Rect2i, back: Color) -> void:
	var edge: Color = Term.col("8a7a50")
	var left: int = bounds.position.x
	var top: int = bounds.position.y
	var right: int = bounds.end.x - 1
	var bottom: int = bounds.end.y - 1
	term.fill(left, top, bounds.size.x, bounds.size.y, back)
	for x: int in range(left + 1, right):
		term.put(x, top, "─", edge, back)
		term.put(x, bottom, "─", edge, back)
	for y: int in range(top + 1, bottom):
		term.put(left, y, "│", edge, back)
		term.put(right, y, "│", edge, back)
	term.put(left, top, "┌", edge, back)
	term.put(right, top, "┐", edge, back)
	term.put(left, bottom, "└", edge, back)
	term.put(right, bottom, "┘", edge, back)

func draw_loot(m: Dictionary) -> void:
	const WIDTH := 59
	const PAGE_SIZE := 10
	var entries: Array = m["entries"]
	var item_count: int = maxi(0, entries.size() - 1) # The last entry takes all remaining items.
	var pages: int = maxi(1, ceili(float(item_count) / PAGE_SIZE))
	m["page"] = clampi(int(m["page"]), 0, pages - 1)
	var first: int = int(m["page"]) * PAGE_SIZE
	var count: int = mini(PAGE_SIZE, item_count - first)
	m["sel"] = clampi(int(m["sel"]), 0, maxi(0, count - 1))
	var left: int = (MAP_W - WIDTH) / 2
	var top: int = 2
	var commands: int = top + maxi(1, count) + 3
	var back: Color = Term.col("0c0c14")
	_draw_menu_frame(Rect2i(left, top, WIDTH, commands - top + 3), back)
	term.text(left + 2, top, " " + str(m["title"]) + " ", "ffff80", WIDTH - 4, back)
	var shown: Array[String] = []
	m["keymap"] = {}
	m["rows"] = {}
	m["span"] = Vector2i(left + 1, left + WIDTH - 1)
	if count == 0:
		term.text(left + 3, top + 2, "Empty", "9090a0", -1, back)
	else:
		for i: int in count:
			var entry: Dictionary = entries[first + i]
			var key: String = TALK_KEYS[i]
			var y: int = top + 2 + i
			var selected: bool = i == int(m["sel"])
			var row_back: Color = Term.col("26263a") if selected else back
			var weight: String = entry["weight"]
			m["keymap"][key] = entry
			m["rows"][y] = key
			shown.append(key)
			term.fill(left + 1, y, WIDTH - 2, 1, row_back)
			term.text(left + 2, y, ("> " if selected else "  ") + key, "e0c040", -1, row_back)
			term.put(left + 7, y, entry["glyph"], Term.col(entry["c"]), row_back)
			term.text(left + 9, y, entry["t"], entry["c"], WIDTH - 13 - weight.length(), row_back)
			term.text(left + WIDTH - 3 - weight.length(), y, weight, "a0a0b0", -1, row_back)
		if pages > 1:
			term.text(left + 3, commands - 1, "Page %d/%d  [PgUp/PgDn]" % [int(m["page"]) + 1, pages], "9090a0", -1, back)
		m["keymap"]["Tab"] = entries.back()
		m["rows"][commands] = "Tab"
		term.text(left + 3, commands, "[Tab] Take all", "e0c040", -1, back)
		term.text(left + 3, commands + 2, " [Enter] Take selected ", "b0b0c0", -1, back)
	term.text(left + WIDTH - 15, commands + 2, " [Esc] Close ", "9090a0", -1, back)
	m["shown"] = shown

func menu_input(key: String) -> void:
	var m: Dictionary = menus[menus.size() - 1]
	if key == "Escape":
		close_menu()
		return
	if m["style"] in ["talk", "loot"]:
		var shown: Array = m.get("shown", [])
		if (key == "Up" or key == "KP 8") and not shown.is_empty():
			m["sel"] = posmod(int(m["sel"]) - 1, shown.size())
			queue_redraw()
			return
		if (key == "Down" or key == "KP 2") and not shown.is_empty():
			m["sel"] = posmod(int(m["sel"]) + 1, shown.size())
			queue_redraw()
			return
		if key == "Enter" and int(m["sel"]) < shown.size():
			key = str(shown[int(m["sel"])])
		if m["style"] == "talk" and (m.get("keymap", {}) as Dictionary).has(key):
			m["sel"] = 0
	if key == "PageDown" or key == "Right" or key == "Space":
		m["page"] = int(m["page"]) + 1
	elif key == "PageUp" or key == "Left":
		m["page"] = maxi(0, int(m["page"]) - 1)
	elif (m.get("keymap", {}) as Dictionary).has(key):
		var e: Dictionary = m["keymap"][key]
		(e["f"] as Callable).call()
		if g != null and g.game_over:
			show_death()
			return
		if screen == "menu" and not menus.is_empty():
			refresh_menu()
	queue_redraw()

func ask(text: String, initial: String, cb: Callable) -> void:
	prompt = {"text": text, "buf": initial, "cb": cb, "prev": screen}
	screen = "prompt"
	queue_redraw()

func draw_prompt() -> void:
	term.text(4, 10, str(prompt["text"]), "ffff80")
	term.text(4, 12, "> " + str(prompt["buf"]) + "_", "ffffff")
	term.text(4, 14, "[Enter] accept", "606070")

func show_page(draw_fn: Callable) -> void:
	page_draw = draw_fn
	screen = "page"
	queue_redraw()

# ================================================================= input
const SHIFTABLE: Array[String] = ["Up", "Down", "Left", "Right", "PageUp", "PageDown", "Home", "End"]

func key_name(ev: InputEventKey) -> String:
	var kc: int = ev.keycode
	var named: String = ""
	match kc:
		KEY_ESCAPE: named = "Escape"
		KEY_ENTER, KEY_KP_ENTER: named = "Enter"
		KEY_TAB: named = "Tab"
		KEY_UP: named = "Up"
		KEY_DOWN: named = "Down"
		KEY_LEFT: named = "Left"
		KEY_RIGHT: named = "Right"
		KEY_PAGEUP: named = "PageUp"
		KEY_PAGEDOWN: named = "PageDown"
		KEY_HOME: named = "Home"
		KEY_END: named = "End"
		KEY_BACKSPACE: named = "Backspace"
		KEY_SPACE: named = "Space"
		KEY_KP_PERIOD: named = "."
	if kc >= KEY_KP_0 and kc <= KEY_KP_9:
		named = "KP %d" % (kc - KEY_KP_0)
	if named != "":
		if ev.shift_pressed and (named in SHIFTABLE or named.begins_with("KP ")):
			return "Shift+" + named
		return named
	if ev.ctrl_pressed and kc >= KEY_A and kc <= KEY_Z:
		return "Ctrl+" + char(kc + 32)
	if ev.unicode >= 33 and ev.unicode < 127:
		return char(ev.unicode)
	return ""

## Screen cell under a window position.
func _cell_at(pos: Vector2, zoom: float = 1.0) -> Vector2i:
	if grid_scale <= 0.0:
		return Vector2i(-1, -1)
	var mp: Vector2 = (pos - origin) / (cell * zoom)
	return Vector2i(int(floor(mp.x)), int(floor(mp.y)))

func _unhandled_input(ev: InputEvent) -> void:
	var zoom: float = MAP_ZOOM if screen in ["play", "target", "dir"] else 1.0
	if ev is InputEventMouseMotion:
		var previous: Vector2i = _cell_at(world_pointer)
		world_pointer = (ev as InputEventMouseMotion).position
		var at: Vector2i = _cell_at(world_pointer, zoom)
		if _is_world_view():
			if at != previous:
				queue_redraw()
		else:
			mouse_moved(at)
		return
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.pressed:
			if not auto.is_empty():
				stop_auto()
				return
			fx_frames.clear()
			mouse_pressed(_cell_at(mb.position, zoom), mb.button_index)
		return
	if not (ev is InputEventKey) or not (ev as InputEventKey).pressed:
		return
	var key: String = key_name(ev as InputEventKey)
	if key == "":
		return
	if not auto.is_empty():
		stop_auto()
		return
	fx_frames.clear()
	key_pressed(key)

func _clear_world_pointer() -> void:
	world_pointer = Vector2(-1, -1)
	if _is_world_view():
		queue_redraw()

func key_pressed(key: String) -> void:
	match screen:
		"menu": menu_input(key)
		"page":
			screen = "play" if menus.is_empty() else "menu"
			queue_redraw()
		"region":
			region_input(key)
		"prompt": prompt_input(key)
		"chargen": chargen_input(key)
		"dead":
			if key == "Enter" or key == "Escape":
				g = null
				title_menu()
		"target": target_input(key)
		"dir":
			if key == "Escape":
				screen = "play"
			elif keys.has(key) and DIRV.has(keys[key]):
				screen = "play"
				dir_cb.call(DIRV[keys[key]])
				after_action()
			queue_redraw()
		"play": play_input(key)

# ---------------------------------------------------------------- mouse
func _map_cell(c: Vector2i) -> Vector2i:
	if g == null or c.x < 0 or c.y < 0 or c.x >= MAP_VIEW.x or c.y >= MAP_VIEW.y:
		return Vector2i(-1, -1)
	var v: Vector2i = c + cam()
	return v if g.map.inb(v.x, v.y) else Vector2i(-1, -1)

func mouse_moved(c: Vector2i) -> void:
	if screen == "menu" and not menus.is_empty():
		var m: Dictionary = menus[menus.size() - 1]
		var rows: Dictionary = m.get("rows", {})
		if m["style"] == "talk" and rows.has(c.y) and (m.get("shown", []) as Array).has(rows[c.y]):
			var at: int = (m["shown"] as Array).find(rows[c.y])
			if at != int(m["sel"]):
				m["sel"] = at
				queue_redraw()
		return
	if g == null or (screen != "play" and screen != "target"):
		return
	var h: Vector2i = _map_cell(c)
	if h != hover:
		hover = h
		if screen == "target" and h.x >= 0:
			cursor = h
		queue_redraw()

## Left button acts, right button looks or backs out, the wheel turns pages.
func mouse_pressed(c: Vector2i, button: int) -> void:
	match screen:
		"menu":
			if menus.is_empty():
				return
			var m: Dictionary = menus[menus.size() - 1]
			if button == MOUSE_BUTTON_WHEEL_DOWN:
				menu_input("PageDown")
			elif button == MOUSE_BUTTON_WHEEL_UP:
				menu_input("PageUp")
			elif button == MOUSE_BUTTON_RIGHT:
				menu_input("Escape")
			elif button == MOUSE_BUTTON_LEFT and (m.get("rows", {}) as Dictionary).has(c.y):
				var span: Vector2i = m.get("span", Vector2i(0, COLS))
				if c.x >= span.x and c.x < span.y:
					menu_input(str(m["rows"][c.y]))
		"page":
			if button == MOUSE_BUTTON_LEFT or button == MOUSE_BUTTON_RIGHT:
				key_pressed("Escape")
		"region":
			if button == MOUSE_BUTTON_RIGHT:
				region_input("Escape")
		"dead":
			if button == MOUSE_BUTTON_LEFT:
				key_pressed("Enter")
		"target":
			if button == MOUSE_BUTTON_RIGHT:
				target_input("Escape")
			elif button == MOUSE_BUTTON_LEFT and _map_cell(c).x >= 0:
				cursor = _map_cell(c)
				_target_confirm()
		"dir":
			if button == MOUSE_BUTTON_RIGHT:
				key_pressed("Escape")
			elif button == MOUSE_BUTTON_LEFT and _map_cell(c).x >= 0:
				var d: Vector2i = (_map_cell(c) - Vector2i(g.player.x, g.player.y)).sign()
				if d != Vector2i.ZERO:
					screen = "play"
					dir_cb.call(d)
					after_action()
		"play":
			var at: Vector2i = _map_cell(c)
			if at.x < 0:
				return
			if button == MOUSE_BUTTON_RIGHT:
				g.msg(describe(at.x, at.y), "a0a0c0")
				queue_redraw()
			elif button == MOUSE_BUTTON_LEFT:
				click_map(at)

## Clicking the map: your own tile uses what is there, any other known tile is
## walked to. Clicking someone walks up and bumps them (attack or talk).
func click_map(at: Vector2i) -> void:
	var here := Vector2i(g.player.x, g.player.y)
	if at == here:
		if not g.map.feature_at(at.x, at.y).is_empty():
			g.act_interact()
		elif not g.map.items_at(at.x, at.y).is_empty():
			pickup_menu()
		else:
			g.act_wait()
		after_action()
		return
	travel_to(at)

func prompt_input(key: String) -> void:
	if key == "Enter":
		var cb: Callable = prompt["cb"]
		screen = prompt["prev"]
		cb.call(str(prompt["buf"]).strip_edges())
	elif key == "Backspace":
		prompt["buf"] = str(prompt["buf"]).left(-1)
	elif key == "Space":
		prompt["buf"] = str(prompt["buf"]) + " "
	elif key.length() == 1 and str(prompt["buf"]).length() < 24:
		prompt["buf"] = str(prompt["buf"]) + key
	queue_redraw()

func play_input(key: String) -> void:
	if not keys.has(key):
		return
	var act: String = keys[key]
	if DIRV.has(act):
		do_move(DIRV[act])
		return
	if act.begins_with("go_") and DIRV.has(act.substr(3)):
		start_auto({"mode": "dir", "dir": DIRV[act.substr(3)]})
		return
	match act:
		"wait": g.act_wait()
		"explore":
			if danger():
				g.msg("You cannot explore with enemies in view.", "ff8060")
			else:
				start_auto({"mode": "explore", "path": []})
				return
		"travel":
			start_target("Travel to", func(x: int, y: int) -> void: travel_to(Vector2i(x, y)))
			cursor = Vector2i(g.player.x, g.player.y)
			return
		"stairs":
			if not g.map.feature_at(g.player.x, g.player.y).is_empty():
				g.act_interact()
			else:
				var route: Array[Vector2i] = g.map.find_path(g.player.x, g.player.y, GameMap.GOAL_STAIRS)
				if route.is_empty():
					g.msg("You know of no way out of here.")
				else:
					start_auto({"mode": "path", "path": route})
					return
		"pickup": pickup_menu()
		"inventory": inventory_menu()
		"drop": item_pick("Drop what?", "You are carrying nothing.", func(_it: Item) -> bool: return true,
			func(it: Item) -> void: g.act_drop(it))
		"wield": item_pick("Wield what?", "You have nothing else to wield.", func(it: Item) -> bool:
			return it.type() in ["weapon", "ammo"] and not g.player.is_equipped(it), func(it: Item) -> void: g.act_equip(it))
		"wear": item_pick("Wear what?", "You have nothing else to wear.", func(it: Item) -> bool:
			return it.slot() != "" and not it.type() in ["weapon", "ammo"] and not g.player.is_equipped(it),
			func(it: Item) -> void: g.act_equip(it))
		"take_off": item_pick("Take off what?", "You have nothing equipped.", func(it: Item) -> bool:
			return g.player.is_equipped(it), func(it: Item) -> void: g.act_equip(it))
		"quaff": item_pick("Drink what?", "You have nothing to drink.", func(it: Item) -> bool: return it.type() == "potion",
			func(it: Item) -> void: g.act_use(it))
		"read": item_pick("Read what?", "You have nothing to read.", func(it: Item) -> bool: return it.type() in ["scroll", "book"],
			func(it: Item) -> void: g.act_use(it))
		"eat": item_pick("Eat what?", "You have nothing to eat.", func(it: Item) -> bool: return it.type() == "ingredient",
			func(it: Item) -> void: g.act_use(it))
		"apply": item_pick("Use what?", "You have nothing to use.", func(it: Item) -> bool:
			return it.type() in ["tool", "apparatus", "soulgem"] or _invokable(it), func(it: Item) -> void:
				if _invokable(it):
					cast_item(it)
				else:
					g.act_use(it))
		"character": show_page(draw_character)
		"magic": magic_menu()
		"fire": start_fire()
		"autofight": autofight()
		"run": g.act_toggle_run()
		"sneak": g.act_toggle_sneak()
		"rest": rest_menu()
		"interact": g.act_interact()
		"close": g.act_close_door()
		"look": start_target("Look", Callable())
		"jump": start_jump()
		"pickpocket":
			target_label = "Pick whose pocket?"
			dir_cb = func(d: Vector2i) -> void:
				var v: Actor = g.map.actor_at(g.player.x + d.x, g.player.y + d.y)
				if v == null or v.kind != "npc" or v.side != "neutral":
					g.msg("There is no one there to rob.")
				else:
					Thievery.pickpocket(g, v)
					g.run()
			screen = "dir"
		"attack_mode":
			g.player.swing = (g.player.swing + 2) % 3
			g.msg("Attack style: %s (%d units a swing)." % [["quick jabs for the least damage", "normal swings for middling damage",
				"full swings for the most damage"][g.player.swing], Combat.swing_ticks(g.player, Rules.swing_charge(g.player.swing))])
		"journal": journal_menu()
		"alchemy": alchemy_menu()
		"help": show_page(draw_help)
		"map":
			if DB.region.is_empty():
				show_page(draw_world_map)
			else:
				screen = "region"
				region_notice = ""
		"effects": show_page(draw_effects)
		"messages": show_page(draw_messages)
		"game_menu":
			game_menu()
			return
		"recast":
			if last_spell != "" and g.player.spells.has(last_spell):
				begin_cast(last_spell)
			else:
				g.msg("You have not cast anything yet.")
		"save_quit":
			save_quit()
			return
	after_action()

func save_quit() -> void:
	SaveGame.save(g)
	g = null
	title_menu()

func game_menu() -> void:
	open_menu("Roguewind", [
		{"t": "Return to the game", "f": func() -> void: close_menu()},
		{"t": "Keys and help", "f": func() -> void: show_page(draw_help)},
		{"t": "Message history", "f": func() -> void: show_page(draw_messages)},
		{"t": "Save and quit", "f": func() -> void: save_quit()}], {"overlay": true})

func do_move(d: Vector2i) -> void:
	g.act_move(d.x, d.y)
	after_action()

func _invokable(it: Item) -> bool:
	return not it.ench.is_empty() and str(it.ench.get("mode", "")) == "use" and g.player.is_equipped(it)

## A one-step item command (drop, wield, quaff...): list what fits, act on the pick.
func item_pick(title: String, none: String, fits: Callable, act: Callable) -> void:
	var es: Array = []
	for it: Item in g.player.inv:
		if not fits.call(it):
			continue
		var e: Dictionary = item_line(it)
		e["f"] = func() -> void:
			close_all_menus()
			act.call(it)
			after_action()
		es.append(e)
	if es.is_empty():
		g.msg(none)
		return
	open_menu(title, es, {"footer": "i opens the full inventory."})

# ---------------------------------------------------------------- journeys
func danger() -> bool:
	return not visible_targets().is_empty()

func start_auto(a: Dictionary) -> void:
	auto = a
	auto["steps"] = 0
	auto["stuck"] = 0
	auto["map"] = g.map.id
	auto_time = 0.0
	_auto_step()

func stop_auto() -> void:
	auto = {}
	queue_redraw()

## Walk to a known tile. With enemies in view this takes a single step.
func travel_to(at: Vector2i) -> void:
	if not g.map.inb(at.x, at.y) or g.map.explored[g.map.idx(at.x, at.y)] == 0:
		g.msg("You have not seen that place.")
		queue_redraw()
		return
	var route: Array[Vector2i] = g.map.find_path(g.player.x, g.player.y, g.map.idx(at.x, at.y))
	if route.is_empty():
		g.msg("You know of no way there.")
		queue_redraw()
		return
	start_auto({"mode": "path", "path": route})

## Tab: strike the nearest enemy in view, shoot it with a bow in hand, or close in.
func autofight() -> void:
	var ts: Array = visible_targets()
	if ts.is_empty():
		g.msg("No enemy is in view.")
		return
	var t: Actor = ts[0]
	var p: Actor = g.player
	var d := Vector2i(t.x - p.x, t.y - p.y)
	if maxi(absi(d.x), absi(d.y)) <= 1:
		g.act_move(d.x, d.y)
	elif p.weapon() != null and p.weapon().d.get("ranged", false) and maxi(absi(d.x), absi(d.y)) <= Combat.shot_range(p):
		if Combat.shoot(g, p, t.x, t.y):
			g.run()
	elif maxi(absi(d.x), absi(d.y)) <= Combat.reach_tiles(p):
		p.facing = Vector2i(signi(d.x), signi(d.y))
		Combat.melee(g, p, t)
		g.run()
	else:
		var route: Array[Vector2i] = g.map.find_path(p.x, p.y, g.map.idx(t.x, t.y))
		if route.is_empty():
			g.msg("You cannot reach the %s." % t.name)
		else:
			g.act_move(route[0].x - p.x, route[0].y - p.y)

## Which of the two tiles beside the line of travel are open; a change means a
## junction or a doorway, where a run should stop.
func _side_sig(d: Vector2i) -> int:
	if d.x != 0 and d.y != 0:
		return 0
	var px: int = g.player.x
	var py: int = g.player.y
	return (1 if g.map.walkable(px + d.y, py + d.x) else 0) + (2 if g.map.walkable(px - d.y, py - d.x) else 0)

## One step of the journey in progress. Stops for enemies, harm, obstacles,
## anything that opens a menu, and (when running in a line) things underfoot.
func _auto_step() -> void:
	if auto.is_empty():
		return
	if g == null or screen != "play" or g.map.id != str(auto["map"]) or int(auto["steps"]) > 400:
		stop_auto()
		return
	var p: Actor = g.player
	var mode: String = auto["mode"]
	var first: bool = int(auto["steps"]) == 0
	var d: Vector2i
	if mode == "dir":
		d = auto["dir"]
		var nx: int = p.x + d.x
		var ny: int = p.y + d.y
		if not first and (not g.map.walkable(nx, ny) or g.map.actor_at(nx, ny) != null):
			stop_auto()
			return
	else:
		var route: Array = auto["path"]
		if route.is_empty() and mode == "explore":
			route = g.map.find_path(p.x, p.y, GameMap.GOAL_FRONTIER)
			auto["path"] = route
			if route.is_empty():
				g.msg("There is nothing left to explore here.")
				stop_auto()
				return
		if route.is_empty():
			stop_auto()
			return
		var nxt: Vector2i = route[0]
		d = nxt - Vector2i(p.x, p.y)
		if maxi(absi(d.x), absi(d.y)) != 1:
			stop_auto()
			return
		var other: Actor = g.map.actor_at(nxt.x, nxt.y)
		if other != null and other.side != "ally" and not (mode == "path" and route.size() == 1):
			if first:
				g.msg("%s is in your way." % other.name)
			stop_auto()
			return
	var before := Vector2i(p.x, p.y)
	var hp: float = p.hp
	g.act_move(d.x, d.y)
	after_action()
	if auto.is_empty():
		return
	auto["steps"] = int(auto["steps"]) + 1
	if g == null or g.game_over or screen != "play" or g.map.id != str(auto["map"]) or p.hp < hp or danger():
		stop_auto()
		return
	if Vector2i(p.x, p.y) == before:
		auto["stuck"] = int(auto["stuck"]) + 1
		if mode == "dir" or int(auto["stuck"]) >= 2:
			stop_auto()
		return
	auto["stuck"] = 0
	if mode == "dir":
		var sig: int = _side_sig(d)
		if not g.map.items_at(p.x, p.y).is_empty() or not g.map.feature_at(p.x, p.y).is_empty() \
				or (auto.has("sig") and sig != int(auto["sig"])):
			stop_auto()
			return
		auto["sig"] = sig
	else:
		(auto["path"] as Array).pop_front()
		if (auto["path"] as Array).is_empty() and mode == "path":
			stop_auto()

## Finish the journey in progress at once (used by the headless tests).
func auto_finish() -> void:
	while not auto.is_empty():
		_auto_step()

## Called after anything that may have advanced the simulation.
func after_action() -> void:
	if g == null:
		return
	if g.now < seen_now:
		seen_now = g.now
	elif g.now > seen_now:
		last_cost = g.now - seen_now
		seen_now = g.now
	collect_fx()
	if g.game_over:
		show_death()
		return
	var req: Dictionary = g.ui_request
	g.ui_request = {}
	if not req.is_empty():
		match str(req["type"]):
			"talk": talk_menu(req["actor"])
			"loot": loot_menu(req["container"])
			"levelup": levelup_menu()
			"alchemy": alchemy_menu()
			"altar": altar_menu()
			"repair": repair_menu(req["item"])
			"recharge": recharge_menu(req["item"])
			"cast_item": cast_item(req["item"])
	queue_redraw()

func collect_fx() -> void:
	for f: Dictionary in g.fx:
		if f["type"] == "bolt":
			var from: Vector2i = f["from"]
			var to: Vector2i = f["to"]
			for cpos: Vector2i in g.map.line(from.x, from.y, to.x, to.y):
				fx_frames.append([[cpos, f["glyph"], f["color"]]])
		elif f["type"] == "burst":
			var at: Vector2i = f["at"]
			for r: int in range(1, int(f["radius"]) + 1):
				var frame: Array = []
				for dy: int in range(-r, r + 1):
					for dx: int in range(-r, r + 1):
						frame.append([at + Vector2i(dx, dy), "*", f["color"]])
				fx_frames.append(frame)
				fx_frames.append(frame)
	g.fx.clear()

func show_death() -> void:
	SaveGame.delete()
	menus.clear()
	screen = "dead"
	queue_redraw()

func draw_dead() -> void:
	term.text(10, 8, "YOU HAVE DIED", "ff3030")
	term.text(10, 10, g.player.name + ", " + DB.races[g.player.race]["name"] + " " + g.player.cls_name, "c0c0c0")
	term.text(10, 11, g.death_msg, "c0c0c0")
	var y: int = 13
	var total: int = 0
	for k: String in g.kills:
		total += int(g.kills[k])
	term.text(10, y, "Foes slain: %d    Gold: %d    Tasks done: %d" % [total, g.player.gold, g.quests.values().count("done")], "a0a0a0")
	y += 2
	for i: int in range(maxi(0, g.log.size() - 8), g.log.size()):
		term.text(10, y, str(g.log[i][0]), "707070", COLS - 12)
		y += 1
	term.text(10, ROWS - 3, "There is no return from this. [Enter]", "606070")

# ================================================================= targeting
func visible_targets() -> Array:
	var out: Array = []
	for a: Actor in g.map.actors:
		if not a.is_player and not a.dead and g.map.is_visible(a.x, a.y) and a.side == "hostile":
			out.append(a)
	out.sort_custom(func(a: Actor, b: Actor) -> bool:
		return (Vector2i(a.x, a.y) - Vector2i(g.player.x, g.player.y)).length_squared() < (Vector2i(b.x, b.y) - Vector2i(g.player.x, g.player.y)).length_squared())
	return out

func start_target(label: String, cb: Callable) -> void:
	target_label = label
	target_cb = cb
	var ts: Array = visible_targets()
	cursor = Vector2i(g.player.x, g.player.y)
	if not ts.is_empty():
		cursor = Vector2i((ts[0] as Actor).x, (ts[0] as Actor).y)
	menus.clear()
	screen = "target"
	queue_redraw()

func target_input(key: String) -> void:
	if key == "Escape":
		screen = "play"
	elif key == "Tab":
		var ts: Array = visible_targets()
		if not ts.is_empty():
			var idx: int = 0
			for i: int in ts.size():
				if (ts[i] as Actor).x == cursor.x and (ts[i] as Actor).y == cursor.y:
					idx = (i + 1) % ts.size()
			cursor = Vector2i((ts[idx] as Actor).x, (ts[idx] as Actor).y)
	elif key == "Enter" or key == "f" or key == "Space" or key == ".":
		_target_confirm()
		return
	elif keys.has(key):
		var act: String = keys[key]
		var far: bool = act.begins_with("go_")
		if far:
			act = act.substr(3)
		if DIRV.has(act):
			var c: Vector2i = cursor
			for i: int in (8 if far else 1):
				var c2: Vector2i = c + (DIRV[act] as Vector2i)
				if g.map.inb(c2.x, c2.y):
					c = c2
			cursor = c
	queue_redraw()

func _target_confirm() -> void:
	screen = "play"
	if target_cb.is_valid():
		target_cb.call(cursor.x, cursor.y)
	else:
		g.msg(describe(cursor.x, cursor.y), "a0a0c0")
	after_action()

func start_fire() -> void:
	var w: Item = g.player.weapon()
	if w == null or not w.d.get("ranged", false):
		g.msg("You have no bow in hand.")
		return
	var reach: int = Combat.shot_range(g.player)
	start_target("Fire at (range %d)" % reach, func(x: int, y: int) -> void:
		if _in_range(x, y, reach) and Combat.shoot(g, g.player, x, y):
			g.run())

## False, with a message, when a tile is farther than `reach` tiles away.
func _in_range(x: int, y: int, reach: int) -> bool:
	if maxi(absi(x - g.player.x), absi(y - g.player.y)) <= reach:
		return true
	g.msg("That is out of range (%d tiles)." % reach, "ff8060")
	return false

func start_jump() -> void:
	var reach: int = g.jump_range()
	if reach < 2:
		g.msg("You cannot jump with this load.", "ff8060")
		return
	start_target("Jump to (reach %d)" % reach, func(x: int, y: int) -> void:
		g.act_jump(x, y))
	cursor = Vector2i(g.player.x, g.player.y)

func begin_cast(sid: String) -> void:
	last_spell = sid
	var sp: Dictionary = DB.spells[sid]
	var need: String = Magic.spell_needs_target(sp["effects"])
	if need == "self":
		close_all_menus()
		if Magic.cast(g, g.player, sid, g.player.x, g.player.y):
			g.run()
		after_action()
	elif need == "touch":
		close_all_menus()
		target_label = "Cast %s in which direction?" % sp["name"]
		dir_cb = func(d: Vector2i) -> void:
			if Magic.cast(g, g.player, sid, g.player.x + d.x, g.player.y + d.y):
				g.run()
		screen = "dir"
	else:
		var reach: int = Magic.range_tiles(sp["effects"])
		start_target("Cast %s (range %d)" % [sp["name"], reach], func(x: int, y: int) -> void:
			if _in_range(x, y, reach) and Magic.cast(g, g.player, sid, x, y):
				g.run())
	queue_redraw()

func cast_item(it: Item) -> void:
	var effs: Array
	var label: String = it.name()
	if it.type() == "scroll":
		effs = it.d["effects"]
	else:
		effs = it.ench["effects"]
		var cost: float = Rules.enchant_cast_cost(float(it.ench.get("cost", 1)), g.player.skill("enchant"))
		if it.charge < cost:
			g.msg("The %s has too little charge." % it.name())
			return
	var do_it: Callable = func(x: int, y: int) -> void:
		if it.type() == "scroll":
			g.player.remove_item(it, 1)
		else:
			it.charge -= Rules.enchant_cast_cost(float(it.ench.get("cost", 1)), g.player.skill("enchant"))
			Progression.use_skill(g, g.player, "enchant", "use_item")
		g.msg("You invoke the %s." % label, "a0a0ff")
		Magic.deliver(g, g.player, effs, x, y, label)
		g.spend(g.player, Rules.act("aCastSeconds"))
		g.run()
	var need: String = Magic.spell_needs_target(effs)
	close_all_menus()
	if need == "self":
		do_it.call(g.player.x, g.player.y)
		after_action()
	elif need == "touch":
		target_label = "Use %s in which direction?" % label
		dir_cb = func(d: Vector2i) -> void: do_it.call(g.player.x + d.x, g.player.y + d.y)
		screen = "dir"
	else:
		var reach: int = Magic.range_tiles(effs)
		start_target("Use %s (range %d)" % [label, reach], func(x: int, y: int) -> void:
			if _in_range(x, y, reach):
				do_it.call(x, y))

# ================================================================= title / character creation
func title_menu() -> void:
	menus.clear()
	g = null
	var entries: Array = [{"t": "New character", "f": func() -> void: new_character()}]
	if SaveGame.exists():
		entries.append({"t": "Continue", "f": func() -> void: continue_game()})
	entries.append({"t": "Quit", "f": func() -> void: get_tree().quit()})
	open_menu(str(DB.meta["title"]).to_upper() + "  -  a roguelike of " + str(DB.meta["region"]), entries,
		{"body": "You become what you do. There is no experience to be had from killing: skills grow only by use, and levels follow from skills.\n\nPermadeath. One save, erased on death."})

func continue_game() -> void:
	var loaded: Game = SaveGame.load_game()
	if loaded == null:
		return
	SaveGame.delete()
	g = loaded
	seen_now = g.now
	last_cost = 0
	close_all_menus()
	after_action()

func new_character() -> void:
	build = {"name": "Nameless", "sex": "male", "race": DB.race_ids[0], "omen": DB.omen_ids[0], "cls": DB.class_ids[0]}
	cg_field = 0
	_cg_back()

# ---------------------------------------------------------------- character creation sheet
const CG_FIELDS: Array[String] = ["name", "race", "sex", "cls", "omen", "begin"]
const CG_SEXES: Array[String] = ["male", "female"]

## Return to the sheet (from a picker or a prompt) and recompute the preview.
func _cg_back() -> void:
	menus.clear()
	cg_open = true
	screen = "chargen"
	cg_preview = CharGen.make_player(Game.new(), build)
	queue_redraw()

func _cg_cycle(field: String, step: int) -> void:
	match field:
		"race": build["race"] = DB.race_ids[posmod(DB.race_ids.find(build["race"]) + step, DB.race_ids.size())]
		"omen": build["omen"] = DB.omen_ids[posmod(DB.omen_ids.find(build["omen"]) + step, DB.omen_ids.size())]
		"sex": build["sex"] = CG_SEXES[posmod(CG_SEXES.find(str(build["sex"])) + step, CG_SEXES.size())]
		"cls":
			var at: int = DB.class_ids.find(build["cls"]) if build["cls"] is String else (-1 if step > 0 else 0)
			build["cls"] = DB.class_ids[posmod(at + step, DB.class_ids.size())]
	_cg_back()

func chargen_input(key: String) -> void:
	var field: String = CG_FIELDS[cg_field]
	match key:
		"Escape":
			cg_open = false
			title_menu()
			return
		"Up", "KP 8", "k":
			cg_field = posmod(cg_field - 1, CG_FIELDS.size())
		"Down", "KP 2", "j", "Tab":
			cg_field = posmod(cg_field + 1, CG_FIELDS.size())
		"Left", "KP 4", "h":
			_cg_cycle(field, -1)
		"Right", "KP 6", "l":
			_cg_cycle(field, 1)
		"r":
			build["race"] = DB.race_ids[randi() % DB.race_ids.size()]
			build["omen"] = DB.omen_ids[randi() % DB.omen_ids.size()]
			build["cls"] = DB.class_ids[randi() % DB.class_ids.size()]
			build["sex"] = CG_SEXES[randi() % CG_SEXES.size()]
			_cg_back()
		"Enter", "Space":
			match field:
				"name":
					ask("What are you called?", "" if build["name"] == "Nameless" else str(build["name"]), func(s: String) -> void:
						build["name"] = s if s != "" else "Nameless"
						_cg_back())
				"race": pick_race()
				"sex": _cg_cycle("sex", 1)
				"cls": pick_class()
				"omen": pick_omen()
				"begin": start_game()
	queue_redraw()

func _cg_box(x0: int, y0: int, w: int, h: int, hex: String) -> void:
	var c: Color = Term.col(hex)
	for x: int in range(x0 + 1, x0 + w - 1):
		term.put(x, y0, "─", c)
		term.put(x, y0 + h - 1, "─", c)
	for y: int in range(y0 + 1, y0 + h - 1):
		term.put(x0, y, "│", c)
		term.put(x0 + w - 1, y, "│", c)
	term.put(x0, y0, "┌", c)
	term.put(x0 + w - 1, y0, "┐", c)
	term.put(x0, y0 + h - 1, "└", c)
	term.put(x0 + w - 1, y0 + h - 1, "┘", c)

## One screen for the whole build: choices in the box on top, everything they
## produce (derived stats, skills, abilities, powers, spells) underneath.
func draw_chargen() -> void:
	var p: Actor = cg_preview
	var race: Dictionary = DB.races[build["race"]]
	var omen: Dictionary = DB.omens[build["omen"]]
	var cls: Dictionary = CharGen.class_def(build["cls"])
	var head: String = "e0c070"
	var val: String = "d8d0b8"
	var cx: Array = [3, 25, 47, 69, 91]
	term.text(3, 1, "CHARACTER CREATION", "ffff80")
	_cg_box(1, 2, COLS - 2, 10, "8a7a50")
	var cur: String = CG_FIELDS[cg_field]
	var field: Callable = func(id: String, x: int, y: int, label: String, value: String) -> void:
		var on: bool = cur == id
		term.text(x, y, label, "ffff80" if on else head)
		if on:
			term.fill(x - 1, y + 1, 20, 1, Term.col("26263a"))
			_talk_text(x - 1, y + 1, "<", "ffff80", Term.col("26263a"))
			_talk_text(x, y + 1, value.left(17), "ffffff", Term.col("26263a"))
			_talk_text(x + 18, y + 1, ">", "ffff80", Term.col("26263a"))
		else:
			term.text(x, y + 1, value.left(19), val)
	field.call("name", cx[0], 3, "Name", str(build["name"]))
	field.call("race", cx[0], 6, "Race", str(race["name"]))
	field.call("sex", cx[0], 9, "Sex", str(build["sex"]).capitalize())
	field.call("cls", cx[1], 3, "Class", str(cls["name"]))
	term.text(cx[1], 6, "Specialization", head)
	term.text(cx[1], 7, str(cls["spec"]).capitalize(), val)
	term.text(cx[1], 8, "Favored Attributes", head)
	for i: int in (cls["fav"] as Array).size():
		term.text(cx[1] + i * 10, 9, str(Rules.ATTR_NAMES[cls["fav"][i]]).left(9), val)
	term.text(cx[2], 3, "Major Skills", head)
	term.text(cx[3], 3, "Minor Skills", head)
	for i: int in 5:
		term.text(cx[2], 4 + i, str(Rules.SKILLS[cls["major"][i]]["name"]), val)
		term.text(cx[3], 4 + i, str(Rules.SKILLS[cls["minor"][i]]["name"]), val)
	field.call("omen", cx[4], 3, "Birthsign", str(omen["name"]))
	var on_begin: bool = cur == "begin"
	if on_begin:
		term.fill(cx[4] - 1, 9, 20, 1, Term.col("26263a"))
	_talk_text(cx[4], 9, "[ Begin the game ]", "ffff80" if on_begin else "a0a0a0", Term.col("26263a") if on_begin else Color.BLACK)
	# derived statistics
	var y: int = 13
	term.bar(cx[0], y, 20, 1.0, "902020", "Health  %d/%d" % [int(p.max_hp()), int(p.max_hp())])
	term.bar(cx[0], y + 1, 20, 1.0, "203890", "Magicka %d/%d" % [int(p.max_mp()), int(p.max_mp())])
	term.bar(cx[0], y + 2, 20, 1.0, "206020", "Fatigue %d/%d" % [int(p.max_fp()), int(p.max_fp())])
	for i: int in Rules.ATTRS.size():
		var at: String = Rules.ATTRS[i]
		term.text(cx[0], y + 4 + i, "%-13s" % Rules.ATTR_NAMES[at], "ffd080" if (cls["fav"] as Array).has(at) else val)
		term.text(cx[0] + 16, y + 4 + i, "%4d" % int(p.attr(at)), "ffffff")
	var skill_col: Callable = func(x: int, y0: int, title: String, ids: Array) -> void:
		term.text(x, y0, title, head)
		for i: int in ids.size():
			var sd: Dictionary = Rules.SKILLS[ids[i]]
			term.text(x, y0 + 1 + i, "%-14s" % sd["name"], {"combat": "ff9070", "magic": "80a0ff", "stealth": "90e090"}[sd["spec"]])
			term.text(x + 15, y0 + 1 + i, "%3d" % int(p.skill(ids[i])), "ffffff")
	skill_col.call(cx[1], y, "Major Skills", cls["major"])
	skill_col.call(cx[1], y + 7, "Minor Skills", cls["minor"])
	var misc: Array = []
	for s: String in Rules.SKILL_IDS:
		if not (cls["major"] as Array).has(s) and not (cls["minor"] as Array).has(s):
			misc.append(s)
	skill_col.call(cx[2], y, "Misc Skills", misc)
	# abilities, powers, spells
	var x: int = cx[3]
	var wid: int = COLS - x - 2
	var ry: int = y
	term.text(x, ry, "Abilities", head)
	ry += 1
	var abil: Array = []
	for e: Dictionary in (race["abilities"] as Array) + (omen["abilities"] as Array):
		abil.append(DB.effect_label(e))
	if abil.is_empty():
		abil.append("None")
	for a: String in abil:
		term.text(x, ry, a, val, wid)
		ry += 1
	ry += 1
	term.text(x, ry, "Powers", head)
	ry += 1
	var pows: Array = (race["powers"] as Array) + (omen["powers"] as Array)
	if pows.is_empty():
		term.text(x, ry, "None", val)
		ry += 1
	for pw: String in pows:
		term.text(x, ry, str(DB.spells[pw]["name"]), "c0a0ff", wid)
		ry += 1
		for e: Dictionary in DB.spells[pw]["effects"]:
			term.text(x + 2, ry, DB.effect_label(e), "9088a8", wid - 2)
			ry += 1
	ry += 1
	term.text(x, ry, "Spells", head)
	ry += 1
	var any: bool = false
	for sid: String in p.spells:
		if pows.has(sid) or ry >= 32:
			continue
		term.text(x, ry, str(DB.spells[sid]["name"]), "80a0ff", wid)
		ry += 1
		any = true
	if not any:
		term.text(x, ry, "None", val)
	# description of whatever the cursor is on
	var about: String = {"name": "Your name. Press Enter to type one.", "race": str(race["desc"]),
		"sex": "Affects how some people speak to you.", "cls": str(cls.get("desc", "A class of your own design.")),
		"omen": str(omen["desc"]), "begin": "Start the game with this character."}[cur]
	if cur == "race":
		var sk: Array = []
		for s: String in race["skills"]:
			sk.append("%s +%d" % [Rules.SKILLS[s]["name"], int(race["skills"][s])])
		about += "  Skill bonuses: " + ", ".join(sk) + "."
	var ay: int = 33
	for l: String in Term.wrap(about, COLS - 6):
		if ay < 37:
			term.text(3, ay, l, "a0a0c0")
			ay += 1
	term.text(3, ROWS - 2, "[Up/Down] field   [Left/Right] change   [Enter] list or edit   [r] random   [Esc] back", "707080")

func pick_race() -> void:
	var entries: Array = []
	for rid: String in DB.race_ids:
		var r: Dictionary = DB.races[rid]
		var bits: Array = []
		for at: String in Rules.ATTRS:
			bits.append("%s %d" % [at.to_upper(), int(r["attrs"][at])])
		entries.append({"t": "%s - %s" % [r["name"], r["desc"]], "d": " ".join(bits), "f": func() -> void:
			build["race"] = rid
			_cg_back()})
	open_menu("Choose your race", entries)

func pick_omen() -> void:
	var entries: Array = []
	for oid: String in DB.omen_ids:
		var o: Dictionary = DB.omens[oid]
		entries.append({"t": o["name"], "d": o["desc"], "f": func() -> void:
			build["omen"] = oid
			_cg_back()})
	open_menu("Under which birthsign were you born?", entries)

func pick_class() -> void:
	var entries: Array = []
	for cid: String in DB.class_ids:
		var c: Dictionary = DB.classes[cid]
		var maj: Array = []
		for s: String in c["major"]:
			maj.append(Rules.SKILLS[s]["name"])
		entries.append({"t": "%s (%s) - %s" % [c["name"], c["spec"], c["desc"]], "d": "Major: " + ", ".join(maj), "f": func() -> void:
			build["cls"] = cid
			_cg_back()})
	entries.append({"t": "Custom class...", "d": "Choose your own specialization, attributes and skills.", "f": func() -> void: custom_class()})
	open_menu("Choose your class", entries)

func custom_class() -> void:
	var cls: Dictionary = {"name": "Adventurer", "spec": "", "fav": [], "major": [], "minor": [], "gear": ["iron_dagger", "leather_cuirass"]}
	var entries: Array = []
	for sp: String in ["combat", "magic", "stealth"]:
		entries.append({"t": sp.capitalize(), "d": "Skills of this kind start 5 higher and advance 20% faster.", "f": func() -> void:
			cls["spec"] = sp
			pick_multi("Choose two favoured attributes (+10 each)", Rules.ATTRS, Rules.ATTR_NAMES, 2, func(chosen: Array) -> void:
				cls["fav"] = chosen
				var skill_names: Dictionary = {}
				for s: String in Rules.SKILL_IDS:
					skill_names[s] = "%s (%s, %s)" % [Rules.SKILLS[s]["name"], Rules.SKILLS[s]["spec"], Rules.ATTR_NAMES[Rules.SKILLS[s]["attr"]]]
				pick_multi("Choose five major skills (start at 30)", Rules.SKILL_IDS, skill_names, 5, func(maj: Array) -> void:
					cls["major"] = maj
					var rest: Array = []
					for s: String in Rules.SKILL_IDS:
						if not maj.has(s):
							rest.append(s)
					pick_multi("Choose five minor skills (start at 15)", rest, skill_names, 5, func(mnr: Array) -> void:
						cls["minor"] = mnr
						ask("Name your class:", "Adventurer", func(nm: String) -> void:
							cls["name"] = nm if nm != "" else "Adventurer"
							var best: String = ""
							for s: String in ["long_blade", "short_blade", "axe", "blunt", "spear", "marksman"]:
								if (cls["major"] as Array).has(s) and best == "":
									best = s
							var gear: Dictionary = {"long_blade": ["iron_longsword"], "short_blade": ["iron_shortsword"], "axe": ["hand_axe"],
								"blunt": ["iron_mace"], "spear": ["iron_spear"], "marksman": ["shortbow", "arrow_iron:30", "iron_dagger"]}
							cls["gear"] = gear.get(best, ["iron_dagger"]) + ["leather_cuirass"]
							build["cls"] = cls
							_cg_back()))))})
	open_menu("Custom class: specialization", entries)

func pick_multi(title: String, ids: Array, names: Dictionary, count: int, done: Callable) -> void:
	var chosen: Array = []
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = []
		for id: String in ids:
			var on: bool = chosen.has(id)
			es.append({"t": ("[x] " if on else "[ ] ") + str(names[id]), "c": "80ff80" if on else "d0d0d0", "f": func() -> void:
				if chosen.has(id):
					chosen.erase(id)
				elif chosen.size() < count:
					chosen.append(id)
				if chosen.size() == count:
					menus.pop_back()
					done.call(chosen.duplicate())})
		return {"entries": es, "title": "%s  (%d/%d)" % [title, chosen.size(), count]}
	open_menu(title, rebuild.call()["entries"], {"rebuild": rebuild})

func start_game() -> void:
	seen_now = 0
	last_cost = 0
	cg_open = false
	var seed_v: int = int(Time.get_unix_time_from_system()) ^ (randi() << 8)
	g = Game.new_game(seed_v, build)
	g.msg("Press ? for help. Walk into NPCs to speak with them.", "808080")
	close_all_menus()
	queue_redraw()

# ================================================================= inventory / items
func item_line(it: Item) -> Dictionary:
	var p: Actor = g.player
	var extra: String = ""
	match it.type():
		"weapon":
			extra = "%s  swing %d" % [Rules.SKILLS[it.d["skill"]]["name"], Rules.attack_ticks(float(it.d["speed"]), 1.0)]
			if it.d.get("ranged", false):
				extra += "  range %d" % (int(it.d["range"]) if it.d.has("range") else Rules.bow_range(float((it.d["chop"] as Array)[1])))
			elif Rules.reach_tiles(float(it.d.get("reach", 1.0))) >= 2:
				extra += "  reach 2"
			var best: int = maxi(int(it.d["chop"][1]), maxi(int(it.d["slash"][1]), int(it.d["thrust"][1])))
			extra += "  dmg to %d  %d%%" % [best, int(it.cond_ratio() * 100)]
		"armor":
			extra = "%s  AR %d  %d%%" % [Rules.SKILLS[Rules.armor_weight_class(it.d["slot"], it.weight())]["name"], int(it.d["ar"]), int(it.cond_ratio() * 100)]
		"potion", "scroll":
			var es: Array = []
			for e: Dictionary in it.d["effects"]:
				es.append(DB.effect_label(e))
			extra = ", ".join(es)
		"ingredient":
			var es2: Array = []
			for e: Dictionary in Crafting.visible_effects(p, it):
				es2.append(DB.effect_label({"eff": e["eff"], "arg": e.get("arg", "")}).replace(" 1", ""))
			extra = ", ".join(es2) if not es2.is_empty() else "(effects unknown)"
		"tool":
			extra = "%d uses, quality %.1f" % [int(it.condition), float(it.d["quality"])]
		"soulgem":
			extra = "holds %d" % int(it.d["capacity"]) + (", soul %d" % it.soul if it.soul > 0 else ", empty")
	if not it.ench.is_empty():
		var es3: Array = []
		for e: Dictionary in it.ench["effects"]:
			es3.append(DB.effect_label(e))
		extra += "  {%s: %s%s}" % [it.ench["mode"], ", ".join(es3), (" %d/%d" % [int(it.charge), int(it.ench["max_charge"])]) if it.ench.has("max_charge") else ""]
	var eq: String = " (equipped)" if p.is_equipped(it) else ""
	return {"t": it.label() + eq, "c": it.color(), "r": "%s  %.1f wt" % [extra, it.weight() * it.count]}

func inventory_menu() -> void:
	var rebuild: Callable = func() -> Dictionary:
		var p: Actor = g.player
		var es: Array = []
		var order: Array = ["weapon", "ammo", "armor", "clothing", "light", "potion", "scroll", "ingredient", "tool", "apparatus", "soulgem", "book", "key", "misc"]
		for ty: String in order:
			var any: bool = false
			for it: Item in p.inv:
				if it.type() != ty:
					continue
				if not any:
					es.append({"t": "-- " + ty.capitalize() + " --", "c": "606080"})
					any = true
				var e: Dictionary = item_line(it)
				e["f"] = func() -> void: item_menu(it)
				es.append(e)
		return {"entries": es, "title": "Inventory   load %d / %d   gold %d" % [int(p.carried()), int(p.capacity()), p.gold]}
	var res: Dictionary = rebuild.call()
	open_menu(res["title"], res["entries"], {"rebuild": rebuild, "overlay": false})

func item_menu(it: Item) -> void:
	var p: Actor = g.player
	var es: Array = []
	var verb: String = {"potion": "Drink", "ingredient": "Eat", "scroll": "Read", "book": "Read", "apparatus": "Use (alchemy)",
		"tool": "Use", "soulgem": "Use (recharge an item)"}.get(it.type(), "")
	if it.slot() != "":
		es.append({"t": "Remove" if p.is_equipped(it) else "Equip", "f": func() -> void:
			g.act_equip(it)
			menus.pop_back()
			after_item()})
		if not it.ench.is_empty() and it.ench.get("mode", "") == "use" and p.is_equipped(it):
			es.append({"t": "Invoke its enchantment", "f": func() -> void:
				menus.pop_back()
				cast_item(it)})
	if verb != "":
		es.append({"t": verb, "f": func() -> void:
			menus.pop_back()
			g.act_use(it)
			after_item()})
	es.append({"t": "Drop", "f": func() -> void:
		menus.pop_back()
		g.act_drop(it)
		after_item()})
	if it.count > 1:
		es.append({"t": "Drop one", "f": func() -> void:
			menus.pop_back()
			g.act_drop(it, 1)
			after_item()})
	var line: Dictionary = item_line(it)
	open_menu(it.label(), es, {"body": str(line["r"]) + "   value %d" % it.value()})

func after_item() -> void:
	if g.game_over:
		show_death()
		return
	var req: Dictionary = g.ui_request
	if not req.is_empty():
		menus.clear()
		screen = "play"
		after_action()
	else:
		collect_fx()
		refresh_menu()

func pickup_menu() -> void:
	var here: Array = g.map.items_at(g.player.x, g.player.y)
	if here.size() <= 1:
		g.act_pickup()
		return
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = [{"t": "Take everything", "f": func() -> void:
			for it: Item in g.map.items_at(g.player.x, g.player.y).duplicate():
				g.act_pickup(it)
			close_all_menus()}]
		for it: Item in g.map.items_at(g.player.x, g.player.y):
			var e: Dictionary = item_line(it)
			e["f"] = func() -> void:
				g.act_pickup(it)
				if g.map.items_at(g.player.x, g.player.y).is_empty():
					close_all_menus()
			es.append(e)
		return {"entries": es}
	open_menu("Pick up", rebuild.call()["entries"], {"rebuild": rebuild})

func loot_menu(container: Dictionary) -> void:
	var rebuild: Callable = func() -> Dictionary:
		var entries: Array = []
		for it: Item in container["items"]:
			entries.append({"t": it.label(), "glyph": it.glyph(), "c": it.color(),
				"weight": "%.1f wt" % (it.weight() * it.count),
				"f": func() -> void: _take_loot(container, it)})
		if not entries.is_empty():
			entries.append({"f": func() -> void: _take_loot(container)})
		return {"entries": entries}
	open_menu(str(container.get("name", "container")).capitalize(), rebuild.call()["entries"],
		{"overlay": true, "style": "loot", "rebuild": rebuild})

func _take_loot(container: Dictionary, item: Item = null) -> void:
	g.act_take_from_container(container, item)
	if container["items"].is_empty():
		close_menu()
	else:
		after_item()

# ================================================================= magic
func magic_menu() -> void:
	var p: Actor = g.player
	var es: Array = []
	for sid: String in p.spells:
		var sp: Dictionary = DB.spells[sid]
		var effs: Array = []
		for e: Dictionary in sp["effects"]:
			effs.append(DB.effect_label(e))
		var right: String
		if sp.get("power", false):
			right = "power" + (" (used)" if int(p.powers_used.get(sid, 0)) > g.now else "")
		else:
			right = "%s  cost %d  %d%%" % [Rules.SKILLS[sp["school"]]["name"], int(sp["cost"]), int(Magic.spell_chance(p, sp))]
		es.append({"t": sp["name"], "d": ", ".join(effs), "r": right, "c": "a0c0ff", "f": func() -> void: begin_cast(sid)})
	if es.is_empty():
		es.append({"t": "You know no spells."})
	open_menu("Spells   magicka %d/%d" % [int(p.mp), int(p.max_mp())], es, {"footer": "Z recasts the last spell."})

# ================================================================= rest / level up
func rest_menu() -> void:
	var why: String = g.can_rest()
	if why != "":
		g.msg(why, "ff8060")
		return
	var es: Array = []
	for h: int in [1, 4, 8, 24]:
		es.append({"t": "Rest %d hour%s" % [h, "" if h == 1 else "s"], "f": func() -> void:
			close_all_menus()
			g.act_rest(h)
			g.run()
			after_action()})
	var recovery: String = "Stunted Magicka prevents recovery by resting." if g.player.has_eff("stunted_magicka") \
		else "Each hour restores Magicka by 0.15 × Intelligence."
	open_menu("Rest", es, {"body": "Each hour restores Health by a tenth of your Endurance. " + recovery})

func levelup_menu() -> void:
	var chosen: Array = []
	var rebuild: Callable = func() -> Dictionary:
		var p: Actor = g.player
		var mult: Dictionary = Progression.multipliers(p)
		var es: Array = []
		for at: String in Rules.ATTRS:
			var on: bool = chosen.has(at)
			es.append({"t": "%s %s  %d  ->  %d" % ["[x]" if on else "[ ]", Rules.ATTR_NAMES[at], int(p.attrs[at]), mini(100, int(p.attrs[at]) + int(mult[at]))],
				"r": "x%d" % int(mult[at]), "c": "80ff80" if on else "d0d0d0", "f": func() -> void:
					if chosen.has(at):
						chosen.erase(at)
					elif chosen.size() < 3:
						chosen.append(at)
					if chosen.size() == 3:
						Progression.level_up(g, g.player, chosen.duplicate())
						menus.pop_back()
						screen = "play"
						if g.player.pending_levels > 0:
							levelup_menu()})
		return {"entries": es, "title": "You rise to level %d. Choose three attributes (%d/3)" % [p.level + 1, chosen.size()]}
	var res: Dictionary = rebuild.call()
	open_menu(res["title"], res["entries"], {"rebuild": rebuild,
		"body": "The multiplier beside each attribute comes from how many times you raised skills governed by it since your last level."})

# ================================================================= dialogue and services
func talk_menu(npc: Actor) -> void:
	var said: Array = [str(npc.d.get("greet", "..."))]
	# conversation state: choices offered by the last reply, and the topic they belong to
	var conv: Dictionary = {"choices": [], "topic": "", "bye": false, "asked": ""}
	var hear: Callable = func(res: Dictionary, topic_id: String) -> void:
		if str(res.get("text", "")) != "":
			said[0] = str(res["text"])
		conv["choices"] = res.get("choices", [])
		conv["topic"] = topic_id
		if res.get("goodbye", false):
			conv["bye"] = true
	var opening: Dictionary = Dialogue.greeting(g, npc)
	if not opening.is_empty():
		hear.call(opening, "")
	Social.restock(g, npc)
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = []
		var sv: Array = npc.d.get("services", [])
		var status: String = "Disposition %d - Gold %d" % [Social.disposition(g, npc), g.player.gold]
		if npc.d.has("job"):
			status = "%s · %s" % [npc.d["job"], status]
		if conv.get("mark", false):
			conv["mark"] = false
			conv["for"] = str(said[0])
		if str(conv.get("for", "")) != str(said[0]):
			conv["asked"] = ""
		var done: Callable = func() -> Dictionary:
			return {"entries": es, "body": str(said[0]), "title": npc.name, "status": status, "asked": str(conv["asked"])}
		var leave: Callable = func() -> void:
			close_menu()
		# a service is withheld when the pack has a matching "refusal" entry
		var offer: Callable = func(service: String, open_it: Callable) -> void:
			var no: Dictionary = Dialogue.response(g, npc, "refusal", service)
			if str(no.get("text", "")) != "":
				hear.call(no, "")
			else:
				open_it.call()
		if conv["bye"]:
			es.append({"t": "Goodbye.", "c": "9090a0", "f": func() -> void:
				close_all_menus()
				if npc.side == "hostile":
					g.run()
					after_action()})
			return done.call()
		if not (conv["choices"] as Array).is_empty():
			for ch: Array in conv["choices"]:
				es.append({"t": str(ch[0]), "c": "ffff80", "f": func() -> void:
					conv["mark"] = true
					conv["asked"] = str(ch[0])
					hear.call(Dialogue.ask(g, npc, str(conv["topic"]), int(ch[1])), str(conv["topic"]))})
			return done.call()
		for tid: String in Dialogue.topics_for(g, npc):
			var tname: String = str(DB.dialogue[tid].get("name", tid))
			es.append({"t": tname.left(1).to_upper() + tname.substr(1), "c": "60d0e0", "f": func() -> void:
				conv["mark"] = true
				conv["asked"] = tname.left(1).to_upper() + tname.substr(1)
				hear.call(Dialogue.ask(g, npc, tid), tid)})
		for topic: String in npc.d.get("topics", {}):
			es.append({"t": topic.left(1).to_upper() + topic.substr(1), "c": "60d0e0", "f": func() -> void:
				conv["mark"] = true
				conv["asked"] = topic.left(1).to_upper() + topic.substr(1)
				said[0] = str(npc.d["topics"][topic])})
		if sv.has("quests"):
			es.append({"t": "Ask about work", "c": "ffff80", "f": func() -> void: said[0] = Social.quest_talk(g, npc)})
		if sv.has("join"):
			var fid: String = npc.d["faction"]
			var lbl: String = "Ask about advancement" if g.player.faction_ranks.has(fid) else "Join " + str(DB.factions[fid]["name"])
			es.append({"t": lbl, "f": func() -> void:
				Social.join_or_advance(g, fid)
				said[0] = str(g.log[g.log.size() - 1][0])})
		if sv.has("barter"):
			es.append({"t": "Buy", "f": func() -> void: offer.call("barter", func() -> void: trade_menu(npc, true))})
			es.append({"t": "Sell", "f": func() -> void: offer.call("barter", func() -> void: trade_menu(npc, false))})
		if sv.has("training"):
			es.append({"t": "Training", "f": func() -> void: offer.call("training", func() -> void: train_menu(npc))})
		if sv.has("spells"):
			es.append({"t": "Buy spells", "f": func() -> void: offer.call("spells", func() -> void: spells_menu(npc))})
		if sv.has("spellmaking"):
			es.append({"t": "Devise a new spell", "f": func() -> void: offer.call("spellmaking", func() -> void: spellmaking_menu(npc))})
		if sv.has("enchanting"):
			es.append({"t": "Commission an enchantment", "f": func() -> void: offer.call("enchanting", func() -> void: enchant_menu(npc))})
		if sv.has("repair"):
			es.append({"t": "Repair equipment", "f": func() -> void: offer.call("repair", func() -> void: npc_repair_menu(npc))})
		if sv.has("rest"):
			es.append({"t": "Rent a bed (10 gold, 8 hours)", "f": func() -> void:
				if g.player.gold < 10:
					said[0] = "Ten drakes, friend. No drakes, no bed."
				else:
					g.player.gold -= 10
					close_all_menus()
					g.act_rest(8, true)
					g.run()
					after_action()})
		if sv.has("heal"):
			es.append({"t": "Ask for healing (25 gold)", "f": func() -> void:
				if g.player.gold < 25:
					said[0] = "The shrine asks a small offering."
				else:
					g.player.gold -= 25
					Magic.apply_effects(g, npc, g.player, [{"eff": "cure_disease"}, {"eff": "cure_poison"}], "blessing")
					g.player.hp = g.player.max_hp()
					g.player.mp = g.player.max_mp()
					said[0] = "Be whole."})
		if npc.d.get("guard", false) and g.player.bounty > 0:
			es.append({"t": "Pay your bounty (%d gold)" % g.player.bounty, "c": "ff8060", "f": func() -> void:
				Social.pay_bounty(g)
				said[0] = str(g.log[g.log.size() - 1][0])})
		var origin: String = WorldGen.regional_town(g.regional_position())
		for guide: Dictionary in DB.travel_services(origin):
			if guide["npc"] != npc.def_id:
				continue
			for destination: String in guide["routes"]:
				var fare: int = int(guide["routes"][destination])
				var town_name: String = DB.towns[destination]["name"]
				var mode: String = {
					"guild": "Teleport", "silt_strider": "Take a silt strider",
				}.get(guide.get("mode"), "Take a boat" if guide.get("boat", false) else "Travel with a guide")
				es.append({"t": "%s to %s (%d gold)" % [mode, town_name, fare], "f": func() -> void:
					if g.player.gold < fare:
						said[0] = "You'll need enough gold for the fare."
						return
					close_all_menus()
					g.guided_journey(origin, destination, npc.def_id)
					after_action()})
		es.append({"t": "Persuade...", "f": func() -> void:
			var ps: Array = []
			for mode: Array in [["admire", "Admire"], ["intimidate", "Intimidate"], ["taunt", "Taunt"], ["bribe10", "Bribe 10 gold"],
					["bribe100", "Bribe 100 gold"], ["bribe1000", "Bribe 1000 gold"]]:
				ps.append({"t": mode[1], "f": func() -> void:
					Social.persuade(g, npc, mode[0])
					conv["mark"] = true
					conv["asked"] = str(mode[1])
					said[0] = str(g.log[g.log.size() - 1][0])
					if npc.side == "hostile":
						close_all_menus()
						g.run()
						after_action()
					else:
						close_menu()})
			open_menu(npc.name, ps, {"style": "talk", "overlay": true, "body": "How do you approach them?",
				"status": status})})
		es.append({"t": "Farewell.", "c": "9090a0", "f": leave})
		return done.call()
	var res: Dictionary = rebuild.call()
	open_menu(res["title"], res["entries"], {"rebuild": rebuild, "body": res["body"], "style": "talk", "overlay": true,
			"status": res["status"], "on_close": func() -> void:
		if g != null and not g.game_over:
			g.spend(g.player, Rules.act("aInteractSeconds"))
			g.run()})

func trade_menu(npc: Actor, buying: bool) -> void:
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = [{"t": "Haggle for a better price: %s" % ("no" if haggle == 0 else "%d%%" % haggle), "c": "e0c040", "f": func() -> void:
			haggle = {0: 5, 5: 10, 10: 20, 20: 0}[haggle]}]
		var list: Array = npc.stock if buying else g.player.inv
		for it: Item in list:
			if not buying and (g.player.is_equipped(it) or it.d.get("quest", false)):
				continue
			var e: Dictionary = item_line(it)
			var n: int = 1 if it.count < 10 or it.type() != "ammo" else 10
			var pr: int = Social.price(g, npc, it.value(), buying) * n
			e["r"] = "%s%d gold" % ["x%d " % n if n > 1 else "", pr]
			e["rc"] = "e0c040"
			e["f"] = func() -> void:
				if buying:
					Social.buy(g, npc, it, mini(n, it.count), haggle)
				else:
					Social.sell(g, npc, it, mini(n, it.count), haggle)
			es.append(e)
		return {"entries": es, "title": "%s %s   your gold %d   their gold %d" % ["Buying from" if buying else "Selling to", npc.name, g.player.gold, npc.gold],
			"body": str(g.log[g.log.size() - 1][0])}
	var res: Dictionary = rebuild.call()
	open_menu(res["title"], res["entries"], {"rebuild": rebuild, "body": ""})

func train_menu(npc: Actor) -> void:
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = []
		for s: String in npc.d.get("trains", []):
			es.append({"t": "%s  (yours %d, theirs %d)" % [Rules.SKILLS[s]["name"], int(g.player.skills.get(s, 5)), int(npc.skill(s))],
				"r": "%d gold" % Social.train_cost(g, npc, s), "rc": "e0c040", "f": func() -> void: Social.train(g, npc, s)})
		return {"entries": es, "title": "Training with %s   your gold %d" % [npc.name, g.player.gold], "body": str(g.log[g.log.size() - 1][0])}
	var res: Dictionary = rebuild.call()
	open_menu(res["title"], res["entries"], {"rebuild": rebuild,
		"body": "A session takes two hours and raises the skill by one. You cannot be trained beyond the skill's governing attribute."})

func spells_menu(npc: Actor) -> void:
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = []
		for sid: String in npc.d.get("teaches", []):
			if g.player.spells.has(sid):
				continue
			var sp: Dictionary = DB.spells[sid]
			var effs: Array = []
			for e: Dictionary in sp["effects"]:
				effs.append(DB.effect_label(e))
			es.append({"t": "%s (%s, cost %d)" % [sp["name"], Rules.SKILLS[sp["school"]]["name"], int(sp["cost"])], "d": ", ".join(effs),
				"r": "%d gold" % Social.spell_price(g, npc, sid), "rc": "e0c040", "f": func() -> void: Social.buy_spell(g, npc, sid)})
		return {"entries": es, "title": "Spells taught by %s   your gold %d" % [npc.name, g.player.gold]}
	var res: Dictionary = rebuild.call()
	open_menu(res["title"], res["entries"], {"rebuild": rebuild})

func npc_repair_menu(npc: Actor) -> void:
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = []
		for it: Item in g.player.inv:
			if it.d.has("health") and it.condition < float(it.d["health"]):
				es.append({"t": "%s (%d%%)" % [it.name(), int(it.cond_ratio() * 100)], "r": "%d gold" % Crafting.npc_repair_cost(g, npc, it),
					"rc": "e0c040", "f": func() -> void: Crafting.npc_repair(g, npc, it)})
		if es.is_empty():
			es.append({"t": "Nothing you carry needs mending."})
		return {"entries": es, "title": "Repairs by %s   your gold %d" % [npc.name, g.player.gold]}
	open_menu("Repairs", rebuild.call()["entries"], {"rebuild": rebuild})

func repair_menu(hammer: Item) -> void:
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = []
		if g.player.inv.has(hammer):
			for it: Item in g.player.inv:
				if it.d.has("health") and it.condition < float(it.d["health"]):
					es.append({"t": "%s (%d/%d)" % [it.name(), int(it.condition), int(it.d["health"])], "f": func() -> void:
						Crafting.repair(g, hammer, it)
						g.run()})
		if es.is_empty():
			es.append({"t": "Nothing to repair (or your hammer wore out)."})
		return {"entries": es, "body": str(g.log[g.log.size() - 1][0])}
	open_menu("Repair with %s" % hammer.name(), rebuild.call()["entries"], {"rebuild": rebuild})

func recharge_menu(gem: Item) -> void:
	var es: Array = []
	for it: Item in g.player.inv:
		if not it.ench.is_empty() and it.ench.has("max_charge") and it.charge < float(it.ench["max_charge"]):
			es.append({"t": "%s (%d/%d)" % [it.name(), int(it.charge), int(it.ench["max_charge"])], "f": func() -> void:
				Crafting.recharge(g, gem, it)
				close_all_menus()
				g.run()
				after_action()})
	if es.is_empty():
		es.append({"t": "You carry nothing that needs a charge."})
	open_menu("Spend the soul of %s on..." % gem.soul_name, es)

func altar_menu() -> void:
	open_menu("The Tribunal Temple altar", [
		{"t": "Pray (restores Health and Magicka, cures disease; once the tide has turned)", "f": func() -> void:
			var p: Actor = g.player
			if int(p.powers_used.get("altar", 0)) > g.now:
				g.msg("The shrine is quiet. Return tomorrow.")
			else:
				p.powers_used["altar"] = g.now + int(86400.0 / Rules.c("fTimeScale") * Rules.TPS)
				p.hp = p.max_hp()
				p.mp = p.max_mp()
				Magic.apply_effects(g, null, p, [{"eff": "cure_disease"}, {"eff": "cure_poison"}], "altar")
				g.msg("Cold clarity washes through you.", "80e0ff")
			close_all_menus()}])

# ================================================================= crafting screens
func alchemy_menu() -> void:
	var chosen: Array = []
	var rebuild: Callable = func() -> Dictionary:
		var p: Actor = g.player
		for it: Item in chosen.duplicate():
			if not p.inv.has(it):
				chosen.erase(it)
		var es: Array = []
		var shared: Array = Crafting.shared_effects(chosen)
		var names: Array = []
		for key: String in shared:
			names.append(str(DB.effects[key.split("|")[0]]["name"]))
		es.append({"t": "Brew!  (%s)" % (", ".join(names) if not names.is_empty() else "no shared effects yet"), "c": "80ff80", "f": func() -> void:
			Crafting.brew(g, chosen.duplicate())
			g.run()})
		for it: Item in p.inv:
			if it.type() != "ingredient":
				continue
			var on: bool = chosen.has(it)
			var e: Dictionary = item_line(it)
			e["t"] = ("[x] " if on else "[ ] ") + it.label()
			e["f"] = func() -> void:
				if chosen.has(it):
					chosen.erase(it)
				elif chosen.size() < 4:
					chosen.append(it)
			es.append(e)
		return {"entries": es, "body": str(g.log[g.log.size() - 1][0])}
	open_menu("Alchemy  (choose 2-4 ingredients that share an effect)", rebuild.call()["entries"], {"rebuild": rebuild})

func _effect_builder(title: String, allow_ranges: Array, need_dur: bool, done: Callable) -> void:
	var known: Array = Magic.known_effects(g.player)
	var es: Array = []
	for key: String in known:
		var parts: PackedStringArray = key.split("|")
		var ed: Dictionary = DB.effects[parts[0]]
		if ed["id"] in ["anchor", "return", "bound_item"]:
			continue
		es.append({"t": DB.effect_label({"eff": parts[0], "arg": parts[1], "mag": 1}).replace(" 1", ""), "f": func() -> void:
			var e: Dictionary = {"eff": parts[0], "arg": parts[1], "min": 1, "max": 1, "dur": 1, "range": "self"}
			var after_dur: Callable = func() -> void:
				var res: Array = []
				for r: String in allow_ranges:
					if r == "self" and ed.get("harmful", false):
						continue
					res.append({"t": "On " + r, "f": func() -> void:
						e["range"] = r
						menus.pop_back(); menus.pop_back(); menus.pop_back(); menus.pop_back()
						done.call(e)})
				open_menu("Range", res)
			var after_mag: Callable = func() -> void:
				if ed.get("no_dur", false) or not need_dur:
					open_menu("...", [])
					after_dur.call()
					return
				var ds: Array = []
				for dval: int in [1, 5, 10, 20, 30, 60]:
					ds.append({"t": "%d seconds" % dval, "f": func() -> void:
						e["dur"] = dval
						after_dur.call()})
				open_menu("Duration", ds)
			if ed.get("no_mag", false):
				open_menu("...", [])
				after_mag.call()
			else:
				var ms: Array = []
				for mv: Array in [[1, 5], [5, 10], [10, 20], [20, 40], [5, 5], [10, 10], [20, 20], [40, 40], [60, 60]]:
					ms.append({"t": "%d to %d" % [mv[0], mv[1]] if mv[0] != mv[1] else "%d" % mv[0], "f": func() -> void:
						e["min"] = mv[0]
						e["max"] = mv[1]
						after_mag.call()})
				open_menu("Magnitude", ms)})
	if es.is_empty():
		es.append({"t": "You know no effects. Learn spells first."})
	open_menu(title, es)

func spellmaking_menu(npc: Actor) -> void:
	var effects: Array = []
	var rebuild: Callable = func() -> Dictionary:
		var es: Array = []
		for e: Dictionary in effects:
			es.append({"t": "  " + DB.effect_label(e), "c": "a0c0ff"})
		if effects.size() < 4:
			es.append({"t": "Add an effect", "f": func() -> void:
				_effect_builder("Choose an effect you know", ["self", "touch", "target"], true, func(e: Dictionary) -> void:
					effects.append(e)
					refresh_menu())})
		if not effects.is_empty():
			var cost: int = Crafting.custom_spell_cost(effects)
			var gold: int = Social.price(g, npc, Rules.spellmaking_price(cost), true)
			es.append({"t": "Create the spell (magicka cost %d)" % cost, "r": "%d gold" % gold, "rc": "e0c040", "c": "80ff80", "f": func() -> void:
				ask("Name your spell:", "", func(nm: String) -> void:
					screen = "menu"
					if Crafting.make_spell(g, npc, nm if nm != "" else "Nameless Working", effects.duplicate(true)):
						effects.clear()
					refresh_menu())})
			es.append({"t": "Start over", "f": func() -> void: effects.clear()})
		return {"entries": es, "body": str(g.log[g.log.size() - 1][0])}
	open_menu("Spellmaking with %s" % npc.name, rebuild.call()["entries"], {"rebuild": rebuild})

func enchant_menu(npc: Actor) -> void:
	var st: Dictionary = {"item": null, "gem": null, "mode": "", "effects": []}
	var rebuild: Callable = func() -> Dictionary:
		var p: Actor = g.player
		var es: Array = []
		if st["item"] == null:
			for it: Item in p.inv:
				if it.d.has("ench_cap") and it.ench.is_empty() and float(it.d["ench_cap"]) > 0:
					es.append({"t": it.name(), "r": "capacity %d" % int(Crafting.capacity(it)), "f": func() -> void: st["item"] = it})
			return {"entries": es, "title": "Enchanting: choose an item"}
		if st["gem"] == null:
			for it: Item in p.inv:
				if it.type() == "soulgem" and it.soul > 0:
					es.append({"t": it.name(), "r": "soul %d" % it.soul, "f": func() -> void: st["gem"] = it})
			if es.is_empty():
				es.append({"t": "You have no filled soul gems. Cast Soul Trap on a creature, then slay it."})
			return {"entries": es, "title": "Enchanting: choose a soul"}
		if st["mode"] == "":
			var it2: Item = st["item"]
			if it2.type() == "weapon":
				es.append({"t": "Cast when it strikes", "f": func() -> void: st["mode"] = "strike"})
			es.append({"t": "Cast when used", "f": func() -> void: st["mode"] = "use"})
			if it2.type() != "weapon":
				es.append({"t": "Constant effect (needs a soul of 400+)", "f": func() -> void: st["mode"] = "constant"})
			return {"entries": es, "title": "Enchanting: how is it invoked?"}
		for e: Dictionary in st["effects"]:
			es.append({"t": "  " + DB.effect_label(e), "c": "a0c0ff"})
		var pts: float = Crafting.enchant_points(st["effects"], st["mode"] == "constant") if not (st["effects"] as Array).is_empty() else 0.0
		es.append({"t": "Add an effect", "f": func() -> void:
			var ranges: Array = ["touch"] if st["mode"] == "strike" else (["self"] if st["mode"] == "constant" else ["self", "touch", "target"])
			_effect_builder("Choose an effect you know", ranges, st["mode"] != "constant", func(e: Dictionary) -> void:
				(st["effects"] as Array).append(e)
				refresh_menu())})
		if pts > 0.0:
			var ch: float = Rules.enchant_chance(p.skill("enchant"), p.attr("int"), p.attr("luc"), pts, st["mode"] == "constant") * p.fterm()
			es.append({"t": "Enchant it yourself (%d%% chance)" % clampi(int(ch), 0, 100), "c": "80ff80", "f": func() -> void:
				Crafting.enchant(g, st["item"], st["gem"], st["mode"], st["effects"])
				menus.pop_back()
				g.run()})
			es.append({"t": "Pay %s to do it" % npc.name, "r": "%d gold" % Social.price(g, npc, pts * Rules.c("fEnchantmentValueMult") * 0.1, true),
				"rc": "e0c040", "f": func() -> void:
					if Crafting.enchant(g, st["item"], st["gem"], st["mode"], st["effects"], npc):
						menus.pop_back()})
		return {"entries": es, "title": "Enchanting %s: %d of %d points" % [(st["item"] as Item).name(), int(pts), int(Crafting.capacity(st["item"]))],
			"body": str(g.log[g.log.size() - 1][0])}
	var res: Dictionary = rebuild.call()
	open_menu(res["title"], res["entries"], {"rebuild": rebuild})

# ================================================================= information pages
func journal_menu() -> void:
	var es: Array = []
	for qid: String in g.quests:
		var q: Dictionary = DB.quests[qid]
		var done: bool = g.quests[qid] == "done"
		var where: String = str(DB.dungeons[q["dungeon"]]["name"]) if q.has("dungeon") else ""
		es.append({"t": "%s %s" % ["[done]" if done else "[open]", q["title"]], "c": "707070" if done else "ffff80",
			"d": "%s  (%s; return to %s)" % [q["offer"], where, DB.npcs[q["giver"]]["name"]]})
	var lines: Array = Dialogue.journal_lines(g)
	if not lines.is_empty():
		es.append({"t": "-- Entries --", "c": "606080"})
		for i: int in range(lines.size() - 1, -1, -1):
			var l: Dictionary = lines[i]
			es.append({"t": "Day %d  %s%s" % [int(l["day"]), l["name"], "  [finished]" if l["finished"] else ""],
				"c": "707070" if l["finished"] else "ffff80"})
			for line: String in Term.wrap(str(l["text"]), COLS - 12):
				es.append({"t": "  " + line, "c": "a0a0b0"})
	if es.is_empty():
		es.append({"t": "You have taken on no tasks. Ask NPCs about work."})
	es.append({"t": "-- Standing --", "c": "606080"})
	for fid: String in g.player.faction_ranks:
		var fd: Dictionary = DB.factions[fid]
		es.append({"t": "%s: %s (standing %d)" % [fd["name"], fd["ranks"][int(g.player.faction_ranks[fid])], int(g.player.faction_rep.get(fid, 0))]})
	open_menu("Journal", es)

func draw_character() -> void:
	var p: Actor = g.player
	term.text(2, 1, "%s  -  %s %s, born under %s  -  Level %d" % [p.name, DB.races[p.race]["name"], p.cls_name, DB.omens[p.omen]["name"], p.level], "ffff80")
	var y: int = 3
	var mult: Dictionary = Progression.multipliers(p)
	term.text(2, y, "ATTRIBUTES              next level", "8080a0")
	y += 1
	for at: String in Rules.ATTRS:
		var cur: int = int(p.attr(at))
		var base: int = int(p.attrs[at])
		term.text(2, y, "%-13s %3d" % [Rules.ATTR_NAMES[at], cur], "80ff80" if cur > base else ("ff8080" if cur < base else "d0d0d0"))
		term.text(22, y, "(%d)   x%d" % [base, int(mult[at])], "707070")
		y += 1
	y += 1
	term.text(2, y, "Health   %d / %d" % [int(ceil(p.hp)), int(p.max_hp())], "ff8080"); y += 1
	term.text(2, y, "Magicka  %d / %d" % [int(p.mp), int(p.max_mp())], "8090ff"); y += 1
	term.text(2, y, "Fatigue  %d / %d" % [int(p.fp), int(p.max_fp())], "80c080"); y += 1
	term.text(2, y, "Armor rating  %d" % int(p.armor_rating()), "d0d0d0"); y += 1
	term.text(2, y, "Encumbrance   %d / %d" % [int(p.carried()), int(p.capacity())], "d0d0d0"); y += 1
	var prof: Dictionary = Combat.profile(p)
	term.text(2, y, "Attack  %s, %d-%d, one swing %.2fs" % ["fists" if prof["hand"] else (prof["weapon"] as Item).name(),
		int(float(prof["min"]) * Rules.strength_mult(p.attr("str"))), int(float(prof["max"]) * Rules.strength_mult(p.attr("str"))),
		Rules.attack_ticks(prof["speed"], 1.0) / float(Rules.TPS)], "d0d0d0", 44); y += 1
	term.text(2, y, "Move    %.2fs per tile (%s)" % [Rules.move_ticks(p.move_speed()) / float(Rules.TPS), "sneaking" if p.sneaking else ("running" if p.running else "walking")], "d0d0d0"); y += 1
	term.text(2, y, "Level progress  %d / 10 major+minor increases" % p.level_progress, "ffff80"); y += 1
	term.text(2, y, "Reputation %d   Bounty %d" % [p.reputation, p.bounty], "d0d0d0"); y += 2
	term.text(2, y, "EQUIPMENT", "8080a0"); y += 1
	for slot: String in ["weapon", "shield", "light", "ammo", "helm", "cuirass", "pauldrons", "gauntlets", "greaves", "boots", "robe", "amulet", "ring", "ring2"]:
		if p.equip.has(slot) and y < ROWS - 2:
			term.text(2, y, "%-10s %s" % [slot, (p.equip[slot] as Item).name()], "c0c0c0", 44)
			y += 1
	var col_x: Array = [50, 82]
	var ci: int = 0
	y = 3
	for kind: String in ["major", "minor", "misc"]:
		if kind == "misc":
			ci = 1
			y = 3
		term.text(col_x[ci], y, kind.to_upper() + " SKILLS", "8080a0")
		y += 1
		for s: String in Rules.SKILL_IDS:
			if p.skill_kind(s) != kind:
				continue
			var sd: Dictionary = Rules.SKILLS[s]
			var pct: int = int(100.0 * float(p.progress.get(s, 0.0)) / Progression.requirement(p, s))
			var colr: String = {"combat": "ff9070", "magic": "80a0ff", "stealth": "90e090"}[sd["spec"]]
			if sd.get("disabled", false):
				colr = "505050"
			term.text(col_x[ci], y, "%-14s %3d" % [sd["name"], int(p.skill(s))], colr)
			term.text(col_x[ci] + 19, y, "%3d%% %s" % [clampi(pct, 0, 99), str(sd["attr"]).to_upper()], "606060")
			y += 1
		y += 1
	term.text(2, ROWS - 1, "[any key] back", "606070")

func draw_effects() -> void:
	var p: Actor = g.player
	term.text(2, 1, "Active effects, abilities and afflictions", "ffff80")
	var y: int = 3
	for e: Dictionary in p.effects:
		if y > ROWS - 3:
			break
		var lbl: String = DB.effect_label({"eff": e["eff"], "arg": e.get("arg", ""), "mag": int(e["mag"])})
		var dur: String = "constant" if int(e["left"]) < 0 else "%d s" % int(e["left"])
		term.text(2, y, "%-40s %-10s %s" % [lbl, dur, str(e.get("name", ""))], "ff80a0" if DB.effects[e["eff"]].get("harmful", false) else "80c0ff")
		y += 1
	for dz: String in p.diseases:
		term.text(2, y, "Disease: " + str(DB.tables["diseases"][dz]["name"]), "c0ff40")
		y += 1
	term.text(2, ROWS - 1, "[any key] back", "606070")

var region_notice: String = ""
var region_preview: bool = false

func region_input(key: String) -> void:
	if key in ["Escape", "Enter"] or keys.get(key) == "map":
		screen = "play"
		queue_redraw()
		return
	var action: String = keys.get(key, "")
	if not DIRV.has(action):
		return
	region_notice = g.regional_step(DIRV[action])
	if region_notice == "encounter" or g.game_over:
		screen = "play"
	after_action()

func draw_world_map() -> void:
	if not DB.region.is_empty():
		draw_region(region_preview)
		return
	world_labels.clear()
	var m: GameMap = g.maps["overworld"]
	term.text(2, 0, "%s  (explored)" % m.name, "ffff80")
	var sx: float = float(m.w) / (COLS - 4)
	var sy: float = float(m.h) / (ROWS - 4)
	for y: int in ROWS - 4:
		for x: int in COLS - 4:
			var mx: int = int(x * sx)
			var my: int = int(y * sy)
			if m.explored[m.idx(mx, my)] == 1:
				var tile: int = m.get_t(mx, my)
				var info: Array = GameMap.INFO[T.GRASS if tile in [T.ROAD, T.HIGHROAD] else tile]
				term.put(x + 2, y + 2, info[0], Term.col(info[1]).darkened(0.3))
	for l: Dictionary in m.labels:
		if g.discovered_towns.has(l.get("town", "")) and int(l["w"]) > 20:
			var at := Vector2i(int(float(l["x"]) / sx) + 2, int(float(l["y"]) / sy) + 2)
			_put_world_location(at, l["name"], SETTLEMENT_MARKER, SETTLEMENT_GOLD, "49391d")
	for did: String in DB.dungeons:
		var dd: Dictionary = DB.dungeons[did]
		if m.explored[m.idx(int(dd["x"]), int(dd["y"]))] == 1:
			var at := Vector2i(int(float(dd["x"]) / sx) + 2, int(float(dd["y"]) / sy) + 2)
			if not world_labels.has(at):
				_put_world_location(at, dd["name"], ">", "ff8060")
	if g.map.kind == "overworld":
		term.put(int(g.player.x / sx) + 2, int(g.player.y / sy) + 2, "@", Color.WHITE, Term.col("804000"))
	term.text(2, ROWS - 1, "[any key] back", "606070")

func _put_world_location(pos: Vector2i, label: String, glyph: String, color: String, background: String = "000000") -> void:
	world_labels[pos] = label
	term.put(pos.x, pos.y, glyph, Term.col(color), Term.col(background))

func _region_terrain_glyph(terrain: String, at: Vector2i) -> String:
	var glyphs: String = REGION_TERRAIN_GLYPHS[terrain]
	return glyphs[hash(at) % glyphs.length()]

func _region_terrain_ink(terrain: String) -> Color:
	return SEA_INK if terrain == "~" else Term.col(WorldGen.REGIONAL_TERRAIN[terrain][1])

func _region_display_terrain(terrain: String) -> String:
	match terrain:
		"=":
			return "."
		"n":
			return "^"
	return terrain

func draw_region(reveal_settlements: bool = false) -> void:
	world_labels.clear()
	var rows: Array = DB.region["tiles"]
	var map_corner := REGION_MAP_CORNER
	var region_origin: Vector2i = WorldGen.region_origin()
	var map_offset: Vector2i = map_corner - region_origin
	var sidebar: int = map_corner.x + str(rows[0]).length() + 4
	term.text(map_corner.x, 1, str(DB.meta["region"]), "ffff80")
	if reveal_settlements:
		term.text(sidebar, 1, "Location footprints · test view", SETTLEMENT_GOLD)
	term.put(sidebar, 4, SETTLEMENT_MARKER, Term.col(SETTLEMENT_GOLD))
	term.text(sidebar + 3, 4, "Location  ·  hover for name", SETTLEMENT_GOLD)
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			var terrain: String = _region_display_terrain(row[x])
			var glyph: String = _region_terrain_glyph(terrain, region_origin + Vector2i(x, y))
			var ink: Color = _region_terrain_ink(terrain)
			term.put(x + map_corner.x, y + map_corner.y, glyph, ink, ink.darkened(TERRAIN_BACKGROUND_DARKEN))
	for sites: Dictionary in [DB.region["towns"], DB.region.get("map_locations", {})]:
		for id: String in sites:
			if not reveal_settlements and not g.discovered_towns.has(id):
				continue
			var site: Dictionary = sites[id]
			var is_town: bool = DB.towns.has(id)
			var name: String = DB.towns[id]["name"] if is_town else site["name"]
			var anchor: Vector2i = WorldGen.coords(site["at"]) + map_offset
			_put_world_location(anchor, name, SETTLEMENT_MARKER, SETTLEMENT_GOLD, "49391d")
			for district: Dictionary in site.get("districts", []):
				if not district.get("map_marker", true):
					continue
				var pos: Vector2i = WorldGen.coords(district["at"]) + map_offset
				var district_name: String = name if is_town else district.get("name", name)
				_put_world_location(pos, district_name, SETTLEMENT_MARKER, SETTLEMENT_GOLD, "49391d")
	for id: String in DB.region["dungeons"]:
		var site: Dictionary = DB.region["dungeons"][id]
		if not g.maps.has(WorldGen.local_id(WorldGen.site_chunk(site))):
			continue
		var pos: Vector2i = WorldGen.coords(site["at"]) + map_offset
		if not world_labels.has(pos):
			_put_world_location(pos, DB.dungeons[id]["name"], ">", "ffaf76")
	for landmark: Dictionary in DB.region.get("landmarks", []):
		if landmark.has("area_name") and g.maps.has(WorldGen.local_id(WorldGen.site_chunk(landmark))):
			var pos: Vector2i = WorldGen.coords(landmark["at"]) + map_offset
			if not world_labels.has(pos):
				_put_world_location(pos, landmark["area_name"], "!", "d0b580")
	for label: Dictionary in DB.region.get("labels", []):
		var pos: Vector2i = WorldGen.coords(label["at"]) + map_offset
		if not world_labels.has(pos):
			world_labels[pos] = label["name"]
	var here: Vector2i = g.regional_position()
	var player_pos: Vector2i = here + map_offset
	if WorldGen.terrain_at(here) != "~" and not reveal_settlements:
		term.put(player_pos.x, player_pos.y, "@", Color.WHITE, Term.col("804000"))
	var line: int = 8
	var glyphs: Array[String] = ["~", ":", "*", "Y", ".", "&", "%", ";", ",", "^", "#", "O"]
	for i: int in glyphs.size():
		var terrain: String = glyphs[i]
		var style: Array = WorldGen.REGIONAL_TERRAIN[terrain]
		var ink: Color = _region_terrain_ink(terrain)
		var x: int = sidebar + (i % 2) * 22
		var y: int = line + i / 2
		term.put(x, y, REGION_TERRAIN_GLYPHS[terrain][0], ink, ink.darkened(TERRAIN_BACKGROUND_DARKEN))
		term.text(x + 3, y, style[0], style[1])
	line += (glyphs.size() + 1) / 2 + 2
	term.text(sidebar, line, "%s    Fatigue %d/%d" % [g.clock(), int(g.player.fp), int(g.player.max_fp())], "ffffff")
	line += 2
	var directions: Array[String] = ["North", "East", "South", "West"]
	for i: int in directions.size():
		var destination: Vector2i = here + GameMap.DIRS[i]
		var ground: String = _region_display_terrain(WorldGen.terrain_at(destination))
		if ground == "~":
			term.text(sidebar, line + i, "%-5s  Open sea" % directions[i], "6090bb")
		else:
			var label: String = WorldGen.REGIONAL_TERRAIN[ground][0]
			var travel: Array = WorldGen.REGIONAL_TERRAIN[WorldGen.travel_terrain_at(destination)]
			var cost: int = ceili(float(travel[3]) * (1.0 + g.player.enc_ratio() * 0.5))
			term.text(sidebar, line + i, "%-5s  %-16s %2d min   %2d Fatigue" % [directions[i], label, int(travel[2]), cost], "d4b683")
	if screen == "region":
		term.text(2, term.rows - 3, region_notice, "ff9060")
		term.text(2, term.rows - 1, "Move N/E/S/W to journey    [Enter or Esc] return to local view", "a0a0b0")
	else:
		term.text(2, term.rows - 1, "[any key] back", "606070")

func draw_messages() -> void:
	term.text(2, 1, "MESSAGE HISTORY", "ffff80")
	var lines: Array = []
	var i: int = g.log.size() - 1
	while i >= 0 and lines.size() < ROWS - 5:
		var wrapped: PackedStringArray = Term.wrap(str(g.log[i][0]), COLS - 4)
		for j: int in range(wrapped.size() - 1, -1, -1):
			lines.push_front([wrapped[j], g.log[i][1]])
		i -= 1
	while lines.size() > ROWS - 5:
		lines.pop_front()
	var y: int = 3
	for l: Array in lines:
		term.text(2, y, str(l[0]), str(l[1]), COLS - 4)
		y += 1
	term.text(2, ROWS - 1, "[any key] back", "606070")

const HELP_LEFT: Array = [
	["MOVING", ""],
	["numpad  arrows", "move; walk into foes to attack,"],
	["h j k l y u b n", "people to talk, doors to open"],
	["Shift + direction", "keep going until something turns up"],
	["0", "explore unseen ground"],
	["Chunk edges", "arrows mark trails into the next area"],
	["G  or  _", "travel to a place you pick"],
	["<  >", "use stairs, or walk to the nearest"],
	["5  or  .", "wait a moment"],
	["o  or  Enter", "open or use what is underfoot"],
	["c", "close a door beside you"],
	["v", "jump (Acrobatics)"],
	["s", "sneak on or off"],
	["D", "run on or off (drains Fatigue)"],
	["R", "rest, and claim a level"],
	["", ""],
	["MOUSE", ""],
	["left click", "walk there; click a foe or person"],
	["", "to go up and attack or talk"],
	["click yourself", "use, pick up, or wait"],
	["right click", "look at a tile; back out of menus"],
	["wheel", "turn menu pages"]]
const HELP_RIGHT: Array = [
	["FIGHTING AND MAGIC", ""],
	["Tab", "attack or approach the nearest foe"],
	["f", "fire a bow"],
	["z  or  m", "cast a spell or use a power"],
	["Z", "cast the last spell again"],
	["'", "swing: full, normal, quick"],
	["p", "pick a pocket"],
	["", ""],
	["ITEMS", ""],
	["i", "inventory"],
	["g  or  ,", "pick up"],
	["d", "drop"],
	["w  W  T", "wield, wear, take off"],
	["q  r  e", "drink, read, eat"],
	["a", "use a tool or an enchanted item"],
	["A", "alchemy"],
	["", ""],
	["INFORMATION", ""],
	["x", "look around"],
	["X  or  M", "region map and overland travel"],
	["@  or  C", "character sheet"],
	["E", "active effects"],
	["Q", "journal"],
	["P", "message history"],
	["Esc", "game menu"],
	["S", "save and quit"]]

func draw_help() -> void:
	term.text(2, 1, "KEYS", "ffff80")
	var col: int = 0
	for side: Array in [HELP_LEFT, HELP_RIGHT]:
		var y: int = 3
		for l: Array in side:
			if str(l[1]) == "" and str(l[0]) != "":
				term.text(2 + col, y, str(l[0]), "e0c040")
			else:
				term.text(2 + col, y, str(l[0]), "ffffff")
				term.text(21 + col, y, str(l[1]), "c0c0c0", 35)
			y += 1
		col += 56
	var notes: Array = [
		"Skills rise only through use. Ten rises among major and minor skills earn a level; rest to claim it.",
		"Low Fatigue makes everything worse. A turn is 100 units of time; the sidebar shows what a step, a swing and a spell cost you.",
		"Everyone acts when their own time comes up, so a 40-unit dagger strikes five times while a 100-unit warhammer strikes twice.",
		"Any key can be changed by writing {\"key\": \"action\"} pairs to keys.json in the game's user data folder."]
	var ny: int = ROWS - 7
	for n: String in notes:
		for wl: String in Term.wrap(n, COLS - 4):
			term.text(2, ny, wl, "8080a0")
			ny += 1
	term.text(2, ROWS - 1, "[any key] back", "606070")
