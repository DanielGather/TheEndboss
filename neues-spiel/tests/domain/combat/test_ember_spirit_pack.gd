extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 4.3 und 4.5, Etappe 3): die Zeit der Glutgeister. Ein
# Geist lebt seine Lebensdauer, erlischt und bildet sich nach der Neubildung neu; beim ersten Bild
# sind die Lebenszeiten versetzt. Ein Angriffstakt aller Geister zusammen ist ein Wurf.

const LIFETIME_MS: float = 12000.0
const REFORM_MS: float = 3000.0
const ATTACK_MS: float = 1200.0
const FRAME_MS: float = 100.0

var _pack: EmberSpiritPack


func before_each() -> void:
	_pack = EmberSpiritPack.new()


func _run(frames: int, count: int = 2, has_target: bool = true) -> Array[EmberSpiritPack.Step]:
	var steps: Array[EmberSpiritPack.Step] = []
	for frame in frames:
		steps.append(_pack.advance(FRAME_MS, count, LIFETIME_MS, REFORM_MS, ATTACK_MS, has_target))
	return steps


func test_all_spirits_strike_together_at_once_and_then_every_attack_interval() -> void:
	var steps := _run(25)

	var attacks: Array[int] = []
	for index in steps.size():
		if steps[index].is_attack():
			attacks.append(index)
			assert_eq(steps[index].striking, [0, 1] as Array[int])
	assert_eq(attacks, [0, 12, 24] as Array[int], "sofort, dann alle 1200 ms")


func test_the_attack_interval_keeps_its_rate_with_short_frames() -> void:
	var attacks := 0
	# 6 s nach dem ersten Angriff in 16-ms-Bildern bei 600 ms Takt: sofort und dann zehnmal, ohne
	# Rest zu verlieren (ohne Rest kämen nur neun dazu).
	for frame in 376:
		if _pack.advance(16.0, 2, LIFETIME_MS, REFORM_MS, 600.0, true).is_attack():
			attacks += 1
	assert_eq(attacks, 11)


func test_without_a_target_the_attack_waits_and_comes_at_once() -> void:
	var idle := _run(30, 2, false)
	for step in idle:
		assert_false(step.is_attack())

	assert_true(_run(1)[0].is_attack(), "der nächste Gegner wird sofort angegriffen")


func test_a_spirit_burns_out_after_its_life_and_reforms_after_the_reform_time() -> void:
	var burned_at: Dictionary[int, int] = {}
	var steps := _run(200)
	for index in steps.size():
		for spirit in steps[index].burned_out:
			if not burned_at.has(spirit):
				burned_at[spirit] = index

	# Geist 1 von 2 hat die Hälfte seiner Zeit schon hinter sich (versetzt).
	assert_eq(burned_at[1], 59, "nach 6 s")
	assert_eq(burned_at[0], 119, "nach 12 s")


func test_a_burned_out_spirit_is_gone_until_it_reforms() -> void:
	_run(120)
	assert_eq(_pack.get_alive_indices(), [1] as Array[int], "Geist 0 ist gerade erloschen")

	_run(29)
	assert_false(_pack.is_alive(0))
	_run(1)
	assert_true(_pack.is_alive(0), "3 s später wieder da")


func test_more_spirits_come_alive_and_fewer_drop_out() -> void:
	_run(1, 2)
	_run(1, 5)
	assert_eq(_pack.get_count(), 5)
	assert_eq(_pack.get_alive_indices().size(), 5)

	_run(1, 3)
	assert_eq(_pack.get_count(), 3)
