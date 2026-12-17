class_name BotDraft
extends RefCounted
## SC2e1: the wave sim bot's subclass drafting and its close-stance pack back-off, as pure functions (testable without a scene).
## Everything reads data: the held subclass's pool id (SubclassDatabase) and each card's `pool` field. No subclass or card id appears here.
## Both rules are gated by the sim on the tight close path only (BotStance.tight), so the kite rows and the Rogue stay as they were.

## How much more likely a card from the held subclass's pool is to be drafted than any other offered card (1.0 = no preference).
const POOL_DRAFT_WEIGHT := 4.0
## The pack back-off: with this many enemies within BACK_OFF_RADIUS and HP below BACK_OFF_HP_FRACTION, step back to BACK_OFF_DISTANCE until a held-pool card is ready.
const BACK_OFF_CROWD := 3
const BACK_OFF_RADIUS := 2.5
const BACK_OFF_HP_FRACTION := 0.5
const BACK_OFF_DISTANCE := 4.0


## The pool ids of the held subclasses ({side: subclass id} as RunState.subclasses), read from data. {} or unknown ids give [].
static func held_pool_ids(held: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for held_id: Variant in held.values():
		var pool_id: String = SubclassDatabase.pool_of(String(held_id))
		if pool_id != "" and not result.has(pool_id):
			result.append(pool_id)
	return result


## True when `card_id` belongs to one of `pool_ids` (its card data's `pool`).
static func in_held_pool(card_id: String, pool_ids: Array[String]) -> bool:
	if pool_ids.is_empty() or card_id.is_empty():
		return false
	return pool_ids.has(String(CardDatabase.get_card(card_id).get("pool", "")))


## The index in `card_ids` a weighted draw picks for `roll` in [0, 1): a held-pool card weighs `weight`, any other 1.0. With no held-pool card in the list this is
## a plain uniform pick by `roll`. Returns -1 for an empty list.
static func pick_index(card_ids: Array[String], pool_ids: Array[String], roll: float, weight: float = POOL_DRAFT_WEIGHT) -> int:
	if card_ids.is_empty():
		return -1
	var weights: Array[float] = []
	var total: float = 0.0
	for card_id: String in card_ids:
		var w: float = weight if in_held_pool(card_id, pool_ids) else 1.0
		weights.append(w)
		total += w
	var target: float = clampf(roll, 0.0, 0.999999) * total
	var acc: float = 0.0
	for i: int in weights.size():
		acc += weights[i]
		if target < acc:
			return i
	return weights.size() - 1


## True when any of `card_ids` is in a held pool (so the weighted draw has something to prefer).
static func has_preferred(card_ids: Array[String], pool_ids: Array[String]) -> bool:
	for card_id: String in card_ids:
		if in_held_pool(card_id, pool_ids):
			return true
	return false


## The back-off trigger: enough enemies on top of the bot and its HP is low.
static func should_back_off(enemies_close: int, hp_fraction: float) -> bool:
	return enemies_close >= BACK_OFF_CROWD and hp_fraction < BACK_OFF_HP_FRACTION


## True when a slot is ready showing a card from a held pool. `slots` is {slot type: CardSlot}.
static func burst_ready(slots: Dictionary, pool_ids: Array[String]) -> bool:
	for slot_key: Variant in slots.keys():
		var slot: CardSlot = slots[slot_key]
		if slot != null and slot.is_ready() and in_held_pool(slot.current_card_id, pool_ids):
			return true
	return false
