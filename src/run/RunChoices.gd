class_name RunChoices
extends RefCounted
## The generic choice model of a run (Milestone 3b): after a won room the player faces a list of options, and
## `apply` resolves one. Pure and static over a RunState and a context Dictionary (see `shipped_context`), so
## it is testable without a scene and a level-up screen can reuse it later. It handles card ids, slot types and
## pools only; the one place that looks inside a card is `CardSummary` (display text from the effect params).
##
## Option dict (what the screen draws; every key is always present):
##   id: String        stable key passed back to `apply` ("card:<card_id>", "skip", "heal", "remove_menu", "remove:<card_id>", "back")
##   kind: String      "card" | "remove" | "heal" | "skip" | "back"
##   label: String     the main text (card name, "Rest and heal", ...)
##   detail: String    second line (effect line, "Heal 9 HP (30% of max)", ...)
##   flavor: String    card flavor text, else ""
##   card_id: String   the card, else ""
##   slot_type: String / slot_name: String   the card's slot, else ""
##   count: int        copies owned (remove lists), else 0
##   enabled: bool     false = draw it greyed out and refuse activation
##   reason: String    why it is disabled ("" when enabled)
##   costs_reject: bool  true on the reject option
##   opens_list: bool    true on "Remove a card" in the rest menu (it opens the removal list)
##   amount: float       HP a heal option gives, else 0
##   owned: int          copies of this card in the deck now (card options), else 0
##   rarity: String      card options: "common" | "rare" | "legendary" (MAP3b), else ""
##   on_plan: bool       true on a card option (reward, mini-boss or merchant) when the card is on the loadout's plan and not in the deck yet ("On your plan"), else false
##   slot_contents: Array[String]  names of the distinct cards the deck holds in this card's slot now, in name order
##                       (card options of a reward; [] elsewhere), for "Slot 1 now: A, B, C"
##
## Model dict (`model`): {choice: "reward"|"rest"|"rest_remove", title, line, options, rejects_remaining, rejects_max,
## owned: Dictionary card_id -> copies, next_room_type: String ("" here; RunController fills it from the room list)}.

## "relic", "relic_skip" and "giveup" belong to the relic choices (RunRelics); the model then carries the relic keys too.
## "node" is the pick-next-node choice of a map run (RunNodes).
## MAP2-B: "buy_relic", "buy_card", "buy_removal" and "reroll" belong to the merchant choices (RunMerchant); its Leave is a "back" option with the id "merchant_leave".
const KINDS: Array[String] = ["card", "remove", "heal", "skip", "back", "relic", "relic_skip", "giveup", "node", "buy_relic", "buy_card", "buy_removal", "reroll", "event_choice", "giveup_confirm", "dig", "subclass", "subclass_skip"]


## The shipped databases and data as one context. Tests build their own with fixtures.
static func shipped_context(pools: Array) -> Dictionary:
	var cards: Array = CardDatabase.all_cards()
	var by_id: Dictionary = {}
	for card: Variant in cards:
		by_id[String((card as Dictionary)["id"])] = card
	var pool_defs: Dictionary = {}
	for pool_id: String in PoolDatabase.known_ids():
		pool_defs[pool_id] = PoolDatabase.get_definition(pool_id)
	var slot_base: Dictionary = {}
	for slot_type: String in SlotTypeDatabase.known_ids():
		slot_base[slot_type] = float(SlotTypeDatabase.get_definition(slot_type).get("base_cooldown", 1.0))
	var statuses: Dictionary = {}
	for card: Variant in cards:
		for status_id: String in CardSummary.status_ids(card as Dictionary):
			statuses[status_id] = StatusDatabase.get_status(status_id)
	return {
		"relics": RunRelics.shipped_context(),
		"statuses": statuses,
		"cards": cards,
		"by_id": by_id,
		"pools": pools.duplicate(),
		"pool_defs": pool_defs,
		"slot_base": slot_base,
		"rewards": RunConfig.rewards(),
		"heal_fraction": RunConfig.rest_heal_fraction(),
		"rejects_max": RunConfig.rejects_per_run(),
		"ui": RunConfig.ui(),
		"deck_rules": DeckRules.shipped_config(),
		"slot_of": DeckRules.slot_map_from_database(),
		"known_slots": SlotTypeDatabase.known_ids(),
		"slot_names": DeckRules.slot_names_from_database(),
		"nodes": RunNodes.shipped_context(),
		"merchant": MerchantConfig.shipped_context(),
		"events": EventEngine.shipped_context(),
		"max_cleanses": RunConfig.max_cleanses(),
	}


