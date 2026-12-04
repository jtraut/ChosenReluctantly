class_name PlayerProfile
extends RefCounted
## The small persisted profile (3d, acceptance 1): `user://profile.json`. A finished run counts whether it was won or lost.
## Run 1 (runs_finished 0) starts straight away with the preset; from run 2 the start screen shows.
##
## META1: version 2 adds the company shares (docs/META.md section 6): {version, runs_finished, shares_wallet, shares_earned {total, by_class, by_element},
## bosses_defeated {mini_boss_act1, mini_boss_act2, final_boss}, elites_defeated {by_class, by_element}, benefit_ranks {}}. A version 1 file loads with zeros and keeps
## `runs_finished`; the first write after it keeps the old file as `<path>.bak`. Only a file-backed, not read-only profile may earn (`can_earn`).
##
## The path is injectable (`PlayerProfile.new(path)`; construction reads the file), so tests never touch the real user folder. A missing file reads as 0 runs. A bad
## or unknown-version file reads as 0 runs and no shares too, never crashes, and sets `problem`; the next write keeps the bad file as `<path>.bak` first.
## Sitting C decides who may call `record_run_finished` (scenarios, sims and debug launches never do); shares follow the same gate (LoadoutSession).

const DEFAULT_PATH := "user://profile.json"
const VERSION := 2
const OLD_VERSION := 1
const KEYS_V1: Array[String] = ["version", "runs_finished"]
const KEYS_V2: Array[String] = ["version", "runs_finished", "shares_wallet", "shares_earned", "bosses_defeated", "elites_defeated", "benefit_ranks"]
## The path of an in-memory profile: nothing is read from it or written to it.
const MEMORY_PATH := ""

var path: String
## Whole number of finished runs.
var runs_finished: int = 0
## META1: shares to spend (nothing spends them yet) and the lifetime tallies. `shares_total` is everything ever earned (never goes down).
var shares_wallet: int = 0
var shares_total: int = 0
var shares_by_class: Dictionary = {}
var shares_by_element: Dictionary = {}
## Boss kills banked per boss key (every key of MetaConfig.BOSS_KEYS is always present).
var bosses_defeated: Dictionary = {}
## Elite kills counted (META1b: each also paid its severance): by class and by element.
var elites_by_class: Dictionary = {}
var elites_by_element: Dictionary = {}
## META5a: Company Benefits ranks {benefit id: rank} (Benefits). Global, respeccable for free, spent from the wallet (PassiveAllocation.benefits_held).
var benefit_ranks: Dictionary = {}
## "" when the file was fine or absent; otherwise why it was ignored.
var problem: String = ""
## True after `fake_runs_finished`: the count is in memory only and nothing is ever written (the `--runs-finished=N` debug flag).
var read_only: bool = false

var _backed_up: bool = false
## True after loading a version 1 file: the first write keeps it as `.bak`.
var _migrated: bool = false


## A profile that never touches a file (a gated launch: scenario, sim, debug flags, headless, scripts): reads as 0 runs and `write` does nothing. It is
## never built with a path, so the real `user://profile.json` cannot be read or written by mistake.
static func in_memory() -> PlayerProfile:
	var profile := PlayerProfile.new(MEMORY_PATH)
	profile.read_only = true
	return profile


func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path
	load_file()  # like LoadoutStore: a new instance always starts from the file, so a write can never reset a real count


