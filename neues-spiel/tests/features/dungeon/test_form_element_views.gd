extends GutTest

# Neu (PRD Karten, Builds und Entwicklungen 11, Etappe A5): Mit Blitz zeigen die Ansichten der
# Formen die Farben des `FormElementLook` (die Feuer-Config bleibt unverändert), die Gewitterwolke
# hat keinen Meteorschweif, und mit `null` sind sie wieder Feuer. Die Zeichnung mit Entladungen
# läuft ohne Fehler.
# Neu (Etappe B3): Mit dem Frost-Look zeichnen alle vier Ansichten Eis (Zacken, Reif, Hagel,
# Scherben, Kristalle im Krater) ohne Fehler, auch wenn die Scherben bis auf null schrumpfen; der
# Hagel hat einen Schweif wie der Meteor.

const CLOAK_SCENE: PackedScene = preload(
	"res://src/features/dungeon/abilities/flame_cloak_view.tscn"
)
const WAVE_SCENE: PackedScene = preload("res://src/features/dungeon/abilities/firewave_view.tscn")
const SHOWER_SCENE: PackedScene = preload(
	"res://src/features/dungeon/abilities/meteor_shower_view.tscn"
)
const STORM_SCENE: PackedScene = preload("res://src/features/dungeon/abilities/firestorm_view.tscn")
const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"

var _look: FormElementLook
var _frost: FormElementLook


func before_each() -> void:
	var abilities := load(ABILITIES_PATH) as DungeonAbilitiesConfig
	_look = abilities.get_form_variant(Element.Kind.LIGHTNING).look
	_frost = abilities.get_form_variant(Element.Kind.FROST).look


func test_the_static_field_has_the_lightning_colors_and_the_cloak_config_stays() -> void:
	var view := CLOAK_SCENE.instantiate() as FlameCloakView
	add_child_autofree(view)
	var fire_fill := view.get_fill_color()

	view.use_look(_look)
	view.show_aura(Vector2(10.0, 20.0), 200.0, 16.0)
	view.show_explosions([Vector2(30.0, 20.0)] as Array[Vector2], 60.0)
	await get_tree().process_frame

	assert_eq(view.get_fill_color(), Color(_look.cloak_color, _look.cloak_alpha))
	assert_eq(view.config.color, Color("ff7a2a"), "die Feuer-Config bleibt")
	view.use_look(null)
	assert_eq(view.get_fill_color(), fire_fill)


func test_the_thunder_wave_has_the_lightning_color() -> void:
	var view := WAVE_SCENE.instantiate() as FirewaveView
	add_child_autofree(view)
	view.use_look(_look)
	var no_hits: Array[AbilityHit] = []

	view.show_pulse(AreaPulse.create(Vector2(100.0, 200.0), 220.0, no_hits))
	view.advance(50.0)
	await get_tree().process_frame

	assert_eq(Color(view.get_ring_color(0), 1.0), Color(_look.wave_color, 1.0))


func test_the_storm_cloud_strikes_without_a_meteor_trail() -> void:
	var view := SHOWER_SCENE.instantiate() as MeteorShowerView
	add_child_autofree(view)
	view.use_look(_look)
	var warning := HazardZone.create_warning(1, Vector2(300.0, 300.0), 120.0, 1500.0, 200.0)

	view.show_zones([warning] as Array[HazardZone])
	var falling := HazardZone.tick_all([warning] as Array[HazardZone], 1450.0)
	view.show_zones(falling)
	await get_tree().process_frame
	assert_eq(view.get_falling_count(), 1)
	view.show_zones(HazardZone.tick_all(falling, 100.0))
	await get_tree().process_frame
	assert_eq(view.get_impact_count(), 1)

	assert_eq(view.get_trail_count(), 0, "eine Wolke hat keinen Schweif")
	assert_eq(Color(view.get_zone_color(warning), 1.0), Color(_look.shower_warning_color, 1.0))


func test_the_thunderstorm_draws_with_lightning_visuals() -> void:
	var view := STORM_SCENE.instantiate() as FirestormView
	add_child_autofree(view)
	view.use_look(_look)

	view.show_storm(Vector2.ZERO, 180.0, 1.0, 16.0, true)
	await get_tree().process_frame

	assert_true(view.is_flash_visible())
	assert_eq(view.get_drawn_radius(), 180.0)


func test_the_ice_cloak_and_the_ice_storm_draw_ice() -> void:
	var cloak := CLOAK_SCENE.instantiate() as FlameCloakView
	add_child_autofree(cloak)
	var storm := STORM_SCENE.instantiate() as FirestormView
	add_child_autofree(storm)

	cloak.use_look(_frost)
	cloak.show_aura(Vector2(10.0, 20.0), 200.0, 16.0)
	storm.use_look(_frost)
	storm.show_storm(Vector2.ZERO, 180.0, 1.0, 16.0, true)
	for _frame in 3:
		await get_tree().process_frame

	assert_eq(cloak.get_fill_color(), Color(_frost.cloak_color, _frost.cloak_alpha))
	assert_eq(storm.get_drawn_radius(), 180.0)


func test_the_ice_wave_draws_its_spike_ring() -> void:
	var view := WAVE_SCENE.instantiate() as FirewaveView
	add_child_autofree(view)
	view.use_look(_frost)

	view.show_pulse(AreaPulse.create(Vector2(100.0, 200.0), 220.0, [] as Array[AbilityHit]))
	view.advance(50.0)
	await get_tree().process_frame
	assert_eq(Color(view.get_ring_color(0), 1.0), Color(_frost.wave_color, 1.0))
	for step in 4:
		view.advance(50.0)
		await get_tree().process_frame

	assert_eq(view.get_ring_count(), 1, "der Ring mit Eisdornen läuft noch")


func test_hail_falls_with_a_trail_shatters_and_leaves_a_frost_crater() -> void:
	var view := SHOWER_SCENE.instantiate() as MeteorShowerView
	add_child_autofree(view)
	view.use_look(_frost)
	var warning := HazardZone.create_warning(1, Vector2(300.0, 300.0), 120.0, 1500.0, 200.0)
	var field := EmberPuddleField.new()
	field.spawn_sized(Vector2(300, 300), 80.0, 50.0, FirePuddleParams.new(), Element.Kind.FROST)

	view.show_zones([warning] as Array[HazardZone])
	var falling := HazardZone.tick_all([warning] as Array[HazardZone], 1450.0)
	view.show_zones(falling)
	await get_tree().process_frame
	assert_eq(view.get_trail_count(), 1, "Hagel hat einen Schweif")
	view.show_zones(HazardZone.tick_all(falling, 100.0))
	view.show_lava(field.get_puddles())
	assert_eq(view.get_impact_count(), 1)
	for step in 8:
		view.advance_effects(0.02)
		await get_tree().process_frame

	assert_eq(view.get_lava_count(), 1)


func test_shards_that_shrink_to_nothing_draw_nothing() -> void:
	var canvas := Node2D.new()
	add_child_autofree(canvas)
	canvas.draw.connect(
		func() -> void:
			for progress: float in [0.0, 0.5, 0.999, 1.0]:
				IceCrystalDrawing.draw_shatter(canvas, Vector2.ZERO, 60.0, progress, _frost)
			IceCrystalDrawing.draw_spike(
				canvas, Vector2.ZERO, Vector2.RIGHT, 0.001, 0.001, _frost, 1.0
			)
	)
	canvas.queue_redraw()
	await get_tree().process_frame

	assert_true(is_instance_valid(canvas))
