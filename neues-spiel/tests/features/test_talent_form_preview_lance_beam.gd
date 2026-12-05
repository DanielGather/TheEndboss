extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 13a): Die Vorschau der Formen im Talente-Screen zeigt
# auch die Formen der Frostlanze (Fächer, Gletscher, Frostkern: echte Lanzen mit ihrer Optik auf
# stille Übungsziele) und des Glutstrahls (Prisma, Schweißbrenner, Leuchtfeuer: der echte Strahl).
# Stumm, die Zeit der Optik gibt nur die Vorschau vor.

const CONFIG_PATH: String = "res://src/config/mastery/talent_form_preview_config.tres"
const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const MAX_FRAMES: int = 300

var _content: GameContent
var _pool: MasteryPoolConfig
var _preview: TalentFormPreview


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent
	_pool = load(POOL_PATH) as MasteryPoolConfig


func before_each() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(false))
	AudioTestHelper.install_probe(
		[SoundEvent.Id.FROST_LANCE_CAST, SoundEvent.Id.EMBER_BEAM_IGNITE] as Array[SoundEvent.Id]
	)
	_preview = TalentFormPreview.new()
	add_child_autofree(_preview)
	_preview.setup(
		load(CONFIG_PATH) as TalentFormPreviewConfig,
		_content.dungeon.abilities,
		_content.element_config
	)


func after_each() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(false))
	AudioTestHelper.restore()


func _form_nodes(ability_id: StringName) -> Array[MasteryNodeDef]:
	return _pool.get_tree(ability_id).ranks[3].options


func test_every_lance_form_throws_lances_in_the_preview() -> void:
	for node in _form_nodes(&"frost_lance"):
		_preview.show_node(node, &"frost_lance", Color.CYAN)
		_preview._process(0.016)

		assert_true(_preview.visible, String(node.id))
		var weapon := _preview.get_view() as DungeonFireball
		assert_not_null(weapon, String(node.id))
		assert_gt(weapon.get_projectiles().size(), 0, "%s wirft sofort" % node.id)
		assert_true(_preview.is_processing())


func test_the_glacier_preview_shows_its_wall() -> void:
	_preview.show_node(_form_nodes(&"frost_lance")[1], &"frost_lance", Color.CYAN)

	var weapon := _preview.get_view() as DungeonFireball
	for _frame in MAX_FRAMES:
		_preview._process(0.05)
		if weapon.get_lance_view() != null and weapon.get_lance_view().get_wall_count() > 0:
			break

	assert_eq(weapon.get_lance_view().get_wall_count(), 1)


func test_every_beam_form_burns_in_the_preview() -> void:
	for node in _form_nodes(&"ember_beam"):
		_preview.show_node(node, &"ember_beam", Color.ORANGE)
		_preview._process(0.016)
		_preview._process(0.016)

		var beam := _preview.get_view() as EmberBeamView
		assert_not_null(beam, String(node.id))
		assert_true(beam.is_showing(), "%s brennt" % node.id)
		assert_false(beam.is_processing(), "die Zeit gibt die Vorschau vor")


func test_the_beam_forms_look_different() -> void:
	var nodes := _form_nodes(&"ember_beam")
	_preview.show_node(nodes[0], &"ember_beam", Color.ORANGE)
	_preview._process(0.016)
	assert_true((_preview.get_view() as EmberBeamView).get_form_fx().is_prism_shown())
	_preview.show_node(nodes[1], &"ember_beam", Color.ORANGE)
	_preview._process(0.016)
	assert_true((_preview.get_view() as EmberBeamView).get_form_fx().is_cone_shown())
	_preview.show_node(nodes[2], &"ember_beam", Color.ORANGE)
	_preview._process(0.016)
	assert_gt((_preview.get_view() as EmberBeamView).get_form_fx().get_trail_count(), 0)


func test_lance_and_beam_previews_are_silent() -> void:
	for ability_id: StringName in [&"frost_lance", &"ember_beam"]:
		for node in _form_nodes(ability_id):
			_preview.show_node(node, ability_id, Color.WHITE)
			_preview._process(0.016)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.FROST_LANCE_CAST), 0)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_BEAM_IGNITE), 0)


func test_ordinary_lance_talents_have_no_preview() -> void:
	_preview.show_node(
		_pool.get_tree(&"frost_lance").ranks[0].options[0], &"frost_lance", Color.CYAN
	)

	assert_false(_preview.visible)
