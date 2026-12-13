class_name Dialogue
extends RefCounted
## Topic-based conversation and the quest journal.
##
## Data lives in the pack (`dialogue.json`, `journal.json`); see PACK_FORMAT.md.
## A topic holds an ordered list of entries. The first entry whose filters and
## conditions all pass is spoken, then its results run. Journal stages are
## integers per quest and only ever move forward.

const OPS: Array[String] = ["=", "!=", ">", ">=", "<", "<="]

# ---------------------------------------------------------------- lookup
static func topic(id: String) -> Dictionary:
	return DB.dialogue.get(id, {})

## The entry an NPC opens with, or {} when the pack defines none that match.
static func greeting(g: Game, npc: Actor) -> Dictionary:
	for tid: String in DB.dialogue_order:
		var t: Dictionary = DB.dialogue[tid]
		if t.get("type", "topic") != "greeting":
			continue
		var e: Dictionary = _first_match(g, npc, t, -1)
		if not e.is_empty():
			return speak(g, npc, e)
	return {}

## Topic ids the player may raise with this NPC, in pack order.
static func topics_for(g: Game, npc: Actor) -> Array:
	var out: Array = []
	for tid: String in DB.dialogue_order:
		var t: Dictionary = DB.dialogue[tid]
		if t.get("type", "topic") != "topic":
			continue
		if not (g.topics.has(tid) or t.get("always", false)):
			continue
		if not _first_match(g, npc, t, -1).is_empty():
			out.append(tid)
	return out

## Raise a topic (or answer a choice within it). Returns the spoken result:
## {text, choices: [[label, n], ...], goodbye: bool}; empty text = nothing to say.
static func ask(g: Game, npc: Actor, topic_id: String, choice: int = -1) -> Dictionary:
	var t: Dictionary = topic(topic_id)
	if t.is_empty():
		return {"text": "", "choices": [], "goodbye": false}
	var e: Dictionary = _first_match(g, npc, t, choice)
	if e.is_empty():
		return {"text": "", "choices": [], "goodbye": false}
	return speak(g, npc, e)

static func _first_match(g: Game, npc: Actor, t: Dictionary, choice: int) -> Dictionary:
	for e: Dictionary in t.get("entries", []):
		if matches(g, npc, e, choice):
			return e
	return {}

# ---------------------------------------------------------------- matching
static func matches(g: Game, npc: Actor, e: Dictionary, choice: int = -1) -> bool:
	var p: Actor = g.player
	if e.has("npc") and str(e["npc"]) != npc.def_id:
		return false
	if e.has("race") and str(e["race"]) != npc.race:
		return false
	if e.has("cls") and str(e["cls"]) != str(npc.d.get("cls", "")):
		return false
	if e.has("faction") and str(e["faction"]) != str(npc.d.get("faction", "")):
		return false
	if e.has("cell") and not _in_cell(g, npc, str(e["cell"])):
		return false
	if e.has("pc_faction"):
		var pf: String = e["pc_faction"]
		if not p.faction_ranks.has(pf):
			return false
		if int(p.faction_ranks[pf]) < int(e.get("pc_rank", 0)):
			return false
	if e.has("disp") and Social.disposition(g, npc) < int(e["disp"]):
		return false
	var wants_choice: bool = false
	for c: Dictionary in e.get("if", []):
		if c.has("choice"):
			wants_choice = true
		if not check(g, npc, c, choice):
			return false
	# an answer to a choice must come from an entry written for that choice
	if choice >= 0 and not wants_choice:
		return false
	return true

static func _in_cell(g: Game, npc: Actor, cell: String) -> bool:
	var c: String = cell.to_lower()
	if g.map.id.to_lower().begins_with(c) or g.map.name.to_lower().begins_with(c):
		return true
	for l: Dictionary in g.map.labels:
		if npc.x >= int(l["x"]) and npc.y >= int(l["y"]) and npc.x < int(l["x"]) + int(l["w"]) \
				and npc.y < int(l["y"]) + int(l["h"]):
			if str(l["name"]).to_lower().begins_with(c) or str(l.get("town", "")).to_lower() == c:
				return true
	return false

static func compare(a: float, op: String, b: float) -> bool:
	match op:
		"=": return is_equal_approx(a, b)
		"!=": return not is_equal_approx(a, b)
		">": return a > b
		"<": return a < b
		"<=": return a <= b
	return a >= b

