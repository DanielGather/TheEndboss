class_name WarlockWaveAbility
extends RefCounted
## Die zweite Fähigkeit des Warlock, die Welle (`updateWaterWaves`, `spawnWaterWave` und
## `currentWaveObb` in warlock.behavior.ts in TheIdle, ab Phase 2): In festem Abstand löst der Boss
## eine Welle aus, die von seiner Mitte in Richtung der Figur wandert, dabei länger wird und die
## Figur höchstens einmal trifft. Die Klasse entscheidet (Takt, Reise, Treffer); die Szene zeigt die
## Wellen. Zustand eines Echtzeit-Laufs: Er gehört nie in den Spielstand.
##
## Der Takt beginnt bei 0: Die erste Welle kommt im ersten Schritt, also gleich beim Eintritt in
## Phase 2 (der Aufrufer ruft `advance` erst ab Phase 2). Reihenfolge eines Schritts wie in der
## Referenz: erst der Takt (eine neue Welle entsteht), dann reisen alle Wellen, auch die neue, und
## werden gegen die Figur geprüft; eine verbrauchte Welle trifft im letzten Schritt noch.

var _config: WarlockWaveConfig
var _visual: WarlockVisualConfig
var _ms_until_next_wave: float = 0.0
var _waves: Array[WarlockWave] = []
var _next_wave_id: int = 1


static func create(config: WarlockWaveConfig, visual: WarlockVisualConfig) -> WarlockWaveAbility:
	var ability := WarlockWaveAbility.new()
	ability._config = config
	ability._visual = visual
	return ability


## Die Wellen in der Luft, in der Reihenfolge des Auslösens (eine Kopie).
func get_waves() -> Array[WarlockWave]:
	return _waves.duplicate()


## Das Rechteck einer Welle jetzt (Kollision und Debug-Overlay benutzen dieselbe Form).
func get_box_of(wave: WarlockWave) -> ObbShape:
	return WarlockShapes.get_wave_obb(
		wave.get_position(), wave.travel_angle_rad, wave.get_length_px(_config), _config, _visual
	)


## Ein Schritt. `boss_position` ist die Mitte des Boss in diesem Frame, `interval_divisor` teilt den
## Abstand zur nächsten Welle (die Wut, sonst 1). Gibt den Schaden an der Figur und zurück, ob eine
## Welle ausgelöst wurde.
func advance(
	delta_ms: float,
	boss_position: Vector2,
	player: CircleHitbox,
	arena_size: Vector2,
	interval_divisor: float
) -> WarlockAbilityTick:
	var did_cast := false
	_ms_until_next_wave -= delta_ms
	if _ms_until_next_wave <= 0.0:
		_ms_until_next_wave = _config.interval_s * 1000.0 / interval_divisor
		_launch(boss_position, player.center, arena_size)
		did_cast = true

	var damage := 0.0
	var traveling: Array[WarlockWave] = []
	for wave in _waves:
		wave.advance(delta_ms, _config.speed)
		if (
			not wave.has_hit_player
			and WarlockHitbox.circle_intersects_obb(player, get_box_of(wave))
		):
			wave.has_hit_player = true
			damage += _config.damage
		if not wave.is_spent():
			traveling.append(wave)
	_waves = traveling
	return WarlockAbilityTick.create(damage, did_cast)


## Eine neue Welle auf dem Boss, in Richtung der Figur; ihre Reichweite ist die Entfernung zur am
## weitesten entfernten Ecke der Arena mal `reach_percent / 100`.
func _launch(boss_position: Vector2, target: Vector2, arena_size: Vector2) -> void:
	var offset := target - boss_position
	var reach := (
		ArenaGeometry.distance_to_farthest_corner(boss_position, arena_size)
		* (_config.reach_percent / 100.0)
	)
	_waves.append(
		WarlockWave.create(
			_next_wave_id, boss_position, atan2(offset.y, offset.x), _config.start_radius, reach
		)
	)
	_next_wave_id += 1
