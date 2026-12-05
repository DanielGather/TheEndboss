extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 7): Über der Beschreibung eines Form-Talents (Rang 4 des
# Kettenblitzes und des Pulsschlags) läuft eine kleine Vorschau mit dem echten Zauber und seiner
# Optik, stumm; bei jedem anderen Talent ist sie weg. Mit „Animationen reduzieren“ steht das Bild.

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
		[SoundEvent.Id.CHAIN_LIGHTNING_CAST, SoundEvent.Id.PULSE_CAST] as Array[SoundEvent.Id]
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


func _node(ability_id: StringName, node_id: StringName) -> MasteryNodeDef:
	for rank in _pool.get_tree(ability_id).ranks:
		for node in rank.options:
			if node.id == node_id:
				return node
	return null


func _form_nodes(ability_id: StringName) -> Array[MasteryNodeDef]:
	return _pool.get_tree(ability_id).ranks[3].options


func test_the_config_is_valid() -> void:
	assert_eq((load(CONFIG_PATH) as TalentFormPreviewConfig).validate(), [] as Array[String])


func test_every_form_of_both_trees_shows_a_running_preview() -> void:
	for ability_id: StringName in [&"chain_lightning", &"pulse"]:
		for node in _form_nodes(ability_id):
			_preview.show_node(node, ability_id, Color.YELLOW)
			_preview._process(0.016)

			assert_true(_preview.visible, String(node.id))
			assert_not_null(_preview.get_fx())
			assert_gt(_preview.get_fx().get_active_count(), 0, "%s wirkt sofort" % node.id)
			assert_true(_preview.is_processing())


func test_only_the_preview_moves_the_time_of_its_optics() -> void:
	_preview.show_node(_form_nodes(&"chain_lightning")[2], &"chain_lightning", Color.YELLOW)

	assert_false(_preview.get_fx().is_processing())


func test_an_ordinary_talent_hides_the_preview() -> void:
	_preview.show_node(_form_nodes(&"pulse")[0], &"pulse", Color.RED)

	_preview.show_node(_pool.get_tree(&"pulse").ranks[0].options[0], &"pulse", Color.RED)

	assert_false(_preview.visible)
	assert_false(_preview.is_processing())


func test_fireball_talents_have_no_preview() -> void:
	_preview.show_node(_pool.get_tree(&"fireball").ranks[5].options[0], &"fireball", Color.ORANGE)

	assert_false(_preview.visible)


func test_the_preview_is_silent() -> void:
	for node in _form_nodes(&"chain_lightning"):
		_preview.show_node(node, &"chain_lightning", Color.YELLOW)
		_preview._process(0.016)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.CHAIN_LIGHTNING_CAST), 0)


func test_the_preview_casts_again_after_its_interval() -> void:
	var config := load(CONFIG_PATH) as TalentFormPreviewConfig
	_preview.show_node(_form_nodes(&"pulse")[2], &"pulse", Color.RED)
	_preview._process(0.016)
	var waves := (_preview.get_fx() as PulseFx).get_waves()

	for _frame in MAX_FRAMES:
		_preview._process(0.05)
		if (_preview.get_fx() as PulseFx).get_active_count() >= 2:
			break

	assert_gte((_preview.get_fx() as PulseFx).get_active_count(), 2, "Zwillingspuls: zweiter Ring")
	assert_lt(config.cast_interval_ms, MAX_FRAMES * 50.0)
	assert_false(waves.is_empty())


func test_with_reduced_motion_the_preview_stands_still() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))

	_preview.show_node(_form_nodes(&"chain_lightning")[2], &"chain_lightning", Color.YELLOW)
	for _frame in MAX_FRAMES:
		if not _preview.is_processing():
			break
		_preview._process(0.016)

	assert_true(_preview.visible)
	assert_false(_preview.is_processing(), "steht nach dem Wurf still")
	assert_gt(_preview.get_fx().get_active_count(), 0, "ein stehendes Bild des Wurfs")
