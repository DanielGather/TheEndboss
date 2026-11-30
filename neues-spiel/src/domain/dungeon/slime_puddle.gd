class_name SlimePuddle
extends RefCounted
## Eine Giftpfütze, wo ein Schleimklumpen gelandet ist (Seuchen-Ghul, Wunsch von Daniel vom
## 29.11.2026): liegt `puddle_duration_ms` lang und rechnet alle `puddle_tick_ms` ihren Anteil am
## Schaden pro Sekunde ab, wenn der Kreis der Figur sie in diesem Moment berührt. Jede Pfütze tickt
## für sich, deshalb addieren sich überlappende. Zustand eines Laufs, nie im Spielstand.

## Nummer im Lauf (die Ansicht würfelt daraus die Form).
var id: int = 0
## Mitte der Pfütze.
var center: Vector2
## Der Spucker, dessen Werte Radius, Dauer und Schaden bestimmen.
var spitter: SpitterEnemyDef

var _age_ms: float = 0.0
var _next_tick_ms: float = 0.0


static func create(puddle_center: Vector2, spitter_def: SpitterEnemyDef) -> SlimePuddle:
	var puddle := SlimePuddle.new()
	puddle.center = puddle_center
	puddle.spitter = spitter_def
	puddle._next_tick_ms = spitter_def.puddle_tick_ms
	return puddle


## Ein Schritt (Millisekunden); gibt die fälligen Takte zurück, in denen die Figur darin stand.
func advance(delta_ms: float, player_hitbox: CircleHitbox) -> int:
	_age_ms = minf(_age_ms + delta_ms, spitter.puddle_duration_ms)
	var ticks := 0
	while _next_tick_ms <= _age_ms + 0.0001:
		_next_tick_ms += spitter.puddle_tick_ms
		if is_touching(player_hitbox):
			ticks += 1
	return ticks


## Der Schaden eines Takts.
func get_tick_damage() -> float:
	return spitter.puddle_damage_per_second * spitter.puddle_tick_ms / 1000.0


## Berührt der Kreis der Figur die Pfütze?
func is_touching(player_hitbox: CircleHitbox) -> bool:
	return (
		center.distance_to(player_hitbox.center) <= player_hitbox.radius + spitter.puddle_radius_px
	)


## Wie lange die Pfütze schon liegt, in Millisekunden.
func get_age_ms() -> float:
	return _age_ms


func is_finished() -> bool:
	return _age_ms >= spitter.puddle_duration_ms
