class_name EnemyBurn
extends RefCounted
## Der Brand eines Gegners (Feuerball-Talent "Brand", PRD Feuerball-Talentbaum 5, neu): Er brennt
## eine Zeit lang und nimmt in festen Takten Schaden, je Sekunde einen Anteil des Treffers, der ihn
## entzündet hat. Ein neuer Treffer frischt die Zeit auf; es gilt der stärkere Brand, der Takt läuft
## weiter. Zustand eines Laufs.

## Wie lange er noch brennt (ms); 0 = brennt nicht.
var remaining_ms: float = 0.0
## Schaden je Takt.
var damage_per_tick: float = 0.0
## Wie stark der Brandschaden Lebensraub auslöst (1 = voll).
var lifesteal_coefficient: float = 0.0
## Die Fähigkeit, deren Treffer ihn entzündet hat (ihr gehört ein Kill durch den Brand).
var source_ability_id: StringName = &""
## Farbton des brennenden Gegners.
var tint: Color = Color.WHITE
## Lauffeuer: auf so viele Nachbarn in diesem Umkreis springt er beim Tod des Gegners; 0 = gar
## nicht.
var spread_count: int = 0
var spread_radius_px: float = 0.0

var _tick_ms: float = 0.0
var _until_next_tick_ms: float = 0.0
var _full_duration_ms: float = 0.0


func is_burning() -> bool:
	return remaining_ms > 0.0


## Entzündet ihn mit dem Treffer `hit_damage` aus `source_id` (die Talente des Treffers sagen, wie
## lange und wie stark).
func ignite(talents: FireballTalents, hit_damage: float, source_id: StringName) -> void:
	var tick_damage := (
		hit_damage * talents.burn_damage_per_s_percent / 100.0 * talents.burn_tick_ms / 1000.0
	)
	if not is_burning():
		damage_per_tick = 0.0
		_until_next_tick_ms = talents.burn_tick_ms
	remaining_ms = maxf(remaining_ms, talents.burn_duration_ms)
	damage_per_tick = maxf(damage_per_tick, tick_damage)
	_tick_ms = talents.burn_tick_ms
	lifesteal_coefficient = talents.burn_lifesteal_coefficient
	source_ability_id = source_id
	tint = talents.burn_tint
	if talents.spreading_fire != null:
		spread_count = talents.spreading_fire.target_count
		spread_radius_px = talents.spreading_fire.radius_px
		_full_duration_ms = talents.burn_duration_ms


## Lauffeuer: übernimmt den Brand eines gestorbenen Nachbarn, mit voller Dauer; von selbst springt
## dieser nicht weiter. Es gilt der stärkere Brand.
func catch_from(other: EnemyBurn) -> void:
	if not is_burning():
		damage_per_tick = 0.0
		spread_count = 0
		_tick_ms = other._tick_ms
		_until_next_tick_ms = other._tick_ms
		lifesteal_coefficient = other.lifesteal_coefficient
		source_ability_id = other.source_ability_id
		tint = other.tint
	remaining_ms = maxf(remaining_ms, other._full_duration_ms)
	damage_per_tick = maxf(damage_per_tick, other.damage_per_tick)


## Lässt den Brand laufen (das gedeckelte Delta in Millisekunden). Gibt den Schaden der Takte
## zurück, die in diese Zeit fallen (0, wenn keiner fällig ist oder er nicht brennt).
func advance(delta_ms: float) -> float:
	if not is_burning():
		return 0.0
	var burning_ms := minf(delta_ms, remaining_ms)
	remaining_ms -= burning_ms
	_until_next_tick_ms -= burning_ms
	var damage := 0.0
	while _until_next_tick_ms <= 0.0:
		damage += damage_per_tick
		_until_next_tick_ms += _tick_ms
	return damage
