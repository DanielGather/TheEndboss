class_name Stats
extends RefCounted
## Zentrale Definition aller Charakterwerte (PRD_Charakter_Werte_Ausruestung Abschnitt 3).
## Ein neuer Wert = ein Eintrag in `StatKey`, in `_build_definitions()`, ein Feld in `StatBlock`
## und `FinalStats` sowie ein Bereich in `CharacterConfig` - sonst nirgendwo hartkodiert.

## Reihenfolge = Anzeigereihenfolge und Berechnungsreihenfolge.
enum StatKey {
	MAX_HP,
	HP_REGEN,
	ATTACK_DAMAGE,
	MOVE_SPEED,
	CRIT_CHANCE,
	CRIT_DAMAGE,
	LIFESTEAL,
	COOLDOWN_REDUCTION,
	AREA_OF_EFFECT,
	STATUS_POWER,
	BARRIER,
}

## `PERCENT` erwartet den Wert als Dezimalzahl (0.05 = 5 %). Der Angriffsschaden ist ein Faktor auf
## den Grundschaden der Fähigkeiten (1,112) und steht deshalb in Prozent davon da („111,2 %“,
## Daniel 07.12.; in der Referenz eine Zahl).
enum StatFormat {
	NUMBER,
	PER_SECOND,
	PERCENT,
}

## Entspricht Number.EPSILON in JavaScript (2^-52). Gleicht Fließkomma-Rundungsfehler aus.
const FLOAT_EPSILON: float = 2.220446049250313e-16

static var _definitions: Array[StatDefinition] = _build_definitions()


static func get_definitions() -> Array[StatDefinition]:
	return _definitions


static func get_definition(stat_key: StatKey) -> StatDefinition:
	return _definitions[stat_key]


## Name des Enum-Werts (z. B. "MAX_HP") für Log- und Fehlermeldungen.
static func get_key_name(stat_key: StatKey) -> String:
	return StatKey.keys()[stat_key]


## Der Text eines Bonus auf einem Item (`formatStatBonus` in der Referenz): Vorzeichen, Wert, Name.
## Prozentwerte sind ganze Prozent, andere Werte haben zwei Nachkommastellen mit Komma (ohne Nullen
## am Ende), "pro Sekunde" hängt "/s" hinter den Namen. Hier, damit Oberfläche (`ItemStatList`) und
## Info-Boxen (`BossLootInfoBuilder`) dieselben Zeilen schreiben.
static func format_bonus(definition: StatDefinition, value: float) -> String:
	var sign_prefix := "+" if value >= 0.0 else ""
	if definition.format == StatFormat.PERCENT:
		return (
			"%s%s %s"
			% [sign_prefix, format_stat_value(StatFormat.PERCENT, value), definition.label]
		)
	var number_text := format_stat_value(StatFormat.NUMBER, value)
	var unit_suffix := "/s" if definition.format == StatFormat.PER_SECOND else ""
	return "%s%s %s%s" % [sign_prefix, number_text, definition.label, unit_suffix]


## Nur der Wert eines Bonus ohne Namen („+5,25“, „+0,06/s“, „+5 %“), für Tabellen mit dem Namen in
## eigener Spalte (Detail-Fenster, PRD GUI-Untermenüs P1).
static func format_bonus_value(definition: StatDefinition, value: float) -> String:
	var sign_prefix := "+" if value >= 0.0 else ""
	if definition.format == StatFormat.PERCENT:
		return sign_prefix + format_stat_value(StatFormat.PERCENT, value)
	var number_text := format_stat_value(StatFormat.NUMBER, value)
	var unit_suffix := "/s" if definition.format == StatFormat.PER_SECOND else ""
	return sign_prefix + number_text + unit_suffix


static func format_stat_value(stat_format: StatFormat, value: float) -> String:
	match stat_format:
		StatFormat.PERCENT:
			return _format_percent(value)
		StatFormat.PER_SECOND:
			return "%s/s" % _format_rounded_to_two_decimals(value)
		StatFormat.NUMBER:
			return _format_rounded_to_two_decimals(value)
	assert(false, "Unbekanntes StatFormat: %d" % stat_format)
	return ""


