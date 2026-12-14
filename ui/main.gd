extends Control
## Presentation layer. Reads simulation state from Game and turns key presses
## into Game.act_* calls. Nothing in engine/ depends on this file.

const COLS: int = 112
const ROWS: int = 40
const MAP_W: int = 78
const MAP_H: int = 31
const SIDE_X: int = 79
const LOG_Y: int = 32
const T := GameMap.T

const DEFAULT_KEYS: Dictionary = {
	"Up": "n", "Down": "s", "Left": "w", "Right": "e", "k": "n", "j": "s", "h": "w", "l": "e",
	"y": "nw", "u": "ne", "b": "sw", "n": "se", "KP 8": "n", "KP 2": "s", "KP 4": "w", "KP 6": "e",
	"KP 7": "nw", "KP 9": "ne", "KP 1": "sw", "KP 3": "se", "Home": "nw", "PageUp": "ne", "End": "sw", "PageDown": "se",
	".": "wait", "z": "wait", "KP 5": "wait", "g": "pickup", ",": "pickup", "i": "inventory", "c": "character",
	"m": "magic", "f": "fire", "r": "run", "s": "sneak", "R": "rest", "Enter": "interact", ">": "interact",
	"<": "interact", "C": "close", "x": "look", "p": "pickpocket", "Tab": "attack_mode", "J": "journal",
	"a": "alchemy", "?": "help", "Q": "save_quit", "Z": "recast", "M": "map", "E": "effects", "v": "jump", "Space": "jump"}
const DIRV: Dictionary = {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "w": Vector2i(-1, 0), "e": Vector2i(1, 0),
	"nw": Vector2i(-1, -1), "ne": Vector2i(1, -1), "sw": Vector2i(-1, 1), "se": Vector2i(1, 1)}

var term: Term
var font: SystemFont
var font_size: int = 16
var cell: Vector2 = Vector2(9, 18)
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
var fx_frames: Array = []
var fx_time: float = 0.0
var build: Dictionary = {}
var haggle: int = 0
var cg_open: bool = false           # the character creation sheet is underneath any menu
var cg_field: int = 0
var cg_preview: Actor

func _ready() -> void:
	DB.load_pack()
	term = Term.new(COLS, ROWS)
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"])
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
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
	var sz: Vector2 = size
	font_size = 8
	for s: int in range(40, 7, -1):
		var cw: float = font.get_char_size("M".unicode_at(0), s).x
		var chh: float = font.get_height(s)
		if cw * COLS <= sz.x and chh * ROWS <= sz.y:
			font_size = s
			break
	cell = Vector2(font.get_char_size("M".unicode_at(0), font_size).x, font.get_height(font_size))
	origin = ((sz - Vector2(cell.x * COLS, cell.y * ROWS)) * 0.5).floor()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if g != null and not g.game_over:
			SaveGame.save(g)
		get_tree().quit()

func _process(delta: float) -> void:
	if fx_frames.is_empty():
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

func _draw_to_term() -> void:
	term.clear()
	match screen:
		"play", "target", "dir":
			draw_play()
		"menu":
			if g != null and menus.size() > 0 and menus[menus.size() - 1].get("overlay", false):
				draw_play()
			draw_menu()
		"page":
			page_draw.call()
		"chargen":
			draw_chargen()
		"prompt":
			draw_prompt()
		"dead":
			draw_dead()

func _paint() -> void:
	var asc: float = font.get_ascent(font_size)
	for y: int in ROWS:
		var x: int = 0
		while x < COLS:
			var i: int = y * COLS + x
			if term.bg[i] != Color.BLACK:
				draw_rect(Rect2(origin + Vector2(x * cell.x, y * cell.y), cell), term.bg[i])
			if term.ch[i] == " ":
				x += 1
				continue
			var run: String = term.ch[i]
			var c: Color = term.fg[i]
			var x2: int = x + 1
			while x2 < COLS and term.fg[y * COLS + x2] == c and term.ch[y * COLS + x2] != " " and term.bg[y * COLS + x2] == Color.BLACK \
					and term.bg[i] == Color.BLACK:
				run += term.ch[y * COLS + x2]
				x2 += 1
			draw_string(font, origin + Vector2(x * cell.x, y * cell.y + asc), run, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, c)
			x = x2

