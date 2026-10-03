class_name Outcome
extends RefCounted
## Ergebnis einer Domain-Entscheidung: Erfolg oder Fehlschlag mit stabilem Code (Regel 6).
##
## Ein Erfolg mit Nutzdaten ist eine Unterklasse (z. B. `SmithingCraftPlan extends Outcome`),
## die nur über ihr eigenes `create()` entsteht. Ein Fehlschlag ist immer ein einfaches
## `Outcome.failure()`. Wer `plan_*()` aufruft, prüft `is_ok` und wandelt dann per `as` um.

var is_ok: bool
## Stabiler, maschinenlesbarer Code in UPPER_SNAKE (siehe `ErrorCodes`). Leer bei Erfolg.
var code: String
## Menschenlesbare Nachricht. Leer bei Erfolg.
var message: String


func _init(ok: bool, error_code: String, error_message: String) -> void:
	is_ok = ok
	code = error_code
	message = error_message


static func success() -> Outcome:
	return Outcome.new(true, "", "")


static func failure(error_code: String, error_message: String) -> Outcome:
	assert(not error_code.is_empty(), "Ein Fehlschlag braucht einen Code (siehe ErrorCodes).")
	return Outcome.new(false, error_code, error_message)