## One condition. Each is a dictionary with a single subject key plus optional
## "op" (default ">=") and "v" (default 1).
static func check(g: Game, npc: Actor, c: Dictionary, choice: int = -1) -> bool:
	var p: Actor = g.player
	var op: String = c.get("op", ">=")
	var v: float = float(c.get("v", 1))
	if c.has("choice"):
		return choice == int(c["choice"])
	if c.has("journal"):
		return compare(float(g.journal.get(c["journal"], 0)), op, v)
	if c.has("item"):
		return compare(float(p.count_item(c["item"])), op, v)
	if c.has("dead"):
		return compare(float(g.kills.get(c["dead"], 0)), op, v)
	if c.has("global"):
		return compare(float(g.globals.get(c["global"], 0)), op, v)
	if c.has("roll"):
		return compare(float(g.rng.roll100()), str(c["roll"]), v)
	if c.has("not"):
		match str(c["not"]):
			"npc": return npc.def_id != str(c["v"])
			"race": return npc.race != str(c["v"])
			"cls": return str(npc.d.get("cls", "")) != str(c["v"])
			"faction": return str(npc.d.get("faction", "")) != str(c["v"])
			"cell": return not _in_cell(g, npc, str(c["v"]))
		return true
	if c.has("pc"):
		return compare(pc_value(g, str(c["pc"])), op, v)
	return true

## Player facts a condition can test.
static func pc_value(g: Game, key: String) -> float:
	var p: Actor = g.player
	if key.begins_with("rank:"):
		return float(p.faction_ranks.get(key.substr(5), -1))
	if key.begins_with("rep:"):
		return float(p.faction_rep.get(key.substr(4), 0))
	if Rules.ATTRS.has(key):
		return p.attr(key)
	if Rules.SKILLS.has(key):
		return p.skill(key)
	match key:
		"level": return float(p.level)
		"gold": return float(p.gold)
		"bounty": return float(p.bounty)
		"reputation": return float(p.reputation)
		"diseased": return 0.0 if p.diseases.is_empty() else 1.0
		"health_pct": return 100.0 * p.hp / maxf(1.0, p.max_hp())
	return 0.0

# ---------------------------------------------------------------- speaking
static func speak(g: Game, npc: Actor, e: Dictionary) -> Dictionary:
	var text: String = expand(g, npc, str(e.get("text", "")))
	learn_from(g, text)
	var out: Dictionary = run(g, npc, e.get("result", []))
	out["text"] = text
	return out

## Fills in the %-placeholders an entry may use.
static func expand(g: Game, npc: Actor, text: String) -> String:
	if not text.contains("%"):
		return text
	var p: Actor = g.player
	var fid: String = npc.d.get("faction", "")
	var rank: String = ""
	if fid != "" and p.faction_ranks.has(fid):
		rank = str(DB.factions[fid]["ranks"][int(p.faction_ranks[fid])])
	var subs: Dictionary = {
		"%pcname": p.name, "%pcrace": str(DB.races.get(p.race, {}).get("name", "")), "%pcclass": p.cls_name,
		"%pcrank": rank, "%name": npc.name, "%faction": str(DB.factions.get(fid, {}).get("name", "")),
		"%cell": g.map.area_name(npc.x, npc.y),
	}
	var keys: Array = subs.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for k: String in keys:
		var at: int = text.findn(k)
		while at >= 0:
			text = text.substr(0, at) + str(subs[k]) + text.substr(at + k.length())
			at = text.findn(k, at + str(subs[k]).length())
	return text

## Hearing a topic's name in conversation makes it available to ask about.
static func learn_from(g: Game, text: String) -> void:
	var low: String = text.to_lower()
	for tid: String in DB.dialogue_order:
		if g.topics.has(tid):
			continue
		var t: Dictionary = DB.dialogue[tid]
		if t.get("type", "topic") != "topic":
			continue
		var nm: String = str(t.get("name", tid)).to_lower()
		if nm.length() >= 3 and low.contains(nm):
			g.topics[tid] = true

