class_name EnemyBurn
extends RefCounted
## Der Brand eines Gegners (PRD Elemente und Zustände 6.2): Jeder Feuer-Treffer entzündet ihn; er
## brennt eine Zeit lang und nimmt in festen Takten Schaden, je Sekunde einen Anteil des Treffers,
## der ihn entzündet hat (`StatusParams`). Ein neuer Treffer frischt die Zeit auf, der Takt läuft
## weiter. Es gilt der stärkere Brand: Ihm gehören Schaden, Quelle, Lebensraub und Farbton. Das
## Lauffeuer bleibt, sobald ein Feuerball mit dem Talent den laufenden Brand entzündet oder
## aufgefrischt hat. Brand stapelt nicht – außer mit Scheiterhaufen (`StatusParams.burn_stacks`,
## PRD Berufungen und Passivbaum 4.2): Dann addiert jeder Feuer-Treffer seinen Schaden je Takt zum
## laufenden Brand; Quelle, Lebensraub und Farbe bleiben die des ersten. Zustand eines Laufs.

## Wie lange er noch brennt (ms); 0 = brennt nicht.
var remaining_ms: float = 0.0
## Schaden je Takt.
var damage_per_tick: float = 0.0
## Wie stark der Brandschaden Lebensraub auslöst (1 = voll).
var lifesteal_coefficient: float = 0.0
## Die Fähigkeit, deren Treffer den geltenden Brand entzündet hat (ihr gehört ein Kill durch den
## Brand).
var source_ability_id: StringName = &""
## Zeile im Damage-Meter (PRD Damage-Meter A1): die des Treffers, der den geltenden Brand entzündet
## hat, als Teil „Brand“; `null` = nicht zugeordnet. Folgt `source_ability_id`.
var meter_source: DamageMeterSource = null
## Farbton des brennenden Gegners.
var tint: Color = Color.WHITE
## Lauffeuer: auf so viele Nachbarn in diesem Umkreis springt er beim Tod des Gegners; 0 = gar
## nicht.
var spread_count: int = 0
var spread_radius_px: float = 0.0
## Wie oft ein Lauffeuer auf ihn übergesprungen ist (zählt nur hoch) und woher zuletzt: Daran zeigt
## die Ansicht die Flammenzunge (Etappe 7a).
var catch_count: int = 0
var caught_from: Vector2 = Vector2.ZERO

var _tick_ms: float = 0.0
var _until_next_tick_ms: float = 0.0
var _full_duration_ms: float = 0.0


func is_burning() -> bool:
	return remaining_ms > 0.0


## Entzündet ihn mit dem Treffer `hit_damage` aus `source_id` (`status` sagt, wie lange und wie
## stark; `hit_meter_source`: die Quelle des Treffers im Damage-Meter, `null` = keine). Ist der
## neue Brand schwächer, frischt er nur die Zeit auf und bringt sein Lauffeuer mit.
func ignite(
	status: StatusParams,
	hit_damage: float,
	source_id: StringName,
	hit_meter_source: DamageMeterSource = null
) -> void:
	var tick_damage := hit_damage * status.damage_per_s_percent / 100.0 * status.tick_ms / 1000.0
	var was_burning := is_burning()
	if not was_burning:
		damage_per_tick = 0.0
		spread_count = 0
		spread_radius_px = 0.0
		_tick_ms = status.tick_ms
		_until_next_tick_ms = status.tick_ms
	remaining_ms = maxf(remaining_ms, status.duration_ms)
	_full_duration_ms = maxf(_full_duration_ms, status.duration_ms)
	if status.spread_count > 0:
		spread_count = status.spread_count
		spread_radius_px = status.spread_radius_px
	if status.burn_stacks and was_burning:
		damage_per_tick += tick_damage
		return
	if tick_damage < damage_per_tick:
		return
	damage_per_tick = tick_damage
	lifesteal_coefficient = status.lifesteal_coefficient
	source_ability_id = source_id
	meter_source = (
		hit_meter_source.with_part(DamageMeterSource.PART_BURN)
		if hit_meter_source != null
		else null
	)
	tint = status.tint


## Lauffeuer: übernimmt den Brand eines gestorbenen Nachbarn mit voller Dauer, sein Schaden je Takt
## mal `damage_factor` (Resistenz dieses Gegners statt der des Toten). Von selbst springt dieser
## nicht weiter. Es gilt der stärkere Brand. `from_position`: wo der Tote lag (für die Ansicht).
func catch_from(
	other: EnemyBurn, damage_factor: float, from_position: Vector2 = Vector2.ZERO
) -> void:
	catch_count += 1
	caught_from = from_position
	var caught_damage := other.damage_per_tick * damage_factor
	if not is_burning():
		damage_per_tick = 0.0
		spread_count = 0
		spread_radius_px = 0.0
		_tick_ms = other._tick_ms
		_until_next_tick_ms = other._tick_ms
	remaining_ms = maxf(remaining_ms, other._full_duration_ms)
	_full_duration_ms = maxf(_full_duration_ms, other._full_duration_ms)
	if caught_damage < damage_per_tick:
		return
	damage_per_tick = caught_damage
	lifesteal_coefficient = other.lifesteal_coefficient
	source_ability_id = other.source_ability_id
	meter_source = other.meter_source
	tint = other.tint


## Die Ansicht zeigt eine Flammenzunge von `from_position` her (wie beim Lauffeuer), z. B. von einem
## Gegner, der mit Feuertod explodiert ist.
func mark_caught(from_position: Vector2) -> void:
	catch_count += 1
	caught_from = from_position


## Der ganze restliche Schaden dieses Brands (Schaden je Takt mal verbleibende Takte, anteilig); 0,
## wenn er nicht brennt. Feuertod im Boss-Kampf.
func get_remaining_damage() -> float:
	if not is_burning() or _tick_ms <= 0.0:
		return 0.0
	return damage_per_tick * remaining_ms / _tick_ms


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