## (Re)reads the file. Never crashes: any problem leaves 0 runs and no shares, and sets `problem`.
func load_file() -> void:
	_reset_values()
	problem = ""
	_backed_up = false
	_migrated = false
	if path == MEMORY_PATH:
		return
	var read: Dictionary = UserJson.read(path)
	if not bool(read["ok"]):
		problem = "profile ignored: " + String(read["problem"])
		return
	if not bool(read["exists"]):
		return
	var data: Dictionary = read["data"]
	problem = problems_of(data)
	if not problem.is_empty():
		problem = "profile ignored: " + problem
		return
	runs_finished = int(data["runs_finished"])
	if int(data["version"]) == OLD_VERSION:
		_migrated = true
		return
	shares_wallet = int(data["shares_wallet"])
	var earned: Dictionary = data["shares_earned"]
	shares_total = int(earned["total"])
	shares_by_class = _ints_of(earned["by_class"])
	shares_by_element = _ints_of(earned["by_element"])
	bosses_defeated = _ints_of(data["bosses_defeated"])
	for boss_key: String in MetaConfig.BOSS_KEYS:
		if not bosses_defeated.has(boss_key):
			bosses_defeated[boss_key] = 0
	var elites: Dictionary = data["elites_defeated"]
	elites_by_class = _ints_of(elites["by_class"])
	elites_by_element = _ints_of(elites["by_element"])
	benefit_ranks = _ints_of(data["benefit_ranks"])


func _reset_values() -> void:
	runs_finished = 0
	shares_wallet = 0
	shares_total = 0
	shares_by_class = {}
	shares_by_element = {}
	bosses_defeated = {}
	for boss_key: String in MetaConfig.BOSS_KEYS:
		bosses_defeated[boss_key] = 0
	elites_by_class = {}
	elites_by_element = {}
	benefit_ranks = {}


