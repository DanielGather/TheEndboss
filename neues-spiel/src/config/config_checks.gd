class_name ConfigChecks
extends RefCounted
## Wiederkehrende Prüfungen der Config-Resources (`validate()`, Regel 8): Jede Funktion gibt die
## Meldungen zurück (leer = gültig), damit eine Resource sie mit `append_array` sammelt. So steht
## der Text einer Prüfung ("muss endlich und größer als 0 sein") an einer Stelle statt in jeder
## Config. Gilt für `NAN` und `INF` wie für falsche Bereiche.


## Der Wert ist endlich und größer als 0.
static func find_positive_problems(property_name: String, value: float) -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(value) or value <= 0.0:
		problems.append("%s muss endlich und größer als 0 sein (ist %s)." % [property_name, value])
	return problems


## Der Wert ist endlich und mindestens 0.
static func find_non_negative_problems(property_name: String, value: float) -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(value) or value < 0.0:
		problems.append("%s muss endlich und mindestens 0 sein (ist %s)." % [property_name, value])
	return problems


## Der Wert liegt von `minimum` bis `maximum` (beide eingeschlossen) und ist eine Zahl.
static func find_range_problems(
	property_name: String, value: float, minimum: float, maximum: float
) -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(value) or value < minimum or value > maximum:
		problems.append(
			"%s muss zwischen %s und %s liegen (ist %s)." % [property_name, minimum, maximum, value]
		)
	return problems
