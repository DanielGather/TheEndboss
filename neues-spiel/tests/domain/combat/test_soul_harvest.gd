extends GutTest

# Neu, ohne Vorbild in TheIdle (PRD Boss3_Seelenhirte, Abschnitt 3.4): die Seelenernte. Teleport
# (0,4 s verschwinden, 0,6 s Bodenkreis, 0,3 s auftauchen, Entscheidung mit Daniel: Zeiten wie
# beim Strahlenkreuz), dann 3 (bzw. 4) Anker gleichmäßig auf dem Kreis mit Radius 420 um die Mitte
# und der Zauber über 24 s (bzw. 30 s). Anker: 8 Leben, Hitbox 34; 3 s ohne Treffer heilen sie sich
# voll; jeder lebende schießt alle 3,5 s einen Seelenblitz. Volle Leiste: tödlicher Schaden, danach
# beginnt der Zauber von vorn (Entscheidung mit Daniel). Fällt der letzte Anker, ist der Boss 6 s
# erschöpft, dann ist die Ernte vorbei.

const CENTER: Vector2 = Vector2(900.0, 506.5)
const ARENA_SIZE: Vector2 = SoulShepherdFixture.ARENA_SIZE
const STEP_MS: float = 100.0
const FAR_PLAYER: Vector2 = Vector2(100.0, 950.0)


func _config() -> SoulHarvestConfig:
	return SoulShepherdFixture.gameplay_config().soul_harvest


func _harvest(index: int = 0, config: SoulHarvestConfig = null) -> SoulHarvest:
	var harvest_config := config if config != null else _config()
	return SoulHarvest.create(
		harvest_config,
		index,
		harvest_config.anchor_hp,
		harvest_config.anchor_bolt,
		CENTER,
		TargetIds.new(),
		SoulShepherdFixture.seeded()
	)


func _steps(harvest: SoulHarvest, count: int, point: Vector2 = FAR_PLAYER) -> float:
	var damage := 0.0
	for step in count:
		damage += harvest.advance(STEP_MS, SoulShepherdFixture.player_at(point), ARENA_SIZE)
	return damage


func _until_channeling(harvest: SoulHarvest) -> void:
	for step in 50:
		if harvest.get_state() == SoulHarvest.State.CHANNELING:
			return
		_steps(harvest, 1)


func _living_anchors(harvest: SoulHarvest) -> Array[SoulAnchor]:
	var living: Array[SoulAnchor] = []
	for anchor in harvest.get_anchors():
		if not anchor.is_destroyed:
			living.append(anchor)
	return living


func _bolt_count(harvest: SoulHarvest) -> int:
	var count := 0
	for anchor in harvest.get_anchors():
		count += anchor.bolts.get_orbs().size()
	return count


func test_the_teleport_runs_out_marker_in_then_the_channel() -> void:
	var harvest := _harvest()
	assert_eq(harvest.get_state(), SoulHarvest.State.TELEPORT_OUT)

	_steps(harvest, 4)
	assert_eq(harvest.get_state(), SoulHarvest.State.MARKER)
	_steps(harvest, 6)
	assert_eq(harvest.get_state(), SoulHarvest.State.TELEPORT_IN)
	assert_true(harvest.consume_arrival(), "der Boss steht jetzt in der Mitte")
	assert_false(harvest.consume_arrival())
	_steps(harvest, 3)

	assert_eq(harvest.get_state(), SoulHarvest.State.CHANNELING)


func test_while_vanishing_the_boss_is_no_target_then_immune() -> void:
	var harvest := _harvest()

	assert_false(harvest.is_boss_targetable())
	_steps(harvest, 10)
	assert_true(harvest.is_boss_targetable())
	assert_true(harvest.is_boss_immune())


func test_the_anchors_appear_with_the_channel_evenly_on_the_ring() -> void:
	var harvest := _harvest()
	_steps(harvest, 12)
	assert_eq(harvest.get_anchors().size(), 0)

	_until_channeling(harvest)

	var anchors := harvest.get_anchors()
	assert_eq(anchors.size(), 3)
	var first_angle := (anchors[0].position - CENTER).angle()
	for index in anchors.size():
		var offset := anchors[index].position - CENTER
		assert_almost_eq(offset.length(), 420.0, 0.001)
		var expected := first_angle + TAU * index / 3.0
		assert_almost_eq(angle_difference(offset.angle(), expected), 0.0, 0.0001)
		assert_eq(anchors[index].hp, 8.0)


