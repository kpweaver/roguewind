class_name DungeonLoot
extends RefCounted
## Resolves one inventory slot using the pack's leveled item lists.

static func draw(lists: Dictionary, id: String, level: int, count: int, rng: Rng) -> Array[Item]:
	var items: Array[Item] = []
	if count <= 0 or not lists.has(id):
		return items
	var each: bool = lists[id].get("each", false)
	for i: int in count if each else 1:
		var entry: Dictionary = _select(lists, id, level, rng)
		if not entry.is_empty():
			var amount: int = rng.range_i(int(entry.get("min", 1)), int(entry.get("max", 1)))
			items.append(Item.make(entry["item"], amount if each else amount * count))
	return items

static func _select(lists: Dictionary, id: String, level: int, rng: Rng) -> Dictionary:
	var visited: Dictionary[String, bool] = {}
	while lists.has(id) and not visited.has(id):
		visited[id] = true
		var rule: Dictionary = lists[id]
		if rng.roll100() < int(rule.get("chance_none", 0)):
			return {}
		var eligible: Array[Dictionary] = []
		var minimum: int = 0
		var all_levels: bool = rule.get("all_levels", false)
		for entry: Dictionary in rule["entries"]:
			var tier: int = int(entry["level"])
			if tier > level or tier < minimum:
				continue
			if not all_levels and tier > minimum:
				minimum = tier
				eligible.clear()
			eligible.append(entry)
		if eligible.is_empty():
			return {}
		var chosen: Dictionary = rng.pick(eligible)
		if chosen.has("item"):
			return chosen
		id = chosen["list"]
	return {}
