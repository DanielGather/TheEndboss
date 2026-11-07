class_name SparkShieldEffectDef
extends ArtworkEffectDef
## Funkenschild (PRD Crafting-Qualität 5.2): Zu Beginn jedes Laufs hat die Spielfigur Ladungen.
## Jeder Treffer, der Schaden machen würde, verbraucht eine Ladung statt Schaden.
## Platzhalter: {charges}, {invulnerability_s}.

@export_group("Ladungen")
## Ladungen zu Beginn jedes Laufs oder Kampfs.
@export var charges: int = 5
## Nach dem Absorbieren ist die Spielfigur so viele Millisekunden unverwundbar, damit ein Schwarm
## nicht alle Ladungen in einem Frame verbraucht.
@export var invulnerability_after_absorb_ms: int = 400
## Alle so viele Sekunden lädt eine Ladung nach. 0 = kein Nachladen.
@export var recharge_interval_s: float = 0.0


func get_placeholder_values() -> Dictionary[String, String]:
	var invulnerability_s := invulnerability_after_absorb_ms / 1000.0
	return {
		"charges": str(charges),
		"invulnerability_s": UpgradeStrengthTexts.format_number(invulnerability_s),
	}


func get_required_placeholders() -> PackedStringArray:
	return PackedStringArray(["charges"])


func validate() -> Array[String]:
	var problems := validate_base()
	if charges < 1:
		problems.append("charges muss mindestens 1 sein (ist %d)." % charges)
	if invulnerability_after_absorb_ms < 0:
		problems.append(
			(
				"invulnerability_after_absorb_ms darf nicht negativ sein (ist %d)."
				% invulnerability_after_absorb_ms
			)
		)
	problems.append_array(
		ConfigChecks.find_non_negative_problems("recharge_interval_s", recharge_interval_s)
	)
	return problems
