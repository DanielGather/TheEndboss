extends GutTest

# PRD_Sockel_Praegen 4 und 8: die drei Test-Relikte (Werte des PRD), Würfe als normiertes `t` (der
# Wert folgt dem Bereich der Config, `higher_is_better` dreht um), Beschreibung mit Wert und
# Bereich, Wurf-Qualität mit Stern ab 98 %, und die Effekte addieren auf die `RunModifiers`.

const CATALOG_PATH: String = "res://src/config/relics/relic_catalog.tres"

var _catalog: RelicCatalog


func before_each() -> void:
	_catalog = load(CATALOG_PATH) as RelicCatalog


func test_the_three_test_relics_of_the_prd() -> void:
	var glut := _catalog.get_relic("glutsplitter")
	var magnet := _catalog.get_relic("magnetstein")
	var eye := _catalog.get_relic("seherauge")

	assert_eq(_catalog.validate(), [] as Array[String])
	assert_eq(
		[glut.size, glut.tier, glut.socket_cost()],
		[RelicDef.Size.ONE_BY_ONE, RelicDef.Tier.RARE, 1]
	)
	assert_eq(
		[glut.rolls[0].min_value, glut.rolls[0].max_value, glut.rolls[0].step], [0.1, 0.2, 0.01]
	)
	assert_eq(
		[magnet.rolls[0].min_value, magnet.rolls[0].max_value, magnet.rolls[0].step],
		[0.3, 0.6, 0.05]
	)
	assert_eq(
		[eye.size, eye.tier, eye.socket_cost()],
		[RelicDef.Size.ONE_BY_TWO, RelicDef.Tier.LEGENDARY, 2]
	)
	assert_eq(eye.rolls.size(), 0)


func test_a_roll_maps_to_its_range_and_can_be_reversed() -> void:
	var roll := RelicRollDef.new()
	roll.min_value = 0.1
	roll.max_value = 0.2
	roll.step = 0.01

	assert_almost_eq(roll.value_for(0.0), 0.1, 0.0001)
	assert_almost_eq(roll.value_for(0.7), 0.17, 0.0001)
	assert_almost_eq(roll.value_for(1.0), 0.2, 0.0001)
	roll.higher_is_better = false
	assert_almost_eq(roll.value_for(1.0), 0.1, 0.0001, "t = 1 ist immer der beste Wert")


func test_a_changed_range_changes_the_value_without_migration() -> void:
	var glut := _catalog.get_relic("glutsplitter").duplicate(true) as RelicDef
	var rolls_t := PackedFloat32Array([0.5])
	glut.rolls[0].max_value = 0.3

	assert_almost_eq(glut.get_values(rolls_t)[0], 0.2, 0.0001)


func test_the_description_shows_value_and_range() -> void:
	var glut := _catalog.get_relic("glutsplitter")

	assert_eq(
		glut.describe(PackedFloat32Array([0.7]), true),
		"Feuerball verursacht 17 % (10–20 %) mehr Schaden."
	)
	assert_eq(glut.describe_ranges(), "Feuerball verursacht 10–20 % mehr Schaden.")


func test_the_roll_quality_and_the_star() -> void:
	var glut := _catalog.get_relic("glutsplitter")
	var visual := _catalog.visual

	assert_eq(
		visual.format_roll_quality(glut.roll_quality(PackedFloat32Array([0.82]))), "Wurf 82 %"
	)
	assert_eq(
		visual.format_roll_quality(glut.roll_quality(PackedFloat32Array([0.99]))), "Wurf 99 % ★"
	)
	assert_eq(_catalog.get_relic("seherauge").roll_quality(PackedFloat32Array()), 1.0)


func test_rolls_are_uniform_between_zero_and_one_and_seeded() -> void:
	var glut := _catalog.get_relic("glutsplitter")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var first := RelicRoller.roll_instance(glut, rng)
	rng.seed = 5

	assert_eq(RelicRoller.roll_instance(glut, rng), first)
	assert_eq(first.size(), 1)
	assert_between(first[0], 0.0, 1.0)


func test_the_effects_add_to_the_run_modifiers() -> void:
	var modifiers := RunModifiers.create_neutral()
	var glut := _catalog.get_relic("glutsplitter")
	var eye := _catalog.get_relic("seherauge")
	var rolls_t := PackedFloat32Array([0.7])

	for effect in glut.effects:
		(effect as RelicModifierEffect).apply_to(modifiers, effect.resolve_value(rolls_t, glut))
	for effect in eye.effects:
		(effect as RelicModifierEffect).apply_to(
			modifiers, effect.resolve_value(PackedFloat32Array(), eye)
		)

	assert_almost_eq(modifiers.ability_damage_percent[DungeonAbility.Id.FIREBALL], 0.17, 0.0001)
	assert_eq(modifiers.extra_choices, 1)


# PRD Kettenblitz/Pulsschlag 4.4, Etappe 10: Zwillingsdocht und Spiegelscherbe hängen am Feuerball;
# ihr Infokasten sagt „Benötigt: Feuerball“ (mit Kettenblitz oder Pulsschlag wirken sie nicht).
func test_the_fireball_relics_say_they_need_the_fireball() -> void:
	var content := SaveFixture.load_content()
	for relic_id: String in ["zwillingsdocht", "spiegelscherbe"]:
		var relic := _catalog.get_relic(relic_id)
		var rolls_t := PackedFloat32Array()
		rolls_t.resize(relic.rolls.size())
		var lines := RelicLook.describe_lines(relic, rolls_t, content)
		assert_has(lines, "Benötigt: Feuerball", relic_id)
