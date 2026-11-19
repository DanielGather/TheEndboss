class_name DungeonMagnets
extends Node2D
## Der Magnet im Dungeon (PRD_Magnet_Pickup 2.3 und 3): Er hält den Takt (`MagnetSpawnTimer`) und
## die Magnete (`MagnetField`) eines Laufs und zeigt sie. Je Magnet ein Bild (wie ein Item, Abgleich
## über die Nummer wie `ItemDropsView`) und darunter ein additiv pulsierender Leuchtkreis unter den
## Gegnern; beim Aufheben ein Ring von der Figur aus (`MagnetPulseRing`) und ein Text über ihr.
## Entscheiden tut die Domain. Die Welt ruft `advance` nur im laufenden Lauf, vor dem Schritt von
## Orbs und Drops (nicht beim Tod der Figur, nicht in der Pause; im Endlos-Modus läuft der Takt
## weiter). Der Spawnpunkt kommt aus einem eigenen Zufall, damit der Magnet die Würfe des Laufs
## nicht verschiebt (wie die Elites).

## Darstellungsdetail, kein Spielwert: Kantenlänge des Verlaufsbilds des Leuchtkreises in Pixeln;
## sein Radius kommt über die Skalierung aus `glow_radius_px`.
const GLOW_TEXTURE_SIZE_PX: int = 64

## Wie weit über der Figur der Text beim Aufheben erscheint (wie die Zahlen der Figur).
@export var damage_number_config: DamageNumberConfig
## Ebene des Leuchtkreises: unter den Gegnern (Fuß-y), über Boden und Leichen.
@export var glow_z_index: int = -400
## Ebene des Rings: über allem in der Welt außer den Zahlen.
@export var ring_z_index: int = 3150

var _config: MagnetPickupConfig = null
var _world_size: Vector2 = Vector2.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _orbs: ExpOrbField = null
var _drops: ItemDropField = null
var _numbers: DungeonDamageNumbers = null
var _glow_texture: GradientTexture2D = null
var _timer: MagnetSpawnTimer = MagnetSpawnTimer.new()
var _field: MagnetField = MagnetField.new()
var _player_position: Vector2 = Vector2.ZERO
var _time_ms: float = 0.0
var _displays: Dictionary[int, Sprite2D] = {}
var _glows: Dictionary[int, Sprite2D] = {}
var _rings: Array[MagnetPulseRing] = []


## Die Werte und Felder des Laufs; `rng_seed` sät den eigenen Zufall der Spawnpunkte.
func setup(
	config: MagnetPickupConfig,
	world_size: Vector2,
	rng_seed: int,
	orbs: ExpOrbField,
	drops: ItemDropField,
	numbers: DungeonDamageNumbers
) -> void:
	_config = config
	_world_size = world_size
	_rng.seed = rng_seed
	_orbs = orbs
	_drops = drops
	_numbers = numbers
	_glow_texture = _build_glow_texture(config.glow_color)


## Ein Schritt im laufenden Lauf, vor Orbs und Drops: Ist ein Magnet fällig, erscheint er; hat die
## Figur einen erreicht, zieht er die Beute an, und Ring und Text erscheinen.
func advance(
	delta_ms: float, elapsed_s: float, player_position: Vector2, pickup_radius_factor: float
) -> void:
	_player_position = player_position
	_time_ms += delta_ms
	_advance_rings(delta_ms)
	if _timer.advance(elapsed_s, _field.get_magnets().size(), _config):
		_spawn()
	var picked_up := _field.advance(
		delta_ms, player_position, _config, pickup_radius_factor, _orbs, _drops
	)
	if picked_up > 0:
		_show_feedback()
	_sync()


## Dev-Panel: sofort ein Magnet an einem Spawnpunkt (Abstand zur letzten Stelle der Figur).
func spawn_now() -> void:
	_spawn()
	_sync()


## Dev-Panel: sofort die Wirkung eines aufgehobenen Magneten, mit Ring und Text.
func pull_now() -> void:
	_field.trigger(_config, _orbs, _drops)
	_show_feedback()