func cam() -> Vector2i:
	var cx: int = clampi(g.player.x - MAP_W / 2, 0, maxi(0, g.map.w - MAP_W))
	var cy: int = clampi(g.player.y - MAP_H / 2, 0, maxi(0, g.map.h - MAP_H))
	return Vector2i(cx, cy)

func draw_play() -> void:
	var m: GameMap = g.map
	var c: Vector2i = cam()
	var rad: float = g.sight_radius()
	var dim_light: bool = m.dark or g.is_night()
	for sy: int in MAP_H:
		for sx: int in MAP_W:
			var x: int = c.x + sx
			var y: int = c.y + sy
			if not m.inb(x, y):
				continue
			var k: int = m.idx(x, y)
			if m.explored[k] == 0:
				continue
			var info: Array = GameMap.INFO[m.tiles[k]]
			var glyph: String = info[0]
			var color: Color = Term.col(info[1])
			var vis: bool = m.visible[k] == 1
			var f: Dictionary = m.features.get(k, {})
			if not f.is_empty():
				match str(f["type"]):
					"chest":
						glyph = "="
						color = Term.col("e0b040")
					"altar":
						glyph = "_"
						color = Term.col("80e0ff")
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
			term.put(sx, sy, glyph, color)
	for a: Actor in m.actors:
		if a.dead:
			continue
		var sx2: int = a.x - c.x
		var sy2: int = a.y - c.y
		if sx2 < 0 or sy2 < 0 or sx2 >= MAP_W or sy2 >= MAP_H:
			continue
		var seen: bool = m.is_visible(a.x, a.y)
		if not seen and g.player.eff("detect_life") > 0.0 and Vector2(a.x - g.player.x, a.y - g.player.y).length() * 6.0 <= g.player.eff("detect_life"):
			term.put(sx2, sy2, "?", Term.col("a040a0"))
			continue
		if not seen:
			continue
		var col: Color = Term.col(a.color)
		var back: Color = Color.BLACK
		if a.side == "hostile" and not a.aware:
			back = Term.col("202838")
		if a.is_helpless(g.now):
			back = Term.col("404010")
		if a.side == "ally":
			back = Term.col("103018")
		term.put(sx2, sy2, a.glyph, col, back)
	if not fx_frames.is_empty():
		for cellfx: Array in fx_frames[0]:
			var p: Vector2i = cellfx[0]
			term.put(p.x - c.x, p.y - c.y, cellfx[1], Term.col(cellfx[2])) if p.x - c.x < MAP_W and p.y - c.y < MAP_H else null
	if screen == "target":
		var tx: int = cursor.x - c.x
		var ty: int = cursor.y - c.y
		if tx >= 0 and ty >= 0 and tx < MAP_W and ty < MAP_H:
			var i: int = ty * COLS + tx
			term.bg[i] = Term.col("806000")
			if term.ch[i] == " ":
				term.ch[i] = "X"
				term.fg[i] = Term.col("ffff00")
	for y: int in ROWS:
		term.put(MAP_W, y, "|", Term.col("303038"))
	for x: int in MAP_W:
		term.put(x, MAP_H, "-", Term.col("303038"))
	draw_sidebar()
	draw_log()

