extends DungeonWorldTestCase

# Neu (PRD Talentbäume der Zauber 4, Etappe 1): Kills zählen für den Zauber, dessen Treffer getötet
# hat, ein Brand-Kill für den Zauber, der entzündet hat, ein Kill des gebundenen Zaubers für dessen
# eigenen Baum. Die Talente eines Zaubers wirken im Dungeon auch, wenn er gebunden ist; im
# Boss-Kampf nicht (PRD Abschnitt 0).

const STAFF: String = "staff-trees"
const BOUND_CONFIG_PATH: String = "res://src/config/runes/bound_spell_config.tres"
const MAX_FRAMES: int = 300
const FRAME_MS: float = 16.0

var _bound_config: BoundSpellConfig
var _world: DungeonWorld = null


func before_all() -> void:
	super.before_all()
	_bound_config = load(BOUND_CONFIG_PATH) as BoundSpellConfig


func before_each() -> void:
	super.before_each()
	without_waves()


## Ein Boss-Stab mit `main` als Hauptzauber und `bound` im Bindungsplatz hinter dem Krit-Auslöser,
## dazu der Fortschritt der Talentbäume `mastery`.
func _start_with(
	main: StringName,
	bound: StringName,
	mastery: Dictionary[StringName, AbilityMasteryProgress] = {}
) -> void:
	var staff := GridItemEntry.create(STAFF, "warlock_staff", 0, 0, 0)
	var save := SaveData.create_new(game_content).with_active_grid([staff] as Array[GridItemEntry])
	var no_supports: Dictionary[int, SocketedRune] = {}
	var rune_set := StaffRuneSet.create(main, no_supports).with_bound_skill(bound).with_trigger(
		&"trigger_crit", 1
	)
	var rune_sets: Dictionary[String, StaffRuneSet] = {STAFF: rune_set}
	start_game_with(
		(
			save
			. with_meta_progression(
				save.meta_progression.with_staff_runes(StaffRunes.create(rune_sets))
			)
			. with_ability_mastery(mastery)
		)
	)


## Spielt die Welt, bis der Lauf einen Kill von `source` zählt (höchstens `MAX_FRAMES` Bilder).
func _play_until_kill_of(world: DungeonWorld, source: StringName) -> Dictionary[StringName, int]:
	for _frame in MAX_FRAMES:
		if world.get_run().get_kills_by_ability().has(source):
			break
		world.run_frame(FRAME_S)
	return world.get_run().get_kills_by_ability()


func _fireball_mastery(
	kills: int, chosen: Array[int]
) -> Dictionary[StringName, AbilityMasteryProgress]:
	return {&"fireball": AbilityMasteryProgress.create(&"fireball", kills, chosen)}


func test_a_burn_kill_counts_for_the_spell_that_ignited_it() -> void:
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(600, 0))
	enemy.hp = 1.0
	var burn := StatusParams.create_burn(3000.0, 15.0, 500.0, 0.0, Color.RED)
	enemy.conditions.burn.ignite(burn, 100.0, AbilityHit.SOURCE_PULSE)

	var kills := _play_until_kill_of(world, AbilityHit.SOURCE_PULSE)

	assert_eq(kills, {&"pulse": 1} as Dictionary[StringName, int])


func test_a_kill_of_the_bound_spell_counts_for_its_own_tree() -> void:
	dev_config.disabled_ability_ids = [DungeonAbility.Id.FIREBALL] as Array[DungeonAbility.Id]
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_CHAIN_LIGHTNING)
	var world := build_world()
	var enemy := spawn_enemy(world, "skeleton_melee", world.get_player().position + Vector2(150, 0))
	enemy.hp = 0.01
	world._caster.get_bound().fire(enemy.position, str(enemy.id))

	var kills := _play_until_kill_of(world, AbilityHit.SOURCE_CHAIN_LIGHTNING)

	assert_eq(kills, {&"chain_lightning": 1} as Dictionary[StringName, int])


## Der erste Flug des gebundenen Feuerballs, nachdem ein Auslöser ihn gezündet hat (Hauptzauber
## Pulsschlag, Talentbaum des Feuerballs mit `kills` und der Wahl `chosen`).
func _first_bound_flight(kills: int, chosen: Array[int]) -> FireballFlight:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {}
	if kills > 0:
		mastery = _fireball_mastery(kills, chosen)
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FIREBALL, mastery)
	_world = build_world()
	var bound := _world._caster.get_bound()
	var aim := _world.get_player().position + Vector2(150, 0)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("far", aim, 20.0)]
	bound.fire(aim, "far")
	bound.cast(FRAME_MS, targets, _world._ability_character_stats)
	return bound._shots_view.get_shots().get_flights()[0]


