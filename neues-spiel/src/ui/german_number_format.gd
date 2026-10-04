class_name GermanNumberFormat
extends RefCounted
## Zahlen für die Anzeige im deutschen Format. `format_whole_number` ersetzt
## `Math.round(total).toLocaleString("de-DE")` aus AccountStatsPanel.tsx in TheIdle: eine ganze
## Zahl mit Punkt als Tausendertrenner ("1.234.567").


## Rundet wie `Math.round` (.5 immer nach oben, -12,5 wird -12) und trennt die Tausender mit einem
## Punkt.
static func format_whole_number(value: float) -> String:
	var rounded_value := floori(value + 0.5)
	var digits := str(absi(rounded_value))
	var grouped_digits := ""
	for digit_index in digits.length():
		if digit_index > 0 and (digits.length() - digit_index) % 3 == 0:
			grouped_digits += "."
		grouped_digits += digits[digit_index]
	return ("-" if rounded_value < 0 else "") + grouped_digits
