class_name StaffTraitLifePrice
extends StaffTraitDef
## Stabeigenschaft „Blutpakt“ (PRD 4.4): Unterstützungs-Runen in diesem Stab haben keinen Schadens-
## und Abklingzeit-Preis. Stattdessen kostet jede wirkende Rune einen Teil des maximalen Lebens.
## Platzhalter: {life_price_percent}.

@export_group("Lebenspreis")
## Abzug vom maximalen Leben je wirkender Unterstützungs-Rune in Prozent (über 0, unter 100).
## Beispiel: 15.
@export var life_price_percent: float = 15.0


func get_placeholder_values() -> Dictionary[String, String]:
	return {"life_price_percent": str(roundi(life_price_percent))}


func validate() -> Array[String]:
	var problems := validate_base()
	if life_price_percent <= 0.0 or life_price_percent >= 100.0:
		problems.append(
			"life_price_percent muss über 0 und unter 100 liegen (ist %s)." % life_price_percent
		)
	return problems
