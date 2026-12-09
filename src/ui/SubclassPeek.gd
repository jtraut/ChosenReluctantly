class_name SubclassPeek
extends RefCounted
## SC1c: display-only helpers for the subclass pick screen. Pure and static; nothing here draws a random number or changes a run.
## The peek is a fixed choice of cards from a subclass's pool (rarity order, then id), so the same pick always shows the same cards and no stream moves.

const RARITY_ORDER: Array[String] = ["common", "rare", "legendary"]


## The first `count` card ids of `pool_id`: lowest rarity first, then id. Deterministic; reads CardDatabase only.
static func peek_ids(pool_id: String, count: int) -> Array[String]:
	var entries: Array = []
	for card: Variant in CardDatabase.cards_for_pool(pool_id):
		var data: Dictionary = card
		var rank: int = RARITY_ORDER.find(CardSchema.rarity_of(data))
		entries.append({"id": String(data.get("id", "")), "rank": rank if rank >= 0 else RARITY_ORDER.size()})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["rank"]) != int(b["rank"]):
			return int(a["rank"]) < int(b["rank"])
		return String(a["id"]) < String(b["id"]))
	var out: Array[String] = []
	for entry: Dictionary in entries:
		if out.size() >= count:
			break
		out.append(String(entry["id"]))
	return out


## The peeked cards as RunChoices card options (name, slot, effect line), built with the run's display context.
static func peek_options(pool_id: String, count: int, ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for card_id: String in peek_ids(pool_id, count):
		out.append(RunChoices.card_option("peek:" + card_id, "card", card_id, ctx))
	return out


## A subclass option dict plus what the screen shows beyond it: `concept` (from SubclassDatabase when the model lacks it) and `peek` (card options).
static func enrich(option: Dictionary, count: int, ctx: Dictionary) -> Dictionary:
	var out: Dictionary = option.duplicate()
	var sub: Dictionary = SubclassDatabase.get_subclass(String(option.get("subclass_id", "")))
	out["name"] = String(sub.get("display_name", String(option.get("subclass_id", ""))))  # the model's label bakes in "(Side)"; the panel shows the side as a badge
	if String(out.get("concept", "")) == "":
		out["concept"] = String(sub.get("concept", ""))
	if String(out.get("pool", "")) == "":
		out["pool"] = String(sub.get("pool", ""))
	out["peek"] = peek_options(String(out.get("pool", "")), count, ctx)
	return out


## The subclass whose pool holds `card_id` ("" when none): how the card offer after a pick finds the subclass to name.
static func subclass_of_card(card_id: String) -> String:
	var pool: String = String(CardDatabase.get_card(card_id).get("pool", ""))
	if pool == "":
		return ""
	for id: String in SubclassDatabase.ids():
		if SubclassDatabase.pool_of(id) == pool:
			return id
	return ""


## The card offer's title and line naming the new subclass, from a model of choice "reward" with offer_rarity "subclass". Returns {} when it is not that offer or no subclass is found (the model's own words then stand).
static func named_offer_texts(model: Dictionary, texts: Dictionary) -> Dictionary:
	if String(model.get("choice", "")) != RunState.PENDING_REWARD or String(model.get("offer_rarity", "")) != RunState.OFFER_SUBCLASS:
		return {}
	for option: Variant in (model.get("options", []) as Array):
		var card_id: String = String((option as Dictionary).get("card_id", ""))
		if card_id == "":
			continue
		var sub_id: String = subclass_of_card(card_id)
		if sub_id == "":
			return {}
		var sub_name: String = String(SubclassDatabase.get_subclass(sub_id).get("display_name", sub_id))
		var title_format: String = String(texts.get("card_title_named", ""))
		var line_format: String = String(texts.get("card_line_named", ""))
		if title_format == "" or line_format == "":
			return {}
		return {"title": title_format % sub_name, "line": line_format % sub_name}
	return {}
