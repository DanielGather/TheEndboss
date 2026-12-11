extends GutTest

# Neu (PRD Elemente und Zustände 4.1, Etappe 1): Jeder Treffer trägt sein Element. Die Fähigkeiten
# leiten es aus ihren Tags ab (heute alle Feuer); Quellen ohne Tags (Brand, Pfützen, Funken,
# Relikte, Phönix) setzen Feuer selbst. Aufprall und der Zug des Wirbels haben keins. Ein Test
# vergleicht die Dateien, die Treffer bauen, mit einer festen Liste, damit keine neue Quelle das
# Element vergisst.

const ABILITIES_PATH: String = "res://src/config/dungeon/dungeon_abilities.tres"
const FIREBALL_CONFIG_PATH: String = "res://src/config/fireball_config.tres"
const PLAYER: Vector2 = Vector2(1500, 1000)
## Die Dateien in `src/`, die Treffer bauen (`AbilityHit.create(`), und warum ihr Element stimmt.
const HIT_SOURCES: Array[String] = [
	"res://src/domain/combat/fireball_flight.gd",  # Element des Feuerballs (Tags)
	"res://src/domain/combat/frost_shatter.gd",  # Scherben der Frostlanze: Frost
	"res://src/domain/combat/phoenix_feather_revive.gd",  # Feuer
	"res://src/domain/dungeon/area_pulse_ability.gd",  # Feuerwelle, Flammenmantel (Tags)
	"res://src/domain/dungeon/beam_carriers.gd",  # Glutturm, Glutsäule (Element der Werte)
	"res://src/domain/dungeon/card_area_hits.gd",  # Bebenecho: Element des Flächentreffers
	"res://src/domain/dungeon/card_aura_effects.gd",  # Zweite Schicht: der Aura (Tags)
	"res://src/domain/dungeon/card_element_effects.gd",  # Aschenexplosion: Feuer; Kurzschluss: Blitz
	"res://src/domain/dungeon/chain_lightning_start_spell.gd",  # Kettenblitz (Element der Werte)
	"res://src/domain/dungeon/corpse_explosions.gd",  # Flammenmantel (Tags)
	"res://src/domain/dungeon/dungeon_fireball_shots.gd",  # Zeitzünder: des Geschosses; Sog: ohne
	"res://src/domain/dungeon/dungeon_hit_applier.gd",  # Elementgeprägt: gewürfeltes Element
	"res://src/domain/dungeon/dungeon_rule_effects.gd",  # Feuertod: Feuer, Donnerschlag: Blitz
	"res://src/domain/dungeon/ember_puddle_field.gd",  # Feuer; Boden von Verweilen: des Zaubers
	"res://src/domain/dungeon/ember_beam_start_spell.gd",  # Glutstrahl (Element der Werte)
	"res://src/domain/dungeon/ember_spirits_start_spell.gd",  # Glutgeister (Element der Werte)
	"res://src/domain/dungeon/frost_lance_ground.gd",  # Kälte, Wand, Kristall: Frost; Halten: ohne
	"res://src/domain/dungeon/frost_lance_hit_rules.gd",  # Scherben, Dampfstoß: Frost
	"res://src/domain/dungeon/enemy_horde.gd",  # Brand: Feuer
	"res://src/domain/dungeon/enemy_impact.gd",  # ohne Element
	"res://src/domain/dungeon/firestorm_ability.gd",  # Feuersturm, Weltenbrand (Tags)
	"res://src/domain/dungeon/meteor_shower_ability.gd",  # Meteore (Tags)
	"res://src/domain/dungeon/phoenix_revive.gd",  # Feuer
	"res://src/domain/dungeon/pulse_start_spell.gd",  # Pulsschlag (Element der Werte)
	"res://src/domain/dungeon/rune_mine_blasts.gd",  # Runenmine: Element der Werte (Start-Zauber)
	"res://src/domain/dungeon/spell_fusion_throws.gd",  # Sonnenkorona, Feuerdrachen: der Werte
	"res://src/domain/dungeon/rune_mine_marks.gd",  # Lockrune, Pechfalle, Glyphenbann: ohne
	"res://src/domain/dungeon/shatter_rain.gd",  # Scherbenregen des Frostwebers: Frost
	"res://src/domain/dungeon/spark_field.gd",  # Feuer
	"res://src/domain/dungeon/unlocked_abilities.gd",  # Glutrüstung, Glutbeben-Ring (Tags)
	"res://src/domain/relics/ash_fields.gd",  # Feuer
	"res://src/domain/relics/spark_chain.gd",  # Element des Funkens
	"res://src/domain/relics/vulcan_heart.gd",  # Feuer
	"res://src/domain/runes/rune_word_hits.gd",  # Kugelblitz: des Zaubers; Gewitterzelle: Blitz
	"res://src/domain/runes/support_trigger_hits.gd",  # Widerhall: des Treffers; Nova: des Zaubers
	"res://src/features/artwork/artwork_actives.gd",  # Feuer, der Zug ohne Element
]