func draw_sidebar() -> void:
	var p: Actor = g.player
	var x: int = SIDE_X
	var w: int = COLS - SIDE_X - 1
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
	modes.append("Quick" if p.quick_attack else "Power")
	if p.pending_levels > 0:
		modes.append("LEVEL UP: rest")
	term.text(x, y, " ".join(modes), "ffff60" if p.pending_levels > 0 else ("80c0ff" if p.sneaking else "a0a0a0"), w)
	y += 1
	term.text(x, y, "Level progress %d/10" % p.level_progress, "707070", w)
	y += 2
	term.text(x, y, g.map.area_name(p.x, p.y), "ffff80", w)
	y += 1
	term.text(x, y, g.clock() + ("  (night)" if g.is_night() else ""), "a0a0c0", w)
	y += 2
	var shown: Dictionary = {}
	for e: Dictionary in p.effects:
		if int(e["left"]) < 0 and str(e.get("src", "")) == "ability":
			continue
		var lbl: String = DB.effect_label({"eff": e["eff"], "arg": e.get("arg", ""), "mag": int(e["mag"])})
		if int(e["left"]) >= 0:
			lbl += " %ds" % int(e["left"])
		if shown.has(lbl) or y > 24:
			continue
		shown[lbl] = true
		term.text(x, y, lbl, "ff80a0" if DB.effects[e["eff"]].get("harmful", false) else "80c0ff", w)
		y += 1
	y = maxi(y + 1, 20)
	for a: Actor in g.map.actors:
		if a.is_player or a.dead or not g.map.is_visible(a.x, a.y) or y > 30:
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
	term.text(x, ROWS - 1, "? help", "505050", w)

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
			term.put(k, y, str(l[0])[k], colr)
		y += 1
	if screen == "target":
		term.fill(0, MAP_H, MAP_W, 1)
		term.text(0, MAP_H, "%s  [move: dir keys, Tab: next, Enter: confirm, Esc: cancel]  %s" % [target_label, describe(cursor.x, cursor.y)], "ffff60", MAP_W)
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
				s += " (lv %d, %s)" % [a.level, a.side]
				var w: Item = a.weapon()
				if w != null:
					s += ", wielding " + w.name()
			parts.append(s)
		for it: Item in m.items_at(x, y):
			parts.append(it.label())
	var f: Dictionary = m.feature_at(x, y)
	if not f.is_empty():
		var fs: String = str(f.get("name", f["type"]))
		if int(f.get("lock", 0)) > 0:
			fs += " (locked %d)" % int(f["lock"])
		parts.append(fs)
	var names: Dictionary = {T.FLOOR: "floor", T.WALL: "wall", T.DOOR: "closed door", T.DOOR_OPEN: "open door", T.WATER: "shallows",
		T.DEEP: "deep water", T.GRASS: "grass", T.TREE: "tree", T.SWAMP: "Bitter Coast swamp", T.ROAD: "road", T.SAND: "mudflat", T.ASH: "ashland",
		T.ROCK: "rock", T.DOWN: "way down", T.UP: "way up", T.REEDS: "reeds", T.BRIDGE: "bridge", T.LAVA: "lava",
		T.WOOD_WALL: "timber wall", T.PLANK: "plank floor"}
	parts.append(str(names.get(m.get_t(x, y), "ground")))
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
	for e: Dictionary in pages[int(m["page"])]:
		var selectable: bool = e.has("f")
		var tx: int = x0
		if selectable and ki < MENU_KEYS.length():
			var key: String = MENU_KEYS[ki]
			(m["keymap"] as Dictionary)[key] = e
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
const TALK_W: int = 78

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
	var x0: int = (COLS - TALK_W) / 2
	var y0: int = maxi(0, (ROWS - hgt) / 2)
	var back: Color = Term.col("0c0c14")
	var edge: Color = Term.col("8a7a50")
	term.fill(x0, y0, TALK_W, hgt, back)
	for x: int in range(x0 + 1, x0 + TALK_W - 1):
		term.put(x, y0, "─", edge, back)
		term.put(x, y0 + hgt - 1, "─", edge, back)
	for y: int in range(y0 + 1, y0 + hgt - 1):
		term.put(x0, y, "│", edge, back)
		term.put(x0 + TALK_W - 1, y, "│", edge, back)
	term.put(x0, y0, "┌", edge, back)
	term.put(x0 + TALK_W - 1, y0, "┐", edge, back)
	term.put(x0, y0 + hgt - 1, "└", edge, back)
	term.put(x0 + TALK_W - 1, y0 + hgt - 1, "┘", edge, back)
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
	var shown: Array = []
	for i: int in count:
		var e: Dictionary = picks[from + i]
		var key: String = TALK_KEYS[i]
		(m["keymap"] as Dictionary)[key] = e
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
	var c: Color = Term.col(hex)
	for i: int in s.length():
		term.put(x + i, y, s[i], c, back)

