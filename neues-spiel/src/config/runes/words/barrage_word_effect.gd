class_name BarrageWordEffect
extends RuneWordEffect
## Runenwort Sperrfeuer (Mehrfachprojektile → Schnellfeuer, PRD Zauber, Auslöser, Runenwörter 6.3):
## Jeder n-te Wurf schießt ein Vielfaches seiner Geschosse; jedes zusätzliche fliegt leicht gedreht
## neben einem Geschoss des Wurfs. Ein Wurf wie bei Überladung (PRD 4.5).

## Jeder wievielte Wurf (ab 2). Beispiel: 5.
@export var every_nth_cast: int = 5
## So viel-mal so viele Geschosse hat dieser Wurf (ab 2). Beispiel: 2.
@export var projectile_factor: int = 2
## Um so viel Grad ist jedes zusätzliche Geschoss gegen sein Vorbild gedreht. Beispiel: 7.
@export var spread_deg: float = 7.0


func accumulate_into(tally: AbilityEffectTally) -> void:
	tally.rune_words.set_barrage(every_nth_cast, projectile_factor, spread_deg)


func _get_values() -> Dictionary[String, float]:
	return {"every": float(every_nth_cast), "factor": float(projectile_factor)}


func validate() -> Array[String]:
	var problems := _find_format_problems()
	if every_nth_cast < 2 or projectile_factor < 2:
		problems.append("every_nth_cast und projectile_factor müssen mindestens 2 sein.")
	problems.append_array(ConfigChecks.find_non_negative_problems("spread_deg", spread_deg))
	return problems
