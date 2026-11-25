class_name SeekingShardsEffect
extends AbilityUpgradeEffect
## Feuerball-Talent "Suchsplitter" (Talentbaum-Umbau, 25.11.2026):
## Die Splitter lenken sich zum nächsten noch nicht getroffenen Gegner.

@export_group("Suchsplitter")
## So weit sehen sie, in Einheiten (größer als 0).
@export var radius_px: float = 260.0
## So schnell drehen sie sich, in Grad je Sekunde (größer als 0).
## Der Wendekreis (Tempo geteilt durch Drehung) muss kleiner sein als der Trefferkreis, sonst
## kreisen die Splitter um ihr Ziel.
@export var turn_deg_per_s: float = 540.0
## So weit fliegen sie einem Ziel über ihre Reichweite hinaus nach, in Einheiten (größer als 0).
@export var chase_extra_px: float = 150.0
## Schaden je Splitter in Prozent des Treffers, statt des Werts der Splitterglut (größer als 0,
## höchstens 100).
@export var damage_percent: float = 15.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.fireball_talents.seeking_shards = self


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.describe_seeking_shards(radius_px)


func validate() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(ConfigChecks.find_positive_problems("radius_px", radius_px))
	problems.append_array(ConfigChecks.find_positive_problems("turn_deg_per_s", turn_deg_per_s))
	problems.append_array(ConfigChecks.find_positive_problems("chase_extra_px", chase_extra_px))
	problems.append_array(ConfigChecks.find_positive_problems("damage_percent", damage_percent))
	problems.append_array(
		ConfigChecks.find_range_problems("damage_percent", damage_percent, 0.0, 100.0)
	)
	return problems