func menu_input(key: String) -> void:
	var m: Dictionary = menus[menus.size() - 1]
	if key == "Escape":
		close_menu()
		return
	if m["style"] == "talk":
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
		if (m.get("keymap", {}) as Dictionary).has(key):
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
func key_name(ev: InputEventKey) -> String:
	var kc: int = ev.keycode
	match kc:
		KEY_ESCAPE: return "Escape"
		KEY_ENTER, KEY_KP_ENTER: return "Enter"
		KEY_TAB: return "Tab"
		KEY_UP: return "Up"
		KEY_DOWN: return "Down"
		KEY_LEFT: return "Left"
		KEY_RIGHT: return "Right"
		KEY_PAGEUP: return "PageUp"
		KEY_PAGEDOWN: return "PageDown"
		KEY_HOME: return "Home"
		KEY_END: return "End"
		KEY_BACKSPACE: return "Backspace"
		KEY_SPACE: return "Space"
	if kc >= KEY_KP_0 and kc <= KEY_KP_9:
		return "KP %d" % (kc - KEY_KP_0)
	if ev.unicode >= 33 and ev.unicode < 127:
		return char(ev.unicode)
	return ""

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and g != null and (screen == "play" or screen == "target"):
		var mp: Vector2 = ((ev as InputEventMouseMotion).position - origin) / cell
		var c: Vector2i = cam()
		var h := Vector2i(int(mp.x) + c.x, int(mp.y) + c.y)
		if mp.x < 0 or mp.y < 0 or mp.x >= MAP_W or mp.y >= MAP_H:
			h = Vector2i(-1, -1)
		if h != hover:
			hover = h
			if screen == "target" and h.x >= 0:
				cursor = h
			queue_redraw()
		return
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and g != null and hover.x >= 0:
		if screen == "target":
			cursor = hover
			_target_confirm()
		elif screen == "play":
			var d := Vector2i(signi(hover.x - g.player.x), signi(hover.y - g.player.y))
			if d != Vector2i.ZERO:
				do_move(d)
		return
	if not (ev is InputEventKey) or not (ev as InputEventKey).pressed:
		return
	var key: String = key_name(ev as InputEventKey)
	if key == "":
		return
	fx_frames.clear()
	match screen:
		"menu": menu_input(key)
		"page":
			screen = "play" if menus.is_empty() else "menu"
			queue_redraw()
		"prompt": prompt_input(key, ev as InputEventKey)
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

func prompt_input(key: String, _ev: InputEventKey) -> void:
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
	match act:
		"wait": g.act_wait()
		"pickup": pickup_menu()
		"inventory": inventory_menu()
		"character": show_page(draw_character)
		"magic": magic_menu()
		"fire": start_fire()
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
			g.player.quick_attack = not g.player.quick_attack
			g.msg("Attack style: %s." % ("quick jabs (minimum damage, half the time)" if g.player.quick_attack else "full power swings"))
		"journal": journal_menu()
		"alchemy": alchemy_menu()
		"help": show_page(draw_help)
		"map": show_page(draw_world_map)
		"effects": show_page(draw_effects)
		"recast":
			if last_spell != "" and g.player.spells.has(last_spell):
				begin_cast(last_spell)
		"save_quit":
			SaveGame.save(g)
			g = null
			title_menu()
			return
	after_action()

func do_move(d: Vector2i) -> void:
	g.act_move(d.x, d.y)
	after_action()

