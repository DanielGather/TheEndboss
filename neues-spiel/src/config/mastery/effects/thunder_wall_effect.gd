class_name ThunderWallEffect
extends AbilityUpgradeEffect
## Kettenblitz-Talent "Gewitterwand" (Rang 4, Form, PRD Talentbäume der Zauber 5): Der Blitz springt
## nicht mehr. Er durchschlägt als Linie von der Figur durch das erste Ziel alle Gegner dahinter bis
## zur Reichweite; jeder nimmt einen Anteil des ersten Einschlags (eigener Krit-Wurf).

@export_group("Gewitterwand")
## Schaden jedes Gegners in der Linie in Prozent des ersten Einschlags (größer als 0). Beispiel:
## 70.
@export var damage_percent: float = 70.0
## Breite der Linie in Einheiten (größer als 0); ein Gegner zählt, wenn sein Kreis sie berührt.
## Beispiel: 40.
@export var width_px: float = 40.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.chain_talents
	talents.form = ChainLightningTalents.Form.THUNDER_WALL
	talents.wall_percent = maxf(talents.wall_percent, damage_percent)
	talents.wall_width_px = maxf(talents.wall_width_px, width_px)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.chain_lightning_talents.describe_thunder_wall(damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("damage_percent", damage_percent)
	problems.append_array(ConfigChecks.find_positive_problems("width_px", width_px))
	return problems
