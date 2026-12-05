class_name RicochetEffect
extends AbilityUpgradeEffect
## Die Wirkung der Rune Abpraller (PRD Kettenblitz/Pulsschlag 6, Etappe 7): Geschosse prallen am
## Rand ab, statt zu verschwinden – im Dungeon am Rand der Karte (auf der unendlichen Karte des
## Friedhofs am Rand des mitlaufenden Bereichs, also am Bildrand), im Boss-Kampf am Rand der Arena.
## Solange ein Geschoss noch abprallen darf, verlässt es die Arena nicht (kein Fehlschuss). Jeder
## Abprall nimmt seinen Anteil vom übrigen Schaden. Splitter prallen nicht ab; schon getroffene
## Gegner trifft ein Geschoss auch nach dem Abprall nicht noch einmal. Stapel addieren die
## Abpraller, der Abzug kommt vom ersten.

## Wie oft ein Geschoss abprallt (ab 1). Beispiel: 2.
@export var bounces: int = 1
## Abzug vom Schaden je Abprall in Prozent (0 bis unter 100). Beispiel: 10.
@export var damage_loss_percent_per_bounce: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.add_ricochet(bounces, damage_loss_percent_per_bounce)


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_ricochet(bounces, damage_loss_percent_per_bounce)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if bounces < 1:
		problems.append("bounces muss mindestens 1 sein (ist %d)." % bounces)
	if damage_loss_percent_per_bounce < 0.0 or damage_loss_percent_per_bounce >= 100.0:
		problems.append(
			(
				"damage_loss_percent_per_bounce muss von 0 bis unter 100 liegen (ist %s)."
				% damage_loss_percent_per_bounce
			)
		)
	return problems


## Wirkt nur mit Geschossen (Anzeige `SpellFit`).
func get_needed_tags() -> int:
	return AbilityTag.Tag.PROJECTILE


## Ohne den Abzug je Abprall (Entfesselt).
func without_price() -> AbilityUpgradeEffect:
	var free := duplicate() as RicochetEffect
	free.damage_loss_percent_per_bounce = 0.0
	return free
