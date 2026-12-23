extends Node
## UX capture (P-dodge): hosts the real Main in an oversized SubViewport, drives a HUD state, saves one PNG, quits.
## Needs a renderer (not --headless). Run:
##   godot --path . res://tools/UxCapture.tscn -- --size=1024x600 --class=rogue --mode=pips_recharge --out=screenshots/ux/a.png
## Modes: bd3b_hud_fired (BD3b-ux: Charge at a raised cap, Spiteful Ward just fired), bd3b_fire_offer (BD3b-ux: a merchant stock of Fire cards), bd3b_hud (BD3b-ux: Charge 6, Spiteful Ward live, Thesis in its slot, Filing Cabinet's free swaps, a curse in Utility), loadout_editor_legal / loadout_editor_blocked (3d E: the loadout editor), shop_plan_act2 (3d qa: a real act 2 shop whose plan holds rare and legendary cards), shop_rarity (MAP3b: a shop with a legendary, a rare and a common card, fabricated options), pips (full), pips_recharge (one spent, a pip coming back), pips_empty (all spent), stagger (a boss at its first
## threshold, mid-stagger), continue_pick (the class pick screen with a saved run), act_heal / act_low / act_resumed (the Act 2 screen, BD3a). The player is made immune and the spawner off, so the shot is only the state being checked.

const BOSS_PATH := "res://scenes/enemies/BossGuardian.tscn"
const HIT_DAMAGE := 30.0  # stagger mode: a typical card hit