func test_the_second_harvest_has_four_anchors_and_thirty_seconds() -> void:
	var harvest := _harvest(1)
	_until_channeling(harvest)

	assert_eq(harvest.get_anchors().size(), 4)
	_steps(harvest, 150)
	assert_almost_eq(harvest.get_cast_progress(), 0.5, 0.01, "15 von 30 s")


func test_anchors_are_targets_of_kind_anchor() -> void:
	var harvest := _harvest()
	_until_channeling(harvest)

	var targets := harvest.get_targets()

	assert_eq(targets.size(), 3)
	assert_eq(targets[0].kind, CombatTarget.Kind.ANCHOR)
	assert_eq(targets[0].hitbox.radius, 34.0)


func test_an_anchor_heals_fully_after_three_seconds_without_a_hit_not_before() -> void:
	var harvest := _harvest()
	_until_channeling(harvest)
	var anchor := harvest.get_anchors()[0]

	harvest.damage_anchor(anchor.id, 5.0)
	_steps(harvest, 29)
	assert_eq(anchor.hp, 3.0)
	_steps(harvest, 1)

	assert_eq(anchor.hp, 8.0)
	assert_eq(harvest.consume_regenerated(), [anchor.id] as Array[int])


func test_a_new_hit_restarts_the_focus_time() -> void:
	var harvest := _harvest()
	_until_channeling(harvest)
	var anchor := harvest.get_anchors()[0]
	harvest.damage_anchor(anchor.id, 2.0)
	_steps(harvest, 20)

	harvest.damage_anchor(anchor.id, 2.0)
	_steps(harvest, 20)

	assert_eq(anchor.hp, 4.0)


func test_living_anchors_shoot_bolts_and_destroyed_ones_do_not() -> void:
	# Erster Blitz 3,5 s nach dem Erscheinen; ein zerstörter Anker schießt in der nächsten Runde nicht.
	var harvest := _harvest()
	_until_channeling(harvest)
	_steps(harvest, 34)
	assert_eq(_bolt_count(harvest), 0)
	_steps(harvest, 1)
	assert_eq(_bolt_count(harvest), 3)

	var destroyed := harvest.get_anchors()[0]
	harvest.damage_anchor(destroyed.id, 8.0)
	# 4 s: Sein letzter Blitz ist angekommen oder aus der Arena, die anderen haben neu geschossen.
	_steps(harvest, 40)

	assert_eq(destroyed.bolts.get_orbs().size(), 0)
	assert_eq(_living_anchors(harvest).size(), 2)
	for anchor in _living_anchors(harvest):
		assert_gt(anchor.bolts.get_orbs().size(), 0)


func test_a_bolt_hits_the_player_for_its_damage() -> void:
	var harvest := _harvest()
	_until_channeling(harvest)
	var anchor := harvest.get_anchors()[0]
	var point := anchor.position + (CENTER - anchor.position).normalized() * 100.0

	var damage := 0.0
	for step in 60:
		damage = _steps(harvest, 1, point)
		if damage > 0.0:
			break

	assert_eq(damage, 10.0)


func test_a_full_cast_is_lethal_and_then_begins_again() -> void:
	var harvest := _harvest()
	_until_channeling(harvest)

	var damage := _steps(harvest, 240, Vector2(1790.0, 10.0))

	assert_eq(damage, INF)
	_steps(harvest, 1, Vector2(1790.0, 10.0))
	assert_lt(harvest.get_cast_progress(), 0.01)
	assert_eq(harvest.get_state(), SoulHarvest.State.CHANNELING)


func test_the_last_anchor_breaks_the_cast_and_exhausts_the_boss() -> void:
	var harvest := _harvest()
	_until_channeling(harvest)

	for anchor in harvest.get_anchors():
		harvest.damage_anchor(anchor.id, 8.0)

	assert_eq(harvest.get_state(), SoulHarvest.State.EXHAUSTED)
	assert_eq(harvest.consume_destroyed().size(), 3)
	assert_eq(harvest.get_targets().size(), 0)
	assert_false(harvest.is_boss_immune())


func test_exhaustion_lasts_its_time_then_the_harvest_is_done() -> void:
	var harvest := _harvest()
	_until_channeling(harvest)
	for anchor in harvest.get_anchors():
		harvest.damage_anchor(anchor.id, 8.0)

	_steps(harvest, 59)
	assert_eq(harvest.get_state(), SoulHarvest.State.EXHAUSTED)
	_steps(harvest, 1)

	assert_eq(harvest.get_state(), SoulHarvest.State.DONE)
