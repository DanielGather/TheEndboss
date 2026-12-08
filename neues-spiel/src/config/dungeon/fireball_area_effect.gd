class_name FireballAreaEffect
extends AbilityUpgradeEffect
## Größere Flächen des Feuerballs (Zauberkarte Hitzekern, PRD Karten, Builds und Entwicklungen 9.2;
## Daniel 08.12.: alle Flächen statt nur der Explosion): die Explosion der Rune, die Größe des
## Balls (Treffer-Radius, auch mit Sonnenfeuer) und die Pfützen von Glutsamen. Stapel addieren
## sich; die Summe wirkt erst nach allen Talenten (`AbilityEffectTally.from_effects`).

@export_group("Fläche")
## Zuschlag auf die Flächen des Feuerballs in Prozent, größer als 0. Beispiel: 15 = × 1,15.
@export var percent: float = 0.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_area_bonus_percent += percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_fireball_area(percent)


func validate() -> Array[String]:
	var problems: Array[String] = []
	if not is_finite(percent) or percent <= 0.0:
		problems.append("percent muss größer als 0 sein (ist %s)." % percent)
	return problems


func get_kind() -> UpgradeKind.Kind:
	return UpgradeKind.Kind.STAT_BOOST
