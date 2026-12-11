extends DungeonWorldTestCase

# Neu (PRD Karten, Builds und Entwicklungen 9.5, Etappe A6): Die Verschmelzungen des Start-Zaubers
# in der echten Welt, über den `DungeonSpellcaster`: Mit Glutring wirft jede Welle Feuerbälle, mit
# der Gewitterkrone wirft jeder Takt des Mantels, der jemanden trifft, einen Kettenblitz. Ohne die
# Verschmelzung kommt nichts davon.

const STAFF: String = "staff-spell-fusions"
const MAX_FRAMES: int = 600


func before_each() -> void:
	super.before_each()
	without_waves()


func _start_with_chain_lightning() -> void:
	_start_with(AbilityHit.SOURCE_CHAIN_LIGHTNING)


func _start_with(source: StringName) -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_sets: Dictionary[String, StaffRuneSet] = {
		STAFF: StaffRuneSet.create(source, no_supports)
	}
	start_game_with(
		save.with_meta_progression(
			save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
		)
	)


func _choose(world: DungeonWorld, option_id: String) -> void:
	world._apply_chosen_option(world._content.abilities.get_upgrade(option_id))


func _tough_enemy(world: DungeonWorld, offset: Vector2) -> void:
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + offset)
	enemy.hp = 1000000.0


## Die meisten Feuerbälle der Träger, die in einem Bild gleichzeitig fliegen.
func _most_carrier_fireballs(world: DungeonWorld) -> int:
	var most := 0
	for _frame in MAX_FRAMES:
		world.run_frame(FRAME_S)
		var carriers := world._fireball.get_shots().get_flights().filter(
			func(flight: FireballFlight) -> bool: return flight.is_carrier
		)
		most = maxi(most, carriers.size())
	return most


## Die meisten Kettenblitze der Träger, die nach einem Bild auf ihren Wurf warten.
func _most_carrier_strikes(world: DungeonWorld) -> int:
	var most := 0
	for _frame in MAX_FRAMES:
		world.run_frame(FRAME_S)
		var carriers := world._caster._pending_strikes.filter(
			func(strike: DungeonSpellcaster.PendingStrike) -> bool: return strike.is_carrier
		)
		most = maxi(most, carriers.size())
	return most


func test_the_ember_ring_throws_fireballs_with_every_wave() -> void:
	var world := build_world()
	_choose(world, "fire_wave")
	_choose(world, "fireball_ember_ring")
	_tough_enemy(world, Vector2(60.0, 0.0))

	var ring := world._content.abilities.get_upgrade("fireball_ember_ring")
	var count: int = (ring.effect as SpellFusionEffect).count
	assert_gte(_most_carrier_fireballs(world), count, "eine Welle wirft den ganzen Ring")


func test_without_the_ember_ring_the_wave_throws_nothing() -> void:
	var world := build_world()
	_choose(world, "fire_wave")
	_tough_enemy(world, Vector2(60.0, 0.0))

	assert_eq(_most_carrier_fireballs(world), 0)


func test_the_thunder_crown_strikes_with_every_cloak_tick() -> void:
	_start_with_chain_lightning()
	var world := build_world()
	_choose(world, "flame_cloak")
	_choose(world, "chain_thunder_crown")
	_tough_enemy(world, Vector2(40.0, 0.0))

	assert_gte(_most_carrier_strikes(world), 1, "ein Takt, der trifft, wirft einen Kettenblitz")


func test_without_the_thunder_crown_the_cloak_throws_nothing() -> void:
	_start_with_chain_lightning()
	var world := build_world()
	_choose(world, "flame_cloak")
	_tough_enemy(world, Vector2(40.0, 0.0))

	assert_eq(_most_carrier_strikes(world), 0)


# --- Etappe B4: Verschmelzungen der übrigen Start-Zauber -------------------------------------


func test_the_shock_front_sends_carrier_pulses_after_own_pulses() -> void:
	_start_with(AbilityHit.SOURCE_PULSE)
	var world := build_world()
	_choose(world, "fire_wave")
	_choose(world, "pulse_shock_front")
	_tough_enemy(world, Vector2(60.0, 0.0))

	assert_gte(_most_carrier_strikes(world), 1, "jeder eigene Puls schickt einen voraus")


func test_without_the_shock_front_the_pulse_sends_nothing_ahead() -> void:
	_start_with(AbilityHit.SOURCE_PULSE)
	var world := build_world()
	_choose(world, "fire_wave")
	_tough_enemy(world, Vector2(60.0, 0.0))

	assert_eq(_most_carrier_strikes(world), 0)


func test_the_mine_wave_lays_mines_with_every_wave() -> void:
	_start_with(AbilityHit.SOURCE_RUNE_MINE)
	var world := build_world()
	_choose(world, "fire_wave")
	_choose(world, "mine_wave")
	_tough_enemy(world, Vector2(60.0, 0.0))

	assert_gte(_most_carrier_strikes(world), 1, "die Welle legt Minen")


# --- Bilder der Sonnenkorona und der Feuerdrachen ------------------------------------------------


## Die meisten Strahlen bzw. Feuergeister der `SpellFusionView` unter `parent` in einem Bild.
func _most_shown(world: DungeonWorld, parent: Node, is_drake: bool) -> int:
	var most := 0
	for _frame in MAX_FRAMES:
		world.run_frame(FRAME_S)
		var view := parent.get_node_or_null(SpellFusionView.NODE_NAME) as SpellFusionView
		if view == null:
			continue
		most = maxi(most, view.get_drake_count() if is_drake else view.get_ray_count())
	return most


func test_the_sun_corona_shows_rays_with_every_cloak_tick() -> void:
	_start_with(AbilityHit.SOURCE_EMBER_BEAM)
	var world := build_world()
	_choose(world, "flame_cloak")
	_choose(world, "beam_sun_corona")
	_tough_enemy(world, Vector2(40.0, 0.0))

	assert_gte(_most_shown(world, world._caster._beam_view, false), 1, "ein Strahl je Getroffenem")


func test_without_the_sun_corona_the_cloak_shows_no_rays() -> void:
	_start_with(AbilityHit.SOURCE_EMBER_BEAM)
	var world := build_world()
	_choose(world, "flame_cloak")
	_tough_enemy(world, Vector2(40.0, 0.0))

	assert_eq(_most_shown(world, world._caster._beam_view, false), 0)


func test_the_fire_drakes_rise_from_every_meteor_impact() -> void:
	_start_with(AbilityHit.SOURCE_EMBER_SPIRITS)
	var world := build_world()
	_choose(world, "unlock_meteor_shower")
	_choose(world, "spirits_fire_drakes")
	_tough_enemy(world, Vector2(80.0, 0.0))

	assert_gte(_most_shown(world, world._caster._spirits_view, true), 1, "ein Geist je Einschlag")
