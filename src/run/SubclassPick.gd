class_name SubclassPick
extends RefCounted
## SC1b: the subclass pick after an act-end boss (BUILD_DEPTH 15.1 rules 3-5, 9; D61, D62 = C). Pure and static over a RunState and the choice context, so it runs without a scene.
##
## When: RunController.continue_to_next_room asks `open_at_act_end` at the end of an act that has a next one (the boss's relic and card rows are done, the act screen has not opened). The timing is
## data (`run.json` subclass_picks, see RunConfig.validate_subclass_picks), so another D62 answer is a data change. A side already held is never offered again; no option = nothing opens.
## What it opens: pending PENDING_SUBCLASS, `state.offer` = the subclass ids. A skip exists only when the offer has exactly one option (rule 4). A pick is granted through SubclassStart.grant and is
## followed by a card offer of `offer_size` from the new subclass's pool (an ordinary PENDING_REWARD with offer_rarity OFFER_SUBCLASS: pick one or reject). `subclass_hook_act` makes it once per act.
## The placeholder screen (RunPromptScreen) lists the options; SC1c replaces it.

const OPTION_PREFIX := "subclass:"
const SKIP_ID := "subclass_skip"
## The pick-time card offer's own random stream: the room's reward stream index shifted past any room index, so the boss's card offer (stream_index) and this one never share rolls and no existing stream moves.
const OFFER_STREAM_SHIFT := 1000003


## The subclass ids a pick after act `state.act` would offer now: the configured sides, minus a side already held, class side first, in id order. `picks` overrides the shipped config (tests).
static func options_for(state: RunState, picks: Array = []) -> Array[String]:
	var out: Array[String] = []
	for side: String in RunConfig.subclass_sides_after(state.act, picks):
		if state.subclasses.has(side):
			continue
		var parent: String = CharacterDatabase.class_pool(state.character_id) if side == "class" else MetaShares.run_element(state)
		for id: String in SubclassDatabase.ids():
			if SubclassDatabase.side_of(id) == side and String(SubclassDatabase.get_subclass(id).get("parent", "")) == parent:
				out.append(id)
	return out


## True when the pick may open now: a map run standing on its act's last node, with a next act, and this act's pick not opened yet.
static func due(state: RunState) -> bool:
	return RunNodes.active(state) and RunNodes.has_next_act(state) and RunNodes.at_act_end(state) and state.subclass_hook_act < state.act and not state.has_pending() and not state.is_over()


## Opens the pick when it is due and has options (sets pending, offer and the once-per-act marker). False and nothing changed otherwise.
static func open_at_act_end(state: RunState, picks: Array = []) -> bool:
	if not due(state):
		return false
	var ids: Array[String] = options_for(state, picks)
	if ids.is_empty():
		return false
	state.offer = ids
	state.offer_rarity = ""
	state.relic_incoming = ""
	state.pending = RunState.PENDING_SUBCLASS
	state.subclass_hook_act = state.act
	return true


## True when the open pick may be skipped: exactly one option (D61 (a): the Wizard's lone Battlemage until Water).
static func skip_allowed(state: RunState) -> bool:
	return state.pending == RunState.PENDING_SUBCLASS and state.offer.size() == 1