## Called after anything that may have advanced the simulation.
func after_action() -> void:
	if g == null:
		return
	collect_fx()
	if g.game_over:
		show_death()
		return
	var req: Dictionary = g.ui_request
	g.ui_request = {}
	if not req.is_empty():
		match str(req["type"]):
			"talk": talk_menu(req["actor"])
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
	elif key == "Enter" or key == "f" or key == "Space":
		_target_confirm()
		return
	elif keys.has(key) and DIRV.has(keys[key]):
		var c: Vector2i = cursor + (DIRV[keys[key]] as Vector2i)
		if g.map.inb(c.x, c.y):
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
	start_target("Fire at", func(x: int, y: int) -> void:
		if Combat.shoot(g, g.player, x, y):
			g.run())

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
		start_target("Cast " + str(sp["name"]), func(x: int, y: int) -> void:
			if Magic.cast(g, g.player, sid, x, y):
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
		g.spend(g.player, Rules.secs(Rules.c("aCastSeconds")))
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
		start_target("Use " + label, do_it)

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
			extra = "%s  spd %.2f" % [Rules.SKILLS[it.d["skill"]]["name"], float(it.d["speed"])]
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
			g.spend(g.player, Rules.secs(1.0))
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
			es.append({"t": "Day %d  %s%s" % [int(l["day"]) + 1, l["name"], "  [finished]" if l["finished"] else ""],
				"c": "707070" if l["finished"] else "ffff80", "d": str(l["text"])})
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

func draw_world_map() -> void:
	var m: GameMap = g.maps["overworld"]
	term.text(2, 0, "%s  (explored)" % m.name, "ffff80")
	var sx: float = float(m.w) / (COLS - 4)
	var sy: float = float(m.h) / (ROWS - 4)
	for y: int in ROWS - 4:
		for x: int in COLS - 4:
			var mx: int = int(x * sx)
			var my: int = int(y * sy)
			if m.explored[m.idx(mx, my)] == 1:
				var info: Array = GameMap.INFO[m.get_t(mx, my)]
				term.put(x + 2, y + 2, info[0], Term.col(info[1]).darkened(0.3))
	for l: Dictionary in m.labels:
		if DB.towns.has(l.get("town", "")) and int(l["w"]) > 20:
			term.text(int(float(l["x"]) / sx) + 2, int(float(l["y"]) / sy) + 2, "[" + str(l["name"]) + "]", "ffffff")
	for did: String in DB.dungeons:
		var dd: Dictionary = DB.dungeons[did]
		if m.explored[m.idx(int(dd["x"]), int(dd["y"]))] == 1:
			term.text(int(float(dd["x"]) / sx) + 2, int(float(dd["y"]) / sy) + 2, ">" + str(dd["name"]), "ff8060")
	if g.map.id == "overworld":
		term.put(int(g.player.x / sx) + 2, int(g.player.y / sy) + 2, "@", Color.WHITE, Term.col("804000"))
	term.text(2, ROWS - 1, "[any key] back", "606070")

func draw_help() -> void:
	var lines: Array = [
		["MOVEMENT", "arrows, numpad, or h j k l y u b n. Walk into foes to attack, into NPCs to talk, into doors to open."],
		["r / s", "toggle running / sneaking. Running drains Fatigue and trains Athletics. Sneak attacks on the unaware do 4x damage."],
		["z or .", "wait one second.     R  rest (heals, restores Magicka, and is when you level up)."],
		["Tab", "toggle full-power swings and quick jabs (minimum damage, half the time)."],
		["f", "fire a bow at a target.     m  cast a spell.     Z  recast the last spell."],
		["v or Space", "jump to a visible tile, over water, lava and foes. Acrobatics sets the reach."],
		["g or ,", "pick up.     i  inventory (equip, drink, read, drop).     a  alchemy."],
		["Enter > <", "use stairs, open chests, pray at altars.     C  close an adjacent door."],
		["p", "pick a pocket (choose direction).     x  look around.     M  region map."],
		["c", "character sheet.     E  active effects.     J  journal.     Q  save and quit."],
		["", ""],
		["HOW YOU GROW", "Skills rise only through use: landing blows, being struck in armour, casting, brewing, picking locks, haggling, persuading."],
		["", "Ten increases among your major and minor skills earn a level; rest to claim it and raise three attributes."],
		["", "Attribute multipliers depend on which skills you raised. Trainers and skill books also count."],
		["FATIGUE", "Low Fatigue makes everything worse: hitting, dodging, casting, bartering, sneaking. At zero you collapse."],
		["TIME", "Every action costs simulated time. Fast weapons and light loads act more often. Spell durations run in seconds."],
		["MAGICKA", "Recover it by resting, drinking potions, or praying. The Atronach absorbs spells and gains no Magicka from rest."],
		["LOCKS", "walk into a locked door or open a locked chest with a lockpick in your pack. Probes disarm traps."],
		["BINDINGS", "override any key by writing {\"key\": \"action\"} pairs to keys.json in the game's user data folder."]]
	term.text(2, 1, "HELP", "ffff80")
	var y: int = 3
	for l: Array in lines:
		term.text(2, y, str(l[0]), "e0c040")
		for w: String in Term.wrap(str(l[1]), COLS - 20):
			term.text(16, y, w, "c0c0c0")
			y += 1
		if str(l[1]) == "":
			y += 1
	term.text(2, ROWS - 1, "[any key] back", "606070")
