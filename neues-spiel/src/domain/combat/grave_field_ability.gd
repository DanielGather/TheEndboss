class_name GraveFieldAbility
extends RefCounted
## Das Grabfeld des Seelenhirten als Entscheidung (PRD Boss3_Seelenhirte, Abschnitt 3.2): Im Takt
## der Phase erscheint unter der Figur eine Zone (`HazardZone`), erst als Warnung ohne Schaden,
## dann aktiv. Eine aktive Zone trifft die Figur höchstens einmal, wenn sich beide berühren.
## Höchstens `max_zones` gleichzeitig; ist die Grenze erreicht, wartet die nächste Zone. Zustand
## eines Echtzeit-Laufs.
##
## Reihenfolge eines Schritts: Die Zonen altern (Warnung wird aktiv, Abgelaufenes fällt weg), dann
## treffen sie, zuletzt erscheint eine neue (sie trifft frühestens nach ihrer Warnung).

## Nach welchem Takt neue Zonen kommen.
enum Pace {
	## Der Takt der Phase.
	PHASE,
	## Der Takt der Seelenernte (`cooldown_s_in_harvest`).
	HARVEST,
	## Keine neuen Zonen (der Boss ist erschöpft oder die Figur gefangen); die Uhr steht.
	PAUSED,
}

var _config: GraveFieldConfig
var _damage: float
var _zones: Array[HazardZone] = []
var _ms_until_next_zone: float
var _next_zone_id: int = 1


## Das Grabfeld mit dem Schaden eines Treffers (Grundwert, schon mit der Ausrüstung skaliert). Die
## erste Zone kommt nach dem Abstand der Phase 1.
static func create(config: GraveFieldConfig, hit_damage: float) -> GraveFieldAbility:
	var ability := GraveFieldAbility.new()
	ability._config = config
	ability._damage = hit_damage
	ability._ms_until_next_zone = config.get_cooldown_ms(BossPhase.Phase.ONE)
	return ability


## Die Zonen, die es gerade gibt, die älteste zuerst (eine Kopie).
func get_zones() -> Array[HazardZone]:
	return _zones.duplicate()


## Der Schaden eines Treffers.
func get_damage() -> float:
	return _damage


## Wie weit die Füllung der Warnung gewachsen ist: 0 beim Erscheinen, 1 genau am Ende der Warnung
## (und danach).
func get_warning_progress(zone: HazardZone) -> float:
	if zone.state != HazardZone.State.WARNING:
		return 1.0
	return clampf(1.0 - zone.remaining_ms / (_config.warning_s * 1000.0), 0.0, 1.0)


## Die nächste Zone kommt spätestens nach `wait_ms` (die Seelenernte beginnt: Ein langer Takt der
## Phase soll ihren eigenen nicht überdecken).
func shorten_wait_to(wait_ms: float) -> void:
	_ms_until_next_zone = minf(_ms_until_next_zone, wait_ms)


## Zonen, die noch warnen und diesen Kreis berühren, verschwinden (das Knochengefängnis schließt
## sich: Ihr Treffer wäre im Käfig unvermeidbar). Aktive Zonen bleiben.
func remove_warnings_touching(center: Vector2, radius: float) -> void:
	_zones = _zones.filter(
		func(zone: HazardZone) -> bool:
			return (
				zone.state != HazardZone.State.WARNING
				or zone.position.distance_to(center) > zone.radius + radius
			)
	)


## Ein Schritt mit der Figur und der Phase des Bosses. `cooldown_multiplier` verkürzt den Abstand
## zur nächsten Zone, wenn eine erscheint (Seelenhunger; 1 = unverändert); `pace` wählt den Takt.
## Bestehende Zonen altern und treffen immer. Gibt den Schaden an der Figur zurück.
func advance(
	delta_ms: float,
	player: CircleHitbox,
	phase: BossPhase.Phase,
	cooldown_multiplier: float = 1.0,
	pace: Pace = Pace.PHASE
) -> float:
	_zones = HazardZone.tick_all(_zones, delta_ms)
	var damage := _hit(player)
	if not _config.enabled or pace == Pace.PAUSED:
		return damage
	_ms_until_next_zone = maxf(0.0, _ms_until_next_zone - delta_ms)
	if _ms_until_next_zone <= 0.0 and _zones.size() < _config.max_zones:
		_zones.append(
			HazardZone.create_warning(
				_next_zone_id,
				player.center,
				_config.radius,
				_config.warning_s * 1000.0,
				_config.active_s * 1000.0
			)
		)
		_next_zone_id += 1
		var cooldown_ms := _config.get_cooldown_ms(phase)
		if pace == Pace.HARVEST:
			cooldown_ms = _config.cooldown_s_in_harvest * 1000.0
		_ms_until_next_zone = cooldown_ms * cooldown_multiplier
	return damage


## Aktive Zonen, die die Figur berühren und noch nicht getroffen haben, treffen jetzt.
func _hit(player: CircleHitbox) -> float:
	var damage := 0.0
	for index in _zones.size():
		var zone := _zones[index]
		if zone.state != HazardZone.State.ACTIVE or zone.has_hit:
			continue
		if zone.position.distance_to(player.center) > zone.radius + player.radius:
			continue
		_zones[index] = zone.with_hit()
		damage += _damage
	return damage