## The pick's option dicts (RunChoices option shape plus `subclass_id`, `side`, `side_name`, `pool`, `concept`): one per offered subclass, then the skip when allowed.
static func options(state: RunState, ctx: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var texts: Dictionary = (ctx["ui"] as Dictionary).get("subclass", {})
	var side_names: Dictionary = texts.get("side_names", {})
	for id: String in state.offer:
		var sub: Dictionary = SubclassDatabase.get_subclass(id)
		var option: Dictionary = RunChoices.blank_option(OPTION_PREFIX + id, "subclass")
		var side_label: String = String(side_names.get(String(sub.get("side", "")), String(sub.get("side", ""))))
		option["label"] = "%s (%s)" % [String(sub.get("display_name", id)), side_label]  # the placeholder list shows the side in the title; SC1c lays it out itself from `side_name`
		option["detail"] = String((sub.get("passive", {}) as Dictionary).get("rule_text", ""))
		option["subclass_id"] = id
		option["side"] = String(sub.get("side", ""))
		option["side_name"] = String(side_names.get(String(sub.get("side", "")), String(sub.get("side", ""))))
		option["pool"] = String(sub.get("pool", ""))
		option["concept"] = String(sub.get("concept", ""))  # SC2a (SC1c's request): the screen reads it from the model; it used to look it up
		out.append(option)
	if skip_allowed(state):
		var skip: Dictionary = RunChoices.blank_option(SKIP_ID, "subclass_skip")
		skip["label"] = String(texts.get("skip_label", "Skip"))
		skip["detail"] = skip_detail(state, texts)
		out.append(skip)
	return out


## SC2d: the act of the next configured pick after `act` (0 when this is the last one). `picks` overrides the shipped config (tests).
static func next_pick_act(act: int, picks: Array = []) -> int:
	var table: Array = picks if not picks.is_empty() else RunConfig.get_config().get("subclass_picks", [])
	var best: int = 0
	for entry: Variant in table:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var after: int = int((entry as Dictionary).get("after_act", 0))
		if after > act and (best == 0 or after < best):
			best = after
	return best


## SC2d: the skip's wording by act, from data (ui.subclass skip_detail_again / skip_detail_final): "offered again after act N" while a later pick is configured, else "this run". Falls back to `skip_detail`.
static func skip_detail(state: RunState, texts: Dictionary, picks: Array = []) -> String:
	var next_act: int = next_pick_act(state.act, picks)
	if next_act > 0 and texts.has("skip_detail_again"):
		return String(texts["skip_detail_again"]) % next_act
	if next_act == 0 and texts.has("skip_detail_final"):
		return String(texts["skip_detail_final"])
	return String(texts.get("skip_detail", ""))


## The pick's title and line (data: ui.subclass).
static func title_and_line(state: RunState, ctx: Dictionary) -> Dictionary:
	var texts: Dictionary = (ctx["ui"] as Dictionary).get("subclass", {})
	if state.pending == RunState.PENDING_REWARD and state.offer_rarity == RunState.OFFER_SUBCLASS:
		return {"title": String(texts.get("card_title", "")), "line": String(texts.get("card_line", ""))}
	return {"title": String(texts.get("title", "")), "line": String(texts.get("line", ""))}


## Resolves a pick option. Returns RunChoices.apply's result shape: kind "subclass" or "subclass_skip", `finished` true when nothing follows (a skip, or a pool with no card to offer) and false when the
## card offer opened (the screen rebuilds from the model). A refused option changes nothing (ok = false and a reason).
static func apply(state: RunState, option_id: String, ctx: Dictionary) -> Dictionary:
	var result: Dictionary = RunChoices.blank_result()
	if option_id == SKIP_ID:
		if not skip_allowed(state):
			result["reason"] = "a subclass can be skipped only when it is the only option"
			return result
		state.log_choice("subclass_skip")
		RunChoices.close(state)
		result["kind"] = "subclass_skip"
		result["ok"] = true
		result["finished"] = true
		return result
	if not option_id.begins_with(OPTION_PREFIX) or not state.offer.has(option_id.substr(OPTION_PREFIX.length())):
		result["reason"] = "no such option '%s' in the subclass pick" % option_id
		return result
	var id: String = option_id.substr(OPTION_PREFIX.length())
	var problem: String = SubclassStart.grant(state, id)
	if not problem.is_empty():
		result["reason"] = problem
		return result
	state.log_choice("subclass")
	RunChoices.close(state)
	result["kind"] = "subclass"
	result["card_id"] = ""
	result["subclass_id"] = id
	result["ok"] = true
	var cards: Array[String] = card_offer(state, id, ctx)
	if cards.is_empty():
		result["finished"] = true
		return result
	state.offer = cards
	state.offer_rarity = RunState.OFFER_SUBCLASS
	state.pending = RunState.PENDING_REWARD
	return result


## The subclass the open pick-time card offer comes from ("" when none): the pick just granted, which is the last snapshot entry (SubclassStart.grant appends).
static func held_pick(state: RunState) -> String:
	if state.subclass_passives.is_empty():
		return ""
	return String(state.subclass_passives[state.subclass_passives.size() - 1]["subclass"])


## The subclass whose own pool is `pool_id` ("" when none): which subclass a debug deck's card needs.
static func subclass_of_pool(pool_id: String) -> String:
	if pool_id != "":
		for id: String in SubclassDatabase.ids():
			if SubclassDatabase.pool_of(id) == pool_id:
				return id
	return ""


## The pick-time card offer: up to `rewards.offer_size` cards from the new subclass's pool alone, through the normal reward draw (so the unowned weight, the rarity roll and pruned cards apply). Fewer cards in the pool offer what there is.
static func card_offer(state: RunState, subclass_id: String, ctx: Dictionary) -> Array[String]:
	return RewardOffer.generate(state.seed_value, state.stream_index() + OFFER_STREAM_SHIFT, state.deck, ctx["cards"], [SubclassDatabase.pool_of(subclass_id)], ctx["pool_defs"], ctx["rewards"], CharacterDatabase.starting_deck(state.character_id), state.removed_cards, state.act, "", state.offer_weights, true)
