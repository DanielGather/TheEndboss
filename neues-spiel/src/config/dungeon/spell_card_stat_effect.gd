class_name SpellCardStatEffect
extends AbilityUpgradeEffect
## Ein Wert einer Zauberkarte, für den es keine eigene Wirkung gibt (PRD Karten, Builds und
## Entwicklungen 9.2, Etappe B2): Zustandsstärke (Pulsglut, Strahlglut), Aufheizen des
## Glutstrahls (Vorglühen), Zeit, bis eine Runenmine scharf ist (Scharfmachen), und Angriffstempo
## der Glutgeister (Jagdtrieb). Mehrere addieren sich.

## Welcher Wert.
enum Stat {
	## Zustandsstärke der Treffer in Prozent (wie der Zuschlag einer Wechsel-Rune).
	STATUS_POWER,
	## Aufheizen des Glutstrahls in Prozent schneller.
	HEAT_SPEED,
	## Zeit, bis eine Mine scharf ist, in Prozent (negativ = kürzer).
	ARM_TIME,
	## Angriffstempo der Begleiter in Prozent (Jagdtrieb).
	ATTACK_SPEED,
}

@export_group("Zauberkarte")
## Welcher Wert.
@export var stat: Stat = Stat.STATUS_POWER
## Zuschlag in Prozent; bei `ARM_TIME` ein Abzug (negativ), höchstens −90. Beispiel: 15.
@export var percent: float = 15.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	match stat:
		Stat.STATUS_POWER:
			tally.card_status_power_percent += percent
		Stat.HEAT_SPEED:
			tally.beam_shape.heat_speed_percent += percent
		Stat.ARM_TIME:
			tally.trap_shape.arm_time_percent += percent
		Stat.ATTACK_SPEED:
			tally.companion_shape.attack_speed_percent += percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_spell_card_stat(self)


func validate() -> Array[String]:
	if stat == Stat.ARM_TIME:
		if percent >= 0.0 or percent < -90.0:
			return ["percent muss bei ARM_TIME zwischen −90 und 0 liegen (ist %s)." % percent]
		return []
	return ConfigChecks.find_positive_problems("percent", percent)
