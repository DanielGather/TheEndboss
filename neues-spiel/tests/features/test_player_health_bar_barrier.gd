extends GutTest
## Die Barriere an Leiste und Figur (PRD Barriere 4.3, Etappe 2): ein eigener Balken mit Symbol und
## Zahl über der Lebensleiste, die Hülle um die Figur (Welle beim Treffer, Scherben beim Brechen,
## Aufbauen von unten), das HUD des Dungeons. Ohne Barriere bleibt alles unsichtbar.

const BAR_SCENE: PackedScene = preload("res://src/features/boss_arena/player_health_bar.tscn")
const PLAYER_SCENE: PackedScene = preload("res://src/features/player/player_character.tscn")
const COMBAT_CONFIG_PATH: String = "res://src/config/player_combat_config.tres"

var _bar: PlayerHealthBar = null
var _player: PlayerCharacter = null
var _vitals: PlayerVitals = null


func before_each() -> void:
	var combat := load(COMBAT_CONFIG_PATH) as PlayerCombatConfig
	_player = PLAYER_SCENE.instantiate() as PlayerCharacter
	add_child_autofree(_player)
	_bar = BAR_SCENE.instantiate() as PlayerHealthBar
	add_child_autofree(_bar)
	_bar.setup(combat.boss_fight_health_bar)
	_vitals = PlayerVitals.create(100.0, combat.barrier)
	_player.position = Vector2(300.0, 200.0)


func test_the_bar_follows_the_figure_and_shows_the_life() -> void:
	_bar.follow(_player, _vitals)

	assert_eq(_bar.position, _player.position)
	assert_eq(_bar.get_value_text(), "100 / 100")
	assert_almost_eq(_bar.get_fraction(), 1.0, 0.0001)


func test_without_barrier_strip_and_shell_stay_hidden() -> void:
	_bar.follow(_player, _vitals)

	assert_false(_bar.get_barrier_strip().visible)
	assert_false(_player.get_barrier_shell().visible)


func test_the_strip_shows_symbol_and_own_number_above_the_life_bar() -> void:
	_vitals.set_maximums(100.0, 20.0)
	_vitals.take_damage(5.5)

	_bar.follow(_player, _vitals)

	var strip := _bar.get_barrier_strip()
	assert_true(strip.visible)
	assert_eq(strip.get_value_text(), Stats.get_definition(Stats.StatKey.BARRIER).icon + " 15")
	assert_almost_eq(strip.get_fraction(), 14.5 / 20.0, 0.0001)
	assert_lt(strip.get_bar_rect().end.y, _bar.get_bar_rect().position.y, "über der Lebensleiste")
	assert_eq(strip.get_bar_rect().size.x, _bar.get_bar_rect().size.x, "so breit wie sie")


func test_the_strip_draws_its_number_only_where_the_life_bar_does() -> void:
	var combat := load(COMBAT_CONFIG_PATH) as PlayerCombatConfig
	_vitals.set_maximums(100.0, 20.0)
	_bar.follow(_player, _vitals)
	assert_true(_bar.get_barrier_strip().shows_value(), "Boss-Kampf: Zahl im Balken")
	var dungeon_bar := BAR_SCENE.instantiate() as PlayerHealthBar
	add_child_autofree(dungeon_bar)
	dungeon_bar.setup(combat.health_bar)

	dungeon_bar.follow(_player, _vitals)

	assert_false(dungeon_bar.get_barrier_strip().shows_value(), "Dungeon: Zahl im HUD")
	assert_almost_eq(
		dungeon_bar.get_barrier_strip().get_bar_rect().size.y,
		combat.health_bar.height * combat.barrier.look.strip_height_share,
		0.0001
	)


func test_the_strip_has_a_diamond_tip_and_a_shimmer_shader() -> void:
	_vitals.set_maximums(100.0, 20.0)
	_bar.follow(_player, _vitals)

	var strip := _bar.get_barrier_strip()
	var tip := strip.get_fill_polygon()
	assert_eq(tip.size(), 5, "Rechteck mit Spitze")
	assert_gt(tip[2].x, strip.get_bar_rect().position.x + 1.0)
	assert_true(strip.material is ShaderMaterial)


func test_the_shell_follows_the_fill() -> void:
	_vitals.set_maximums(100.0, 20.0)
	_bar.follow(_player, _vitals)
	var shell := _player.get_barrier_shell()
	var full_alpha := shell.get_line_alpha()
	_vitals.take_damage(15.0)

	_bar.follow(_player, _vitals)

	assert_true(shell.visible)
	assert_lt(shell.get_line_alpha(), full_alpha, "schwächer bei wenig Barriere")


func test_a_hit_on_the_barrier_starts_a_wave() -> void:
	_vitals.set_maximums(100.0, 20.0)
	_bar.follow(_player, _vitals)
	_vitals.take_damage(5.0)

	_bar.follow(_player, _vitals)

	assert_true(_player.get_barrier_shell().is_waving())
	assert_false(_player.get_barrier_shell().is_breaking())


func test_breaking_it_scatters_shards_and_it_rebuilds_from_below() -> void:
	_vitals.set_maximums(100.0, 20.0)
	_bar.follow(_player, _vitals)
	_vitals.take_damage(30.0)

	_bar.follow(_player, _vitals)

	var shell := _player.get_barrier_shell()
	assert_true(shell.is_breaking())
	assert_eq(shell.get_shard_count(), 12)
	_vitals.tick(4000.0 + 1000.0)
	_bar.follow(_player, _vitals)
	assert_true(shell.is_rebuilding())
	assert_almost_eq(shell.get_built_share(), 0.25, 0.0001, "ein Viertel von unten aufgebaut")


func test_the_break_ends_after_its_duration() -> void:
	_vitals.set_maximums(100.0, 20.0)
	_bar.follow(_player, _vitals)
	_vitals.take_damage(30.0)
	_bar.follow(_player, _vitals)
	var shell := _player.get_barrier_shell()

	for frame in 60:
		if not shell.is_breaking():
			break
		shell.advance(0.05)

	assert_false(shell.is_breaking())


func test_reduced_flashing_dims_the_flash_of_the_break() -> void:
	var look := (load(COMBAT_CONFIG_PATH) as PlayerCombatConfig).barrier.look
	var shell := _player.get_barrier_shell()

	assert_almost_eq(shell.get_flash_factor_for(true, look), look.reduced_flash_factor, 0.0001)
	assert_almost_eq(shell.get_flash_factor_for(false, look), 1.0, 0.0001)


func test_the_strip_reports_changes_for_the_hud_only_when_they_change() -> void:
	_vitals.set_maximums(100.0, 20.0)
	watch_signals(_bar)

	_bar.follow(_player, _vitals)
	_bar.follow(_player, _vitals)
	_vitals.take_damage(4.0)
	_bar.follow(_player, _vitals)

	assert_signal_emit_count(_bar, "barrier_changed", 2)
	assert_signal_emitted_with_parameters(_bar, "barrier_changed", [16.0, 20.0])


func test_death_hides_strip_and_shell() -> void:
	_vitals.set_maximums(100.0, 20.0)
	_bar.follow(_player, _vitals)
	_vitals.take_lethal_damage()

	_bar.follow(_player, _vitals)

	assert_false(_bar.get_barrier_strip().visible)
	assert_false(_player.get_barrier_shell().visible)
