class_name GameVersion
extends Outcome
## Eine Spielversion "Haupt.Neben.Fix" (z. B. "0.1.10") zum Vergleichen (neu, für die Patchnotes).
## Der Vergleich ist semantisch, nicht als Text: 0.1.10 ist neuer als 0.1.9. `parse` liefert ein
## `Outcome`: Erfolg ist die `GameVersion` selbst, eine ungültige Eingabe ein Fehlschlag mit Code.

## Hauptversion.
var major: int
## Nebenversion.
var minor: int
## Fix-Version.
var patch: int


func _init() -> void:
	super(true, "", "")


## Liest "1.2.3" (genau drei Zahlen aus Ziffern, durch Punkte getrennt). Alles andere, auch
## "unbekannt" (`BuildInfoAdapter.UNKNOWN_VERSION`), ist `INVALID_GAME_VERSION`.
static func parse(version_text: String) -> Outcome:
	var parts := version_text.strip_edges().split(".")
	if parts.size() != 3:
		return _invalid(version_text)
	var numbers: Array[int] = []
	for part in parts:
		if not _is_only_digits(part):
			return _invalid(version_text)
		numbers.append(part.to_int())
	var version := GameVersion.new()
	version.major = numbers[0]
	version.minor = numbers[1]
	version.patch = numbers[2]
	return version


## -1, 0 oder 1: `first_version` ist älter, gleich oder neuer als `second_version`.
static func compare(first_version: GameVersion, second_version: GameVersion) -> int:
	var first_numbers: Array[int] = [first_version.major, first_version.minor, first_version.patch]
	var second_numbers: Array[int] = [
		second_version.major, second_version.minor, second_version.patch
	]
	for index in first_numbers.size():
		if first_numbers[index] != second_numbers[index]:
			return -1 if first_numbers[index] < second_numbers[index] else 1
	return 0


static func _is_only_digits(part: String) -> bool:
	if part.is_empty():
		return false
	for character in part:
		if character < "0" or character > "9":
			return false
	return true


static func _invalid(version_text: String) -> Outcome:
	return Outcome.failure(
		ErrorCodes.INVALID_GAME_VERSION,
		'Die Version "%s" ist keine Angabe wie "0.1.1".' % version_text
	)