## Rang 1 Glutkraft (+10 % Schaden) wirkt auf den gebundenen Feuerball, zu den 60 % des ausgelösten
## Wurfs.
func test_a_bound_fireball_gets_the_damage_of_its_talents() -> void:
	var flight := _first_bound_flight(200, [0])

	var tree := game_content.mastery.get_tree(&"fireball")
	var glutkraft := tree.ranks[0].options[0].effects[0] as DamageBonusEffect
	var character_stats: AbilityCharacterStats = _world._ability_character_stats
	var plain := AbilityStats.compute(
		game_content.dungeon.abilities.fireball,
		character_stats,
		[] as Array[AbilityUpgradeEffect],
		config.upgrade_limits
	)
	var expected := (
		plain.damage_per_hit
		* (1.0 + glutkraft.percent / 100.0)
		* _bound_config.triggered_damage_percent
		/ 100.0
	)
	var crit_factor := character_stats.crit_damage if flight.damage_roll.is_crit else 1.0
	assert_almost_eq(flight.damage_roll.damage, expected * crit_factor, 0.001)


## Rang 2 Rückstoß (nach Windfeuer) geht mit jedem gebundenen Feuerball, ohne Talente keiner.
func test_a_bound_fireball_carries_the_behaviour_of_its_talents() -> void:
	var knockback := (
		game_content.mastery.get_tree(&"fireball").ranks[1].options[2].effects[0] as KnockbackEffect
	)

	assert_eq(_first_bound_flight(1000, [1, 2]).talents.knockback_px, knockback.distance_px)
	assert_eq(_first_bound_flight(0, []).talents.knockback_px, 0.0)


## Die Kettenblitz-Talente (Etappe 3) wirken am gebundenen Kettenblitz: Hochspannung und Erdung am
## ersten Einschlag, zu den 60 % des ausgelösten Wurfs; nach seiner Zeit zuckt das Ziel nach.
func test_a_bound_chain_lightning_gets_its_talents_and_twitches() -> void:
	var chosen: Array[int] = [0, 1, 1]
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"chain_lightning": AbilityMasteryProgress.create(&"chain_lightning", 2000, chosen)
	}
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_CHAIN_LIGHTNING, mastery)
	_world = build_world()
	var bound := _world._caster.get_bound()
	var aim := _world.get_player().position + Vector2(150, 0)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("far", aim, 20.0)]
	var character_stats: AbilityCharacterStats = _world._ability_character_stats
	var world_size := Vector2(3000.0, 3000.0)
	bound.fire(aim, "far")
	bound.cast(FRAME_MS, targets, character_stats)
	var strike := bound.advance(FRAME_MS, targets, world_size, false)
	var twitches: Array[AbilityHit] = []
	for _frame in MAX_FRAMES:
		if not twitches.is_empty():
			break
		bound.cast(FRAME_MS, targets, character_stats)
		twitches = bound.advance(FRAME_MS, targets, world_size, false)

	var tree := game_content.mastery.get_tree(&"chain_lightning")
	var high_voltage := tree.ranks[0].options[0].effects[0] as DamageBonusEffect
	var grounding := tree.ranks[1].options[1].effects[0] as GroundingEffect
	var twitch := tree.ranks[2].options[1].effects[0] as TwitchEffect
	var plain := AbilityStats.compute(
		game_content.dungeon.abilities.chain_lightning,
		character_stats,
		[] as Array[AbilityUpgradeEffect],
		config.upgrade_limits
	)
	var expected := (
		plain.damage_per_hit
		* (1.0 + high_voltage.percent / 100.0)
		* (1.0 + grounding.first_hit_bonus_percent / 100.0)
		* _bound_config.triggered_damage_percent
		/ 100.0
	)
	assert_eq(strike.size(), 1)
	var crit_factor := character_stats.crit_damage if strike[0].is_crit else 1.0
	assert_almost_eq(strike[0].amount, expected * crit_factor, 0.001)
	assert_eq(twitches.size(), 1)
	assert_almost_eq(twitches[0].amount, strike[0].amount * twitch.damage_percent / 100.0, 0.001)
	assert_true(twitches[0].is_burn)
	assert_eq(twitches[0].source_ability_id, AbilityHit.SOURCE_CHAIN_LIGHTNING)


