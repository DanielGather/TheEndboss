class_name GoldConfig
extends Resource
## Was Ausrüstung beim Verkaufen wert ist (PRD Gold 3.2): je Material im Rezept ein Goldwert, für
## Beute ohne Rezept ein eigener Wert, mal dem Faktor der Qualität. `ItemSaleValue` rechnet.

@export_group("Werte")
## Goldwert je Stück Material im Rezept (Item-ID -> Gold, mindestens 1).
@export var material_values: Dictionary[String, int] = {}
## Goldwert von Ausrüstung ohne Rezept, z. B. Boss-Beute (Item-ID -> Gold, mindestens 1).
@export var loot_values: Dictionary[String, int] = {}

@export_group("Faktor je Qualität")
## Faktor für ein Stück der Stufe Normal (wie alle mindestens 1).
@export var quality_factor_normal: float = 1.0
## Faktor für ein Stück der Stufe Gut.
@export var quality_factor_good: float = 1.25
## Faktor für ein Stück der Stufe Erlesen.
@export var quality_factor_fine: float = 1.75
## Faktor für ein Meisterwerk.
@export var quality_factor_masterwork: float = 3.0
## Faktor für ein Kunstwerk.
@export var quality_factor_artwork: float = 8.0


## Der Faktor dieser Stufe.
func get_quality_factor(tier: ItemQuality.Tier) -> float:
	match tier:
		ItemQuality.Tier.GOOD:
			return quality_factor_good
		ItemQuality.Tier.FINE:
			return quality_factor_fine
		ItemQuality.Tier.MASTERWORK:
			return quality_factor_masterwork
		ItemQuality.Tier.ARTWORK:
			return quality_factor_artwork
	return quality_factor_normal


## Prüft sich selbst (Regel 8). Leere Liste = gültig. Ob es die Items gibt und jede Ausrüstung einen
## Wert hat, prüft `GameContent`.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for values: Dictionary[String, int] in [material_values, loot_values]:
		for item_id in values:
			if values[item_id] < 1:
				problems.append(
					(
						'Der Wert von "%s" muss mindestens 1 sein (ist %d).'
						% [item_id, values[item_id]]
					)
				)
	var factors: Dictionary[String, float] = {
		"quality_factor_normal": quality_factor_normal,
		"quality_factor_good": quality_factor_good,
		"quality_factor_fine": quality_factor_fine,
		"quality_factor_masterwork": quality_factor_masterwork,
		"quality_factor_artwork": quality_factor_artwork,
	}
	for factor_name in factors:
		if not is_finite(factors[factor_name]) or factors[factor_name] < 1.0:
			problems.append(
				"%s muss mindestens 1 sein (ist %s)." % [factor_name, factors[factor_name]]
			)
	return problems
