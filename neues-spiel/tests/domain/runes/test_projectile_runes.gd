extends GutTest

# Neu (PRD Kettenblitz/Pulsschlag 6, Etappe 7): die Geschoss-Runen Abpraller und Zielsuche, je Stufe
# im Dungeon (`DungeonFireballShots`) und im Boss-Kampf (`BossFireballVolley`). Die Runen stecken in
# einem Stab mit dem Feuerball (`StaffLoadout`, derselbe Weg wie im Spiel); erwartete Werte aus der
# Runen-Config nachgerechnet. Warteschleifen haben eine Obergrenze.

const FIREBALL_CONFIG_PATH: String = "res://src/config/fireball_config.tres"
const STEP_MS: float = 16.0
const MAX_STEPS: int = 2000
const AREA: Rect2 = Rect2(0.0, 0.0, 400.0, 300.0)
const MUZZLE: Vector2 = Vector2(200.0, 150.0)

var _content: GameContent
var _fireball_config: FireballConfig


func before_all() -> void:
	_content = SaveFixture.load_content()
	_fireball_config = load(FIREBALL_CONFIG_PATH) as FireballConfig


func _rune(rune_id: StringName) -> SupportRuneDef:
	return _content.runes.get_support_rune(rune_id)


func _loadout(runes: Array, skill_id: StringName = &"fireball") -> StaffLoadout:
	var staff := _content.get_item("deathknight_staff").duplicate() as StaffItemDef
	staff.staff_trait = null
	staff.support_slot_count = 3
	var supports: Dictionary[int, SocketedRune] = {}
	for slot_index in runes.size():
		supports[slot_index] = SocketedRune.create(
			StringName(runes[slot_index][0]), runes[slot_index][1]
		)
	var outcome := StaffLoadout.build(
		staff, ItemQuality.Tier.NORMAL, StaffRuneSet.create(skill_id, supports), _content
	)
	assert_true(outcome.is_ok, outcome.message)
	return outcome as StaffLoadout


func _dungeon_stats(runes: Array) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		AbilityStatsFixture.build_fireball(),
		AbilityStatsFixture.build_baseline_stats(),
		[] as Array[AbilityUpgradeEffect],
		_content.dungeon.dungeon_config.upgrade_limits,
		_loadout(runes).effects
	)


func _volley(runes: Array) -> BossFireballVolley:
	var volley := BossFireballVolley.create(_fireball_config)
	volley.boost = BossFireballBoost.from_effects(
		_loadout(runes).effects, _content.dungeon.dungeon_config.upgrade_limits
	)
	return volley


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	return rng


func test_the_projectile_runes_only_work_with_projectiles() -> void:
	for rune_id: StringName in [&"ricochet", &"seeking"]:
		assert_eq(_rune(rune_id).required_tags, AbilityTag.Tag.PROJECTILE, rune_id)
		assert_eq(_loadout([[rune_id, 1]]).get_active_runes().size(), 1, rune_id)
		var chain := _loadout([[rune_id, 1]], &"chain_lightning")
		assert_eq(chain.get_active_runes().size(), 0, rune_id)


func test_ricochet_bounces_off_the_edge_of_the_dungeon_and_loses_damage() -> void:
	for level: int in [1, 2, 3]:
		var effect := _rune(&"ricochet").get_effect(level) as RicochetEffect
		var shots := DungeonFireballShots.create(_fireball_config)
		var flights := shots.launch_shot(
			_dungeon_stats([[&"ricochet", level]]), 0.0, MUZZLE, _rng()
		)
		var flight := flights[0]
		var start_damage := flight.damage_roll.damage
		var direction := signf(flight.velocity.x)
		var bounces := 0
		var steps := 0
		while not shots.get_flights().is_empty() and steps < MAX_STEPS:
			shots.advance(STEP_MS, [] as Array[TargetCandidate], AREA.size, MUZZLE)
			steps += 1
			if signf(flight.velocity.x) != direction:
				direction = signf(flight.velocity.x)
				bounces += 1
				var factor := pow(1.0 - effect.damage_loss_percent_per_bounce / 100.0, bounces)
				assert_almost_eq(flight.damage_roll.damage, start_damage * factor, 0.0001)
				assert_true(AREA.grow(0.001).has_point(flight.position), "wieder im Bereich")

		assert_eq(effect.bounces, level)
		assert_eq(bounces, level, "Stufe %d" % level)
		assert_lt(steps, MAX_STEPS, "am Ende verschwindet er")


