class_name ElementHighlightPool
extends Node2D
## Der Pool der Höhepunkte (PRD Elemente und Zustände 6.5, Etappe 7a): Flammenzunge (Feuer),
## Zerspringen (Frost) und Blitzeinschlag (Blitz) als vorgebaute `ElementHighlight`, die immer
## wieder verwendet werden. Obergrenzen aus der `ElementConfig`: je Element höchstens
## `max_highlights_per_element` gleichzeitig (ein weiterer fällt weg, statt einen laufenden
## abzubrechen), Lichter aller Elemente zusammen höchstens `max_highlight_lights`, und bei mehr als
## `particle_enemy_limit` Gegnern (`set_crowd_size`) keine Partikel. „Blitzen verringern“ dämpft
## Lichtblitz und Licht auf `reduced_flash_factor`. Jeder gezeigte Höhepunkt spielt seinen Ton.

var _config: ElementConfig = null
var _highlights: Array[ElementHighlight] = []
var _crowd_size: int = 0


static func create(config: ElementConfig) -> ElementHighlightPool:
	var pool := ElementHighlightPool.new()
	pool.name = "ElementHighlights"
	pool._config = config
	return pool


## Wie viele Gegner gerade im Bild sind (für die Grenze der Partikel).
func set_crowd_size(count: int) -> void:
	_crowd_size = count


## Spielt den Höhepunkt dieses Elements am Ziel `to` (die Flammenzunge kommt von `from`).
## `is_small`: halb so groß, ohne Licht und ohne Ton (Splitter aus dem spröden Boss). Gibt ihn
## zurück, oder `null`, wenn das Element keinen hat oder die Obergrenze erreicht ist.
func play(
	element: Element.Kind, from: Vector2, to: Vector2, is_small: bool = false
) -> ElementHighlight:
	var element_def := _config.get_element(element) if _config != null else null
	if element_def == null or element_def.look == null:
		return null
	var highlight := _take_free(element, element_def.look)
	if highlight == null:
		return null
	var look := element_def.look
	var with_light := (
		not is_small
		and look.highlight_light_energy > 0.0
		and get_lit_count() < _config.max_highlight_lights
	)
	var with_particles := _crowd_size <= _config.particle_enemy_limit
	highlight.play(
		from,
		to,
		ElementFireballLooks.get_flash_factor(_config),
		with_particles,
		with_light,
		0.5 if is_small else 1.0
	)
	if not is_small:
		_play_sound(element)
	return highlight


## Wie viele Höhepunkte dieses Elements gerade laufen.
func get_active_count(element: Element.Kind) -> int:
	var count := 0
	for highlight in _highlights:
		if highlight.is_active() and highlight.get_element() == element:
			count += 1
	return count


## Wie viele laufende Höhepunkte gerade ein Licht haben.
func get_lit_count() -> int:
	var count := 0
	for highlight in _highlights:
		if highlight.has_light():
			count += 1
	return count


## Ein freier Höhepunkt dieses Elements; unter der Obergrenze ein neuer, sonst `null`.
func _take_free(element: Element.Kind, look: ElementLook) -> ElementHighlight:
	var count := 0
	for highlight in _highlights:
		if highlight.get_element() != element:
			continue
		if not highlight.is_active():
			return highlight
		count += 1
	if count >= _config.max_highlights_per_element:
		return null
	var new_highlight := ElementHighlight.create(element, look)
	add_child(new_highlight)
	_highlights.append(new_highlight)
	return new_highlight


func _play_sound(element: Element.Kind) -> void:
	match element:
		Element.Kind.FIRE:
			AudioService.play(SoundEvent.Id.BURN_SPREAD)
		Element.Kind.FROST:
			AudioService.play(SoundEvent.Id.FREEZE_SHATTER)
		Element.Kind.LIGHTNING:
			AudioService.play(SoundEvent.Id.SHOCK_STRIKE)
