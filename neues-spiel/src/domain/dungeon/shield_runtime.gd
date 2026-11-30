class_name ShieldRuntime
extends AffixRuntime
## Das Schild des Affixes "Geschützt" (PRD_Dungeon_Skalierung 8.2): Es fängt Schaden vor dem Leben
## ab. Nach `regen_delay_ms` ohne Treffer füllt es sich mit einem Anteil des Maximums pro Sekunde
## wieder. Größe, Verzögerung und Tempo stehen im `ShieldEffect`.

## Die Config der Wirkung.
var effect: ShieldEffect
## Die Farbe des Affixes.
var color: Color
## Das Schild jetzt.
var shield: float
## Das Maximum des Schilds.
var max_shield: float

var _ms_since_hit: float = 0.0


## Ein volles Schild über `enemy_hp` (dem Leben des Gegners beim Spawnen).
static func create(
	shield_effect: ShieldEffect, enemy_hp: float, affix_color: Color
) -> ShieldRuntime:
	var runtime := ShieldRuntime.new()
	runtime.effect = shield_effect
	runtime.color = affix_color
	runtime.max_shield = enemy_hp * shield_effect.shield_percent_of_hp
	runtime.shield = runtime.max_shield
	return runtime


## Wie voll das Schild ist, 0 bis 1.
func get_fraction() -> float:
	return shield / max_shield if max_shield > 0.0 else 0.0


func advance(
	_enemy: DungeonEnemy,
	delta_ms: float,
	_player_position: Vector2,
	_world_size: Vector2,
	_rng: RandomNumberGenerator,
	_world_origin: Vector2 = Vector2.ZERO
) -> void:
	_ms_since_hit += delta_ms
	if _ms_since_hit < effect.regen_delay_ms or shield >= max_shield:
		return
	# Nur die Zeit nach der Pause füllt das Schild, auch im Schritt, der sie überschreitet.
	var regen_ms := minf(delta_ms, _ms_since_hit - effect.regen_delay_ms)
	var regen_per_ms := max_shield * effect.regen_percent_per_sec / 1000.0
	shield = minf(max_shield, shield + regen_per_ms * regen_ms)


func absorb_damage(amount: float) -> float:
	_ms_since_hit = 0.0
	var absorbed := minf(shield, amount)
	shield -= absorbed
	return amount - absorbed