## Problems with a `--run-offer` card list (empty = fine): at least one card, no more than the offer size, all known, none twice.
static func forced_offer_problems(ids: Array[String], offer_size: int) -> Array[String]:
	var problems: Array[String] = []
	if ids.is_empty():
		problems.append("--run-offer needs card ids, as --run-offer=<card>,<card>")
	if ids.size() > offer_size:
		problems.append("--run-offer lists %d cards but an offer holds %d" % [ids.size(), offer_size])
	var seen: Dictionary = {}
	for id: String in ids:
		if not CardDatabase.has_card(id):
			problems.append("--run-offer: unknown card '%s'" % id)
		elif seen.has(id):
			problems.append("--run-offer: '%s' is listed twice" % id)
		seen[id] = true
	return problems


## Opens the choice that follows a room: a card reward after a won fighting room that gives one (never the last
## room), the rest menu in a rest room. Sets `state.pending` / `state.offer`; returns the pending value.
static func open_for_room(state: RunState, room_type: String, is_last_room: bool, ctx: Dictionary) -> String:
	state.pending = RunState.PENDING_NONE
	state.offer = []
	state.relic_incoming = ""
	state.offer_rarity = ""
	var fixed_rarity: String = ""
	var can_steal: bool = room_type != "mini_boss"  # SC3c: recorded before the rewrite below (an act with no mini_boss_rarity has no fixed rarity to tell by)
	if room_type == "mini_boss":
		# MAP3b: the act-end mini-boss's card offer has a fixed rarity (rare after act 1, legendary after act 2; `rewards.mini_boss_rarity`),
		# with the usual fall-down when the pool has none of it. An act with no entry gets a normal offer.
		fixed_rarity = mini_boss_rarity(ctx["rewards"], state.act)
		room_type = "combat"
	if room_type == "merchant":
		RunMerchant.open_for_room(state, ctx)  # MAP2-B: a merchant node is a room with no fight; its choice is the shop
	elif room_type == RunConfig.EVENT_ROOM:
		EventEngine.open_for_room(state, ctx)  # MAP4-B1: an event node is a room with no fight; its choice is the drawn event
	elif room_type == "rest":
		state.pending = RunState.PENDING_REST
	elif not is_last_room and (RunConfig.ROOM_TYPES.has(room_type) and ((ctx["rewards"] as Dictionary).get("reward_room_types", []) as Array).has(room_type)):
		var offered: Array[String] = RewardOffer.generate(state.seed_value, state.stream_index(), state.deck, ctx["cards"], ctx["pools"], ctx["pool_defs"], ctx["rewards"], CharacterDatabase.starting_deck(state.character_id), state.removed_cards, state.act, fixed_rarity, state.offer_weights)
		var steal: Dictionary = SubclassStart.steal_of(state)
		if can_steal and not steal.is_empty():
			offered = RewardOffer.steal_into(offered, steal, state.seed_value, state.stream_index(), state.deck, ctx["cards"], ctx["pools"], ctx["pool_defs"], ctx["rewards"], CharacterDatabase.starting_deck(state.character_id), state.removed_cards, state.act, state.offer_weights)
		if not RunSession.forced_offer.is_empty():
			offered = RunSession.forced_offer.duplicate()  # --run-offer (capture tooling): used by this one offer only
			RunSession.forced_offer = []
		if not offered.is_empty():
			state.offer = offered
			state.offer_rarity = fixed_rarity
			state.pending = RunState.PENDING_REWARD
	return state.pending


## The fixed card rarity of an act's mini-boss offer ("" when the config has none for that act).
static func mini_boss_rarity(rewards: Dictionary, act: int) -> String:
	var table: Variant = rewards.get("mini_boss_rarity", {})
	if typeof(table) != TYPE_DICTIONARY:
		return ""
	var value: Variant = (table as Dictionary).get(str(act), "")
	return String(value) if typeof(value) == TYPE_STRING and CardSchema.RARITIES.has(String(value)) else ""