var _abilities: DungeonAbilitiesConfig


func before_all() -> void:
	_abilities = load(ABILITIES_PATH) as DungeonAbilitiesConfig


func _frame(effects: Array[AbilityUpgradeEffect] = []) -> AbilityFrame:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return AbilityFrame.create(
		AbilityStatsFixture.build_baseline_stats(),
		func(_ability_id: DungeonAbility.Id) -> Array[AbilityUpgradeEffect]: return effects,
		AbilityEffectTally.new(),
		PLAYER,
		Vector2(3000, 2000),
		rng
	)


## Gegner im Kreis um die Figur, nah und weiter weg.
func _crowd() -> Array[TargetCandidate]:
	var enemies: Array[TargetCandidate] = []
	for index in 48:
		var angle := TAU * index / 24.0
		var distance := 60.0 if index < 24 else 220.0
		enemies.append(
			TargetCandidate.create(str(index), PLAYER + Vector2.from_angle(angle) * distance, 20.0)
		)
	return enemies


## Die Treffer der Fähigkeit, bis sie getroffen hat (höchstens 20 s Spielzeit).
func _hits_of(ability_id: DungeonAbility.Id) -> Array[AbilityHit]:
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	unlocked.sync([ability_id] as Array[DungeonAbility.Id])
	var hits: Array[AbilityHit] = []
	var frame := _frame()
	for _step in 1250:
		hits.append_array(unlocked.advance(16.0, _crowd(), frame))
		if not hits.is_empty():
			break
	return hits


func _assert_all(hits: Array[AbilityHit], element: Element.Kind, label: String) -> void:
	assert_false(hits.is_empty(), "%s: keine Treffer" % label)
	for hit in hits:
		assert_eq(hit.element, element, label)


func test_a_new_hit_has_no_element() -> void:
	assert_eq(AbilityHit.create("a", 1.0).element, Element.Kind.NONE)


func test_set_element_all_marks_every_hit() -> void:
	var hits: Array[AbilityHit] = [AbilityHit.create("a", 1.0), AbilityHit.create("b", 2.0)]

	var marked := AbilityHit.set_element_all(hits, Element.Kind.FROST)

	assert_eq(marked, hits)
	_assert_all(hits, Element.Kind.FROST, "Frost")


func test_every_ability_of_the_dungeon_is_fire_except_chain_lightning_and_frost_lance() -> void:
	# Seit PRD Zauber, Auslöser, Runenwörter 4.1 (Etappe 1) die Frostlanze als Frost.
	var tags_by_ability := _abilities.get_ability_tags()
	var elements: Dictionary[DungeonAbility.Id, Element.Kind] = {
		DungeonAbility.Id.CHAIN_LIGHTNING: Element.Kind.LIGHTNING,
		DungeonAbility.Id.FROST_LANCE: Element.Kind.FROST,
	}

	assert_eq(tags_by_ability.size(), DungeonAbility.Id.size())
	for ability_id: DungeonAbility.Id in tags_by_ability:
		var expected: Element.Kind = elements.get(ability_id, Element.Kind.FIRE)
		assert_eq(Element.from_tags(tags_by_ability[ability_id]), expected)


func test_the_unlocked_abilities_hit_with_their_element() -> void:
	for ability_id: DungeonAbility.Id in [
		DungeonAbility.Id.FIREWAVE,
		DungeonAbility.Id.FLAME_CLOAK,
		DungeonAbility.Id.METEOR_SHOWER,
		DungeonAbility.Id.FIRESTORM,
		DungeonAbility.Id.EMBER_QUAKE,
		DungeonAbility.Id.WORLD_BLAZE,
	]:
		_assert_all(_hits_of(ability_id), Element.Kind.FIRE, DungeonAbility.Id.keys()[ability_id])