func test_without_ricochet_a_fireball_ends_at_the_edge() -> void:
	var shots := DungeonFireballShots.create(_fireball_config)
	var flight := shots.launch_shot(_dungeon_stats([]), 0.0, MUZZLE, _rng())[0]
	var steps := 0
	while not shots.get_flights().is_empty() and steps < MAX_STEPS:
		shots.advance(STEP_MS, [] as Array[TargetCandidate], AREA.size, MUZZLE)
		steps += 1

	assert_gt(flight.velocity.x, 0.0, "nie umgekehrt")
	assert_lt(steps, MAX_STEPS)


func test_ricochet_keeps_the_fireball_in_the_arena_until_its_last_bounce() -> void:
	for level: int in [1, 2, 3]:
		var volley := _volley([[&"ricochet", level]])
		var flight := (
			volley.launch(MUZZLE, 0.0, SpellCombatStats.create(100.0, 0.0, 2.0, 0.0), _rng())[0]
		)
		var direction := signf(flight.velocity.x)
		var bounces := 0
		var misses := 0
		var steps := 0
		while not volley.get_flights().is_empty() and steps < MAX_STEPS:
			var step := volley.advance_in(STEP_MS, AREA, [] as Array[CombatTarget])
			steps += 1
			for event in step.events:
				if event.kind == BossFireballVolleyStep.Kind.MISS:
					misses += 1
					assert_eq(bounces, level, "ein Fehlschuss erst nach dem letzten Abprall")
			if signf(flight.velocity.x) != direction:
				direction = signf(flight.velocity.x)
				bounces += 1

		assert_eq(bounces, level, "Stufe %d" % level)
		assert_eq(misses, 1)


func test_after_a_bounce_the_fireball_hits_the_boss_behind_the_player_for_less() -> void:
	var effect := _rune(&"ricochet").get_effect(1) as RicochetEffect
	var volley := _volley([[&"ricochet", 1]])
	var boss := CombatTarget.create(
		0, CircleHitbox.create(Vector2(60.0, 150.0), 20.0), CombatTarget.Kind.BOSS
	)
	var targets: Array[CombatTarget] = [boss]
	volley.launch(MUZZLE, 0.0, SpellCombatStats.create(100.0, 0.0, 2.0, 0.0), _rng())
	var hit_damage := -1.0
	var steps := 0
	while not volley.get_flights().is_empty() and steps < MAX_STEPS:
		for event in volley.advance_in(STEP_MS, AREA, targets).events:
			assert_ne(event.kind, BossFireballVolleyStep.Kind.MISS)
			if event.kind == BossFireballVolleyStep.Kind.HIT:
				hit_damage = event.damage_roll.damage
		steps += 1

	var factor := 1.0 - effect.damage_loss_percent_per_bounce / 100.0
	assert_almost_eq(hit_damage, 100.0 * factor, 0.0001)


func test_seeking_turns_toward_an_enemy_ahead_and_slows_the_fireball_in_the_dungeon() -> void:
	var base_speed := AbilityStatsFixture.build_fireball().projectile_speed_px
	for level: int in [1, 2, 3]:
		var effect := _rune(&"seeking").get_effect(level) as SeekingEffect
		var stats := _dungeon_stats([[&"seeking", level]])
		var shots := DungeonFireballShots.create(_fireball_config)
		var flight := shots.launch_shot(stats, 0.0, Vector2(500.0, 500.0), _rng())[0]
		var ahead: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2(800.0, 650.0))]

		shots.advance(100.0, ahead, Vector2(2000.0, 2000.0), Vector2(500.0, 500.0))

		var speed := base_speed * (1.0 - effect.speed_price_percent / 100.0)
		assert_almost_eq(stats.projectile_speed_px, speed, 0.0001, "Stufe %d" % level)
		assert_almost_eq(flight.velocity.length(), speed, 0.001)
		assert_almost_eq(flight.velocity.angle(), deg_to_rad(effect.turn_deg_per_s) * 0.1, 0.0001)

	var shots := DungeonFireballShots.create(_fireball_config)
	var straight := (
		shots.launch_shot(_dungeon_stats([[&"seeking", 3]]), 0.0, Vector2(500.0, 500.0), _rng())[0]
	)
	var behind: Array[TargetCandidate] = [TargetCandidate.create("b", Vector2(200.0, 650.0))]
	shots.advance(100.0, behind, Vector2(2000.0, 2000.0), Vector2(500.0, 500.0))
	assert_almost_eq(straight.velocity.angle(), 0.0, 0.0001, "kein Umkehren für ein Ziel dahinter")