static func model(state: RunState, ctx: Dictionary, room_type: String = "") -> Dictionary:
	var ui: Dictionary = ctx["ui"]
	var title: String = ""
	var line: String = ""
	match state.pending:
		RunState.PENDING_REWARD:
			title = String((ui["reward"] as Dictionary)["title"])
			line = String((ui["reward"] as Dictionary)["line"])
		RunState.PENDING_REST:
			title = String((ui["rest"] as Dictionary)["title"])
			line = String((ui["rest"] as Dictionary)["line"])
		RunState.PENDING_REST_REMOVE:
			title = String((ui["rest"] as Dictionary)["remove_title"])
			line = String((ui["rest"] as Dictionary)["remove_line"])
	var model: Dictionary = {
		"choice": state.pending,
		"title": title,
		"line": line,
		"options": options(state, ctx),
		"rejects_remaining": state.rejects_remaining,
		"rejects_max": int(ctx["rejects_max"]),
		"owned": owned_counts(state),
		"next_room_type": "",
		"offer_rarity": state.offer_rarity,
		"cleanses": state.cleanses,
		"cleanses_left": cleanses_left(state, ctx),
		"curse_count": state.deck.filter(func(card_id: String) -> bool: return is_curse_id(card_id, ctx)).size(),
	}
	if state.has_relic_choice():
		var texts: Dictionary = RunRelics.title_and_line(state, ctx, room_type)
		model["title"] = texts["title"]
		model["line"] = texts["line"]
		model.merge(RunRelics.model_extras(state, ctx))
	elif RunMerchant.owns(state.pending):
		var merchant_texts: Dictionary = RunMerchant.title_and_line(state, ctx)
		model["title"] = merchant_texts["title"]
		model["line"] = merchant_texts["line"]
		model.merge(RunMerchant.model_extras(state, ctx))
	elif EventEngine.owns(state.pending):
		var event_texts: Dictionary = EventEngine.title_and_line(state, ctx)
		model["title"] = event_texts["title"]
		model["line"] = event_texts["line"]
		model.merge(EventEngine.model_extras(state, ctx))
	elif state.pending == RunState.PENDING_SUBCLASS or (state.pending == RunState.PENDING_REWARD and state.offer_rarity == RunState.OFFER_SUBCLASS):
		var subclass_texts: Dictionary = SubclassPick.title_and_line(state, ctx)  # SC1b
		model["title"] = subclass_texts["title"]
		model["line"] = subclass_texts["line"]
	elif state.pending == RunState.PENDING_NODE:
		var node_texts: Dictionary = RunNodes.title_and_line(ctx)
		model["title"] = node_texts["title"]
		model["line"] = node_texts["line"]
		model.merge(RunNodes.model_extras(state, ctx))
	return model


## card id -> copies in the deck.
static func owned_counts(state: RunState) -> Dictionary:
	var counts: Dictionary = {}
	for card_id: String in state.deck:
		counts[card_id] = int(counts.get(card_id, 0)) + 1
	return counts


## Names of the distinct cards the deck holds in `slot_type`, sorted by name.
static func slot_contents(state: RunState, slot_type: String, ctx: Dictionary) -> Array[String]:
	var names: Array[String] = []
	var by_id: Dictionary = ctx["by_id"]
	var seen: Array[String] = []
	for card_id: String in state.deck:
		if seen.has(card_id):
			continue
		seen.append(card_id)
		var card: Dictionary = by_id.get(card_id, {})
		if String(card.get("slot_type", "")) == slot_type:
			names.append(String(card.get("name", card_id)))
	names.sort()
	return names


