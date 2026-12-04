extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.2, Etappe 2): der Glutstrahl im Boss-Kampf. Er brennt von
# der Stabspitze zur Maus, trifft das erste Ziel auf der Strecke im Takt (mit der
# Abklingzeitverringerung kürzer), heizt auf, und Loslassen setzt zurück. Je Wurf ist nur der erste
# Takt ein Treffer für Boss-Mechaniken. Werte aus der echten Config.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_beam_config.tres"
const FRAME_MS: float = 16.0
const ORIGIN: Vector2 = Vector2(100, 500)
const ATTACK: float = 100.0

var _config: EmberBeamConfig
var _spell: EmberBeamArenaSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberBeamConfig


func before_each() -> void:
	_spell = _create()
	_rng = RandomNumberGenerator.new()
	_rng.seed = 3


func _create(effects: Array[AbilityUpgradeEffect] = []) -> EmberBeamArenaSpell:
	var boost := BossFireballBoost.from_effects(effects, null, 0.0, Element.Kind.FIRE)
	return EmberBeamArenaSpell.create(_config, boost)


func _stats(reduction: float = 0.0) -> SpellCombatStats:
	return SpellCombatStats.create(ATTACK, 0.0, 2.0, reduction)


func _target(id: int, center: Vector2, kind: CombatTarget.Kind) -> CombatTarget:
	return CombatTarget.create(id, CircleHitbox.create(center, 40.0), kind)


func _burn(
	frames: int, targets: Array[CombatTarget], aim: Vector2, reduction: float = 0.0
) -> Array[SpellImpact]:
	var impacts: Array[SpellImpact] = []
	for frame in frames:
		impacts.append_array(
			_spell.channel(FRAME_MS, ORIGIN, aim, targets, _stats(reduction), _rng)
		)
	return impacts


func test_it_hits_the_first_target_on_the_line_to_the_mouse() -> void:
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(400, 0), CombatTarget.Kind.BOSS),
		_target(2, ORIGIN + Vector2(200, 0), CombatTarget.Kind.ADD),
	]

	var impacts := _spell.channel(
		FRAME_MS, ORIGIN, ORIGIN + Vector2(500, 0), targets, _stats(), _rng
	)

	assert_eq(impacts.size(), 1)
	assert_eq(impacts[0].target_index, 1, "das Add davor")
	assert_almost_eq(impacts[0].damage_roll.damage, ATTACK * _config.base_damage_factor, 0.0001)
	assert_eq(impacts[0].position, ORIGIN + Vector2(160, 0), "auf dem Rand zur Stabspitze")
	assert_almost_eq(_spell.get_move_speed_factor(), 0.8, 0.0001)


func test_a_target_beyond_the_length_of_the_beam_is_not_hit() -> void:
	var far := _config.arena_range_px + 200.0
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(far, 0), CombatTarget.Kind.BOSS)
	]

	var impacts := _spell.channel(
		FRAME_MS, ORIGIN, ORIGIN + Vector2(far, 0), targets, _stats(), _rng
	)

	assert_eq(impacts.size(), 0)
	assert_false(_spell.is_burning())
	assert_eq(_spell.get_move_speed_factor(), 1.0)
	assert_eq(_spell.get_beam_ends().size(), 1, "der Strahl ist bis zu seinem Ende zu sehen")


func test_it_heats_up_and_letting_go_resets() -> void:
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(300, 0), CombatTarget.Kind.BOSS)
	]
	var aim := ORIGIN + Vector2(300, 0)
	var impacts := _burn(70, targets, aim)
	var tick := ATTACK * _config.base_damage_factor
	assert_almost_eq(impacts[impacts.size() - 1].damage_roll.damage, tick * 1.2, 0.0001)

	_spell.stop()
	var again := _burn(1, targets, aim)

	assert_almost_eq(again[0].damage_roll.damage, tick, 0.0001)


