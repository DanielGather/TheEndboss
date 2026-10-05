class_name WarlockPillarAbility
extends RefCounted
## Die dritte Fähigkeit des Warlock, die Feuersäulen (`updateBlizzard`, `spawnHazardZone`,
## `syncHazardZoneGraphics`, `spawnPillarFadeOut` und `updatePillarFadeOuts` in warlock.behavior.ts
## in TheIdle, ab Phase 3): In kurzem Abstand erscheinen Säulen an Zufallsorten der Arena, warnen
## eine Sekunde lang ohne Schaden (`HazardZone` im Zustand `WARNING`), machen dann Schaden, solange
## sie aktiv sind, und klingen am Ende aus. Eine Säule trifft die Figur höchstens einmal, mit der
## Ellipse der Optik. Die Klasse entscheidet (Takt, Orte, Zeiten, Treffer); die Szene zeigt Säulen
## und Ausklingen. Zustand eines Echtzeit-Laufs: Er gehört nie in den Spielstand.
##
## Der Takt beginnt bei 0: Die erste Säule kommt im ersten Schritt (der Aufrufer ruft `advance` erst
## ab Phase 3). Eine neue Säule kommt nur, wenn weniger als `zone_count` stehen; sind alle belegt,
## läuft der Takt unter 0 weiter, und sobald eine endet, kommt im nächsten Schritt sofort die
## nächste. Reihenfolge eines Schritts wie in der Referenz: Takt (eine neue Säule), die Zeit läuft
## (Warnung wird aktiv, aktive Säulen enden und hinterlassen ein Ausklingen), Treffer der aktiven
## Säulen, dann läuft die Uhr der Ausklingen. Das Stellen einer Säule löst keinen Zauber aus: Den
## einen Zauber beim Eintritt in Phase 3 sendet der Boss selbst.

var _config: WarlockPillarsConfig
var _visual: WarlockVisualConfig
var _ms_until_next_pillar: float = 0.0
var _zones: Array[HazardZone] = []
var _fade_outs: Array[WarlockPillarFadeOut] = []
var _next_zone_id: int = 1
var _next_fade_out_id: int = 1


static func create(
	config: WarlockPillarsConfig, visual: WarlockVisualConfig
) -> WarlockPillarAbility:
	var ability := WarlockPillarAbility.new()
	ability._config = config
	ability._visual = visual
	return ability


## Die Säulen in Warnung oder Schaden, in der Reihenfolge des Stellens (eine Kopie).
func get_zones() -> Array[HazardZone]:
	return _zones.duplicate()


## Die Säulen, die gerade ausklingen (eine Kopie).
func get_fade_outs() -> Array[WarlockPillarFadeOut]:
	return _fade_outs.duplicate()


## Die Hitbox einer Säule jetzt (Kollision und Debug-Overlay benutzen dieselbe Form).
func get_ellipse_of(zone: HazardZone) -> EllipseShape:
	return WarlockShapes.get_pillar_ellipse(zone.position, _visual)


## Ein Schritt. `interval_divisor` teilt den Abstand zur nächsten Säule (die Wut, sonst 1). Gibt den
## Schaden an der Figur zurück; `did_cast` ist immer falsch (siehe oben).
func advance(
	delta_ms: float,
	player: CircleHitbox,
	arena_size: Vector2,
	interval_divisor: float,
	rng: RandomNumberGenerator
) -> WarlockAbilityTick:
	_ms_until_next_pillar -= delta_ms
	if _ms_until_next_pillar <= 0.0 and _zones.size() < _config.zone_count:
		_ms_until_next_pillar = _config.spawn_interval_s * 1000.0 / interval_divisor
		_place_zone(arena_size, rng)

	_tick_zones(delta_ms)
	var damage := _hit_player(player)
	_advance_fade_outs(delta_ms)
	return WarlockAbilityTick.create(damage, false)


## Eine neue Säule in der Warnung an einem Zufallsort mit Rand `zone_radius + spawn_margin_px` zu
## jeder Kante (erst x, dann y gewürfelt).
func _place_zone(arena_size: Vector2, rng: RandomNumberGenerator) -> void:
	var margin := _config.get_placement_margin()
	var place := Vector2(
		RandomBetween.roll(rng, margin, arena_size.x - margin),
		RandomBetween.roll(rng, margin, arena_size.y - margin)
	)
	_zones.append(
		HazardZone.create_warning(
			_next_zone_id,
			place,
			_config.zone_radius,
			_config.warning_duration_s * 1000.0,
			_config.active_duration_s * 1000.0
		)
	)
	_next_zone_id += 1


## Lässt die Zeit der Säulen laufen. Eine aktive Säule, die dabei endet, klingt an ihrer Stelle aus.
func _tick_zones(delta_ms: float) -> void:
	var active_before: Array[HazardZone] = []
	for zone in _zones:
		if zone.state == HazardZone.State.ACTIVE:
			active_before.append(zone)

	_zones = HazardZone.tick_all(_zones, delta_ms)

	var alive_ids: Dictionary[int, bool] = {}
	for zone in _zones:
		alive_ids[zone.id] = true
	for zone in active_before:
		if not alive_ids.has(zone.id):
			_fade_outs.append(WarlockPillarFadeOut.create(_next_fade_out_id, zone.position))
			_next_fade_out_id += 1


## Jede aktive Säule, die die Figur berührt und sie noch nicht getroffen hat, trifft sie: Schaden
## und `has_hit_player`.
func _hit_player(player: CircleHitbox) -> float:
	var damage := 0.0
	for zone_index in _zones.size():
		var zone := _zones[zone_index]
		if zone.state != HazardZone.State.ACTIVE or zone.has_hit_player:
			continue
		if not WarlockHitbox.circle_intersects_ellipse(player, get_ellipse_of(zone)):
			continue
		damage += _config.damage
		_zones[zone_index] = zone.with_player_hit()
	return damage


## Lässt die Uhr der Ausklingen laufen; ein vorbeigelaufenes verschwindet.
func _advance_fade_outs(delta_ms: float) -> void:
	var duration_ms := _visual.get_pillar_fade_out_duration_ms()
	var still_fading: Array[WarlockPillarFadeOut] = []
	for fade_out in _fade_outs:
		fade_out.advance(delta_ms)
		if not fade_out.is_finished(duration_ms):
			still_fading.append(fade_out)
	_fade_outs = still_fading
