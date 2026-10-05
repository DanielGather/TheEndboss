extends WarlockBossTestCase

# Portiert aus dem Anlegen, Bewegen und Aufräumen der Geschosse, Wellen und Säulen in
# `warlock.behavior.ts` (`spawnFrostbolt`, `spawnWaterWave`, `syncHazardZoneGraphics`,
# `spawnPillarFadeOut`, TheIdle), ohne TS-Test (die Referenz hat keinen). Für alles, was der
# Domain-Zustand des Boss in der Luft hat, hält die Szene eine Ansicht: für jedes Geschoss
# (`WarlockBoltView`), jede Welle (`WarlockWaveView`), jede Säule und jedes Ausklingen
# (`WarlockPillarView`). Sie legt sie an, wenn etwas Neues in der Liste steht (ein Bild je Nummer),
# führt sie jeden Frame nach und räumt sie auf, wenn es verschwindet. Die Säulen liegen in einem
# nach y sortierten Behälter, unter dem Körper; Wellen und Geschosse liegen über ihm.


func _bolt_views(boss: WarlockBoss) -> Array[WarlockBoltView]:
	var views: Array[WarlockBoltView] = []
	for child in bolts_of(boss).get_children():
		views.append(child as WarlockBoltView)
	return views


func _wave_views(boss: WarlockBoss) -> Array[WarlockWaveView]:
	var views: Array[WarlockWaveView] = []
	for child in waves_of(boss).get_children():
		views.append(child as WarlockWaveView)
	return views


func _pillar_views(boss: WarlockBoss) -> Array[WarlockPillarView]:
	var views: Array[WarlockPillarView] = []
	for child in pillars_of(boss).get_children():
		views.append(child as WarlockPillarView)
	return views


func _sprite_of(view: WarlockPillarView) -> AnimatedSprite2D:
	return view.get_node("%Sprite") as AnimatedSprite2D


## Ein Boss in Phase 3 mit nur einer Säule, ohne Wellenschaden.
func _pillar_boss(zone_count: int = 1) -> WarlockBoss:
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.wave.damage = 0.0
	gameplay.wave.interval_s = 100000.0
	gameplay.pillars.zone_count = zone_count
	var boss := build_boss(gameplay)
	boss.take_damage(75.0)
	return boss


# --- Geschosse ---


func test_there_is_no_bolt_view_at_the_start() -> void:
	assert_eq(_bolt_views(build_boss()).size(), 0)


func test_a_bolt_gets_a_view_on_its_place() -> void:
	var boss := build_boss(WarlockBossFixture.still_gameplay_config())
	var player := player_at(Vector2(1700.0, 506.0))

	steps(boss, 10, player)

	var views := _bolt_views(boss)
	assert_eq(views.size(), 1)
	var bolt := boss.get_state().get_bolt_ability().get_bolts()[0]
	assert_eq(views[0].get_bolt_id(), bolt.id)
	assert_eq(views[0].position, bolt.position)


func test_the_view_follows_the_bolt_every_frame() -> void:
	var boss := build_boss(WarlockBossFixture.still_gameplay_config())
	var player := player_at(Vector2(1700.0, 506.0))
	steps(boss, 10, player)
	var before := _bolt_views(boss)[0].position

	step(boss, player)

	var bolt := boss.get_state().get_bolt_ability().get_bolts()[0]
	assert_eq(_bolt_views(boss)[0].position, bolt.position)
	assert_ne(_bolt_views(boss)[0].position, before)


func test_each_bolt_has_exactly_one_view() -> void:
	# Figur weit rechts außerhalb: Das erste Geschoss (Schritt 10) fliegt nach 25 Schritten noch bei
	# x = 1780, das zweite (Schritt 20) hinter ihm.
	var boss := build_boss(WarlockBossFixture.still_gameplay_config())
	var player := player_at(Vector2(5000.0, 506.0))

	steps(boss, 25, player)

	assert_eq(_bolt_views(boss).size(), boss.get_state().get_bolt_ability().get_bolts().size())
	assert_eq(_bolt_views(boss).size(), 2)


func test_the_view_of_a_bolt_that_hit_is_removed_and_freed() -> void:
	# Figur bei (960, 506): Das Geschoss trifft im Schuss-Schritt selbst und wird nie in einer Liste
	# gesehen. Mit dem zweiten Schuss (Figur unterwegs) gibt es eine Ansicht; sie verschwindet,
	# sobald das Geschoss weg ist.
	var boss := build_boss(WarlockBossFixture.still_gameplay_config())
	var far_right := player_at(Vector2(1700.0, 506.0))
	steps(boss, 10, far_right)
	var view := _bolt_views(boss)[0]

	# Die Figur steht jetzt direkt vor dem Geschoss: Es trifft im nächsten Schritt.
	var bolt_position := boss.get_state().get_bolt_ability().get_bolts()[0].position
	step(boss, player_at(bolt_position + Vector2(60.0, 0.0)))

	assert_eq(_bolt_views(boss).size(), 0)
	assert_true(view.is_queued_for_deletion())


func test_a_bolt_that_leaves_the_arena_loses_its_view() -> void:
	# Figur weit rechts: Das Geschoss fliegt mit 55 je Schritt aus der Arena (Rand bei 1830) und
	# verliert dabei seine Ansicht; mit Schuss alle 0,1 s stehen nie mehr als 18 Ansichten da.
	var gameplay := WarlockBossFixture.still_gameplay_config()
	gameplay.bolt.min_interval_s = 0.1
	gameplay.bolt.max_interval_s = 0.1
	var boss := build_boss(gameplay)
	var far_right := player_at(Vector2(5000.0, 506.0))

	steps(boss, 60, far_right)

	assert_lte(_bolt_views(boss).size(), 18)
	assert_eq(_bolt_views(boss).size(), boss.get_state().get_bolt_ability().get_bolts().size())
	for view in _bolt_views(boss):
		assert_lt(view.position.x, 1831.0, "kein Geschoss weit außerhalb der Arena")


