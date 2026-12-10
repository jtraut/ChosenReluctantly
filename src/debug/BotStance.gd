class_name BotStance
extends RefCounted
## SC2a: the wave sim bot's stance, as one pure function (testable without a scene). `kite` backs off to a stand-off (a ranged class); `close` walks in.
##
## Inputs: whether the played character's light attack is ranged (`ranged_light`), the older `-WizardNoKite` flag (`no_kite`, kept as an alias for "close"), the `-Stance` flag
## (`flag`: "auto", "close" or "kite") and the stub hook "the run holds a subclass whose data asks for close" (`subclass_asks_close`, false until SC2b/SC2c add the data field).
## `auto` is today's behaviour exactly: a melee light closes (the Rogue always does), a ranged light kites unless `-WizardNoKite`. A held subclass that asks for close beats `auto` only.
## An explicit `-Stance` wins over everything.

const AUTO := "auto"
const CLOSE := "close"
const KITE := "kite"
const FLAGS: Array[String] = [AUTO, CLOSE, KITE]

## The close stance's own numbers (metres): walk in to about CLOSE_IN, back off only inside BACK_OFF, so a 2.5 m burst can land. The legacy walk-in (Rogue, `-WizardNoKite`) keeps 2.3 / 4.5.
const CLOSE_BACK_OFF := 1.5
const CLOSE_IN := 2.0


## SC2b1: whether a light attack definition is ranged (a projectile). A held melee-light override swaps the def, so the answer follows the relics the player holds.
static func is_ranged_light(light_def: Dictionary) -> bool:
	return String(light_def.get("shape", "arc")) == "projectile"


static func stance(ranged_light: bool, no_kite: bool, flag: String, subclass_asks_close: bool) -> String:
	if flag == CLOSE:
		return CLOSE
	if flag == KITE:
		return KITE
	if subclass_asks_close or no_kite or not ranged_light:
		return CLOSE
	return KITE


## True when the close stance should use the tight numbers above: it was asked for (`-Stance close`, or a held subclass), not just the legacy melee walk-in.
static func tight(flag: String, subclass_asks_close: bool) -> bool:
	return flag == CLOSE or (flag != KITE and subclass_asks_close)


static func is_valid_flag(flag: String) -> bool:
	return FLAGS.has(flag)
