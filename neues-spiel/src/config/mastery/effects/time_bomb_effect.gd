class_name TimeBombEffect
extends AbilityUpgradeEffect
## Runenminen-Talent "Zeitbombe" (Rang 4, Form, PRD Talentbäume der Zauber 7.4): Minen zünden nicht
## bei Berührung, sondern eine feste Zeit nach dem Legen, mit mehr Schaden; Kettenzündung zündet sie
## früher.

@export_group("Zeitbombe")
## So lange nach dem Legen zündet die Mine, in Millisekunden (größer als 0). Beispiel: 3000.
@export var fuse_ms: float = 3000.0
## Schaden in Prozent einer Mine (größer als 0). Beispiel: 250.
@export var damage_percent: float = 250.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	var talents := tally.mine_talents
	talents.form = RuneMineTalents.Form.TIME_BOMB
	talents.bomb_fuse_ms = fuse_ms
	talents.bomb_damage_percent = damage_percent


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.rune_mine_talents.forms.describe_time_bomb(fuse_ms, damage_percent)


func validate() -> Array[String]:
	var problems := ConfigChecks.find_positive_problems("fuse_ms", fuse_ms)
	problems.append_array(ConfigChecks.find_positive_problems("damage_percent", damage_percent))
	return problems
