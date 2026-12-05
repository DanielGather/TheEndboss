class_name RuneMineFormTexts
extends Resource
## Die Stärke der Formen, der Ränge 5 bis 8 und der Meisterkarten der Runenmine als Text (PRD
## Talentbäume der Zauber 7.4), ein Teil der `RuneMineTalentTexts` (eigene Resource, höchstens 20
## öffentliche Funktionen je Klasse).

@export_group("Ränge 4 bis 8")
## Platzhalter: {radius}, {speed}.
@export var leaping_format: String = "Springt Gegner im Umkreis {radius} an ({speed} px/s)"
## Platzhalter: {nth}, {count}, {percent}.
@export var glyph_ring_format: String = "Jedes {nth}. Legen: {count} kleine Minen mit {percent} %"
## Glyphenkreis mit genau einer Mine. Platzhalter: {nth}, {count}, {percent}.
@export var glyph_ring_one_format := "Jedes {nth}. Legen: {count} kleine Mine mit {percent} %"
## Platzhalter: {seconds}, {percent}.
@export var time_bomb_format: String = "Zündet nach {seconds} s mit {percent} %"
## Platzhalter: {percent}, {radius}.
@export var double_leap_format: String = "Springt noch einmal: {percent} %, Umkreis {radius}"
## Platzhalter: {nth}.
@export var rune_circle_format: String = "Ring bei jedem {nth}. Legen"
## Platzhalter: {percent}.
@export var tar_format: String = "Um tickende Bomben {percent} % langsamer"
## Platzhalter: {seconds}, {factor}.
@export var remote_format: String = "Nach {seconds} s unberührt: zündet im ×{factor} Umkreis"
## Platzhalter: {seconds}, {percent}.
@export var runner_format: String = "Über eigene Mine: {seconds} s lang +{percent} % Tempo"
## Platzhalter: {count}.
@export var dense_field_format: String = "+{count} Minen gleichzeitig"
## Dichtes Feld mit genau einer Mine. Platzhalter: {count}.
@export var dense_field_one_format: String = "+{count} Mine gleichzeitig"
## Platzhalter: {life}, {percent}.
@export var reserve_format: String = "Unter {life} % Leben: sofort scharf, +{percent} %"
## Platzhalter: {seconds}, {percent}.
@export var dug_in_format: String = "Nach {seconds} s Stand: {percent} % schneller legen"

@export_group("Meisterkarten")
## Platzhalter: {percent}.
@export var bombardment_format: String = "Teilt sich beim Sprung: 2 × {percent} %"
## Platzhalter: {percent}.
@export var second_ignition_format: String = "Legt einmal eine neue mit {percent} %"
## Glyphenbann Stufe 1. Platzhalter: {seconds}.
@export var glyph_ban_format: String = "Ring hält Gegner bis {seconds} s fest"
## Glyphenbann Stufe 2. Platzhalter: {seconds}, {percent}.
@export var glyph_ban_strong_format: String = "Ring hält bis {seconds} s, kleine Minen {percent} %"


func describe_leaping(radius_px: float, speed_px: float) -> String:
	return leaping_format.format({"radius": _number(radius_px), "speed": _number(speed_px)})


func describe_glyph_ring(every_nth: int, count: int, percent: float) -> String:
	var template := CountText.pick(count, glyph_ring_one_format, glyph_ring_format)
	return template.format({"nth": every_nth, "count": count, "percent": _number(percent)})


func describe_time_bomb(fuse_ms: float, percent: float) -> String:
	return time_bomb_format.format(
		{"seconds": _number(fuse_ms / 1000.0), "percent": _number(percent)}
	)


func describe_double_leap(percent: float, radius_px: float) -> String:
	return double_leap_format.format({"percent": _number(percent), "radius": _number(radius_px)})


func describe_rune_circle(every_nth: int) -> String:
	return rune_circle_format.format({"nth": every_nth})


func describe_tar(percent: float) -> String:
	return tar_format.format({"percent": _number(percent)})


func describe_remote(idle_ms: float, radius_factor: float) -> String:
	return remote_format.format(
		{"seconds": _number(idle_ms / 1000.0), "factor": _number(radius_factor)}
	)


func describe_runner(percent: float, duration_ms: float) -> String:
	return runner_format.format(
		{"seconds": _number(duration_ms / 1000.0), "percent": _number(percent)}
	)


func describe_dense_field(extra_mines: int) -> String:
	var template := CountText.pick(extra_mines, dense_field_one_format, dense_field_format)
	return template.format({"count": extra_mines})


func describe_reserve(life_percent: float, percent: float) -> String:
	return reserve_format.format({"life": _number(life_percent), "percent": _number(percent)})


func describe_dug_in(standing_ms: float, percent: float) -> String:
	return dug_in_format.format(
		{"seconds": _number(standing_ms / 1000.0), "percent": _number(percent)}
	)


func describe_bombardment(percent: float) -> String:
	return bombardment_format.format({"percent": _number(percent)})


func describe_second_ignition(percent: float) -> String:
	return second_ignition_format.format({"percent": _number(percent)})


## Glyphenbann: ohne Zuschlag auf die kleinen Minen (`ring_percent` 0) Stufe 1, sonst Stufe 2.
func describe_glyph_ban(max_hold_ms: float, ring_percent: float) -> String:
	var seconds := _number(max_hold_ms / 1000.0)
	if ring_percent <= 0.0:
		return glyph_ban_format.format({"seconds": seconds})
	return glyph_ban_strong_format.format({"seconds": seconds, "percent": _number(ring_percent)})


## Prüft sich selbst (Regel 8): jeder Platzhalter da, kein Text leer. Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var required_placeholders: Dictionary[String, PackedStringArray] = {
		"leaping_format": PackedStringArray(["radius", "speed"]),
		"glyph_ring_format": PackedStringArray(["nth", "count", "percent"]),
		"glyph_ring_one_format": PackedStringArray(["nth", "count", "percent"]),
		"time_bomb_format": PackedStringArray(["seconds", "percent"]),
		"double_leap_format": PackedStringArray(["percent", "radius"]),
		"rune_circle_format": PackedStringArray(["nth"]),
		"tar_format": PackedStringArray(["percent"]),
		"remote_format": PackedStringArray(["seconds", "factor"]),
		"runner_format": PackedStringArray(["seconds", "percent"]),
		"dense_field_format": PackedStringArray(["count"]),
		"dense_field_one_format": PackedStringArray(["count"]),
		"reserve_format": PackedStringArray(["life", "percent"]),
		"dug_in_format": PackedStringArray(["seconds", "percent"]),
		"bombardment_format": PackedStringArray(["percent"]),
		"second_ignition_format": PackedStringArray(["percent"]),
		"glyph_ban_format": PackedStringArray(["seconds"]),
		"glyph_ban_strong_format": PackedStringArray(["seconds", "percent"]),
	}
	for property_name in required_placeholders:
		problems.append_array(
			ConfigChecks.find_template_problems(
				property_name, str(get(property_name)), required_placeholders[property_name]
			)
		)
	return problems


static func _number(value: float) -> String:
	return UpgradeStrengthTexts.format_number(value)