## Die Pulsschlag-Talente (Etappe 5) wirken am gebundenen Pulsschlag: Weiter Atem vergrößert den
## Kreis, Schubwelle stößt die Getroffenen weg.
func test_a_bound_pulse_gets_its_talents() -> void:
	var chosen: Array[int] = [1, 0]
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"pulse": AbilityMasteryProgress.create(&"pulse", 1000, chosen)
	}
	_start_with(AbilityHit.SOURCE_FIREBALL, AbilityHit.SOURCE_PULSE, mastery)
	_world = build_world()
	var bound := _world._caster.get_bound()
	var figure := _world.get_player().position
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("near", figure + Vector2(60, 0), 0.0)
	]
	var character_stats: AbilityCharacterStats = _world._ability_character_stats
	bound.fire_at_figure()
	bound.cast(FRAME_MS, targets, character_stats)
	var hits := bound.advance(FRAME_MS, targets, Vector2(3000.0, 3000.0), false)

	var tree := game_content.mastery.get_tree(&"pulse")
	var wide_breath := tree.ranks[0].options[1].effects[0] as AreaBonusEffect
	var push := tree.ranks[1].options[0].effects[0] as PulsePushEffect
	var pulse := (bound._spell as PulseStartSpell).get_last_pulse()
	var config_radius := game_content.dungeon.abilities.pulse.base_radius_px
	assert_eq(hits.size(), 1)
	assert_almost_eq(hits[0].push, Vector2(push.push_px, 0.0), Vector2(0.001, 0.001))
	assert_almost_eq(
		pulse.radius,
		config_radius * character_stats.get_area_factor(wide_breath.percent),
		0.001,
		"Weiter Atem als Zuschlag auf Flächen"
	)


## Dornenschlag (Etappe 5): Nimmt die Figur Schaden, pulst der Pulsschlag als Hauptzauber im
## nächsten Bild um sie, auch ohne Gegner in der Nähe (er trifft dann niemanden).
func test_damage_to_the_figure_answers_with_a_thorn_pulse() -> void:
	var chosen: Array[int] = [0, 2, 2]
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"pulse": AbilityMasteryProgress.create(&"pulse", 2000, chosen)
	}
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FIREBALL, mastery)
	_world = build_world()
	var spell := _world._caster.spell as PulseStartSpell
	for _frame in 5:
		_world.run_frame(FRAME_S)
	var before := spell.get_last_pulse()

	_world._vitals.take_damage(1.0)
	for _frame in 5:
		if spell.get_last_pulse() != null:
			break
		_world.run_frame(FRAME_S)

	assert_null(before, "ohne Gegner und ohne Schaden pulst er nicht")
	assert_not_null(spell.get_last_pulse())
	assert_almost_eq(
		spell.get_last_pulse().center, _world.get_player().position, Vector2(40.0, 40.0)
	)


## Im Boss-Kampf wirken Talente nicht: Der gebundene Zauber der Arena (`GameState.get_bound_spell`)
## hat mit gewählten Talenten dieselben Effekte wie ohne.
func test_the_bound_spell_of_the_boss_fight_has_no_talents() -> void:
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FIREBALL)
	var without := GameState.get_bound_spell().effects.size()

	_start_with(
		AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FIREBALL, _fireball_mastery(1000, [0, 2])
	)

	assert_eq(GameState.get_bound_spell().effects.size(), without)


## Die Frostlanzen-Talente (Etappe 9) wirken an der gebundenen Lanze: Klirrkälte füllt mehr Kälte.
## Nachsetzen hat sie nicht (keine eigene Abklingzeit).
func test_a_bound_frost_lance_gets_its_talents_but_no_follow_up() -> void:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"frost_lance": AbilityMasteryProgress.create(&"frost_lance", 2000, [1, 2, 2] as Array[int])
	}
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FROST_LANCE, mastery)
	_world = build_world()
	var bound := _world._caster.get_bound()
	var aim := _world.get_player().position + Vector2(150, 0)
	bound.fire(aim, "far")
	bound.cast(
		FRAME_MS,
		[TargetCandidate.create("far", aim, 20.0)] as Array[TargetCandidate],
		_world._ability_character_stats
	)

	var shots := bound._shots_view.get_shots()
	var tree := game_content.mastery.get_tree(&"frost_lance")
	var biting := tree.ranks[0].options[1].effects[0] as LanceChillEffect
	var lance := game_content.dungeon.abilities.frost_lance
	assert_almost_eq(
		shots.get_flights()[0].chill_factor,
		lance.chill_factor * (1.0 + biting.chill_percent / 100.0),
		0.0001
	)
	assert_null(shots.lance_follow_up)


