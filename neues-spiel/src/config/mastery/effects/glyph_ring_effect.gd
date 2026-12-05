class_name GlyphRingEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Glyphenkreis" (Rang 4, Form, PRD Talentbäume der Zauber 7.4): Jedes n-te Legen
## des Hauptzaubers legt zusätzlich einen Ring aus kleinen Minen um die Mine. Die kleinen Minen
## haben eine eigene Obergrenze und zählen nicht zur Höchstzahl.

@export_group("Glyphenkreis")
## Jedes so vielte Legen legt den Ring (mindestens 1). Beispiel: 5.
@export var every_nth: int = 5
## So viele kleine Minen hat ein Ring (mindestens 1). Beispiel: 4.
@export var count: int = 4
## Abstand der kleinen Minen von der Mitte (größer als 0). Beispiel: 70.
@export var distance_px: float = 70.0
## Schaden einer kleinen Mine in Prozent der Mine (größer als 0, höchstens 100). Beispiel: 40.
@export var damage_percent: float = 40.0
## Umkreis der Explosion einer kleinen Mine vor Wirkungsbereich und Runen (größer als 0).
## Beispiel: 60.
@export var radius_px: float = 60.0
## Höchstens so viele kleine Minen liegen zugleich; eine weitere lässt die älteste zünden
## (mindestens 1). Beispiel: 8.
@export var max_mines: int = 8


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.form = RuneMineTalents.Form.GLYPH_RING
	talents.ring_every_nth = (
		every_nth if talents.ring_every_nth <= 0 else mini(talents.ring_every_nth, every_nth)
	)
	talents.ring_count = maxi(talents.ring_count, count)
	talents.ring_distance_px = maxf(talents.ring_distance_px, distance_px)
	talents.ring_damage_percent = maxf(talents.ring_damage_percent, damage_percent)
	talents.ring_radius_px = maxf(talents.ring_radius_px, radius_px)
	talents.ring_max_mines = maxi(talents.ring_max_mines, max_mines)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_glyph_ring(every_nth, count, damage_percent)


func validate() -> Array[String]:
	var problems := _find_percent_problems(damage_percent)
	for positive_name: String in ["distance_px", "radius_px"]:
		problems.append_array(
			ConfigChecks.find_positive_problems(positive_name, get(positive_name))
		)
	if every_nth < 1 or count < 1 or max_mines < 1:
		problems.append("every_nth, count und max_mines müssen mindestens 1 sein.")
	return problems