static func _ints_of(table: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in table.keys():
		out[String(key)] = int(table[key])
	return out


## What is wrong with a parsed profile; "" when fine. Version 1 and version 2 are both readable (1 migrates with zeros).
static func problems_of(data: Dictionary) -> String:
	if not UserJson.is_whole(data.get("version")):
		return "version must be a whole number"
	var version: int = int(data["version"])
	if version != VERSION and version != OLD_VERSION:
		return "version %d is not the current %d" % [version, VERSION]
	var allowed: Array[String] = KEYS_V2 if version == VERSION else KEYS_V1
	for key: Variant in data.keys():
		if not allowed.has(String(key)):
			return "unknown key '%s'" % str(key)
	for key: String in allowed:
		if not data.has(key):
			return "missing key '%s'" % key
	if not UserJson.is_whole(data["runs_finished"]) or int(data["runs_finished"]) < 0:
		return "runs_finished must be a whole number from 0"
	if version == OLD_VERSION:
		return ""
	if not UserJson.is_whole(data["shares_wallet"]) or int(data["shares_wallet"]) < 0:
		return "shares_wallet must be a whole number from 0"
	var earned: Variant = data["shares_earned"]
	if typeof(earned) != TYPE_DICTIONARY or not _keys_are(earned, ["total", "by_class", "by_element"]):
		return "shares_earned must be {total, by_class, by_element}"
	if not UserJson.is_whole((earned as Dictionary)["total"]) or int((earned as Dictionary)["total"]) < 0:
		return "shares_earned.total must be a whole number from 0"
	for key: String in ["by_class", "by_element"]:
		if not _is_count_table((earned as Dictionary)[key]):
			return "shares_earned.%s must map names to whole numbers from 0" % key
	if not _is_count_table(data["bosses_defeated"]):
		return "bosses_defeated must map names to whole numbers from 0"
	var elites: Variant = data["elites_defeated"]
	if typeof(elites) != TYPE_DICTIONARY or not _keys_are(elites, ["by_class", "by_element"]):
		return "elites_defeated must be {by_class, by_element}"
	for key: String in ["by_class", "by_element"]:
		if not _is_count_table((elites as Dictionary)[key]):
			return "elites_defeated.%s must map names to whole numbers from 0" % key
	if not _is_count_table(data["benefit_ranks"]):
		return "benefit_ranks must map names to whole numbers from 0"
	return ""


static func _keys_are(table: Dictionary, wanted: Array[String]) -> bool:
	if table.size() != wanted.size():
		return false
	for key: String in wanted:
		if not table.has(key):
			return false
	return true


static func _is_count_table(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var table: Dictionary = value
	for key: Variant in table.keys():
		if typeof(key) != TYPE_STRING or not UserJson.is_whole(table[key]) or int(table[key]) < 0:
			return false
	return true


func to_dict() -> Dictionary:
	return {
		"version": VERSION, "runs_finished": runs_finished, "shares_wallet": shares_wallet,
		"shares_earned": {"total": shares_total, "by_class": shares_by_class.duplicate(), "by_element": shares_by_element.duplicate()},
		"bosses_defeated": bosses_defeated.duplicate(),
		"elites_defeated": {"by_class": elites_by_class.duplicate(), "by_element": elites_by_element.duplicate()},
		"benefit_ranks": benefit_ranks.duplicate(),
	}


## META5a: 1 + floor(total shares ever earned / 50). A display number; `Benefits.level_info` has the progress to the next level.
func player_level() -> int:
	return Benefits.level_for(shares_total)


## True when this profile is a real file (the default one or a named scratch file) and not faked: the only kind that may earn shares or count kills.
## A gated launch (in-memory profile) and `--runs-finished=N` earn nothing and change nothing, not even in memory.
func can_earn() -> bool:
	return path != MEMORY_PATH and not read_only


## True until the first run has finished: the preset, no start screen.
func is_first_run() -> bool:
	return runs_finished == 0


## Counts one finished run (won or lost) and writes the file. False when it could not be written (the count still moves in memory).
func record_run_finished() -> bool:
	runs_finished += 1
	return write()


## META1: banks a boss kill: `amount` shares into the wallet and the lifetime tallies, the kill into `bosses_defeated`, and writes. False (nothing changed) when
## this profile cannot earn. `boss_key` is one of MetaConfig.BOSS_KEYS.
func bank_boss(boss_key: String, amount: int, class_id: String, element: String) -> bool:
	if not can_earn():
		return false
	var paid: int = maxi(amount, 0)
	shares_wallet += paid
	shares_total += paid
	shares_by_class[class_id] = int(shares_by_class.get(class_id, 0)) + paid
	shares_by_element[element] = int(shares_by_element.get(element, 0)) + paid
	bosses_defeated[boss_key] = int(bosses_defeated.get(boss_key, 0)) + 1
	write()
	return true


## META1: counts an elite kill (earns nothing now). False (nothing changed) when this profile cannot earn.
func count_elite(class_id: String, element: String) -> bool:
	if not can_earn():
		return false
	elites_by_class[class_id] = int(elites_by_class.get(class_id, 0)) + 1
	elites_by_element[element] = int(elites_by_element.get(element, 0)) + 1
	write()
	return true


## META1b: counts an elite kill and banks its severance (`amount` shares, same tallies as a boss) in one write. False (nothing changed) when this profile cannot earn.
func bank_elite(amount: int, class_id: String, element: String) -> bool:
	if not can_earn():
		return false
	var paid: int = maxi(amount, 0)
	shares_wallet += paid
	shares_total += paid
	shares_by_class[class_id] = int(shares_by_class.get(class_id, 0)) + paid
	shares_by_element[element] = int(shares_by_element.get(element, 0)) + paid
	elites_by_class[class_id] = int(elites_by_class.get(class_id, 0)) + 1
	elites_by_element[element] = int(elites_by_element.get(element, 0)) + 1
	write()
	return true


## Debug hook (`--runs-finished=N`): sets the count in memory and turns writing off for this instance.
func fake_runs_finished(count: int) -> void:
	runs_finished = maxi(count, 0)
	read_only = true


func write() -> bool:
	if read_only:
		return false
	if (not problem.is_empty() or _migrated) and not _backed_up:
		_backed_up = true
		UserJson.backup(path)
	var ok: bool = UserJson.write(path, to_dict())
	if ok:
		problem = ""
		_migrated = false
	return ok
