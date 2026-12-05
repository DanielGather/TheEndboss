class_name TriggerRuneDef
extends Resource
## Eine Auslöser-Rune (PRD Zauber, Auslöser, Runenwörter 5.3): Sie steckt im Auslöser-Platz eines
## Boss-Stabs und bestimmt, wann der gebundene Zauber wirkt. Drei Stufen, verschmelzbar, nie
## verderbt (Annahme A5). Was sie auslöst, führt `TriggerRuneState` (Sperrzeit, Takt, Blink).

## Wann die Rune auslöst.
enum Kind {
	## Bei einem Krit des Hauptzaubers, am getroffenen Gegner.
	CRIT,
	## Bei einem Kill durch den Hauptzauber, am Ort des Todes.
	KILL,
	## Bei jedem Blink, am Startpunkt.
	BLINK,
	## Bei jedem n-ten Wurf des Hauptzaubers.
	CADENCE,
	## Wenn die Figur Schaden nimmt (auch auf die Barriere).
	PAIN,
}

@export_group("Anzeige")
## Stabile Kennung. Nicht umbenennen (Spielstand).
@export var id: StringName = &""
## Name der Rune in der Oberfläche.
@export var display_name: String = ""
## Erklärung für den Spieler, ohne Zahlen (die stehen in `level_format`).
@export_multiline var description: String = ""
## Akzentfarbe (Regel 14), deutlich anders als die der anderen Auslöser-Runen.
@export var accent_color: Color = Color.WHITE

@export_group("Auslösen")
## Wann die Rune auslöst.
@export var kind: Kind = Kind.CRIT
## Sperrzeit je Stufe (1 bis 3) in Millisekunden: So lange löst die Rune danach nicht erneut aus.
## 0 = keine eigene Sperrzeit (Blink und Takt). Beispiel: [1500, 1200, 1000].
@export var lockout_ms_by_level: Array[int] = [0, 0, 0]
## Zahl je Stufe (1 bis 3): beim Takt-Auslöser jeder wievielte Wurf, beim Blink-Auslöser wie oft
## hintereinander der Zauber wirkt; sonst 0. Beispiel: [6, 5, 4].
@export var count_by_level: Array[int] = [0, 0, 0]
## Wirkung einer Stufe im Infokasten und im Fenster „Rune wählen“. Platzhalter: {lockout} =
## Sperrzeit in Sekunden, {count} = Zahl der Stufe.
@export var level_format: String = "Sperrzeit {lockout} s"


## Die Sperrzeit dieser Stufe in Millisekunden (Stufe außerhalb 1 bis 3: die nächste vorhandene).
func get_lockout_ms(level: int) -> int:
	return lockout_ms_by_level[clampi(level, 1, lockout_ms_by_level.size()) - 1]


## Die Zahl dieser Stufe (Takt: jeder wievielte Wurf; Blink: wie oft hintereinander; sonst 0).
func get_count(level: int) -> int:
	return count_by_level[clampi(level, 1, count_by_level.size()) - 1]


## Die Wirkung dieser Stufe als Text (Stufe außerhalb 1 bis 3: die nächste vorhandene).
func describe_level(level: int) -> String:
	var index := clampi(level, 1, lockout_ms_by_level.size()) - 1
	var seconds := String.num(lockout_ms_by_level[index] / 1000.0, 1).replace(".", ",")
	var count := count_by_level[mini(index, count_by_level.size() - 1)]
	return level_format.format({"lockout": seconds, "count": str(count)})


## Prüft sich selbst (Regel 8) für `level_count` Stufen. Leere Liste = gültig.
func validate(level_count: int) -> Array[String]:
	var problems: Array[String] = []
	if String(id).is_empty():
		problems.append("id fehlt.")
	if display_name.strip_edges().is_empty() or description.strip_edges().is_empty():
		problems.append("display_name und description dürfen nicht leer sein.")
	if lockout_ms_by_level.size() != level_count or count_by_level.size() != level_count:
		problems.append(
			"lockout_ms_by_level und count_by_level brauchen je %d Einträge." % level_count
		)
	for lockout_ms in lockout_ms_by_level:
		if lockout_ms < 0:
			problems.append("lockout_ms_by_level darf nicht negativ sein.")
	for count in count_by_level:
		if count < 0:
			problems.append("count_by_level darf nicht negativ sein.")
	problems.append_array(
		ConfigChecks.find_template_problems("level_format", level_format, PackedStringArray())
	)
	return problems