func test_cooldown_reduction_shortens_the_tick() -> void:
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(300, 0), CombatTarget.Kind.BOSS)
	]
	var aim := ORIGIN + Vector2(300, 0)
	var normal := _burn(188, targets, aim).size()
	_spell.stop()

	var faster := _burn(188, targets, aim, 0.2).size()

	assert_almost_eq(_spell.get_cooldown_duration_ms(0.2), 120.0, 0.001)
	assert_eq(normal, 1 + int(floor(187 * FRAME_MS / 150.0)))
	assert_eq(faster, 1 + int(floor(187 * FRAME_MS / 120.0)))


func test_only_the_first_tick_of_each_cast_counts_as_a_hit() -> void:
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(300, 0), CombatTarget.Kind.BOSS)
	]

	var impacts := _burn(125, targets, ORIGIN + Vector2(300, 0))

	var hits := 0
	for impact in impacts:
		hits += 0 if impact.is_repeat else 1
	assert_eq(hits, 2, "zwei Würfe in knapp 2 s")
	assert_false(impacts[0].is_repeat)
	assert_eq(_spell.take_started_casts(), 2)


func test_in_the_cage_the_beam_hits_the_wall() -> void:
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(300, 0), CombatTarget.Kind.BOSS),
		CombatTarget.create(9, CircleHitbox.create(ORIGIN, 80.0), CombatTarget.Kind.CAGE),
	]

	var impacts := _spell.channel(
		FRAME_MS, ORIGIN, ORIGIN + Vector2(300, 0), targets, _stats(), _rng
	)

	assert_eq(impacts.size(), 1)
	assert_eq(impacts[0].target_index, 1)
	assert_almost_eq(impacts[0].position.x, ORIGIN.x + 80.0, 0.001)


# Streulicht spaltet nie auf Käfig, Siegel und Kristalle.
func test_the_split_rune_never_reaches_seals() -> void:
	var split := SplitBeamEffect.new()
	split.extra_targets = 2
	split.damage_percent = 40.0
	_spell = _create([split] as Array[AbilityUpgradeEffect])
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(300, 0), CombatTarget.Kind.BOSS),
		_target(2, ORIGIN + Vector2(300, 100), CombatTarget.Kind.SEAL),
		_target(3, ORIGIN + Vector2(300, -150), CombatTarget.Kind.ADD),
	]

	var impacts := _spell.channel(
		FRAME_MS, ORIGIN, ORIGIN + Vector2(300, 0), targets, _stats(), _rng
	)

	assert_eq(impacts.size(), 2)
	assert_eq(impacts[1].target_index, 2, "das Add")
	assert_true(impacts[1].is_repeat)
	assert_almost_eq(
		impacts[1].damage_roll.damage, ATTACK * _config.base_damage_factor * 0.4, 0.0001
	)


# Bündelung kürzt den Strahl im Boss-Kampf um ein Fünftel.
func test_the_focus_rune_shortens_the_beam() -> void:
	var focus := BeamFocusEffect.new()
	focus.heat_speed_percent = 30.0
	focus.range_price_percent = 20.0
	_spell = _create([focus] as Array[AbilityUpgradeEffect])

	assert_almost_eq(_spell.get_range(), _config.arena_range_px * 0.8, 0.001)


# Nachbesserung 2: Die Takte, die nicht zählen, tragen das Merkmal auch am Wurf, damit Kunstwerke
# (Krit-Glut, Schmelzpunkt) und Zusatzboni verderbter Runen sie überspringen; die Seelenernte zählt
# nur die Takte, die zählen.
func test_the_uncounted_ticks_are_minor_rolls() -> void:
	var targets: Array[CombatTarget] = [
		_target(1, ORIGIN + Vector2(300, 0), CombatTarget.Kind.BOSS)
	]

	var impacts := _burn(125, targets, ORIGIN + Vector2(300, 0))

	for impact in impacts:
		assert_eq(impact.damage_roll.is_minor_tick, impact.is_repeat)
	assert_false(impacts[0].damage_roll.is_minor_tick)
	assert_true(impacts[1].damage_roll.is_minor_tick)
