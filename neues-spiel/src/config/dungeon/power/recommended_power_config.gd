class_name RecommendedPowerConfig
extends Resource
## Die empfohlene Stärke je Stufe und die Schwellen der Bewertung (`RecommendedPowerConfig` in
## PRD_Dungeon_Skalierung 11.2). Es gibt eine globale Instanz (`DungeonContent.recommended_power`);
## Dungeon und Stufe überschreiben einzelne Felder (`RecommendedPowerOverride`).

## Woher die empfohlene Stärke einer Stufe kommt.
enum Mode {
	## `base` mal Wurzel aus (Leben-Multiplikator mal Schaden-Multiplikator) des Referenz-Gegners:
	## wächst mit, wenn die Gegnerkurven geändert werden.
	DERIVED,
	## `base` mal `curve` (Eingabe: Stufe - 1).
	CURVE,
	## Ein fester Wert je Stufe aus `table`.
	TABLE,
}

@export_group("Quelle")
## Woher die empfohlene Stärke kommt.
@export var mode: Mode = Mode.DERIVED
## Empfohlene Stärke auf Stufe 1 (größer als 0). Beispiel: 100.
@export var base: float = 100.0
## Nur `CURVE`: der Multiplikator über die Stufe (Eingabe: Stufe - 1).
@export var curve: ScalingCurve
## Nur `TABLE`: die empfohlene Stärke je Stufe, Index 0 = Stufe 1; nach dem Ende gilt der letzte
## Wert. Beispiel: [100, 120, 150].
@export var table: Array[float] = []
## Nur `DERIVED`: der Gegner, dessen Kurven zählen. Leer = der erste Eintrag des Pools, sonst der
## erste Gegner der ersten festen Welle. Beispiel: "skeleton_melee".
@export var reference_enemy_id: String = ""

@export_group("Bewertung")
## Verhältnis Spieler-Power zu empfohlener Power, unter dem eine Stufe "Sehr schwer" ist
## (größer als 0). Beispiel: 0.8.
@export var very_hard_below: float = 0.8
## Darunter ist sie "Schwer" (mindestens `very_hard_below`). Beispiel: 1.0.
@export var hard_below: float = 1.0
## Darunter ist sie "Angemessen", darüber "Leicht" (mindestens `hard_below`). Beispiel: 1.3.
@export var fair_below: float = 1.3


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("base", base))
	problems.append_array(ConfigChecks.find_positive_problems("very_hard_below", very_hard_below))
	if not is_finite(hard_below) or hard_below < very_hard_below:
		problems.append(
			(
				"hard_below (%s) darf nicht unter very_hard_below (%s) liegen."
				% [hard_below, very_hard_below]
			)
		)
	if not is_finite(fair_below) or fair_below < hard_below:
		problems.append(
			"fair_below (%s) darf nicht unter hard_below (%s) liegen." % [fair_below, hard_below]
		)
	if mode == Mode.CURVE:
		if curve == null:
			problems.append("curve fehlt (nötig mit CURVE).")
		else:
			for curve_problem in curve.validate():
				problems.append("curve: %s" % curve_problem)
	if mode == Mode.TABLE:
		if table.is_empty():
			problems.append("table ist leer (nötig mit TABLE).")
		for table_index in table.size():
			problems.append_array(
				ConfigChecks.find_positive_problems("table[%d]" % table_index, table[table_index])
			)
	return problems