func test_seeking_steers_to_the_boss_but_never_to_a_seal_in_the_arena() -> void:
	var stats := SpellCombatStats.create(100.0, 0.0, 2.0, 0.0)
	var plain_flight := _volley([]).launch(Vector2(500.0, 500.0), 0.0, stats, _rng())[0]
	var kinds: Array[CombatTarget.Kind] = [
		CombatTarget.Kind.BOSS, CombatTarget.Kind.SEAL, CombatTarget.Kind.CRYSTAL
	]
	for level: int in [1, 2, 3]:
		var effect := _rune(&"seeking").get_effect(level) as SeekingEffect
		for kind in kinds:
			var volley := _volley([[&"seeking", level]])
			var flight := volley.launch(Vector2(500.0, 500.0), 0.0, stats, _rng())[0]
			var target := CombatTarget.create(
				1, CircleHitbox.create(Vector2(900.0, 700.0), 20.0), kind
			)
			var targets: Array[CombatTarget] = [target]

			volley.advance_in(100.0, Rect2(0.0, 0.0, 2000.0, 2000.0), targets)

			var speed := plain_flight.velocity.length() * (1.0 - effect.speed_price_percent / 100.0)
			assert_almost_eq(flight.velocity.length(), speed, 0.001, "Stufe %d" % level)
			var is_seekable := kind == CombatTarget.Kind.BOSS
			var turned := deg_to_rad(effect.turn_deg_per_s) * 0.1 if is_seekable else 0.0
			var label := "Stufe %d, %s" % [level, CombatTarget.Kind.keys()[kind]]
			assert_almost_eq(flight.velocity.angle(), turned, 0.0001, label)


# Etappe 8: Wer auf ein Siegel oder einen Kristall des Archivars zielt, trifft es; die Zielsuche
# lenkt das Geschoss nicht zum Boss daneben ab. Fliegt es an ihnen vorbei, lenkt sie wie sonst.
func test_seeking_does_not_steer_away_from_an_aimed_seal_or_crystal() -> void:
	var stats := SpellCombatStats.create(100.0, 0.0, 2.0, 0.0)
	var boss := CombatTarget.create(
		0, CircleHitbox.create(Vector2(800.0, 560.0), 40.0), CombatTarget.Kind.BOSS
	)
	for kind: CombatTarget.Kind in [CombatTarget.Kind.SEAL, CombatTarget.Kind.CRYSTAL]:
		for level: int in [1, 2, 3]:
			var volley := _volley([[&"seeking", level]])
			var flight := volley.launch(Vector2(500.0, 500.0), 0.0, stats, _rng())[0]
			var aimed := CombatTarget.create(
				5, CircleHitbox.create(Vector2(900.0, 505.0), 15.0), kind
			)
			var targets: Array[CombatTarget] = [boss, aimed]

			volley.advance_in(100.0, Rect2(0.0, 0.0, 2000.0, 2000.0), targets)

			var label := "Stufe %d, %s" % [level, CombatTarget.Kind.keys()[kind]]
			assert_almost_eq(flight.velocity.angle(), 0.0, 0.0001, label)

	var passing := _volley([[&"seeking", 1]])
	var past := passing.launch(Vector2(500.0, 500.0), 0.0, stats, _rng())[0]
	var beside := CombatTarget.create(
		5, CircleHitbox.create(Vector2(900.0, 300.0), 15.0), CombatTarget.Kind.SEAL
	)
	var beside_targets: Array[CombatTarget] = [boss, beside]
	passing.advance_in(100.0, Rect2(0.0, 0.0, 2000.0, 2000.0), beside_targets)
	assert_gt(past.velocity.angle(), 0.0, "am Siegel vorbei lenkt sie zum Boss")


# Friedhof: Der Spielbereich läuft mit der Figur mit. Überholt er ein Geschoss, das nach innen oder
# quer fliegt, prallt es nicht ab (sonst kostete es je Bild einen Abprall).
func test_a_shot_overtaken_by_the_moving_play_area_does_not_bounce() -> void:
	var shots := DungeonFireballShots.create(_fireball_config)
	var flight := (
		shots.launch_shot(_dungeon_stats([[&"ricochet", 3]]), -PI / 2.0, MUZZLE, _rng())[0]
	)
	var damage := flight.damage_roll.damage

	shots.advance(
		STEP_MS, [] as Array[TargetCandidate], AREA.size, MUZZLE, Vector2(MUZZLE.x + 50.0, 0.0)
	)

	assert_eq(flight.bounces_remaining, 3)
	assert_almost_eq(flight.damage_roll.damage, damage, 0.0001)
	assert_almost_eq(flight.velocity.x, 0.0, 0.0001)


func test_the_projectile_runes_describe_their_strength() -> void:
	var texts := UpgradeStrengthTexts.new()
	assert_eq(
		_rune(&"ricochet").get_effect(2).describe_strength(texts),
		"Prallt 2-mal vom Rand ab, je Abprall −10 % Schaden"
	)
	assert_eq(
		_rune(&"seeking").get_effect(1).describe_strength(texts),
		"Lenkt 60° je s zum Ziel, −25 % Geschosstempo"
	)
