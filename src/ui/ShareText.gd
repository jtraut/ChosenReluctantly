class_name ShareText
extends RefCounted
## META1 ux: the company-share lines for the act transition, the game-over screen and the victory screen. Pure functions over what RunController
## exposes (`shares_enabled`, `shares_lines`, `shares_this_run`, `shares_wallet`, and the act summary's `shares_last_boss` / `shares_wallet`) and the
## strings in data/run.json `ui.shares`, so no screen hardcodes a boss name or a format. Everything returns nothing when the launch can't earn.


static func _texts() -> Dictionary:
	return RunConfig.ui().get("shares", {})


## "Head of Facilities" for a boss key of data/meta.json; the key itself when data has no label (so a new boss tier shows something).
static func boss_label(boss_key: String) -> String:
	return String(_texts().get("boss_labels", {}).get(boss_key, boss_key))


## The act-transition share lines: ["+10 shares", "Head of Facilities, terminated. ...", "Wallet: 10 shares"], or [] when `fresh_kill` is false
## (the screen was not opened by the kill: a resume must not pay out again on screen), the launch can't earn, or the mini-boss paid nothing.
## `boss_key` names the mini-boss that just died (the act before the one that is starting).
static func act_lines(summary: Dictionary, fresh_kill: bool, enabled: bool) -> Array[String]:
	var lines: Array[String] = []
	var amount: int = int(summary.get("shares_last_boss", 0))
	if not fresh_kill or not enabled or amount <= 0:
		return lines
	var texts: Dictionary = _texts()
	var boss_key: String = "mini_boss_act%d" % (int(summary.get("act", 2)) - 1)
	lines.append(String(texts.get("act_line", "+%d shares")) % amount)
	lines.append(String(texts.get("act_note", "%s")) % boss_label(boss_key))
	lines.append(String(texts.get("wallet", "Wallet: %d shares")) % int(summary.get("shares_wallet", 0)))
	return lines


## META1b: the act-transition severance line ("Severance: 2 elites, +6 shares") from `RunController.elite_severance()` ({count, per_elite, total}); "" when
## `fresh_kill` is false, the launch can't earn, or no elite paid. The caller passes the act that just ended (`RunController.elite_severance_last_act()`), not the run total.
static func severance_act_line(severance: Dictionary, fresh_kill: bool, enabled: bool) -> String:
	var count: int = int(severance.get("count", 0))
	if not fresh_kill or not enabled or count <= 0:
		return ""
	var template: String = String(_texts().get("severance_act_one" if count == 1 else "severance_act_many", "Severance: %d elites, +%d shares"))
	return template % [count, int(severance.get("total", 0))]


## META1b: the end-screen severance row ({label, value}), or {} when no elite paid.
static func severance_row(severance: Dictionary) -> Dictionary:
	var count: int = int(severance.get("count", 0))
	if count <= 0:
		return {}
	var texts: Dictionary = _texts()
	return {"label": String(texts.get("severance_row_one" if count == 1 else "severance_row_many", "Severance (%d elites)")) % count, "value": String(texts.get("severance_value", "+%d shares")) % int(severance.get("total", 0))}


## The end-screen rows ({label, value}): one per boss that paid, then the run total and the wallet. Nothing paid shows the dry "none" line as one row
## with no value. [] when the launch can't earn. `lines` is `RunController.shares_lines()`. META1b: `total` is the run's grand total (bosses plus severance) and
## `severance` ({count, per_elite, total}) adds one row after the boss rows when count > 0.
static func end_rows(lines: Array, total: int, wallet: int, enabled: bool, severance: Dictionary = {}) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if not enabled:
		return rows
	var texts: Dictionary = _texts()
	var sev_row: Dictionary = severance_row(severance)
	if lines.is_empty() and sev_row.is_empty():
		rows.append({"label": String(texts.get("none", "")), "value": ""})
	else:
		for line: Variant in lines:
			var entry: Dictionary = line as Dictionary
			rows.append({"label": String(texts.get("boss_row", "%s")) % boss_label(String(entry.get("boss_key", ""))), "value": String(texts.get("boss_value", "+%d shares")) % int(entry.get("amount", 0))})
		if not sev_row.is_empty():
			rows.append(sev_row)
		rows.append({"label": String(texts.get("total_label", "Total")), "value": str(total)})
	rows.append({"label": String(texts.get("wallet_label", "Wallet")), "value": str(wallet)})
	return rows


## The one-line "what are shares for" hint (data `ui.shares.hint`), or "" when the launch can't earn. Shown even at a wallet of 0. The act screen shows it (HQ is out of reach mid-run); the end screens have an HQ button instead (`controller_rows(c, false)`).
static func hint(enabled: bool) -> String:
	return String(_texts().get("hint", "")) if enabled else ""


## `end_rows` read from a RunController (or anything with the same methods (`elite_severance` optional)), plus the hint as a last value-less row; [] for null or gated.
static func controller_rows(controller: Object, with_hint: bool = true) -> Array[Dictionary]:
	if controller == null or not controller.has_method("shares_enabled"):
		return []
	var enabled: bool = bool(controller.call("shares_enabled"))
	var severance: Dictionary = controller.call("elite_severance") if controller.has_method("elite_severance") else {}
	var rows: Array[Dictionary] = end_rows(controller.call("shares_lines"), int(controller.call("shares_this_run")) + int(severance.get("total", 0)), int(controller.call("shares_wallet")), enabled, severance)
	if with_hint and enabled and hint(true) != "":
		rows.append({"label": hint(true), "value": ""})
	return rows


## The rows as text lines for a plain label ("label: value", or the label alone when it has no value).
static func rows_as_text(rows: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in rows:
		var value: String = String(row.get("value", ""))
		out.append(String(row["label"]) if value == "" else "%s: %s" % [String(row["label"]), value])
	return out