## Teil 2: Die gebundene Lanze hat die Form (hier den Eisspeer-Fächer ohne Durchschlag), aber kein
## Notfrost, auch wenn die Figur kaum noch Leben hat (sie kennt das Leben der Figur nicht).
func test_a_bound_frost_lance_gets_its_form_but_no_last_frost() -> void:
	var chosen: Array[int] = [1, 2, 2, 0, 0, 0, -1, 1]
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"frost_lance": AbilityMasteryProgress.create(&"frost_lance", 15000, chosen)
	}
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_FROST_LANCE, mastery)
	_world = build_world()
	_world._vitals.take_damage(_world._vitals.max_hp * 0.9)
	var bound := _world._caster.get_bound()
	var aim := _world.get_player().position + Vector2(150, 0)
	bound.fire(aim, "far")
	bound.cast(
		FRAME_MS,
		[TargetCandidate.create("far", aim, 20.0)] as Array[TargetCandidate],
		_world._ability_character_stats
	)

	var lance := bound._shots_view.get_shots().get_flights()[0]
	assert_eq(lance.lance.get_form(), FrostLanceTalents.Form.FAN)
	assert_eq(lance.pierce_hits_remaining, 0)
	assert_gt(lance.lance.talents.last_frost_hp_percent, 0.0, "das Talent ist gewählt")
	assert_false(lance.lance.cast.freezes_first)


## Die Glutstrahl-Talente (Etappe 10) wirken am gebundenen Strahl: Glutfaden macht jeden Takt
## stärker. Verankert hat er nicht (er kennt den Stand der Figur nicht): Obwohl die Figur still
## steht, kommt sein Takt nicht schneller.
func test_a_bound_ember_beam_gets_its_talents_but_not_anchored() -> void:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"ember_beam": AbilityMasteryProgress.create(&"ember_beam", 1000, [0, 2] as Array[int])
	}
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_EMBER_BEAM, mastery)
	_world = build_world()
	var bound := _world._caster.get_bound()
	var aim := _world.get_player().position + Vector2(150, 0)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("far", aim, 20.0)]
	var character_stats: AbilityCharacterStats = _world._ability_character_stats
	var frames := int(_bound_config.beam_duration_ms / FRAME_MS) - 1
	bound.fire(aim, "far")
	var hits: Array[AbilityHit] = []
	for _frame in frames:
		bound.cast(FRAME_MS, targets, character_stats)
		hits.append_array(bound.advance(FRAME_MS, targets, Vector2(3000.0, 3000.0), false))

	var tree := game_content.mastery.get_tree(&"ember_beam")
	var thread := tree.ranks[0].options[0].effects[0] as DamageBonusEffect
	var plain := AbilityStats.compute(
		game_content.dungeon.abilities.ember_beam,
		character_stats,
		[] as Array[AbilityUpgradeEffect],
		config.upgrade_limits
	)
	var expected := (
		plain.damage_per_hit
		* (1.0 + thread.percent / 100.0)
		* _bound_config.triggered_damage_percent
		/ 100.0
	)
	assert_false(hits.is_empty())
	var crit_factor := character_stats.crit_damage if hits[0].is_crit else 1.0
	assert_almost_eq(hits[0].amount, expected * crit_factor, 0.001)
	assert_eq(hits.size(), 1 + int((frames - 1) * FRAME_MS / plain.cooldown_ms))


## Der Glutstrahl als Hauptzauber: Fernglut (Rang 1) gilt auf dem Weg durch die Welt (die Werte
## überstehen die Anpassungen des Wurfs); ein Gegner knapp hinter der Reichweite der Config wird
## getroffen, ohne das Talent nicht.
func test_the_main_ember_beam_reaches_further_with_far_glow() -> void:
	var far_glow: Dictionary[StringName, AbilityMasteryProgress] = {
		&"ember_beam": AbilityMasteryProgress.create(&"ember_beam", 200, [1] as Array[int])
	}
	var reach := game_content.dungeon.abilities.ember_beam.base_range_px + 30.0
	var none: Dictionary[StringName, AbilityMasteryProgress] = {}
	var burning: Array[bool] = []
	for mastery: Dictionary[StringName, AbilityMasteryProgress] in [far_glow, none]:
		_start_with(AbilityHit.SOURCE_EMBER_BEAM, AbilityHit.SOURCE_FIREBALL, mastery)
		_world = build_world()
		spawn_enemy(_world, "skeleton_melee", _world.get_player().position + Vector2(reach, 0))
		_world.run_frame(FRAME_S)
		burning.append((_world._caster.spell as EmberBeamStartSpell).is_burning())

	assert_eq(burning, [true, false] as Array[bool])


