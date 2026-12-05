class_name BurnEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Brand" (Rang 4, PRD Elemente und Zustände 6.2): Jeder Feuer-Treffer legt den
## Brand auf (`StatusEffectConfig`); das Talent macht den Brand der Feuerbälle stärker, mit einem
## Zuschlag auf den Schaden je Sekunde. Dauer, Takt und Lebensraub sind die des Brands. Der
## Brandschaden zählt als Feuerball (Kills für seinen Baum).

@export_group("Brand")
## Zuschlag auf den Schaden des Brands je Sekunde, in Prozent des entzündenden Treffers (größer als
## 0, höchstens 100); er kommt zum Grundwert der `StatusEffectConfig` dazu. Beispiel: 10 = aus 5 %
## werden 15 % pro Sekunde.
@export var bonus_damage_per_s_percent: float = 10.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.set_burn(bonus_damage_per_s_percent)


## Verstärkt den Brand eines Feuerballs: wirkt nur, solange er Feuer ist.
func get_required_element() -> Element.Kind:
	return Element.Kind.FIRE


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_burn(bonus_damage_per_s_percent)


func validate() -> Array[String]:
	return _find_percent_problems(bonus_damage_per_s_percent)
