class_name FrostShatterFx
extends Node2D
## Das Zersplittern der Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.10, Etappe 5), im Dungeon
## (`DungeonEnemies`, wenn ein eingefrorener Gegner zersplittert) und im Boss-Kampf
## (`BossArenaConditions`, am spröden Ziel): Scherben fliegen bis an den Rand des Zersplitterns,
## ein Frostring breitet sich aus, die Mitte blitzt hell auf, ein kurzes Licht. Kurz nach dem Beginn
## dehnt der Effekt seine eigene Zeit (Zeitlupe des Bildes, nicht des Spiels); „Animationen
## reduzieren“ lässt die Zeitlupe weg, „Blitzen verringern“ dämpft Aufblitzen und Licht. Höchstens
## `max_shatters` gleichzeitig, ein weiteres fällt weg. Jedes gezeigte spielt seinen Ton. Die Zeit
## läuft über `_process` (pausiert mit dem Spiel). Nur Darstellung.

var _look: FrostLanceLook = null
var _shatters: Array[Shatter] = []
var _light: PointLight2D = null
var _light_left_ms: float = 0.0


## Ein laufendes Zersplittern.
class Shatter:
	extends RefCounted
	var center: Vector2
	var radius: float
	## Zeit des Effekts (läuft in der Zeitlupe langsamer) und schon verbrauchte Zeitlupe (echt).
	var effect_ms: float = 0.0
	var slow_used_ms: float = 0.0
	## Drehung des Scherbenkranzes, damit nicht jedes Zersplittern gleich aussieht.
	var turn: float = 0.0


static func create(look: FrostLanceLook) -> FrostShatterFx:
	var fx := FrostShatterFx.new()
	fx.name = "FrostShatterFx"
	fx._look = look
	fx.material = FireballEffectView.additive_material()
	fx._light = StartSpellFx.build_light(1.0, look.ring_color)
	fx.add_child(fx._light)
	return fx


## Zeigt ein Zersplittern um `center` bis `radius`. `false`, wenn schon `max_shatters` laufen.
func play(center: Vector2, radius: float) -> bool:
	if _shatters.size() >= _look.max_shatters:
		return false
	var shatter := Shatter.new()
	shatter.center = center
	shatter.radius = radius
	shatter.turn = fposmod(center.x * 0.37 + center.y * 0.61, TAU)
	_shatters.append(shatter)
	AudioService.play(SoundEvent.Id.FROST_LANCE_SHATTER)
	var energy := _look.light_energy * _get_flash_factor()
	if energy > 0.0:
		_light.position = center
		_light.texture_scale = radius * 2.0 / StartSpellFx.GLOW_TEXTURE_SIZE_PX
		_light.energy = energy
		_light.enabled = true
		_light_left_ms = _look.light_ms
	queue_redraw()
	return true


func get_active_count() -> int:
	return _shatters.size()


## Wie weit das Zersplittern `index` in seiner eigenen Zeit ist (0 bis 1).
func get_progress(index: int) -> float:
	return clampf(_shatters[index].effect_ms / _look.shatter_duration_ms, 0.0, 1.0)


func is_lit() -> bool:
	return _light.enabled


## Lässt alles um `delta_s` Sekunden echter Zeit altern.
func advance(delta_s: float) -> void:
	if _shatters.is_empty() and not _light.enabled:
		return
	var delta_ms := delta_s * 1000.0
	var allows_slow := not InterfaceService.is_motion_reduced()
	var running: Array[Shatter] = []
	for shatter in _shatters:
		var slow_ms := 0.0
		if allows_slow and shatter.effect_ms >= _look.slow_start_ms:
			slow_ms = clampf(_look.slow_duration_ms - shatter.slow_used_ms, 0.0, delta_ms)
		shatter.slow_used_ms += slow_ms
		shatter.effect_ms += slow_ms * _look.slow_factor + (delta_ms - slow_ms)
		if shatter.effect_ms < _look.shatter_duration_ms:
			running.append(shatter)
	_shatters = running
	_light_left_ms -= delta_ms
	if _light.enabled and _light_left_ms <= 0.0:
		_light.enabled = false
	queue_redraw()


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var flash_factor := _get_flash_factor()
	for shatter in _shatters:
		var share := shatter.effect_ms / _look.shatter_duration_ms
		var fade := 1.0 - share
		var reach := 1.0 - pow(1.0 - share, 3.0)
		var flash := _look.glint_color
		flash.a = _look.flash_alpha * flash_factor * fade * fade * fade
		StartSpellFx.draw_glow(
			self, shatter.center, shatter.radius * _look.flash_radius_share * (0.6 + share), flash
		)
		var ring := _look.ring_color
		ring.a *= fade
		draw_arc(
			shatter.center, shatter.radius * reach, 0.0, TAU, 40, ring, maxf(1.0, 6.0 * fade), true
		)
		_draw_shards(shatter, reach, fade)


## Die Scherben: schmale Dreiecke, die mit der Spitze nach außen fliegen und sich dabei drehen.
func _draw_shards(shatter: Shatter, reach: float, fade: float) -> void:
	var color := _look.shard_color
	color.a *= fade
	var count := _look.shard_count
	for index in count:
		var angle := shatter.turn + TAU * index / count + sin(index * 2.3) * 0.25
		var distance := shatter.radius * reach * (0.75 + 0.25 * absf(sin(index * 1.7)))
		var direction := Vector2.from_angle(angle + reach * (0.6 if index % 2 == 0 else -0.6))
		var head := shatter.center + Vector2.from_angle(angle) * distance
		var length := _look.shard_length_px * (0.6 + 0.4 * absf(cos(index * 0.9)))
		var side := direction.orthogonal() * length * 0.22
		draw_colored_polygon(
			PackedVector2Array([head + direction * length * 0.5, head + side, head - side]), color
		)


func _get_flash_factor() -> float:
	var content := GameState.game_content
	return ElementFireballLooks.get_flash_factor(
		content.element_config if content != null else null
	)