## Runs an entry's result commands. Each is an array: [verb, args...].
static func run(g: Game, npc: Actor, results: Array) -> Dictionary:
	var p: Actor = g.player
	var out: Dictionary = {"choices": [], "goodbye": false}
	for r: Array in results:
		if r.is_empty():
			continue
		var n: int = int(r[2]) if r.size() > 2 else 1
		match str(r[0]):
			"journal":
				set_journal(g, str(r[1]), n)
			"give":
				if DB.items.has(str(r[1])):
					p.add_item(Item.make(str(r[1]), n))
					g.msg("You receive %s." % _count_name(str(r[1]), n), "ffff60")
			"take":
				var it: Item = p.find_item(str(r[1]))
				if it != null:
					p.remove_item(it, mini(n, it.count))
			"gold":
				p.gold = maxi(0, p.gold + int(r[1]))
				g.msg("%s %d gold." % ["You receive" if int(r[1]) >= 0 else "You pay", absi(int(r[1]))], "ffff60")
			"disp":
				npc.temp_disp += float(r[1])
			"reputation":
				p.reputation += int(r[1])
			"faction_rep":
				p.faction_rep[str(r[1])] = int(p.faction_rep.get(str(r[1]), 0)) + n
			"join":
				if not p.faction_ranks.has(str(r[1])):
					Social.join_or_advance(g, str(r[1]))
			"promote":
				var fid: String = r[1]
				if p.faction_ranks.has(fid):
					var top: int = (DB.factions[fid]["ranks"] as Array).size() - 1
					p.faction_ranks[fid] = mini(top, int(p.faction_ranks[fid]) + 1)
					g.msg("You are promoted to %s of %s." % [DB.factions[fid]["ranks"][int(p.faction_ranks[fid])],
						DB.factions[fid]["name"]], "ffff60")
			"topic":
				g.topics[str(r[1])] = true
			"set":
				g.globals[str(r[1])] = float(r[2])
			"add":
				g.globals[str(r[1])] = float(g.globals.get(str(r[1]), 0)) + float(r[2])
			"spell":
				if DB.spells.has(str(r[1])) and not p.spells.has(str(r[1])):
					p.spells.append(str(r[1]))
					g.msg("You learn %s." % DB.spells[str(r[1])]["name"], "ffff60")
			"skill":
				for i: int in n:
					Progression.skill_up(g, p, str(r[1]))
			"msg":
				g.msg(str(r[1]), "c0c0ff")
			"choice":
				for c: Array in r[1]:
					(out["choices"] as Array).append([str(c[0]), int(c[1])])
			"goodbye":
				out["goodbye"] = true
			"hostile":
				g.provoke(npc, p)
				out["goodbye"] = true
			_:
				push_warning("Unknown dialogue result: " + str(r[0]))
	return out

static func _count_name(item_id: String, n: int) -> String:
	var nm: String = DB.items[item_id]["name"]
	return nm if n == 1 else "%d x %s" % [n, nm]

# ---------------------------------------------------------------- journal
## Records a journal stage. Stages only advance; a repeated stage is not
## logged twice. Returns true if a new entry was written.
static func set_journal(g: Game, quest: String, index: int) -> bool:
	var key: String = "%s:%d" % [quest, index]
	var is_new: bool = not g.journal_seen.has(key)
	if is_new:
		g.journal_seen[key] = true
		g.journal_log.append({"q": quest, "i": index, "day": g.day()})
		g.msg("Your journal has been updated.", "ffff60")
	if index > int(g.journal.get(quest, 0)):
		g.journal[quest] = index
	if journal_entry(quest, index).get("finished", false):
		g.journal_done[quest] = true
	return is_new

static func journal_entry(quest: String, index: int) -> Dictionary:
	for e: Dictionary in DB.journal.get(quest, {}).get("entries", []):
		if int(e["index"]) == index:
			return e
	return {}

static func quest_name(quest: String) -> String:
	return str(DB.journal.get(quest, {}).get("name", quest))

## Journal lines, oldest first: [{quest, name, day, text, finished}].
static func journal_lines(g: Game) -> Array:
	var out: Array = []
	for l: Dictionary in g.journal_log:
		var e: Dictionary = journal_entry(str(l["q"]), int(l["i"]))
		out.append({"quest": l["q"], "name": quest_name(str(l["q"])), "day": int(l["day"]),
			"text": str(e.get("text", "")), "finished": g.journal_done.has(l["q"])})
	return out
