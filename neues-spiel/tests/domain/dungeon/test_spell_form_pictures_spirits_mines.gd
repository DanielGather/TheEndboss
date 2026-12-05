extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 13b): Was die Anzeige von den Formen der Glutgeister
# und der Runenmine wissen muss. Die Geister beschreiben je Bild ihre Form (`EmberSpiritsPicture`:
# Umkreis des Stampfrings beim Koloss, fliegende Glutkugeln der Irrlichter), die Runenmine ihre
# Talente (`RuneMinePicture`: Zündschnur der Zeitbombe, Pechfalle, Lockrune, bannende Ringe).
# Erwartete Werte aus den Feldern der Effekte in den echten Bäumen.

const SPIRITS_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const MINE_PATH: String = "res://src/config/dungeon/rune_mine_config.tres"
const SPIRITS_TREE_PATH: String = "res://src/config/mastery/ember_spirits_mastery.tres"
const MINE_TREE_PATH: String = "res://src/config/mastery/rune_mine_mastery.tres"
const FRAME_MS: float = 16.0
const ORIGIN: Vector2 = Vector2(1000, 1000)
const MAX_FRAMES: int = 400
const TOLERANCE: float = 0.001

var _spirits_config: EmberSpiritsConfig
var _mine_config: RuneMineConfig
var _spirits_tree: AbilityMasteryTreeDef
var _mine_tree: AbilityMasteryTreeDef
var _rng: RandomNumberGenerator


func before_all() -> void:
	_spirits_config = load(SPIRITS_PATH) as EmberSpiritsConfig
	_mine_config = load(MINE_PATH) as RuneMineConfig
	_spirits_tree = load(SPIRITS_TREE_PATH) as AbilityMasteryTreeDef
	_mine_tree = load(MINE_TREE_PATH) as AbilityMasteryTreeDef


func before_each() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = 7


func _stats(ability: AbilityDef, node: MasteryNodeDef) -> EffectiveAbilityStats:
	var effects: Array[AbilityUpgradeEffect] = []
	if node != null:
		effects = node.effects
	return AbilityStats.compute(
		ability,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		effects
	)


func _form(tree: AbilityMasteryTreeDef, id: StringName) -> MasteryNodeDef:
	for node in tree.ranks[3].options:
		if node.id == id:
			return node
	return null


func _enemies() -> Array[TargetCandidate]:
	return (
		[
			TargetCandidate.create("a", ORIGIN + Vector2(120, 0), 12.0),
			TargetCandidate.create("b", ORIGIN + Vector2(150, 30), 12.0),
		]
		as Array[TargetCandidate]
	)


func _lead(spell: EmberSpiritsStartSpell, stats: EffectiveAbilityStats, frames: int) -> void:
	for _frame in frames:
		spell.lead(FRAME_MS, ORIGIN, _enemies(), stats, _rng)


func test_spirits_without_form_have_no_form_picture() -> void:
	var spell := EmberSpiritsStartSpell.create(_spirits_config, 0)
	var stats := _stats(_spirits_config, null)
	_lead(spell, stats, 10)

	var picture := EmberSpiritsPicture.create(spell, stats)
	assert_eq(picture.form, EmberSpiritsTalents.Form.NONE)
	assert_eq(picture.colossus_radius_px, 0.0)
	assert_eq(picture.orb_positions.size(), 0)
	assert_eq(picture.wisp_positions.size(), 0)


func test_the_colossus_picture_knows_the_stomp_radius() -> void:
	var node := _form(_spirits_tree, &"spirits_koloss")
	var stats := _stats(_spirits_config, node)
	var spell := EmberSpiritsStartSpell.create(_spirits_config, 0)

	var picture := EmberSpiritsPicture.create(spell, stats)
	var effect := node.effects[0] as ColossusEffect
	assert_eq(picture.form, EmberSpiritsTalents.Form.COLOSSUS)
	assert_almost_eq(picture.colossus_radius_px, effect.radius_px * stats.area_factor, TOLERANCE)


func test_wisp_orbs_fly_toward_their_target_in_the_picture() -> void:
	var stats := _stats(_spirits_config, _form(_spirits_tree, &"spirits_irrlichter"))
	var spell := EmberSpiritsStartSpell.create(_spirits_config, 0)
	var picture := EmberSpiritsPicture.create(spell, stats)
	for _frame in MAX_FRAMES:
		spell.lead(FRAME_MS, ORIGIN, _enemies(), stats, _rng)
		picture = EmberSpiritsPicture.create(spell, stats)
		if not picture.orb_positions.is_empty():
			break

	assert_gt(picture.orb_positions.size(), 0, "die Irrlichter schießen Kugeln")
	assert_eq(picture.orb_directions.size(), picture.orb_positions.size())
	assert_almost_eq(picture.orb_directions[0].length(), 1.0, TOLERANCE)
	assert_gt(picture.orb_directions[0].x, 0.0, "zu den Zielen rechts der Figur")


func test_the_time_bomb_picture_carries_the_fuse_of_the_talent() -> void:
	var node := _form(_mine_tree, &"mine_zeitbombe")
	var spell := RuneMineStartSpell.create(_mine_config, 0)
	spell.strike(_stats(_mine_config, node), ORIGIN, "a", _enemies(), _rng)

	var picture := spell.get_picture()
	assert_eq(picture.form, RuneMineTalents.Form.TIME_BOMB)
	assert_eq(picture.bomb_fuse_ms, (node.effects[0] as TimeBombEffect).fuse_ms)
	assert_false(picture.has_tar, "ohne Pechfalle")


func test_tar_and_lure_and_ban_come_from_the_talents() -> void:
	var talents := RuneMineTalents.new()
	talents.form = RuneMineTalents.Form.TIME_BOMB
	talents.bomb_fuse_ms = 3000.0
	talents.tar_slow_percent = 30.0
	talents.lure_radius_px = 140.0
	talents.ban_max_ms = 2000.0
	talents.ring_distance_px = 70.0
	var centers := PackedVector2Array([Vector2(5, 6)])

	var picture := RuneMinePicture.create(talents, centers)
	assert_true(picture.has_tar)
	assert_eq(picture.lure_radius_px, 140.0)
	assert_eq(picture.ban_centers, centers)
	assert_eq(picture.ban_radius_px, 70.0)


func test_without_ban_the_rings_do_not_ban_in_the_picture() -> void:
	var talents := RuneMineTalents.new()
	talents.form = RuneMineTalents.Form.GLYPH_RING
	talents.tar_slow_percent = 30.0

	var picture := RuneMinePicture.create(talents, PackedVector2Array([Vector2.ZERO]))
	assert_eq(picture.ban_centers.size(), 0)
	assert_false(picture.has_tar, "Pech nur um Zeitbomben")
	assert_eq(picture.bomb_fuse_ms, 0.0)
