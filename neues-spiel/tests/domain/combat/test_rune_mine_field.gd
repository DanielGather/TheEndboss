extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.4 und 4.6, Etappe 4): das Minenfeld der Runenmine,
# im Dungeon und im Boss-Kampf gleich. Höchstzahl (die älteste zündet), Scharfwerden, Berührung,
# Selbstzündung nach der Zündschnur (nur Boss-Kampf) und Ketten der Kettenzündung. Zeiten aus der
# Tabelle in 4.4 (scharf nach 400 ms, Zündschnur 4 s, höchstens 6 Minen).

const ARM_MS: float = 400.0
const FUSE_MS: float = 4000.0
const TRIGGER_RADIUS: float = 22.0
const MAX_MINES: int = 6
const DAMAGE: float = 50.0


func _mine(at: Vector2) -> RuneMine:
	return RuneMine.create(at, 110.0, DamageRoll.create(DAMAGE, false))


func _bodies_at(at: Vector2, radius: float = 10.0) -> Array[CircleHitbox]:
	return [CircleHitbox.create(at, radius)] as Array[CircleHitbox]


func _chain(radius: float, bonus_percent: float) -> TrapShape:
	var trap := TrapShape.new()
	trap.chain_radius_px = radius
	trap.chain_bonus_percent = bonus_percent
	return trap


func _advance(
	field: RuneMineField,
	delta_ms: float,
	bodies: Array[CircleHitbox],
	trap: TrapShape = TrapShape.new(),
	fuse_ms: float = 0.0
) -> Array[RuneMine]:
	return field.advance(delta_ms, ARM_MS, fuse_ms, TRIGGER_RADIUS, bodies, trap)


func test_beyond_the_maximum_the_oldest_mine_goes_off() -> void:
	var field := RuneMineField.new()
	var first := _mine(Vector2.ZERO)
	assert_true(field.lay(first, MAX_MINES, TrapShape.new()).is_empty())
	for index in MAX_MINES - 1:
		assert_true(
			(
				field
				. lay(_mine(Vector2(500.0 * (index + 1), 0.0)), MAX_MINES, TrapShape.new())
				. is_empty()
			)
		)

	var detonated := field.lay(_mine(Vector2(0.0, 900.0)), MAX_MINES, TrapShape.new())

	assert_eq(detonated.size(), 1)
	assert_same(detonated[0], first, "die älteste, auch wenn sie nie berührt wurde")
	assert_eq(field.get_mines().size(), MAX_MINES)
	assert_false(field.get_mines().has(first))


func test_a_mine_goes_off_on_contact_only_once_it_is_armed() -> void:
	var field := RuneMineField.new()
	var mine := _mine(Vector2.ZERO)
	field.lay(mine, MAX_MINES, TrapShape.new())
	var touching := _bodies_at(Vector2(20.0, 0.0))

	assert_true(_advance(field, ARM_MS - 1.0, touching).is_empty(), "noch nicht scharf")
	assert_false(mine.is_armed(ARM_MS))

	var detonated := _advance(field, 1.0, touching)

	assert_eq(detonated, [mine] as Array[RuneMine])
	assert_true(field.get_mines().is_empty())


func test_contact_means_the_body_reaches_the_trigger_circle() -> void:
	var field := RuneMineField.new()
	field.lay(_mine(Vector2.ZERO), MAX_MINES, TrapShape.new())
	_advance(field, ARM_MS, [] as Array[CircleHitbox])

	var reach := TRIGGER_RADIUS + 10.0
	assert_true(_advance(field, 16.0, _bodies_at(Vector2(reach + 0.5, 0.0))).is_empty())
	assert_eq(_advance(field, 16.0, _bodies_at(Vector2(reach - 0.5, 0.0))).size(), 1)


func test_without_a_fuse_a_mine_waits_forever() -> void:
	var field := RuneMineField.new()
	field.lay(_mine(Vector2.ZERO), MAX_MINES, TrapShape.new())

	for frame in 100:
		assert_true(_advance(field, 1000.0, [] as Array[CircleHitbox]).is_empty())

	assert_eq(field.get_mines().size(), 1, "im Dungeon zündet nur Berührung")


func test_in_the_arena_a_mine_goes_off_by_itself_after_its_fuse() -> void:
	var field := RuneMineField.new()
	var mine := _mine(Vector2.ZERO)
	field.lay(mine, MAX_MINES, TrapShape.new())
	var nobody: Array[CircleHitbox] = []

	assert_true(_advance(field, FUSE_MS - 1.0, nobody, TrapShape.new(), FUSE_MS).is_empty())
	assert_eq(_advance(field, 1.0, nobody, TrapShape.new(), FUSE_MS), [mine] as Array[RuneMine])


func test_without_the_chain_fuse_only_the_touched_mine_goes_off() -> void:
	var field := RuneMineField.new()
	field.lay(_mine(Vector2.ZERO), MAX_MINES, TrapShape.new())
	field.lay(_mine(Vector2(60.0, 0.0)), MAX_MINES, TrapShape.new())
	_advance(field, ARM_MS, [] as Array[CircleHitbox])

	var detonated := _advance(field, 16.0, _bodies_at(Vector2(-25.0, 0.0)))

	assert_eq(detonated.size(), 1)
	assert_eq(field.get_mines().size(), 1)


func test_a_chain_fuse_sets_off_every_mine_in_reach_armed_or_not_and_they_pass_it_on() -> void:
	var trap := _chain(150.0, 10.0)
	var field := RuneMineField.new()
	var first := _mine(Vector2.ZERO)
	var second := _mine(Vector2(140.0, 0.0))
	var third := _mine(Vector2(280.0, 0.0))
	var far := _mine(Vector2(500.0, 0.0))
	field.lay(first, MAX_MINES, trap)
	field.lay(second, MAX_MINES, trap)
	field.lay(far, MAX_MINES, trap)
	_advance(field, ARM_MS, [] as Array[CircleHitbox], trap)
	field.lay(third, MAX_MINES, trap)

	var detonated := _advance(field, 0.0, _bodies_at(Vector2(-25.0, 0.0)), trap)

	assert_eq(detonated, [first, second, third] as Array[RuneMine])
	assert_false(third.is_armed(ARM_MS), "auch eine Mine, die noch nicht scharf ist")
	assert_eq(field.get_mines(), [far] as Array[RuneMine])
	assert_false(first.is_chained)
	assert_true(second.is_chained)
	assert_true(third.is_chained)
	assert_almost_eq(first.get_damage(trap), DAMAGE, 0.0001)
	assert_almost_eq(second.get_damage(trap), DAMAGE * 1.1, 0.0001)


func test_the_oldest_mine_over_the_maximum_starts_a_chain_but_spares_the_new_one() -> void:
	var trap := _chain(150.0, 10.0)
	var field := RuneMineField.new()
	var oldest := _mine(Vector2.ZERO)
	var neighbour := _mine(Vector2(100.0, 0.0))
	field.lay(oldest, 2, trap)
	field.lay(neighbour, 2, trap)
	var fresh := _mine(Vector2(50.0, 0.0))

	var detonated := field.lay(fresh, 2, trap)

	assert_eq(detonated, [oldest, neighbour] as Array[RuneMine], "die Kette unter den liegenden")
	assert_eq(field.get_mines(), [fresh] as Array[RuneMine], "die neue liegt still daneben")