func get_field() -> MagnetField:
	return _field


## Das Bild des Magneten mit dieser Nummer, oder `null`.
func get_display(magnet_id: int) -> Sprite2D:
	return _displays.get(magnet_id)


## Der Leuchtkreis des Magneten mit dieser Nummer, oder `null`.
func get_glow(magnet_id: int) -> Sprite2D:
	return _glows.get(magnet_id)


func get_rings() -> Array[MagnetPulseRing]:
	return _rings


## Stärke des Leuchtkreises zur Zeit `time_ms`: ein Sinus mit `glow_pulse_period_ms` zwischen
## `glow_pulse_min_strength` und 1.
static func get_glow_strength(time_ms: float, config: MagnetPickupConfig) -> float:
	var wave := (sin(time_ms / config.glow_pulse_period_ms * TAU) + 1.0) / 2.0
	return lerpf(config.glow_pulse_min_strength, 1.0, wave)


func _spawn() -> void:
	var spawn_point := MagnetSpawnPoint.pick(_player_position, _world_size, _config, _rng)
	_field.spawn(spawn_point, _config, _rng)


func _show_feedback() -> void:
	var ring := MagnetPulseRing.new()
	ring.position = _player_position
	ring.z_as_relative = false
	ring.z_index = ring_z_index
	ring.setup(_config)
	add_child(ring)
	_rings.append(ring)
	var text_offset := Vector2(0.0, damage_number_config.player_number_offset_y_px)
	_numbers.show_hint(_player_position - text_offset, _config.collect_text)


func _advance_rings(delta_ms: float) -> void:
	var running: Array[MagnetPulseRing] = []
	for ring in _rings:
		if ring.advance(delta_ms):
			remove_child(ring)
			ring.queue_free()
		else:
			running.append(ring)
	_rings = running


## Bilder und Leuchtkreise nach den Magneten des Felds: neue anlegen, Lage, Größe und Puls
## nachführen, aufgehobene und abgelaufene entfernen.
func _sync() -> void:
	var glow_alpha := get_glow_strength(_time_ms, _config)
	var seen: Dictionary[int, bool] = {}
	for magnet in _field.get_magnets():
		seen[magnet.id] = true
		if not _displays.has(magnet.id):
			_create_display(magnet.id)
		var magnet_position := magnet.pickup.get_display_position()
		var scale_factor := magnet.pickup.get_scale_factor(_player_position, _config.motion)
		_displays[magnet.id].position = magnet_position
		_displays[magnet.id].scale = Vector2.ONE * _config.sprite_scale * scale_factor
		_glows[magnet.id].position = magnet_position
		_glows[magnet.id].modulate.a = glow_alpha
	for magnet_id: int in _displays.keys():
		if seen.has(magnet_id):
			continue
		for node: Sprite2D in [_displays[magnet_id], _glows[magnet_id]]:
			remove_child(node)
			node.queue_free()
		_displays.erase(magnet_id)
		_glows.erase(magnet_id)


func _create_display(magnet_id: int) -> void:
	var glow := Sprite2D.new()
	glow.texture = _glow_texture
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.material = CanvasItemMaterial.new()
	(glow.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.scale = Vector2.ONE * _config.glow_radius_px / (GLOW_TEXTURE_SIZE_PX / 2.0)
	glow.z_as_relative = false
	glow.z_index = glow_z_index
	add_child(glow)
	_glows[magnet_id] = glow
	var sprite := Sprite2D.new()
	sprite.texture = _config.texture
	add_child(sprite)
	_displays[magnet_id] = sprite


## Ein weicher, runder Verlauf von `color` in der Mitte zu durchsichtig am Rand.
static func _build_glow_texture(color: Color) -> GradientTexture2D:
	var clear := color
	clear.a = 0.0
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, clear)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = GLOW_TEXTURE_SIZE_PX
	texture.height = GLOW_TEXTURE_SIZE_PX
	return texture