func _ready() -> void:
	var size := Vector2i(1280, 720)
	var klass := "rogue"
	var mode := "pips"
	var out := "screenshots/ux/shot.png"
	var act := 1  # --act=N tints the arena as that act (SC3e: contrast against every floor)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts: PackedStringArray = arg.substr(7).split("x")
			size = Vector2i(parts[0].to_int(), parts[1].to_int())
		elif arg.begins_with("--class="):
			klass = arg.substr(8)
		elif arg.begins_with("--mode="):
			mode = arg.substr(7)
		elif arg.begins_with("--act="):
			act = arg.substr(6).to_int()
		elif arg.begins_with("--out="):
			out = arg.substr(6)
	var container := SubViewportContainer.new()
	container.stretch = false
	add_child(container)
	var sub := SubViewport.new()
	sub.size = size
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(sub)
	var main: Main = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("Player") as Player).character_id = klass
	sub.add_child(main)
	ActTint.apply(main, act)
	(main.get_node("GameOverScreen") as GameOverScreen).bind(main)
	main.player.health.damage_immune = true
	main.player.attacks.set_auto(&"light", false)
	main.player.attacks.set_auto(&"heavy", false)
	await _wait(0.4)
	var maximum: int = main.player.dodge_charges_max()
	match mode:
		"pips_recharge":
			main.player.dodge_charges.try_spend(maximum)
			await _wait(0.5)
		"pips_empty":
			for i in range(maximum):
				main.player.dodge_charges.try_spend(maximum)
			await _wait(0.3)
		"slot_names":
			# BD3b-0: the longest card names in the five HUD slots (the HUD is frozen so the names stay), to check none is cut off.
			main.hud.set_process(false)
			var long_names: Array[String] = ["Mandatory Training Module", "Healing Potion (Lukewarm)", "Death by a Thousand Memos", "Warm-Up, Reluctantly", "Flaming Nonsense"]
			for slot_index in range(5):
				main.hud.slot_widgets[slot_index]._set_name(long_names[slot_index])
			await _wait(0.3)
		"bd3b_hud":
			# BD3b-ux: a Thesis Wizard mid-fight. Charge 6 (decaying), Spiteful Ward cast and live, Thesis revealed (scaled text), Filing Cabinet's free swaps on Utility
			# and Movement with a curse sitting in Utility. The HUD is the real one; only the player's state is set up.
			var thesis_deck: Array[String] = []
			for id: Variant in (JSON.parse_string(FileAccess.get_file_as_string("res://data/debug_decks/wizard-thesis.json")) as Dictionary)["starter"]:
				thesis_deck.append(String(id))
			thesis_deck.append_array(["wizard_spiteful_ward", "wizard_hostile_feedback", "curse_mandatory_training"] as Array[String])
			main.player.card_slots.set_deck(thesis_deck)
			var wizard_slots: CardSlotController = main.player.card_slots
			wizard_slots.reveal_first("wizard_spiteful_ward")
			wizard_slots.try_use("utility")
			wizard_slots.reveal_first("curse_mandatory_training")
			wizard_slots.reveal_first("wizard_thesis_defense")
			wizard_slots.reveal_first("wizard_hostile_feedback")
			main.player.stat_modifiers.add_modifier("swap_penalty_mult.utility", "capture_filing_cabinet_utility", "multiplicative", -1.0)
			main.player.stat_modifiers.add_modifier("swap_penalty_mult.movement", "capture_filing_cabinet_movement", "multiplicative", -1.0)
			var charge_def: Dictionary = StatusDatabase.get_status("charge")
			for i in range(6):
				main.player.hurtbox.status_manager.apply_status("charge", charge_def, 4.0, main.player)
			await _wait(0.6)
		"bd3b_hud_fired":
			# BD3b-ux: Charge at its raised cap (Reading List: +5 on top of the data cap, all stacks full) and Spiteful Ward just fired (its flash and the xN count; the
			# floating cue at the player). The player is immune in captures, so the fire is sent straight to the readout.
			main.player.stat_modifiers.add_modifier("status_max_stacks.charge", "capture_reading_list", "additive", 5.0)
			var cap_def: Dictionary = StatusDatabase.get_status("charge")
			for i in range(20):
				main.player.hurtbox.status_manager.apply_status("charge", cap_def, 4.0, main.player)
			var ward_deck: Array[String] = main.player.card_slots.owned_card_ids()
			ward_deck.append("wizard_spiteful_ward")
			main.player.card_slots.set_deck(ward_deck)
			main.player.card_slots.reveal_first("wizard_spiteful_ward")
			main.player.card_slots.try_use("utility")
			await _wait(0.3)
			for i in range(3):
				main.hud.status_readout._on_fired("card:wizard_spiteful_ward", 0, "player_damaged")
			await _wait(0.05)
		"sc3e_marks", "sc3e_boss":
			# SC3e: the mark's icons and outline. A frozen pack (marks alone, both, beside Bleed, Burn and stun, and one without a mark), a crit on a marked
			# target, and (sc3e_boss) the final boss with both marks, Bleed and a crit.
			var chasers: Array[Enemy] = []
			var offsets: Array[Vector3] = [Vector3(-6.5, 0, -1), Vector3(-4.0, 0, -1), Vector3(-1.6, 0, -1), Vector3(1.6, 0, -1), Vector3(4.0, 0, -1), Vector3(6.5, 0, -1),
				Vector3(-0.8, 0, 3.0), Vector3(0.4, 0, 3.4), Vector3(1.6, 0, 3.0), Vector3(2.8, 0, 3.4)]
			for offset: Vector3 in offsets:
				var chaser: Enemy = (load("res://scenes/enemies/MeleeChaser.tscn") as PackedScene).instantiate()
				chaser.position = main.player.global_position + offset
				main.add_child(chaser)
				chaser.set_physics_process(false)
				chaser.health.max_health = 3000.0
				chaser.health.current_health = 3000.0
				chasers.append(chaser)
			var targets: Array = [["marked"], ["noted"], ["marked", "noted", "bleed", "bleed", "bleed"], ["marked", "burn"], ["marked", "noted", "stun"], ["bleed", "bleed", "burn"],
				["marked"], ["marked", "noted"], ["marked"], ["noted"]]
			var boss: Boss = null
			if mode == "sc3e_boss":
				boss = (load(BOSS_PATH) as PackedScene).instantiate()
				boss.position = main.player.global_position + Vector3(0.0, 0.0, -6.5)
				boss.target = main.player
				boss.spawn_index = 0
				main.add_child(boss)
			await _wait(1.0)
			if boss != null:
				boss.set_physics_process(false)
				for id: String in ["marked", "noted", "bleed", "bleed"]:
					boss.status_manager.apply_status(id, StatusDatabase.get_status(id), 8.0, main.player)
			for i in range(chasers.size()):
				for id: String in (targets[i] as Array):
					chasers[i].status_manager.apply_status(id, StatusDatabase.get_status(id), 8.0, main.player)
			await _wait(0.9)
			main.player.stat_modifiers.add_modifier("crit_chance", "capture_crit", "additive", 1.0)
			for i: int in [2, 7]:
				chasers[i].health.take_damage(12.0, "physical", Vector3.ZERO, main.player, Health.KIND_HIT, "card:assassin_pointed_feedback")
			if boss != null:
				boss.health.take_damage(20.0, "physical", Vector3.ZERO, main.player, Health.KIND_HIT, "card:assassin_pointed_feedback")
			await _wait(0.15)
		"stagger":
			var boss: Boss = (load(BOSS_PATH) as PackedScene).instantiate()
			boss.position = main.player.global_position + Vector3(0.0, 0.0, -9.0)
			boss.target = main.player
			boss.spawn_index = 0
			main.add_child(boss)
			await _wait(1.2)
			# A normal-sized hit that crosses the first threshold (a 99999 number would be a capture artefact).
			var thresholds: Array[float] = boss.phase_thresholds()
			boss.health.current_health = boss.health.get_max_health() * thresholds[0] + HIT_DAMAGE * 0.25
			boss.health.take_damage(HIT_DAMAGE, "physical")
			await _wait(0.35)
		"continue_pick":
			# MAP3 ux: the class pick with a saved run (a three-act Wizard run at the map screen after room 14). The fixture goes to user://captures/,
			# never the player's run_save.json. The screen is hosted by the capture (not a Main), so it only draws; Continue itself is tested in the suite.
			RunSession.acts_override = 3
			var saved: RunState = RunSession.begin_new_run(1, "wizard")
			saved.jump_to_room(13)
			saved.max_hp = 30.0
			saved.hp = 22.0
			RunNodes.open(saved)
			RunSave.persist_override = true
			RunSave.path = "user://captures/continue_save.json"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://captures"))
			RunSave.write(saved)
			var screen: ClassPickScreen = (load("res://scenes/ui/ClassPickScreen.tscn") as PackedScene).instantiate()
			sub.add_child(screen)
			screen.open()
			screen.disarm()
			await _wait(0.6)
			RunSession.acts_override = 0
			RunSave.reset()
		"shop_rarity", "bd3b_fire_offer":
			# MAP3b ux: a merchant shop with a legendary, a rare and a common card in stock (a real stock only holds legendaries in act 3). The options are
			# fabricated (real card ids, rarity and slot from the card data; a stand-in effect line), over the arena; the tiles are the real RunOptionCard.
			var shop_options: Array[Dictionary] = []
			var slot_names: Dictionary = {"attack_single": "Attack: Single", "attack_aoe": "Attack: AoE", "utility": "Utility", "movement": "Movement", "recovery": "Recovery"}
			var offered: Array[String] = ["rogue_brawl_clause", "rogue_arterial_spray", "rogue_drive_by"]
			if mode == "bd3b_fire_offer":
				offered = ["fire_heat_sink", "fire_fireball", "fire_kindling"]  # BD3b-ux: Fire cards, to judge the pool tag chip on an offer
			for card_id: String in offered:
				var card: Dictionary = CardDatabase.get_card(card_id)
				var slot_type: String = String(card.get("slot_type", ""))
				var price: int = int((RunConfig.get_config()["merchant"]["card_prices"] as Dictionary).get(CardSchema.rarity_of(card), 55))
				shop_options.append({"id": "buy_card:" + card_id, "kind": "buy_card", "card_id": card_id, "label": String(card.get("name", card_id)), "detail": "Stand-in effect line, 8 physical damage (cone).",
					"flavor": String(card.get("flavor_text", "")), "slot_type": slot_type, "slot_name": String(slot_names.get(slot_type, slot_type)), "rarity": CardSchema.rarity_of(card),
					"price": price, "sold": false, "enabled": true, "reason": "", "reason_code": "", "owned": 0})
			shop_options.append({"id": "merchant_leave", "kind": "back", "label": "Leave", "detail": "", "enabled": true, "reason": ""})
			var shop_screen: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate()
			sub.add_child(shop_screen)
			shop_screen.show_content({"title": "Merchant", "line": "", "screen": "shop", "merchant": {"gold": 200, "items": []}, "gold": 200, "options": shop_options, "rejects_remaining": 0, "rejects_max": 0, "owned": {}, "relic": {}, "rows": [], "hint": ""})
			shop_screen.disarm()
			await _wait(0.6)
		"shop_plan_act2":
			# 3d qa: a REAL act 2 merchant stock (Merchant.draw_stock, RunChoices.model, no fabricated options) for a run whose plan holds every reward-only (rare and legendary) card,
			# so the "On your plan" pill shows on the shop tiles. The first seed whose stock holds a plan card is used.
			var plan_ctx: Dictionary = RunChoices.shipped_context(CharacterDatabase.pools(klass))
			var plan_state: RunState = null
			for plan_seed in range(1, 60):
				var candidate: RunState = RunSession.begin_new_run(plan_seed, klass)
				candidate.act = 2
				candidate.plan = LoadoutCollection.plan_cards(klass)
				candidate.gold = 300
				var stock: Dictionary = Merchant.draw_stock(candidate, 3, 0, plan_ctx, [] as Array[String], [] as Array[String])
				var hits: int = 0
				for stock_id: String in stock["cards"]:
					if candidate.is_on_plan(stock_id):
						hits += 1
				if hits >= 1:
					plan_state = candidate
					break
			assert(plan_state != null, "no seed gave an act 2 shop with a plan card")
			Merchant.open_visit(plan_state, 3, plan_ctx)
			plan_state.pending = RunState.PENDING_MERCHANT
			var plan_screen: RunPromptScreen = (load("res://scenes/ui/RunPromptScreen.tscn") as PackedScene).instantiate()
			sub.add_child(plan_screen)
			plan_screen.show_content(RunChoices.model(plan_state, plan_ctx))
			plan_screen.disarm()
			print("shop_plan_act2: seed ", plan_state.seed_value, " cards ", plan_state.merchant_visit["cards"])
			await _wait(0.6)
		"loadout_editor_legal", "loadout_editor_blocked", "loadout_editor_open", "loadout_editor_plan_full":
			# 3d E ux: the loadout editor over a memory-only store (nothing is read or written on disk). legal = the preset deck plus a different starter card, one reward card on the plan,
			# a starter relic and a name; blocked = a deck cut to a few cards with a blank name, so the checker's reasons show and Save is disabled.
			var editor := LoadoutEditorScreen.new()
			editor.setup(klass, LoadoutStore.in_memory())
			sub.add_child(editor)
			await _wait(0.3)
			if mode == "loadout_editor_legal":
				editor.set_loadout_name("Reluctant Brawler")
				for id: String in LoadoutCollection.starter_cards(klass):
					if not editor.draft.deck.has(id):
						editor.add(id)
						break
				editor.add(LoadoutCollection.plan_cards(klass)[0])
				editor.relic_buttons()[1].pressed.emit()
			elif mode == "loadout_editor_plan_full":
				# BD3b-0: every reward card on the plan, the editor's own opening focus (the plan box must not clip at 1024x600)
				for id: String in LoadoutCollection.plan_cards(klass):
					editor.add(id)
			elif mode == "loadout_editor_blocked":
				editor.set_loadout_name("")
				while editor.draft.deck.size() > 9:
					editor.remove(editor.draft.deck[editor.draft.deck.size() - 1])
				editor.add(LoadoutCollection.plan_cards(klass)[1])
			if mode == "loadout_editor_legal" or mode == "loadout_editor_blocked":
				editor.card_row(editor.draft.deck[3]).grab_focus()
			await _wait(0.4)
		"act_severance", "act_no_severance":
			# META1b ux: the Act 2 screen right after the act 1 mini-boss paid, with 2 elites paid (act_severance) or none (act_no_severance, the pre-META1b look).
			# Fabricated summary; a scratch profile makes the launch able to earn so the share lines show. Never the real user://profile.json.
			LoadoutSession.persist_override = true
			LoadoutSession.profile_path = "user://scratch/ux_capture_profile.json"
			LoadoutSession.loadouts_path = "user://scratch/ux_capture_loadouts.json"
			var sev_host := Node.new()
			sub.add_child(sev_host)
			var sev_controller := RunController.new()
			sev_controller.name = "RunController"
			sev_host.add_child(sev_controller)
			var sev_summary: Dictionary = {"act": 2, "acts_total": 3, "title": "Act 2", "gold": 120, "relic_count": 3, "hp": 23.0, "max_hp": 30.0, "hp_before": 23.0, "healed": 0.0,
				"heal_fraction": 0.0, "shares_last_boss": 10, "shares_wallet": 16}
			sev_summary["line"] = String(RunConfig.ui()["act"]["summary"]) % [23, 30, 120, 3]
			sev_summary["severance"] = {"count": 2, "per_elite": 3, "total": 6} if mode == "act_severance" else {"count": 0, "per_elite": 3, "total": 0}
			var sev_screen := ActScreen.new()
			sev_host.add_child(sev_screen)
			await _wait(0.2)
			sev_screen.show_act(sev_summary, true)
			await _wait(0.7)
		"act_heal", "act_low", "act_resumed":
			# BD3a ux: the Act 2 screen with fabricated summaries (the numbers of RunController.act_summary), over the arena: a heal that leaves
			# HP healthy (act_heal), a heal that leaves it low (act_low: red, "Low HP"), and a resumed act (healed 0: no heal line).
			var summary: Dictionary = {
				"act": 2, "acts_total": 3, "title": "Act 2", "gold": 120, "relic_count": 3,
				"hp_before": 14.0, "hp_after": 23.0, "healed": 9.0, "hp": 23.0, "max_hp": 30.0, "heal_fraction": 0.3,
			}
			if mode == "act_low":
				summary.merge({"hp_before": 2.0, "hp_after": 8.0, "healed": 6.0, "hp": 8.0, "max_hp": 22.0}, true)
			elif mode == "act_resumed":
				summary.merge({"hp_before": 23.0, "healed": 0.0, "heal_fraction": 0.0}, true)
			summary["line"] = String(RunConfig.ui()["act"]["summary"]) % [roundi(float(summary["hp"])), roundi(float(summary["max_hp"])), int(summary["gold"]), int(summary["relic_count"])]
			var act_screen := ActScreen.new()
			sub.add_child(act_screen)
			act_screen.show_act(summary)
			await _wait(0.7)
	await RenderingServer.frame_post_draw
	var image := sub.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	var err := image.save_png(ProjectSettings.globalize_path(out))
	print("UxCapture: saved ", ProjectSettings.globalize_path(out), " err=", err)
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