static func options(state: RunState, ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state.pending == RunState.PENDING_SUBCLASS:
		return SubclassPick.options(state, ctx)
	if state.has_relic_choice():
		return RunRelics.options(state, ctx)
	if RunMerchant.owns(state.pending):
		return RunMerchant.options(state, ctx)
	if EventEngine.owns(state.pending):
		return EventEngine.options(state, ctx)
	if state.pending == RunState.PENDING_NODE:
		return RunNodes.options(state, ctx)
	var ui: Dictionary = ctx["ui"]
	match state.pending:
		RunState.PENDING_REWARD:
			var steal_pools: Array = SubclassStart.steal_of(state).get("pools", [])
			for card_id: String in state.offer:
				var offered_option: Dictionary = card_option("card:" + card_id, "card", card_id, ctx)
				offered_option["owned"] = state.deck.count(card_id)
				offered_option["on_plan"] = state.is_on_plan(card_id)
				offered_option["slot_contents"] = slot_contents(state, String(offered_option["slot_type"]), ctx)
				if state.offer_rarity == RunState.OFFER_SUBCLASS:
					offered_option["subclass_id"] = SubclassPick.subclass_of_pool(String(((ctx["by_id"] as Dictionary).get(card_id, {}) as Dictionary).get("pool", "")))  # SC2a (SC1c's request): the subclass this offer comes from
				# SC3c: derived, not saved (a resumed offer marks itself). Only a normal reward steals; `source_pool` is for SC3e's label.
				var card_pool: String = String(((ctx["by_id"] as Dictionary).get(card_id, {}) as Dictionary).get("pool", ""))
				if state.offer_rarity == "" and steal_pools.has(card_pool) and not (ctx.get("pools", []) as Array).has(card_pool):
					offered_option["stolen"] = true
					offered_option["source_pool"] = card_pool
				out.append(offered_option)
			var r: Dictionary = ui["reward"]
			var skip: Dictionary = _blank("skip", "skip")
			skip["label"] = String(r["skip_label"])
			skip["detail"] = String(r["skip_detail"]) % [state.rejects_remaining, int(ctx["rejects_max"])]
			skip["costs_reject"] = true
			if state.rejects_remaining <= 0:
				skip["enabled"] = false
				skip["reason"] = String(r["skip_disabled"])
			out.append(skip)
		RunState.PENDING_REST:
			var t: Dictionary = ui["rest"]
			var heal: Dictionary = _blank("heal", "heal")
			var amount: float = heal_amount(state, float(ctx["heal_fraction"]))
			heal["label"] = String(t["heal_label"])
			heal["amount"] = amount
			if amount > 0.0:
				heal["detail"] = String(t["heal_detail"]) % [roundi(amount), roundi(float(ctx["heal_fraction"]) * 100.0)]
			else:
				heal["detail"] = String(t["heal_full_detail"])
			out.append(heal)
			var menu: Dictionary = _blank("remove_menu", "remove")
			menu["label"] = String(t["remove_label"])
			menu["detail"] = String(t["remove_detail"])
			menu["opens_list"] = true
			if removable_card_ids(state, ctx).is_empty():
				menu["enabled"] = false
				menu["reason"] = _locked_menu_reason(state, ctx, String(t["remove_none"]))
			out.append(menu)
			if dig_enabled(state, ctx):
				# MAP4-C (D37 = A): the Gravedigger's Spade adds a third action that takes the place of the heal and the removal at this rest.
				var dig: Dictionary = _blank(DIG_OPTION, "dig")
				dig["label"] = String(t.get("dig_label", ""))
				dig["detail"] = String(t.get("dig_detail", ""))
				if dig_offer_ids(state, ctx).is_empty():
					dig["enabled"] = false
					dig["reason"] = String(t.get("dig_none", ""))
				out.append(dig)
		RunState.PENDING_REST_REMOVE:
			for card_id: String in unique_deck_ids(state, ctx):
				var option: Dictionary = card_option("remove:" + card_id, "remove", card_id, ctx)
				option["count"] = state.deck.count(card_id)
				var problems: Array[String] = removal_problems(state, card_id, ctx)
				if not problems.is_empty():
					option["enabled"] = false
					option["reason"] = removal_reason(state, card_id, problems, ctx)
				out.append(option)
			var back: Dictionary = _blank("back", "back")
			back["label"] = String((ui["rest"] as Dictionary)["back_label"])
			out.append(back)
	return out


## Resolves one option. Returns {ok, kind, card_id, amount, finished}: `finished` is true when the whole choice
## is done (the caller moves on), false when the screen should rebuild from `model` (the rest removal list, Back).
## A disabled or unknown option changes nothing and returns ok = false with a `reason`.
static func apply(state: RunState, option_id: String, ctx: Dictionary) -> Dictionary:
	if state.pending == RunState.PENDING_SUBCLASS:
		return SubclassPick.apply(state, option_id, ctx)  # SC1b
	if state.has_relic_choice():
		var from_event: bool = EventEngine.is_event_offer(state)
		var relic_result: Dictionary = RunRelics.apply(state, option_id, ctx)
		if from_event and bool(relic_result["ok"]) and bool(relic_result["finished"]):
			EventEngine.resume(state, ctx, relic_result)  # MAP4-B1: the outcomes that waited for this offer run now (or the next offer opens)
		return relic_result
	if RunMerchant.owns(state.pending):
		return RunMerchant.apply(state, option_id, ctx)
	if EventEngine.owns(state.pending):
		return EventEngine.apply(state, option_id, ctx)
	if state.pending == RunState.PENDING_NODE:
		return RunNodes.apply(state, option_id, ctx)
	var result: Dictionary = blank_result()
	var found: Dictionary = {}
	for option: Dictionary in options(state, ctx):
		if String(option["id"]) == option_id:
			found = option
			break
	if found.is_empty():
		result["reason"] = "no such option '%s' in the %s choice" % [option_id, state.pending]
		return result
	if not bool(found["enabled"]):
		result["reason"] = String(found["reason"])
		return result
	result["kind"] = String(found["kind"])
	result["card_id"] = String(found["card_id"])
	match option_id.get_slice(":", 0):
		"card":
			state.deck.append(String(found["card_id"]))
			state.log_choice("pick", String(found["card_id"]))
			_close(state)
			result["finished"] = true
		"skip":
			state.rejects_remaining -= 1
			for rejected: String in state.offer:
				if not state.deck.has(rejected):  # D49 refinement (eyes 57): a card you already own keeps its weight
					state.discount_card_types(rejected, ctx["rewards"])
			state.log_choice("reject")
			_close(state)
			result["finished"] = true
		"heal":
			var amount: float = float(found["amount"])
			state.hp = minf(state.hp + amount, state.max_hp)
			state.log_choice("heal", "", amount)
			result["amount"] = amount
			_close(state)
			result["finished"] = true
		"dig":
			state.offer = dig_offer_ids(state, ctx)
			state.offer_rarity = RunState.OFFER_DIG
			state.relic_incoming = ""
			state.pending = RunState.PENDING_RELIC
			state.log_choice("dig")
			result["kind"] = "dig"
		"remove_menu":
			state.pending = RunState.PENDING_REST_REMOVE
		"remove":
			remove_from_deck(state, String(found["card_id"]), ctx)
			state.log_choice("remove", String(found["card_id"]))
			_close(state)
			result["finished"] = true
		"back":
			state.pending = RunState.PENDING_REST
	result["ok"] = true
	return result


static func _close(state: RunState) -> void:
	close(state)


## Ends the open choice (nothing pending, no offer, no relic being taken).
static func close(state: RunState) -> void:
	state.pending = RunState.PENDING_NONE
	state.offer = []
	state.relic_incoming = ""
	state.offer_rarity = ""
	state.sacrifice_picks = []


## The result dict of `apply` before anything happened. Relic results add `relic_id` (and `gave_up` on a swap).
static func blank_result() -> Dictionary:
	return {"ok": false, "kind": "", "card_id": "", "amount": 0.0, "finished": false, "reason": "", "relic_id": ""}


## An option with every key present and default values (public for RunRelics).
static func blank_option(option_id: String, kind: String) -> Dictionary:
	return _blank(option_id, kind)


## HP a rest would heal now (0 at full HP).
static func heal_amount(state: RunState, fraction: float) -> float:
	if not state.has_hp():
		return 0.0
	return maxf(minf(state.max_hp * fraction, state.max_hp - state.hp), 0.0)


## Why the rest menu's "Remove a card" is greyed: the actionable reason of the first deck card (the same words as
## the grid cell), else `fallback` (an empty deck).
static func _locked_menu_reason(state: RunState, ctx: Dictionary, fallback: String) -> String:
	for card_id: String in unique_deck_ids(state, ctx):
		var problems: Array[String] = removal_problems(state, card_id, ctx)
		if not problems.is_empty():
			return removal_reason(state, card_id, problems, ctx)
	return fallback


## What to do about a locked removal, in the words of data/run.json `ui.rest.remove_locked`. The unique-card minimum
## counts DIFFERENT cards (GDD section 4), so this is the only copy of a card the slot needs, and the way out is another
## card for that slot (never "own N copies"). A block from a slot group says so with `remove_locked_group`.
static func removal_reason(state: RunState, card_id: String, problems: Array[String], ctx: Dictionary) -> String:
	var t: Dictionary = (ctx["ui"] as Dictionary)["rest"]
	if is_curse_id(card_id, ctx):
		return String(t.get("cleanse_cap", "")) if (not problems.is_empty() and cleanses_at_cap(state, ctx)) else ""
	var slot_type: String = String(((ctx["by_id"] as Dictionary).get(card_id, {}) as Dictionary).get("slot_type", ""))
	var slot_name: String = String((ctx["slot_names"] as Dictionary).get(slot_type, slot_type))
	var minimum: int = DeckRules.min_for_slot(ctx["deck_rules"], slot_type)
	var distinct: Array[String] = []
	for owned_id: String in state.deck:
		if String(((ctx["by_id"] as Dictionary).get(owned_id, {}) as Dictionary).get("slot_type", "")) == slot_type and not distinct.has(owned_id) and not is_curse_id(owned_id, ctx):
			distinct.append(owned_id)
	if problems.is_empty():
		return ""
	if distinct.size() - 1 < minimum:
		return String(t["remove_locked"]) % [slot_name, minimum]
	return String(t["remove_locked_group"]) % slot_name


## Deck-rule shortfalls that removing one copy of the card would cause (empty = allowed).
static func removal_problems(state: RunState, card_id: String, ctx: Dictionary) -> Array[String]:
	if is_curse_id(card_id, ctx):
		# MAP4-C: a curse is never held by a deck minimum; only the cleanse cap can stop its removal.
		var blocked: Array[String] = []
		if not state.deck.has(card_id):
			blocked.append("Card '%s' is not in the deck" % card_id)
		elif cleanses_at_cap(state, ctx):
			blocked.append("the cleanse cap is reached")
		return blocked
	return DeckRules.can_remove(state.deck, card_id, ctx["deck_rules"], ctx["slot_of"], ctx["known_slots"], ctx["slot_names"])


static func removable_card_ids(state: RunState, ctx: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for card_id: String in unique_deck_ids(state, ctx):
		if removal_problems(state, card_id, ctx).is_empty():
			out.append(card_id)
	return out


## MAP4-C (D37 = A): the stat a relic (or an event's `stat_mod`) sets to give rests the third action, Dig. Additive: any total above 0 turns it on.
const DIG_STAT := "rest_dig"
const DIG_OPTION := "dig"
const DIG_SALT := 0xD16


## True when the run holds a Dig: the sum of the additive `rest_dig` modifiers of its relics and run modifiers is above 0.
static func dig_enabled(state: RunState, ctx: Dictionary) -> bool:
	var total: float = 0.0
	var by_id: Dictionary = (ctx.get("relics", {}) as Dictionary).get("by_id", {})
	for relic_id: String in state.relics:
		for modifier: Variant in ((by_id.get(relic_id, {}) as Dictionary).get("modifiers", []) as Array):
			if String((modifier as Dictionary).get("stat", "")) == DIG_STAT and String((modifier as Dictionary).get("modifier_type", "")) == StatModifiers.ADDITIVE:
				total += float((modifier as Dictionary).get("value", 0.0))
	for mod: Dictionary in state.run_mods:
		if String(mod.get("stat", "")) == DIG_STAT and String(mod.get("modifier_type", "")) == StatModifiers.ADDITIVE:
			total += float(mod.get("value", 0.0))
	return total > 0.0


## The relics a Dig offers: `offer_count` of them at this act's tier odds, drawn like any relic pick-1 (source `relic_room`, so event-only and shop-only relics stay out), from the
## seeded stream of this run and room. [] when relics are off or nothing is eligible. The cap-20 give-up step and the sacrifice-cost filter apply as everywhere.
static func dig_offer_ids(state: RunState, ctx: Dictionary) -> Array[String]:
	if not RunRelics.enabled(ctx):
		return [] as Array[String]
	var relics: Dictionary = ctx["relics"]
	var pools: Array[String] = []
	for pool_id: Variant in (ctx.get("pools", []) as Array):
		pools.append(String(pool_id))
	return RelicOffer.offer("relic_room", int(relics["offer_count"]), RunRelics.offer_rng(state.seed_value ^ DIG_SALT, state.stream_index()), RunRelics.weights_for(state, relics, 0),
			state.relics, state.relics_given_up, pools, relics["catalog"], RelicOffer.DEFAULT_RARITIES, RunRelics.giveable_count(state, ctx), SubclassDatabase.relic_weight_mults(state.subclasses))


## MAP4-C: true when the card is a curse (`curse` flag in the context's card data).
static func is_curse_id(card_id: String, ctx: Dictionary) -> bool:
	return CardSchema.is_curse((ctx.get("by_id", {}) as Dictionary).get(card_id, {}))


## The ids of the curses in the deck, distinct, in deck order.
static func curse_ids(state: RunState, ctx: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for card_id: String in state.deck:
		if not ids.has(card_id) and is_curse_id(card_id, ctx):
			ids.append(card_id)
	return ids


## The curse removals still allowed this run (-1 = no limit).
static func cleanses_left(state: RunState, ctx: Dictionary) -> int:
	var cap: int = int(ctx.get("max_cleanses", -1))
	return -1 if cap < 0 else maxi(cap - state.cleanses, 0)


static func cleanses_at_cap(state: RunState, ctx: Dictionary) -> bool:
	return cleanses_left(state, ctx) == 0


## Takes one copy of a card out of the deck, the one way every removal path does it (rest, merchant, an event pick). A curse counts as a cleanse; a real card is
## also remembered as removed (never offered again) and discounts the statuses it applies (D49). Returns false when the deck has no such card.
static func remove_from_deck(state: RunState, card_id: String, ctx: Dictionary) -> bool:
	var index: int = state.deck.find(card_id)
	if index < 0:
		return false
	state.deck.remove_at(index)
	if is_curse_id(card_id, ctx):
		state.cleanses += 1
	else:
		state.record_removal(card_id)
		state.discount_card_types(card_id, ctx["rewards"])  # D49 = B
	return true


## Distinct deck ids, in slot order then name, for the removal list.
static func unique_deck_ids(state: RunState, ctx: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for card_id: String in state.deck:
		if not ids.has(card_id):
			ids.append(card_id)
	var order: Array = (ctx["known_slots"] as Array)
	var by_id: Dictionary = ctx["by_id"]
	ids.sort_custom(func(a: String, b: String) -> bool:
		var sa: int = order.find(String((by_id.get(a, {}) as Dictionary).get("slot_type", "")))
		var sb: int = order.find(String((by_id.get(b, {}) as Dictionary).get("slot_type", "")))
		if sa != sb:
			return sa < sb
		return String((by_id.get(a, {}) as Dictionary).get("name", a)) < String((by_id.get(b, {}) as Dictionary).get("name", b)))
	return ids


static func card_option(option_id: String, kind: String, card_id: String, ctx: Dictionary) -> Dictionary:
	var option: Dictionary = _blank(option_id, kind)
	var card: Dictionary = (ctx["by_id"] as Dictionary).get(card_id, {})
	var slot_type: String = String(card.get("slot_type", ""))
	option["card_id"] = card_id
	option["label"] = String(card.get("name", card_id))
	option["flavor"] = String(card.get("flavor_text", ""))
	option["slot_type"] = slot_type
	option["slot_name"] = String((ctx["slot_names"] as Dictionary).get(slot_type, slot_type))
	option["rarity"] = CardSchema.rarity_of(card)
	option["curse"] = CardSchema.is_curse(card)
	option["on_plan"] = false  # the callers that have a RunState set it (reward options, merchant cards)
	var effect_text: Dictionary = ((ctx["ui"] as Dictionary).get("effect", {}) as Dictionary).duplicate()
	effect_text["slot_names"] = ctx["slot_names"]
	effect_text["statuses"] = ctx.get("statuses", {})
	option["detail"] = CardSummary.effect_line(card, float((ctx["slot_base"] as Dictionary).get(slot_type, -1.0)), effect_text)
	return option


static func _blank(option_id: String, kind: String) -> Dictionary:
	return {
		"id": option_id, "kind": kind, "label": "", "detail": "", "flavor": "", "card_id": "",
		"slot_type": "", "slot_name": "", "count": 0, "enabled": true, "reason": "",
		"costs_reject": false, "opens_list": false, "amount": 0.0, "owned": 0, "on_plan": false, "slot_contents": [], "rarity": "",
	}
