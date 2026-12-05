extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 7): Die Gewitterwand ist eine leuchtende Bahn statt
# eines Zickzacks von Gegner zu Gegner; ein Wurf, der nur Marken bringt (Explosionen am Ende eines
# Wanderfunkens), belegt keinen Blitz im Pool. Werte aus der echten Config.

const CHAIN_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const ELEMENTS_PATH: String = "res://src/config/combat/element_config.tres"
const MAX_FRAMES: int = 400

var _config: ChainLightningConfig
var _fx: ChainLightningFx


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(CHAIN_PATH) as ChainLightningConfig
	_fx = ChainLightningFx.create(_config, load(ELEMENTS_PATH) as ElementConfig)
	add_child_autofree(_fx)


func after_each() -> void:
	AudioTestHelper.restore()


func _wall_mark() -> SpellImpact:
	var mark := SpellImpact.create(0, Vector2(520, 0), DamageRoll.create(5.0, false), true)
	mark.wall_from = Vector2.ZERO
	mark.wall_width_px = 40.0
	return mark


func test_a_wall_mark_is_a_lane_and_not_a_link() -> void:
	var first := SpellImpact.create(0, Vector2(100, 0), DamageRoll.create(10.0, false))
	var behind := SpellImpact.create(1, Vector2(200, 0), DamageRoll.create(7.0, false))

	_fx.show_strike(
		Vector2.ZERO,
		Vector2.ZERO,
		[first, behind, _wall_mark()] as Array[SpellImpact],
		0.0,
		Element.Kind.LIGHTNING
	)

	assert_eq(_fx.get_wall_count(), 1)
	assert_eq(_fx.get_active_count(), 1)
	assert_eq(_fx.get_bolts()[0].get_link_count(), 2, "die Marke ist kein Glied")


func test_the_lane_fades_after_its_time() -> void:
	_fx.show_strike(
		Vector2.ZERO,
		Vector2.ZERO,
		[_wall_mark()] as Array[SpellImpact],
		0.0,
		Element.Kind.LIGHTNING
	)

	for _frame in MAX_FRAMES:
		if _fx.get_wall_count() == 0:
			break
		_fx.advance(0.016)

	assert_eq(_fx.get_wall_count(), 0)


func test_marks_alone_take_no_bolt_from_the_pool() -> void:
	var blast := SpellImpact.create(0, Vector2(100, 0), DamageRoll.create(4.0, false), true)
	blast.blast_radius_px = 90.0
	blast.blast_center = Vector2(100, 0)

	_fx.show_strike(
		Vector2.ZERO, Vector2.ZERO, [blast] as Array[SpellImpact], 0.0, Element.Kind.LIGHTNING
	)

	assert_eq(_fx.get_active_count(), 0)
	assert_eq(_fx.get_blast_count(), 1)


func test_late_strikes_of_a_wandering_spark_are_drawn_from_their_origin() -> void:
	var spell := ChainLightningStartSpell.create(_config, 0)
	spell.note_figure_position(Vector2.ZERO)
	var stats := AbilityStats.compute(
		_config,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		[WanderingSparkEffect.new()] as Array[AbilityUpgradeEffect]
	)
	var enemies: Array[TargetCandidate] = []
	for index in 20:
		enemies.append(TargetCandidate.create("e%d" % index, Vector2(100.0 + index * 50.0, 0.0)))
	spell.strike(stats, Vector2.ZERO, "e0", enemies, RandomNumberGenerator.new())
	spell.advance_ground(stats.chain_talents.wander_step_ms, enemies)

	ChainLightningFx.show_late_strikes(_fx, spell, Element.Kind.LIGHTNING)

	assert_eq(_fx.get_active_count(), 1)
	var link := _fx.get_bolts()[0].get_link(0)
	assert_eq(link.from, enemies[0].position)
	assert_eq(link.to, enemies[1].position)
