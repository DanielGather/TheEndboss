extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 5.1, Etappe 3): der Weg des Kettenblitzes. Erwartete Werte aus der
# echten Config nachgerechnet: erster Treffer, jeder Sprung `jump_damage_percent` des vorigen, ein
# erneuter Einschlag `repeat_damage_percent` des ersten; jeder Treffer würfelt seinen Krit selbst.

const CONFIG_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"

var _config: ChainLightningConfig


func before_all() -> void:
	_config = load(CONFIG_PATH) as ChainLightningConfig


func _rng(seed_value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _no_crit() -> SpellCombatStats:
	return SpellCombatStats.create(0.0, 0.0, 2.0, 0.0)


func _radii(count: int) -> PackedFloat32Array:
	var radii := PackedFloat32Array()
	radii.resize(count)
	return radii


func _all_jumpable(count: int) -> Array[bool]:
	var jumpable: Array[bool] = []
	for _index in count:
		jumpable.append(true)
	return jumpable


func _indices(links: Array[ChainLightningLink]) -> Array[int]:
	var indices: Array[int] = []
	for link in links:
		indices.append(link.target_index)
	return indices


func test_it_jumps_to_the_nearest_unstruck_target_in_the_jump_radius() -> void:
	var step := _config.jump_radius_px * 0.8
	# 0 ist das erste Ziel; 2 liegt näher an 0 als 1; 4 liegt außerhalb des Umkreises von allen.
	var centers: Array[Vector2] = [
		Vector2.ZERO,
		Vector2(step, 0.0),
		Vector2(0.0, step * 0.5),
		Vector2(step * 2.0, 0.0),
		Vector2(step * 10.0, 0.0),
	]
	var links := ChainLightningPath.link_chain(
		0, centers, _radii(5), _all_jumpable(5), 10.0, _config, false, _no_crit(), _rng()
	)

	assert_eq(_indices(links), [0, 2, 1, 3] as Array[int])
	assert_eq(links.size(), 1 + _config.jump_count)


func test_each_jump_deals_its_share_of_the_previous_hit() -> void:
	var centers: Array[Vector2] = []
	for index in 6:
		centers.append(Vector2(index * 50.0, 0.0))
	var links := ChainLightningPath.link_chain(
		0, centers, _radii(6), _all_jumpable(6), 100.0, _config, false, _no_crit(), _rng()
	)

	var share := _config.jump_damage_percent / 100.0
	assert_eq(links.size(), 1 + _config.jump_count)
	for index in links.size():
		assert_almost_eq(links[index].damage_roll.damage, 100.0 * pow(share, index), 0.0001)
		assert_false(links[index].is_repeat)


func test_without_a_new_target_the_dungeon_chain_ends() -> void:
	var centers: Array[Vector2] = [Vector2.ZERO, Vector2(_config.jump_radius_px * 3.0, 0.0)]
	var links := ChainLightningPath.link_chain(
		0, centers, _radii(2), _all_jumpable(2), 10.0, _config, false, _no_crit(), _rng()
	)

	assert_eq(_indices(links), [0] as Array[int])


func test_without_a_new_target_it_strikes_the_same_target_again() -> void:
	var centers: Array[Vector2] = [Vector2.ZERO, Vector2(_config.jump_radius_px * 0.5, 0.0)]
	var links := ChainLightningPath.link_chain(
		0, centers, _radii(2), _all_jumpable(2), 100.0, _config, true, _no_crit(), _rng()
	)

	assert_eq(links.size(), 1 + _config.jump_count)
	assert_eq(_indices(links).slice(0, 2), [0, 1] as Array[int])
	var repeat_damage := 100.0 * _config.repeat_damage_percent / 100.0
	for link: ChainLightningLink in links.slice(2):
		assert_eq(link.target_index, 1, "erneut im zuletzt getroffenen Ziel")
		assert_true(link.is_repeat)
		assert_almost_eq(link.damage_roll.damage, repeat_damage, 0.0001)


func test_a_target_that_may_not_be_jumped_to_is_skipped() -> void:
	var centers: Array[Vector2] = [Vector2.ZERO, Vector2(50.0, 0.0), Vector2(100.0, 0.0)]
	var jumpable: Array[bool] = [true, false, true]
	var links := ChainLightningPath.link_chain(
		0, centers, _radii(3), jumpable, 10.0, _config, false, _no_crit(), _rng()
	)

	assert_eq(_indices(links), [0, 2] as Array[int])


func test_every_hit_rolls_its_own_crit_on_the_damage_before_crit() -> void:
	var centers: Array[Vector2] = []
	for index in 4:
		centers.append(Vector2(index * 50.0, 0.0))
	var stats := SpellCombatStats.create(0.0, 0.5, 3.0, 0.0)
	var crits := 0
	for seed_value in 20:
		var links := ChainLightningPath.link_chain(
			0, centers, _radii(4), _all_jumpable(4), 100.0, _config, false, stats, _rng(seed_value)
		)
		for index in links.size():
			var roll := links[index].damage_roll
			var base := 100.0 * pow(_config.jump_damage_percent / 100.0, index)
			assert_almost_eq(roll.damage, base * (3.0 if roll.is_crit else 1.0), 0.0001)
			crits += 1 if roll.is_crit else 0
	assert_between(crits, 1, 79, "manche Treffer kritisch, manche nicht")


func test_the_line_finds_the_front_target_it_touches() -> void:
	var centers: Array[Vector2] = [Vector2(400.0, 0.0), Vector2(200.0, 10.0), Vector2(100.0, 200.0)]
	var radii := PackedFloat32Array([20.0, 20.0, 20.0])

	var first := ChainLightningPath.find_first_on_line(
		Vector2.ZERO, Vector2.RIGHT, 1000.0, _config.aim_width_px, centers, radii
	)

	assert_eq(first, 1)


func test_the_line_misses_a_target_beside_it_and_beyond_its_length() -> void:
	var radius := 20.0
	var beside := radius + _config.aim_width_px / 2.0 + 1.0
	var centers: Array[Vector2] = [Vector2(300.0, beside), Vector2(1200.0, 0.0)]
	var radii := PackedFloat32Array([radius, radius])

	var first := ChainLightningPath.find_first_on_line(
		Vector2.ZERO, Vector2.RIGHT, 1000.0, _config.aim_width_px, centers, radii
	)

	assert_eq(first, -1)
	centers[0].y = beside - 2.0
	assert_eq(
		ChainLightningPath.find_first_on_line(
			Vector2.ZERO, Vector2.RIGHT, 1000.0, _config.aim_width_px, centers, radii
		),
		0
	)