func test_the_ember_armor_thorns_are_fire() -> void:
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	unlocked.sync([DungeonAbility.Id.FLAME_CLOAK] as Array[DungeonAbility.Id])
	var step := HordeStep.create(10.0, [] as Array[EnemyDeath])
	step.melee_attacker_ids = ["far"] as Array[String]
	unlocked.note_horde_step(step)
	var far: Array[TargetCandidate] = [TargetCandidate.create("far", Vector2.ZERO, 10.0)]

	var hits := unlocked.advance(
		16.0, far, _frame([FlameCloakEmberArmorEffect.new()] as Array[AbilityUpgradeEffect])
	)

	_assert_all(hits, Element.Kind.FIRE, "Dornen")


func test_corpse_explosions_of_the_cloak_are_fire() -> void:
	var unlocked := UnlockedAbilities.create(_abilities, UpgradeLimits.new())
	unlocked.sync([DungeonAbility.Id.FLAME_CLOAK] as Array[DungeonAbility.Id])
	var death := EnemyDeath.create(PLAYER + Vector2(30.0, 0.0), EnemyFixture.build_melee())
	unlocked.note_horde_step(HordeStep.create(0.0, [death] as Array[EnemyDeath]))
	var near: Array[TargetCandidate] = [
		TargetCandidate.create("near", PLAYER + Vector2(40.0, 0.0), 10.0)
	]

	# 100 ms: Der Vorrat des Leichenzünders (12 je Sekunde) reicht dann für eine Explosion.
	var hits := unlocked.advance(
		100.0, near, _frame([FlameCloakCorpseIgniterEffect.new()] as Array[AbilityUpgradeEffect])
	)

	_assert_all(hits, Element.Kind.FIRE, "Leichenexplosion")


func test_fireball_shots_carry_the_element_of_the_fireball() -> void:
	var stats := AbilityStats.compute(
		_abilities.fireball, AbilityStatsFixture.build_baseline_stats(), []
	)
	var shots := DungeonFireballShots.create(load(FIREBALL_CONFIG_PATH) as FireballConfig)
	shots.mirror_shot_damage = 0.5

	var flights := shots.launch_shot(stats, 0.0, Vector2.ZERO, RandomNumberGenerator.new())

	assert_eq(stats.element, Element.Kind.FIRE)
	assert_eq(stats.with_damage_factor(2.0).element, Element.Kind.FIRE, "Kopie behält es")
	assert_eq(flights.size(), 2, "Schuss und Rückwärtsschuss")
	for flight in flights:
		assert_eq(flight.element, Element.Kind.FIRE)


func test_main_hit_and_explosion_of_a_flight_carry_its_element() -> void:
	var flight := FireballFlight.launch(Vector2.ZERO, 0.0, 100.0, DamageRoll.create(10.0, false))
	flight.element = Element.Kind.LIGHTNING
	flight.explosion_radius = 100.0
	var crowd: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2.ZERO, 10.0),
		TargetCandidate.create("b", Vector2(30.0, 0.0), 10.0),
	]

	var strike := flight.strike_crowd(crowd, 10.0)

	assert_eq(strike.hits.size(), 2)
	_assert_all(strike.hits, Element.Kind.LIGHTNING, "Treffer und Explosion")


func test_shards_keep_the_element_of_their_fireball() -> void:
	var talents := FireballTalents.new()
	talents.shatter = ShatterEffect.new()
	var parent := FireballFlight.launch(Vector2.ZERO, 0.0, 100.0, DamageRoll.create(10.0, false))
	parent.talents = talents
	parent.element = Element.Kind.FROST

	var shards := FireballShatter.split(parent, 10.0)

	assert_false(shards.is_empty())
	for shard in shards:
		assert_eq(shard.element, Element.Kind.FROST)


func test_puddle_ticks_and_afterglow_are_fire() -> void:
	var field := EmberPuddleField.new()
	var growth := FireballTalents.new()
	growth.afterglow = AfterglowEffect.new()
	field.spawn(Vector2.ZERO, 100.0, FirePuddleParams.new(), growth)
	var targets: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2.ZERO, 10.0)]

	var ticks := field.advance(500.0, targets)
	var rest := field.advance(5000.0, targets)

	_assert_all(ticks, Element.Kind.FIRE, "Takt")
	_assert_all(rest, Element.Kind.FIRE, "Takte und Nachglut")


