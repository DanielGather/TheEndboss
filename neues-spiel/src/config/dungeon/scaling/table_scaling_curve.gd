class_name TableScalingCurve
extends ScalingCurve
## Kurve aus einer Tabelle (`mode: 'table'`): `values[x]` ist direkt der Multiplikator. Bei einer
## Kommazahl (Zeit) wird zwischen zwei Einträgen linear interpoliert.

## Was nach dem Ende der Tabelle geschieht (`beyond` des PRD).
enum Beyond {
	## Der letzte Wert bleibt.
	CLAMP,
	## Der letzte Wert mal `extrapolate_factor` hoch (`x` minus letzter Index).
	EXTRAPOLATE_LAST,
}

@export_group("Tabelle")
## Multiplikator je Schritt, Index 0 = x von 0 (Stufe 1 oder Minute 0). Mindestens ein Eintrag.
## Beispiel: [1.0, 1.2, 1.5] = Stufe 1 x1, Stufe 2 x1,2, Stufe 3 x1,5.
@export var values: Array[float] = []
## Was nach dem letzten Eintrag gilt. Beispiel: `CLAMP` hält den letzten Wert.
@export var beyond: Beyond = Beyond.CLAMP

@export_group("Fortsetzung")
## Nur bei `EXTRAPOLATE_LAST`: Faktor je Schritt nach dem letzten Eintrag, größer als 0. Beispiel:
## 1.1 = der letzte Wert wächst je Schritt um 10 %.
@export var extrapolate_factor: float = 1.0


func _compute(x: float) -> float:
	var last_index := values.size() - 1
	if x <= 0.0:
		return values[0]
	if x >= last_index:
		if beyond == Beyond.EXTRAPOLATE_LAST:
			return values[last_index] * pow(extrapolate_factor, x - last_index)
		return values[last_index]
	var lower_index := floori(x)
	var share_of_next := x - lower_index
	return lerpf(values[lower_index], values[lower_index + 1], share_of_next)


func validate() -> Array[String]:
	var problems := super.validate()
	if values.is_empty():
		problems.append("values ist leer.")
	for value_index in values.size():
		if not is_finite(values[value_index]):
			problems.append(
				"values[%d] muss endlich sein (ist %s)." % [value_index, values[value_index]]
			)
	if beyond == Beyond.EXTRAPOLATE_LAST:
		problems.append_array(
			ConfigChecks.find_positive_problems("extrapolate_factor", extrapolate_factor)
		)
	return problems
