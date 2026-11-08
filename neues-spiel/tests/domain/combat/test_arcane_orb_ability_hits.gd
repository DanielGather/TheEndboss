extends GutTest

# Zur Arkankugel (PRD Warlock-Mechaniken, Abschnitt 10) gibt es keine Referenz in TheIdle: alle
# Tests sind neu, die Erwartung von Hand gerechnet. Treffer, Ende der Kugel an Reichweite und
# Arenarand. Der Boss steht bei (900, 506), die Figur hat Radius 18, Schritte zu 100 ms, Abklingzeit
# 1 s: Die Kugel wird im 10. Schritt abgeschossen und fliegt in diesem Schritt schon 38 (380 pro
# Sekunde).

const BOSS: Vector2 = Vector2(900.0, 506.0)
const ARENA: Vector2 = Vector2(1800.0, 1013.0)
const STEP_MS: float = 100.0

var _config: WarlockArcaneOrbConfig


func before_each() -> void:
	_config = WarlockArcaneOrbConfig.new()
	_config.cooldown_s = 1.0


func _player(x: float, y: float = 506.0) -> CircleHitbox:
	return CircleHitbox.create(Vector2(x, y), 18.0)


func _step(
	ability: ArcaneOrbAbility, player: CircleHitbox, boss_position: Vector2 = BOSS
) -> WarlockAbilityTick:
	return ability.advance(STEP_MS, boss_position, player, ARENA, 1.0, 0.0, true, true)


## Schritte bis zum Abschuss (9 ohne Kugel) und der Schritt des Abschusses; gibt dessen Schaden
## zurück.
func _fire(ability: ArcaneOrbAbility, player: CircleHitbox, boss_position: Vector2 = BOSS) -> float:
	for step in 9:
		_step(ability, player, boss_position)
	return _step(ability, player, boss_position).damage_to_player


func test_an_orb_that_reaches_the_player_deals_its_damage_and_is_removed() -> void:
	# Figur bei x = 1100, Radius 18, Kugelradius 14: Treffer bei einem Abstand bis 32, also ab x =
	# 1068. Nach dem Abschuss bei 938 und je 38 pro Schritt: 976, 1014, 1052 (Abstand 48), 1090.
	var ability := ArcaneOrbAbility.create(_config)
	var player := _player(1100.0)
	var damage := _fire(ability, player)
	assert_eq(damage, 0.0)

	for step in 3:
		damage += _step(ability, player).damage_to_player
	assert_eq(damage, 0.0, "bei 1052 ist die Kugel noch 48 entfernt")
	assert_eq(ability.get_orbs().size(), 1)

	damage += _step(ability, player).damage_to_player

	assert_eq(damage, 15.0)
	assert_eq(ability.get_orbs().size(), 0, "Kein Durchschlag")


func test_the_damage_comes_from_the_config() -> void:
	_config.damage = 33.0
	var ability := ArcaneOrbAbility.create(_config)
	var player := _player(1100.0)
	_fire(ability, player)

	var damage := 0.0
	for step in 5:
		damage += _step(ability, player).damage_to_player

	assert_eq(damage, 33.0)


func test_the_hit_radius_of_the_orb_comes_from_the_config() -> void:
	# Mit Radius 30 trifft die Kugel schon ab Abstand 48: bei 1052 im dritten Schritt nach Abschuss.
	_config.hitbox_radius_px = 30.0
	var ability := ArcaneOrbAbility.create(_config)
	var player := _player(1100.0)
	_fire(ability, player)
	_step(ability, player)
	_step(ability, player)

	var damage := _step(ability, player).damage_to_player

	assert_eq(damage, 15.0)


func test_an_orb_that_passes_beside_the_player_does_no_damage() -> void:
	# Figur 100 neben der Flugbahn: Kugel und Figur kommen sich nie näher als 100.
	var ability := ArcaneOrbAbility.create(_config)
	_fire(ability, _player(1100.0))
	var damage := 0.0

	for step in 8:
		damage += _step(ability, _player(1100.0, 606.0)).damage_to_player

	assert_eq(damage, 0.0)


func test_a_hit_reports_its_position_once() -> void:
	var ability := ArcaneOrbAbility.create(_config)
	var player := _player(1100.0)
	_fire(ability, player)
	for step in 4:
		_step(ability, player)

	var hits := ability.consume_hit_positions()

	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0].x, 1090.0, 0.001)
	assert_eq(ability.consume_hit_positions().size(), 0)


func test_a_shot_reports_its_origin_once() -> void:
	var ability := ArcaneOrbAbility.create(_config)
	_fire(ability, _player(1100.0))

	assert_eq(ability.consume_shot_origins(), [BOSS] as Array[Vector2])
	assert_eq(ability.consume_shot_origins().size(), 0)


func test_an_orb_is_removed_after_its_maximum_range() -> void:
	# Reichweite 100: Der Abschuss-Schritt fliegt 38, der nächste 76 (noch da), der übernächste 114
	# (weg). Die Figur steht weit weg.
	_config.max_range_px = 100.0
	var ability := ArcaneOrbAbility.create(_config)
	var player := _player(1700.0, 900.0)
	_fire(ability, player)
	assert_eq(ability.get_orbs().size(), 1)

	_step(ability, player)
	assert_eq(ability.get_orbs().size(), 1, "76")
	_step(ability, player)

	assert_eq(ability.get_orbs().size(), 0)


func test_an_orb_leaves_the_arena_beyond_the_margin() -> void:
	# Boss bei (20, 506), Figur außerhalb links bei (-100, 506): Die Kugel fliegt nach links. Nach dem
	# Abschuss steht sie bei -18 (noch im Rand von 30, Abstand zur Figur 82), dann bei -56 (draußen).
	var ability := ArcaneOrbAbility.create(_config)
	var boss_position := Vector2(20.0, 506.0)
	var player := _player(-100.0)
	_fire(ability, player, boss_position)
	assert_eq(ability.get_orbs().size(), 1, "-18")

	_step(ability, player, boss_position)

	assert_eq(ability.get_orbs().size(), 0, "-56")
