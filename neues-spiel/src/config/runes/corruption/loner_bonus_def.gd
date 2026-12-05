class_name LonerBonusDef
extends CorruptionBonusDef
## Einzelgängerin (PRD Barriere/Schwarzglut/Verderben 6.4, zweischneidig): Ist sie die einzige
## Unterstützungs-Rune im Stab (eine Leitrune zählt als Rune), wirkt sie höher, sonst niedriger
## (mindestens Stufe 1, `RuneLevel`).

@export_group("Einzelgängerin")
## Um so viele Stufen wirkt sie als einzige Rune im Stab höher (mindestens 1). Beispiel: 2.
@export var alone_level_bonus: int = 2
## Um so viele Stufen wirkt sie mit anderen Runen im Stab niedriger (mindestens 0). Beispiel: 1.
@export var crowded_level_malus: int = 1


func get_own_level_bonus(is_only_rune: bool) -> int:
	return alone_level_bonus if is_only_rune else -crowded_level_malus


## Gebändigt: Mit anderen Runen im Stab wirkt sie nicht niedriger.
func tamed() -> CorruptionBonusDef:
	var copy := duplicate() as LonerBonusDef
	copy.crowded_level_malus = 0
	return copy


func get_placeholder_values() -> Dictionary[String, String]:
	return {"alone_levels": str(alone_level_bonus), "crowded_levels": str(crowded_level_malus)}


func validate() -> Array[String]:
	var problems := super()
	if alone_level_bonus < 1:
		problems.append("alone_level_bonus muss mindestens 1 sein (ist %d)." % alone_level_bonus)
	if crowded_level_malus < 0:
		problems.append(
			"crowded_level_malus darf nicht negativ sein (ist %d)." % crowded_level_malus
		)
	return problems
