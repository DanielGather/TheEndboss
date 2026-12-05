class_name WispsEffect
extends AbilityUpgradeEffect
## Glutgeister-Form "Irrlichter" (Rang 4, PRD Talentbäume der Zauber 7.3): Die Geister stürzen sich
## nicht, sondern schießen je Takt eine Glutkugel, die den ersten Gegner trifft; der Umkreis der
## Suche wird größer. Mit Erbe wirken Durchbohren und Glutbersten an der Kugel wie an einem Stoß,
## Schnelle Geschosse machen sie schneller (`EmberSpiritOrbs`).

@export_group("Irrlichter")
## Tempo einer Kugel in Einheiten je Sekunde (größer als 0). Beispiel: 500.
@export var orb_speed_px: float = 500.0
## Trefferradius einer Kugel (größer als 0). Beispiel: 8.
@export var orb_radius_px: float = 8.0
## So viel Prozent größer wird der Umkreis der Suche (ab 0). Beispiel: 25 (320 → 400).
@export var range_percent: float = 25.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.spirit_talents
	talents.form = EmberSpiritsTalents.Form.WISPS
	talents.wisp_speed_px = maxf(talents.wisp_speed_px, orb_speed_px)
	talents.wisp_radius_px = maxf(talents.wisp_radius_px, orb_radius_px)
	talents.wisp_range_percent = maxf(talents.wisp_range_percent, range_percent)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.ember_spirits_talents.forms.describe_wisps(orb_speed_px, range_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("orb_speed_px", orb_speed_px)
	problems.append_array(ConfigChecks.find_positive_problems("orb_radius_px", orb_radius_px))
	problems.append_array(ConfigChecks.find_non_negative_problems("range_percent", range_percent))
	return problems
