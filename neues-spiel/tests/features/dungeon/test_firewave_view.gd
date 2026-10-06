extends GutTest

# Neu: die Ringe der Feuerwelle (`spawnRing`, `advanceRings` in FirewaveController.ts). Echte
# Config: Farbe 0xff6a00, Dicke 6, Ausblenden 500 ms, Deckkraft 0,8, Wachstum 0,15.

const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/firewave_view.tscn")

var _view: FirewaveView


func before_each() -> void:
	_view = SCENE.instantiate() as FirewaveView
	add_child_autofree(_view)


func _pulse() -> AreaPulse:
	var no_hits: Array[AbilityHit] = []
	return AreaPulse.create(Vector2(100.0, 200.0), 220.0, no_hits)


func test_a_pulse_shows_a_new_ring_at_full_alpha_and_size() -> void:
	_view.show_pulse(_pulse())

	assert_eq(_view.get_ring_count(), 1)
	assert_almost_eq(_view.get_ring_color(0).a, 0.8, 0.0001)
	assert_eq(_view.get_ring_scale(0), 1.0)


func test_the_ring_fades_and_grows_over_the_fade_time() -> void:
	_view.show_pulse(_pulse())
	_view.advance(250.0)

	assert_almost_eq(_view.get_ring_color(0).a, 0.4, 0.0001)
	assert_almost_eq(_view.get_ring_scale(0), 1.075, 0.0001)


func test_a_faded_ring_disappears() -> void:
	_view.show_pulse(_pulse())
	_view.advance(499.0)
	assert_eq(_view.get_ring_count(), 1)

	_view.advance(1.0)

	assert_eq(_view.get_ring_count(), 0)