func test_burn_ticks_are_fire() -> void:
	var horde := EnemyHorde.new()
	var rng := RandomNumberGenerator.new()
	var enemy := horde.spawn(EnemyFixture.build_melee(), Vector2(500.0, 500.0), rng)
	var status := StatusParams.create_burn(3000.0, 15.0, 500.0, 0.1, Color.WHITE)
	enemy.conditions.burn.ignite(status, 100.0, AbilityHit.SOURCE_FIREBALL)

	var step := horde.update(
		1000.0,
		CircleHitbox.create(Vector2(2500.0, 1500.0), 10.0),
		DungeonConfigFixture.build_config(),
		rng
	)

	_assert_all(step.burn_hits, Element.Kind.FIRE, "Brand")


func test_sparks_and_their_chain_are_fire() -> void:
	var field := SparkField.new()
	var params := SparkSoulsParams.new()
	var rng := RandomNumberGenerator.new()
	var enemies: Array[TargetCandidate] = [
		TargetCandidate.create("a", Vector2(150.0, 0.0), 20.0),
		TargetCandidate.create("b", Vector2(200.0, 0.0), 20.0),
	]
	field.spawn(
		Vector2.ZERO, 1, 0, params, enemies, SpellCombatStats.create(10.0, 0.0, 2.0, 0.0), rng
	)
	var hits: Array[AbilityHit] = []
	for _step in 125:
		hits.append_array(field.advance(16.0, enemies, params))
		if not hits.is_empty():
			break

	_assert_all(hits, Element.Kind.FIRE, "Funke")
	_assert_all(SparkChain.chain(hits, enemies, 0.5, 500.0), Element.Kind.FIRE, "Seelenkette")


func test_relic_hits_are_fire() -> void:
	var config := RelicRunConfig.new()
	var targets: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2.ZERO, 10.0)]
	var fields := AshFields.create(config)
	fields.spawn(Vector2.ZERO, 100.0, 50.0, 0.5)
	var heart := VulcanHeart.create(config, 1.0)
	var death := EnemyDeath.create(Vector2.ZERO, EnemyFixture.build_melee())

	_assert_all(fields.advance(500.0, targets), Element.Kind.FIRE, "Aschefelder")
	_assert_all(
		heart.on_deaths(
			[death] as Array[EnemyDeath],
			targets,
			10.0,
			1.0,
			RandomNumberGenerator.new(),
			PackedVector2Array()
		),
		Element.Kind.FIRE,
		"Herz des Vulkans"
	)


func test_phoenix_explosions_are_fire() -> void:
	var targets: Array[TargetCandidate] = [TargetCandidate.create("a", Vector2.ZERO, 10.0)]
	var ash := PhoenixRevive.new()
	ash.effect = PhoenixAshEffect.new()
	ash.explosion_radius_px = 100.0
	ash.explosion_damage = 10.0
	var feather := PhoenixFeatherRevive.create_feather(100.0, 10.0, 0.3)

	_assert_all(ash.create_hits(Vector2.ZERO, targets), Element.Kind.FIRE, "Phönixasche")
	_assert_all(feather.create_hits(Vector2.ZERO, targets), Element.Kind.FIRE, "Phönixfeder")


func test_an_impact_has_no_element() -> void:
	var horde := EnemyHorde.new()
	var rng := RandomNumberGenerator.new()
	var pushed := horde.spawn(EnemyFixture.build_melee(), Vector2(500.0, 500.0), rng)
	horde.spawn(EnemyFixture.build_melee(), Vector2(540.0, 500.0), rng)
	var from := pushed.position
	pushed.push_by(Vector2(50.0, 0.0), Vector2(3000.0, 2000.0))
	var hit := AbilityHit.create(str(pushed.id), 100.0)
	hit.element = Element.Kind.FIRE
	hit.talents = (
		AbilityEffectTally
		. from_effects([ImpactEffect.new()] as Array[AbilityUpgradeEffect])
		. fireball_talents
	)

	_assert_all(EnemyImpact.collide(pushed, from, hit, horde), Element.Kind.NONE, "Aufprall")


func test_only_the_listed_files_build_hits() -> void:
	var found: Array[String] = []
	_collect_hit_sources("res://src", found)
	found.sort()
	var expected := HIT_SOURCES.duplicate()
	expected.sort()

	assert_eq(found, expected, "neue Quelle: Element setzen und hier eintragen")


func _collect_hit_sources(directory: String, found: Array[String]) -> void:
	for sub_directory in DirAccess.get_directories_at(directory):
		_collect_hit_sources(directory.path_join(sub_directory), found)
	for file_name in DirAccess.get_files_at(directory):
		if not file_name.ends_with(".gd"):
			continue
		var path := directory.path_join(file_name)
		if FileAccess.get_file_as_string(path).contains("AbilityHit.create("):
			found.append(path)
