extends GutTest

# Neu (PRD Zauber, Auslöser, Runenwörter 6.4, Etappe 15): Das Runenwort Kugelblitz hat eine eigene
# Optik. Die Explosionen am Ende jedes Zweigs tragen ihren Umkreis und ihre Mitte
# (`SpellImpact.blast_radius_px`, `blast_center`), im Boss-Kampf an jedem Getroffenen, im Dungeon
# als eigene Marken des letzten Wurfs (`ChainLightningStartSpell.get_last_blasts`). Die Optik des
# Kettenblitzes zeichnet daraus je Explosion eine wachsende Blitzkugel statt eines Blitzes von oben;
# die Glieder des Blitzes bleiben dieselben. Werte aus der echten Config.

const CHAIN_LIGHTNING_PATH: String = "res://src/config/dungeon/chain_lightning_config.tres"
const ELEMENTS_PATH: String = "res://src/config/combat/element_config.tres"
## Obergrenze der Bilder, die ein Test wartet (Regel: Warteschleifen immer mit Obergrenze).
const MAX_FRAMES: int = 400

var _config: ChainLightningConfig
var _fx: ChainLightningFx


func before_each() -> void:
	InterfaceService.setup(InterfaceService.interface_config)
	_config = load(CHAIN_LIGHTNING_PATH) as ChainLightningConfig
	_fx = ChainLightningFx.create(_config, load(ELEMENTS_PATH) as ElementConfig)
	add_child_autofree(_fx)


func after_each() -> void:
	AudioTestHelper.restore()


func _words(radius: float) -> RuneWordShape:
	var words := RuneWordShape.new()
	words.set_ball_lightning(radius, 50.0)
	return words


## Ein Zweig über drei Ziele, dazu eine Gabel vom ersten (zwei Zweig-Enden: Index 2 und 3).
func _links() -> Array[SpellImpact]:
	var links: Array[SpellImpact] = []
	for index in 4:
		links.append(
			SpellImpact.create(
				index, Vector2(100.0 * (index + 1), 0.0), DamageRoll.create(20.0, false)
			)
		)
	links[3].from_first = true
	return links


func test_arena_blasts_carry_radius_and_center_of_their_branch_end() -> void:
	var targets: Array[CombatTarget] = []
	for index in 4:
		targets.append(
			CombatTarget.create(
				index,
				CircleHitbox.create(Vector2(100.0 * (index + 1), 0.0), 10.0),
				CombatTarget.Kind.ADD
			)
		)
	var blasts := RuneWordHits.ball_lightning_in_arena(_links(), targets, _words(80.0))

	assert_gt(blasts.size(), 0)
	var centers: Array[Vector2] = []
	for blast in blasts:
		assert_eq(blast.blast_radius_px, 80.0)
		if not centers.has(blast.blast_center):
			centers.append(blast.blast_center)
	assert_eq(centers, [Vector2(300.0, 0.0), Vector2(400.0, 0.0)] as Array[Vector2])


func test_dungeon_marks_one_blast_per_branch_end_and_none_without_the_word() -> void:
	var marks := RuneWordHits.ball_lightning_marks(_links(), _words(80.0))
	assert_eq(marks.size(), 2)
	for mark in marks:
		assert_eq(mark.blast_radius_px, 80.0)
		assert_eq(mark.blast_center, mark.position)
	assert_eq(RuneWordHits.ball_lightning_marks(_links(), _words(0.0)).size(), 0)


func test_the_fx_draws_a_ball_per_blast_and_keeps_the_bolt_links() -> void:
	var impacts := _links()
	for mark in RuneWordHits.ball_lightning_marks(_links(), _words(80.0)):
		impacts.append(mark)

	_fx.show_strike(Vector2.ZERO, Vector2(100, 0), impacts, 0.0, Element.Kind.LIGHTNING)

	assert_eq(_fx.get_blast_count(), 2)
	var links := ChainLightningFx.build_links(
		Vector2.ZERO, Vector2(100, 0), impacts, _config.look, 600.0, RandomNumberGenerator.new()
	)
	assert_eq(links.size(), 4, "Explosionen sind keine Glieder")


func test_the_balls_fade_after_their_time() -> void:
	var impacts := RuneWordHits.ball_lightning_marks(_links(), _words(80.0))
	_fx.show_strike(Vector2.ZERO, Vector2(100, 0), impacts, 0.0, Element.Kind.LIGHTNING)

	var frames := 0
	while _fx.get_blast_count() > 0 and frames < MAX_FRAMES:
		_fx.advance(0.016)
		frames += 1

	assert_eq(_fx.get_blast_count(), 0)
	assert_almost_eq(frames * 16.0, _config.look.ball_blast_ms, 20.0)
