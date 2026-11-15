extends GutTest

# Neu (PRD Schmiede-Kunstwerke 3, Runde 3, 15.11.2026): Feuernova im Lauf. Echte Werte: jeder 30.
# Kill, Welle bis Radius 300 in 0,5 s, 200 % des Treffer-Schadens des Feuerballs.

const POOL_PATH: String = "res://src/config/crafting/forge_artwork_effect_pool.tres"

var _nova_def: FireNovaEffectDef


func before_all() -> void:
	var pool := load(POOL_PATH) as ArtworkEffectPool
	_nova_def = pool.get_effect("fire_nova") as FireNovaEffectDef


func _target(target_id: String, position: Vector2, radius: float = 10.0) -> TargetCandidate:
	return TargetCandidate.create(target_id, position, radius)


# Feuernova


func test_the_real_nova_config_is_valid() -> void:
	assert_not_null(_nova_def)
	assert_eq(_nova_def.validate(), [] as Array[String])
	assert_eq(_nova_def.kills_per_nova, 30)
	assert_eq(_nova_def.max_radius, 300.0)
	assert_eq(_nova_def.damage_percent, 200.0)


func test_the_thirtieth_kill_starts_a_nova_at_the_player() -> void:
	var nova := FireNova.create(_nova_def)

	assert_false(nova.on_kills(29, Vector2.ZERO), "29 Kills reichen nicht")
	assert_false(nova.is_active())
	assert_true(nova.on_kills(1, Vector2(50.0, 60.0)), "der 30.")
	assert_true(nova.is_active())
	assert_eq(nova.get_center(), Vector2(50.0, 60.0))


func test_the_count_carries_over_to_the_next_nova() -> void:
	var nova := FireNova.create(_nova_def)

	assert_true(nova.on_kills(35, Vector2.ZERO), "30 erreicht, 5 bleiben")
	assert_false(nova.on_kills(24, Vector2.ZERO), "29")
	assert_true(nova.on_kills(1, Vector2.ZERO), "wieder 30")


func test_no_kills_start_nothing() -> void:
	var nova := FireNova.create(_nova_def)

	assert_false(nova.on_kills(0, Vector2.ZERO))
	assert_eq(nova.advance(100.0, [_target("a", Vector2.ZERO)]), [] as Array[String])


func test_the_wave_grows_and_hits_each_target_once() -> void:
	var nova := FireNova.create(_nova_def)
	var targets: Array[TargetCandidate] = [
		_target("near", Vector2(100.0, 0.0)),
		_target("far", Vector2(250.0, 0.0)),
		_target("out", Vector2(400.0, 0.0)),
	]
	nova.on_kills(30, Vector2.ZERO)

	assert_eq(nova.advance(250.0, targets), ["near"] as Array[String], "Radius 150")
	assert_eq(nova.advance(100.0, targets), [] as Array[String], "Radius 210, near schon getroffen")
	assert_eq(nova.advance(150.0, targets), ["far"] as Array[String], "Radius 300")
	assert_false(nova.is_active(), "nach 0,5 s vorbei")
	assert_eq(nova.advance(100.0, targets), [] as Array[String])


func test_the_nova_description_names_its_numbers() -> void:
	var text := _nova_def.describe()

	assert_string_contains(text, "30.")
	assert_string_contains(text, "200 %")
	assert_string_contains(text, "300")