## Die Glutgeister-Talente (Etappe 11) wirken am gebundenen Geist: Mit Langlebig lebt der
## ausgelöste Geist ein Drittel länger (6 → 8 s).
func test_a_bound_ember_spirit_lives_longer_with_long_lived() -> void:
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"ember_spirits": AbilityMasteryProgress.create(&"ember_spirits", 200, [1] as Array[int])
	}
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_EMBER_SPIRITS, mastery)
	_world = build_world()
	var bound := _world._caster.get_bound()
	var character_stats: AbilityCharacterStats = _world._ability_character_stats
	var none: Array[TargetCandidate] = []
	var counts: Array[int] = []
	bound.fire(_world.get_player().position + Vector2(150, 0), "")
	var elapsed_ms := 0.0
	for check_ms: float in [_bound_config.spirit_lifetime_ms + 500.0, 8000.0 + 100.0]:
		while elapsed_ms < check_ms:
			bound.cast(FRAME_MS, none, character_stats)
			bound.advance(FRAME_MS, none, Vector2(3000.0, 3000.0), false)
			elapsed_ms += FRAME_MS
		counts.append(bound.get_extra_spirit_count())

	assert_eq(counts, [1, 0] as Array[int])


## Der ausgelöste Geist nimmt die Form an (Etappe 11): Als Koloss trifft sein Stoß auch den Gegner
## neben dem Ziel (Umkreis 50).
func test_a_bound_ember_spirit_takes_the_form_of_the_colossus() -> void:
	var tree := game_content.mastery.get_tree(&"ember_spirits")
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"ember_spirits":
		AbilityMasteryProgress.create(
			&"ember_spirits", tree.ranks[3].required_kills, [0, 0, 0, 1] as Array[int]
		)
	}
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_EMBER_SPIRITS, mastery)
	_world = build_world()
	var bound := _world._caster.get_bound()
	var character_stats: AbilityCharacterStats = _world._ability_character_stats
	var aim := _world.get_player().position + Vector2(150, 0)
	var targets: Array[TargetCandidate] = [
		TargetCandidate.create("target", aim, 10.0),
		TargetCandidate.create("beside", aim + Vector2(0, 40), 10.0),
	]
	var hit_ids: Array[String] = []
	bound.fire(aim, "target")
	for _frame in 10:
		bound.cast(FRAME_MS, targets, character_stats)
		for hit in bound.advance(FRAME_MS, targets, Vector2(3000.0, 3000.0), false):
			hit_ids.append(hit.target_id)

	assert_has(hit_ids, "target")
	assert_has(hit_ids, "beside", "der Stoß des Koloss trifft im Umkreis")


## Die ausgelöste Mine nimmt die Form an (Etappe 12): Als Zeitbombe zündet sie nicht bei
## Berührung, sondern nach der Zündzeit der Form.
func test_a_bound_rune_mine_takes_the_form_of_the_time_bomb() -> void:
	var tree := game_content.mastery.get_tree(&"rune_mine")
	var mastery: Dictionary[StringName, AbilityMasteryProgress] = {
		&"rune_mine":
		AbilityMasteryProgress.create(
			&"rune_mine", tree.ranks[3].required_kills, [0, 0, 0, 2] as Array[int]
		)
	}
	_start_with(AbilityHit.SOURCE_PULSE, AbilityHit.SOURCE_RUNE_MINE, mastery)
	_world = build_world()
	var bound := _world._caster.get_bound()
	var character_stats: AbilityCharacterStats = _world._ability_character_stats
	var fuse_ms := (tree.ranks[3].options[2].effects[0] as TimeBombEffect).fuse_ms
	var aim := _world.get_player().position + Vector2(150, 0)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("target", aim, 10.0)]
	var hit_times: Array[float] = []
	bound.fire(aim, "target")
	var elapsed_ms := 0.0
	while elapsed_ms < fuse_ms + 500.0:
		bound.cast(FRAME_MS, targets, character_stats)
		for hit in bound.advance(FRAME_MS, targets, Vector2(3000.0, 3000.0), false):
			if hit.amount > 0.0:
				hit_times.append(elapsed_ms)
		elapsed_ms += FRAME_MS

	assert_false(hit_times.is_empty(), "die Bombe ist gezündet")
	assert_gt(hit_times[0], fuse_ms - 100.0, "nicht bei Berührung")