# --- Wellen ---


func test_there_is_no_wave_view_before_phase_two() -> void:
	var boss := build_quiet_boss()

	steps(boss, 20)

	assert_eq(_wave_views(boss).size(), 0)


func test_a_wave_gets_a_view_with_its_place_angle_and_size() -> void:
	var boss := build_quiet_boss()
	boss.take_damage(30.0)
	var player := player_at(Vector2(1500.0, 506.0))

	step(boss, player)

	var views := _wave_views(boss)
	assert_eq(views.size(), 1)
	var wave := boss.get_state().get_wave_ability().get_waves()[0]
	assert_eq(views[0].position, wave.get_position())
	assert_almost_eq(views[0].rotation, wave.travel_angle_rad, 0.000001)
	var line := views[0].get_node("%Line") as Sprite2D
	assert_almost_eq(
		line.scale.y, wave.get_length_px(WarlockFixture.build_gameplay_config().wave) / 50.0, 0.0001
	)


func test_the_wave_view_grows_with_the_length_of_the_wave() -> void:
	var boss := build_quiet_boss()
	boss.take_damage(30.0)
	var player := player_at(Vector2(1500.0, 506.0))
	step(boss, player)
	var line := _wave_views(boss)[0].get_node("%Line") as Sprite2D
	var before := line.scale.y

	steps(boss, 5, player)

	assert_gt(line.scale.y, before)


func test_the_view_of_a_spent_wave_is_removed() -> void:
	# Reichweite 20 Prozent (rund 207 von 1034 bis zur weitesten Ecke), Tempo 225: Nach einem
	# Schritt (22,5) lebt die Welle noch, nach 15 Schritten (337) ist sie aufgebraucht.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.wave.reach_percent = 20.0
	gameplay.wave.interval_s = 100000.0
	var boss := build_boss(gameplay)
	boss.take_damage(30.0)
	step(boss)
	assert_eq(_wave_views(boss).size(), 1)

	steps(boss, 30)

	assert_eq(_wave_views(boss).size(), 0)


# --- Säulen ---


func test_there_is_no_pillar_view_before_phase_three() -> void:
	var boss := build_quiet_boss()
	boss.take_damage(30.0)

	steps(boss, 20)

	assert_eq(_pillar_views(boss).size(), 0)


func test_a_pillar_gets_a_view_in_its_warning() -> void:
	var boss := _pillar_boss()

	step(boss)

	var views := _pillar_views(boss)
	assert_eq(views.size(), 1)
	var zone := boss.get_state().get_pillar_ability().get_zones()[0]
	assert_eq(views[0].get_zone_id(), zone.id)
	assert_eq(views[0].position, zone.position)
	assert_eq(_sprite_of(views[0]).animation, &"pillar_warning")


func test_the_view_plays_the_damage_clip_when_the_pillar_turns_active() -> void:
	var boss := _pillar_boss()
	steps(boss, 9)
	assert_eq(_sprite_of(_pillar_views(boss)[0]).animation, &"pillar_warning")

	step(boss)

	assert_eq(_sprite_of(_pillar_views(boss)[0]).animation, &"pillar_damage")


func test_each_pillar_has_exactly_one_view() -> void:
	var boss := _pillar_boss(3)

	steps(boss, 8)

	assert_eq(_pillar_views(boss).size(), boss.get_state().get_pillar_ability().get_zones().size())
	assert_eq(_pillar_views(boss).size(), 3)


func test_an_ended_pillar_turns_into_a_fade_out_view_that_then_disappears() -> void:
	# Warnung und Aktivzeit je 0,1 s, nur eine Säule: gestellt im 1. Schritt (zu 50 ms), aktiv im
	# 2., zu Ende im 4. (das Ausklingen läuft 50 ms), vorbei im 8.
	var gameplay := WarlockBossFixture.quiet_gameplay_config()
	gameplay.wave.damage = 0.0
	gameplay.wave.interval_s = 100000.0
	gameplay.pillars.zone_count = 1
	gameplay.pillars.spawn_interval_s = 100000.0
	gameplay.pillars.warning_duration_s = 0.1
	gameplay.pillars.active_duration_s = 0.1
	var boss := build_boss(gameplay)
	boss.take_damage(75.0)
	for index in 4:
		boss.advance(50.0, far_player(), ARENA_SIZE)

	var views := _pillar_views(boss)
	assert_eq(views.size(), 1, "Warnung und Aktivzeit sind vorbei, es bleibt das Ausklingen")
	assert_eq(views[0].get_fade_out_id(), 1)
	assert_eq(_sprite_of(views[0]).animation, &"pillar_fade_out")

	for index in 4:
		boss.advance(50.0, far_player(), ARENA_SIZE)
	assert_eq(_pillar_views(boss).size(), 0)


func test_the_pillar_container_sorts_by_y() -> void:
	assert_true(pillars_of(build_boss()).y_sort_enabled)


# --- Reihenfolge der Ebenen ---


func test_the_layers_lie_pillars_body_waves_bolts_bar_overlay() -> void:
	var boss := build_boss()

	assert_lt(pillars_of(boss).get_index(), body_of(boss).get_index())
	assert_lt(body_of(boss).get_index(), waves_of(boss).get_index())
	assert_lt(waves_of(boss).get_index(), bolts_of(boss).get_index())
	assert_lt(bolts_of(boss).get_index(), bar_of(boss).get_index())
	assert_lt(bar_of(boss).get_index(), overlay_of(boss).get_index())