static func _build_definitions() -> Array[StatDefinition]:
	var definitions: Array[StatDefinition] = [
		StatDefinition.create(
			StatKey.MAX_HP, "Leben", "Maximale Gesundheit.", "♥", StatFormat.NUMBER
		),
		StatDefinition.create(
			StatKey.HP_REGEN,
			"Lebensregeneration",
			"Stellt Leben mit der Zeit wieder her.",
			"✚",
			StatFormat.PER_SECOND
		),
		StatDefinition.create(
			StatKey.ATTACK_DAMAGE,
			"Angriffsschaden",
			"Grundschaden pro Angriff.",
			"⚔",
			StatFormat.PERCENT
		),
		StatDefinition.create(
			StatKey.MOVE_SPEED,
			"Bewegungstempo",
			"Bewegungsgeschwindigkeit (Boss-Minigame).",
			"➶",
			StatFormat.NUMBER
		),
		StatDefinition.create(
			StatKey.CRIT_CHANCE,
			"Kritische Trefferchance",
			"Chance auf einen kritischen Treffer.",
			"✶",
			StatFormat.PERCENT
		),
		StatDefinition.create(
			StatKey.CRIT_DAMAGE,
			"Kritischer Schaden",
			"Schaden bei kritischen Treffern.",
			"✹",
			StatFormat.PERCENT
		),
		StatDefinition.create(
			StatKey.LIFESTEAL,
			"Lebensraub",
			"Ein Teil des Schadens heilt dich.",
			"♦",
			StatFormat.PERCENT
		),
		StatDefinition.create(
			StatKey.COOLDOWN_REDUCTION,
			"Abklingzeitverringerung",
			"Verringert die Abklingzeit von Fähigkeiten.",
			"⧗",
			StatFormat.PERCENT
		),
		StatDefinition.create(
			StatKey.AREA_OF_EFFECT,
			"Wirkungsbereich",
			"Vergrößert den Radius von Flächen, Auren und Explosionen.",
			"◎",
			StatFormat.PERCENT
		),
		StatDefinition.create(
			StatKey.STATUS_POWER,
			"Zustandsstärke",
			"Verstärkt Brand, Unterkühlung und Schock.",
			"✺",
			StatFormat.PERCENT
		),
		(
			StatDefinition
			. create(
				StatKey.BARRIER,
				"Barriere",
				"Fängt Schaden vor dem Leben ab und lädt sich nach kurzer Zeit ohne Treffer wieder auf.",
				"◈",
				StatFormat.NUMBER
			)
		),
	]
	return definitions


## Rundet wie JavaScripts Math.round: .5 immer nach oben (-12.5 wird -12). `roundi` würde bei
## negativen Werten von null weg runden.
static func _round_half_up(value: float) -> int:
	return floori(value + 0.5)


## Prozent mit höchstens einer Nachkommastelle und deutschem Komma ("7 %", "7,2 %"): Eine
## Krit-Chance von 7,2 % darf im Charakterfenster nicht als "7 %" erscheinen, denn sie wirkt mit
## 7,2 %. Eine ganze Zahl bleibt ohne ",0". Gebaut aus Ganzzahlen wie
## `_format_rounded_to_two_decimals`.
static func _format_percent(value: float) -> String:
	var rounded_tenths := _round_half_up((value + FLOAT_EPSILON) * 1000.0)
	var sign_prefix := "-" if rounded_tenths < 0 else ""
	var absolute_tenths := absi(rounded_tenths)
	var whole_part := floori(absolute_tenths / 10.0)
	var tenths_part := absolute_tenths % 10
	if tenths_part == 0:
		return "%s%d %%" % [sign_prefix, whole_part]
	return "%s%d,%d %%" % [sign_prefix, whole_part, tenths_part]


## 2 statt 1 Nachkommastelle, weil Item-Boni wie hp_regen mit 2 Nachkommastellen konfiguriert
## werden (z. B. 0,25) - bei nur 1 Nachkommastelle würde 0,25 sichtbar auf 0,3 hochgerundet.
## +FLOAT_EPSILON kompensiert Fließkomma-Rundungsfehler wie bei 1,005. Gebaut aus Ganzzahlen,
## weil str(110.0) in Godot "110.0" ergibt (JavaScript: "110") und Nullen am Ende stehen bleiben.
## Mit deutschem Komma („12,5“, Daniel 07.12.; die Referenz schreibt einen Punkt).
static func _format_rounded_to_two_decimals(value: float) -> String:
	var rounded_hundredths := _round_half_up((value + FLOAT_EPSILON) * 100.0)
	var sign_prefix := "-" if rounded_hundredths < 0 else ""
	var absolute_hundredths := absi(rounded_hundredths)
	var whole_part := floori(absolute_hundredths / 100.0)
	var hundredths_part := absolute_hundredths % 100

	if hundredths_part == 0:
		return "%s%d" % [sign_prefix, whole_part]
	if hundredths_part % 10 == 0:
		return "%s%d,%d" % [sign_prefix, whole_part, floori(hundredths_part / 10.0)]
	return "%s%d,%02d" % [sign_prefix, whole_part, hundredths_part]
