extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 13a): die Optik der Frostlanzen-Formen im Dungeon.
# Eiswände und Eisringe des Gletschers stehen, solange die Domain sie hält, und zerspringen beim
# Schmelzen in Scherben; Kristalle der Frostsaat liegen, wo sie liegen; Frostkern und Frostkaskade
# platzen als Kältewelle; die Reifbahn zieht eine Reifspur hinter der Lanze. Die Lanzen des
# Eisspeer-Fächers fliegen im Bogen und laufen im Ziel zusammen.

const LANCE_PATH: String = "res://src/config/dungeon/frost_lance_config.tres"
const SCENE: PackedScene = preload("res://src/features/dungeon/abilities/dungeon_fireball.tscn")
const ORIGIN: Vector2 = Vector2(300, 500)
const WORLD: Vector2 = Vector2(4000.0, 4000.0)
const FRAME_MS: float = 16.0
const MAX_FRAMES: int = 400

var _lance: FrostLanceConfig
var _weapon: DungeonFireball
var _spell: FrostLanceStartSpell
var _rng: RandomNumberGenerator


func before_all() -> void:
	_lance = load(LANCE_PATH) as FrostLanceConfig


func before_each() -> void:
	_weapon = SCENE.instantiate() as DungeonFireball
	add_child_autofree(_weapon)
	_weapon.is_muted = true
	_spell = FrostLanceStartSpell.create(_weapon.get_shots(), _lance)
	_rng = RandomNumberGenerator.new()
	_rng.seed = 3


func _stats(talents: Array[AbilityUpgradeEffect]) -> EffectiveAbilityStats:
	var character := AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0)
	var stats := AbilityStats.compute(
		_lance, character, [] as Array[AbilityUpgradeEffect], null, talents
	)
	return _spell.adapt(stats, 1.0)


func _row(count: int) -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in count:
		enemies.append(
			TargetCandidate.create(str(index + 1), ORIGIN + Vector2(150 + 60 * index, 0), 16.0)
		)
	return enemies


## Wirft und lässt laufen, bis keine Lanze mehr fliegt.
func _throw(stats: EffectiveAbilityStats, enemies: Array[TargetCandidate]) -> void:
	_weapon.launch_shot(stats, 0.0, ORIGIN, _rng, 150.0)
	for _frame in MAX_FRAMES:
		_weapon.advance(FRAME_MS, enemies, WORLD)
		if _weapon.get_shots().get_flights().is_empty():
			break


func test_a_glacier_wall_stands_and_breaks_into_shards_when_it_melts() -> void:
	var glacier := GlacierEffect.new()
	var enemies := _row(3)
	_throw(_stats([glacier] as Array[AbilityUpgradeEffect]), enemies)

	var view := _weapon.get_lance_view()
	assert_not_null(view)
	assert_eq(view.get_wall_count(), 1)
	assert_eq(view.get_ring_count(), 0)

	for _frame in int(ceil(glacier.duration_ms / FRAME_MS)) + 3:
		_weapon.advance(FRAME_MS, enemies, WORLD)
	assert_eq(view.get_wall_count(), 0, "geschmolzen")
	assert_gt(view.get_shard_count(), 0, "zersprungen")


func test_an_ice_prison_shows_a_ring_instead_of_a_wall() -> void:
	var prison := IcePrisonEffect.new()
	_throw(_stats([GlacierEffect.new(), prison] as Array[AbilityUpgradeEffect]), _row(3))

	var view := _weapon.get_lance_view()
	assert_eq(view.get_ring_count(), 1)
	assert_eq(view.get_wall_count(), 0)


func test_the_frost_core_bursts_as_a_wave_of_cold() -> void:
	var core := FrostCoreEffect.new()
	core.radius_px = 110.0
	_throw(_stats([core] as Array[AbilityUpgradeEffect]), _row(2))

	assert_eq(_weapon.get_lance_view().get_flash_count(), 1)


func test_frost_seed_crystals_lie_where_the_domain_keeps_them() -> void:
	var seed := FrostSeedEffect.new()
	var talents := (
		AbilityEffectTally.from_effects([seed] as Array[AbilityUpgradeEffect]).lance_talents
	)
	var mark := FrostLanceMark.create(talents, true)
	var ground := _weapon.get_shots().lance_ground
	ground.add_crystal(ORIGIN, mark, "x")
	ground.add_crystal(ORIGIN + Vector2(50, 0), mark, "y")

	_weapon.advance(FRAME_MS, [] as Array[TargetCandidate], WORLD)

	assert_eq(_weapon.get_lance_view().get_crystal_count(), 2)


func test_frost_path_draws_a_rime_trail_behind_the_lance() -> void:
	var path := FrostPathEffect.new()
	_weapon.launch_shot(_stats([path] as Array[AbilityUpgradeEffect]), 0.0, ORIGIN, _rng, 150.0)
	for _frame in 5:
		_weapon.advance(FRAME_MS, [] as Array[TargetCandidate], WORLD)

	assert_eq(_weapon.get_lance_view().get_trail_count(), 1)


func test_without_frost_path_there_is_no_trail() -> void:
	_weapon.launch_shot(_stats([] as Array[AbilityUpgradeEffect]), 0.0, ORIGIN, _rng, 150.0)
	for _frame in 5:
		_weapon.advance(FRAME_MS, [] as Array[TargetCandidate], WORLD)

	assert_eq(_weapon.get_lance_view().get_trail_count(), 0)


## Die äußeren Lanzen des Fächers fliegen auf halbem Weg zum Ziel zu beiden Seiten versetzt, die
## mittlere gerade; am Ziel liegen alle wieder auf der Bahn.
func test_fan_lances_fly_in_an_arc_and_meet_at_the_target() -> void:
	var fan := LanceFanEffect.new()
	var reach := 200.0
	_weapon.launch_shot(_stats([fan] as Array[AbilityUpgradeEffect]), 0.0, ORIGIN, _rng, reach)
	var halfway: Dictionary[float, float] = {}
	var at_target: Dictionary[float, float] = {}
	for _frame in MAX_FRAMES:
		_weapon.advance(FRAME_MS, [] as Array[TargetCandidate], WORLD)
		for projectile in _weapon.get_projectiles():
			var side := projectile.flight.lance.fan_side
			var gap := projectile.position.y - projectile.flight.position.y
			if not halfway.has(side) and projectile.flight.traveled_px >= reach / 2.0:
				halfway[side] = gap
			if not at_target.has(side) and projectile.flight.traveled_px >= reach:
				at_target[side] = gap
		if at_target.size() >= 3:
			break

	assert_eq(at_target.size(), 3)
	assert_almost_eq(halfway[0.0], 0.0, 0.01)
	assert_lt(halfway[-1.0], -3.0)
	assert_gt(halfway[1.0], 3.0)
	assert_lt(absf(halfway[1.0]), _lance.look.fan_arc_px + 0.01)
	for side: float in at_target:
		assert_almost_eq(at_target[side], 0.0, 1.0, "am Ziel auf der Bahn")
