extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 13b): Die Vorschau der Formen im Talente-Screen zeigt
# auch die Formen der Glutgeister (Geisterschwarm wächst, Koloss groß mit Stampfring, Irrlichter
# schießen Kugeln) und der Runenmine (Springmine springt mit Spur, Glyphenkreis legt einen Ring,
# Zeitbombe tickt). Beide laufen erst still vor (`warmup_ms`), damit die Form gleich zu sehen ist.
# Stumm; die Zeit der Optik gibt nur die Vorschau vor.

const CONFIG_PATH: String = "res://src/config/mastery/talent_form_preview_config.tres"
const POOL_PATH: String = "res://src/config/mastery/mastery_pool_config.tres"
const MAX_FRAMES: int = 300

var _content: GameContent
var _pool: MasteryPoolConfig
var _config: TalentFormPreviewConfig
var _preview: TalentFormPreview


func before_all() -> void:
	_content = load("res://src/config/game_content.tres") as GameContent
	_pool = load(POOL_PATH) as MasteryPoolConfig
	_config = load(CONFIG_PATH) as TalentFormPreviewConfig


func before_each() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(false))
	(
		AudioTestHelper
		. install_probe(
			(
				[
					SoundEvent.Id.EMBER_SPIRITS_STRIKE,
					SoundEvent.Id.EMBER_SPIRIT_REFORM,
					SoundEvent.Id.RUNE_MINE_LAID,
					SoundEvent.Id.RUNE_MINE_BLAST,
				]
				as Array[SoundEvent.Id]
			)
		)
	)
	_preview = TalentFormPreview.new()
	add_child_autofree(_preview)
	_preview.setup(_config, _content.dungeon.abilities, _content.element_config)


func after_each() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(false))
	AudioTestHelper.restore()


func _form(ability_id: StringName, node_id: StringName) -> MasteryNodeDef:
	for node in _pool.get_tree(ability_id).ranks[3].options:
		if node.id == node_id:
			return node
	return null


func test_every_spirits_and_mine_form_has_a_preview() -> void:
	for ability_id: StringName in [&"ember_spirits", &"rune_mine"]:
		for node in _pool.get_tree(ability_id).ranks[3].options:
			_preview.show_node(node, ability_id, Color.ORANGE)
			_preview._process(0.016)

			assert_true(_preview.visible, String(node.id))
			assert_not_null(_preview.get_view(), String(node.id))
			assert_false(_preview.get_view().is_processing(), "die Zeit gibt die Vorschau vor")


func test_the_swarm_grows_in_the_preview() -> void:
	_preview.show_node(_form(&"ember_spirits", &"spirits_schwarm"), &"ember_spirits", Color.ORANGE)
	_preview._process(0.016)

	var view := _preview.get_view() as EmberSpiritsView
	assert_gt(
		view.get_visible_spirit_count(),
		_content.dungeon.abilities.ember_spirits.spirit_count,
		"Geister des Schwarms sind dazugekommen"
	)


func test_the_colossus_is_large_in_the_preview() -> void:
	_preview.show_node(_form(&"ember_spirits", &"spirits_koloss"), &"ember_spirits", Color.ORANGE)
	_preview._process(0.016)

	var view := _preview.get_view() as EmberSpiritsView
	assert_eq(
		view.get_body_scale(), _content.dungeon.abilities.ember_spirits.look.colossus_body_scale
	)
	assert_eq(view.get_visible_spirit_count(), 1)


func test_the_wisps_shoot_orbs_in_the_preview() -> void:
	_preview.show_node(
		_form(&"ember_spirits", &"spirits_irrlichter"), &"ember_spirits", Color.ORANGE
	)
	var view := _preview.get_view() as EmberSpiritsView
	for _frame in MAX_FRAMES:
		_preview._process(0.05)
		if view.get_form_fx().get_orb_count() > 0:
			break

	assert_gt(view.get_form_fx().get_orb_count(), 0)


func test_the_leaping_mine_leaps_in_the_preview() -> void:
	_preview.show_node(_form(&"rune_mine", &"mine_springmine"), &"rune_mine", Color.RED)
	var view := _preview.get_view() as RuneMineView
	for _frame in MAX_FRAMES:
		_preview._process(0.05)
		if view.get_form_fx().get_trail_count() > 0:
			break

	assert_gt(view.get_form_fx().get_trail_count(), 0)


func test_the_glyph_ring_is_laid_in_the_preview() -> void:
	_preview.show_node(_form(&"rune_mine", &"mine_glyphenkreis"), &"rune_mine", Color.RED)
	var view := _preview.get_view() as RuneMineView
	for _frame in MAX_FRAMES:
		if view.get_form_fx().get_ring_count() > 0:
			break
		_preview._process(0.05)

	assert_eq(view.get_form_fx().get_ring_count(), 1)


func test_the_time_bombs_tick_right_away() -> void:
	_preview.show_node(_form(&"rune_mine", &"mine_zeitbombe"), &"rune_mine", Color.RED)
	_preview._process(0.016)

	var view := _preview.get_view() as RuneMineView
	assert_gt(view.get_form_fx().get_fuse_count(), 1, "nach dem Vorlauf ticken mehrere")


func test_spirits_and_mine_previews_are_silent() -> void:
	for ability_id: StringName in [&"ember_spirits", &"rune_mine"]:
		for node in _pool.get_tree(ability_id).ranks[3].options:
			_preview.show_node(node, ability_id, Color.WHITE)
			for _frame in 20:
				_preview._process(0.05)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_SPIRITS_STRIKE), 0)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_SPIRIT_REFORM), 0)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RUNE_MINE_LAID), 0)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.RUNE_MINE_BLAST), 0)


func test_ordinary_spirits_and_mine_talents_have_no_preview() -> void:
	for ability_id: StringName in [&"ember_spirits", &"rune_mine"]:
		_preview.show_node(_pool.get_tree(ability_id).ranks[0].options[0], ability_id, Color.RED)

		assert_false(_preview.visible, String(ability_id))


func test_with_reduced_motion_the_warmed_up_form_stands_still() -> void:
	InterfaceService.apply_settings(InterfaceService.get_settings().with_reduce_motion(true))
	_preview.show_node(_form(&"rune_mine", &"mine_zeitbombe"), &"rune_mine", Color.RED)
	for _frame in 10:
		if not _preview.is_processing():
			break
		_preview._process(0.05)

	assert_false(_preview.is_processing())
	var view := _preview.get_view() as RuneMineView
	assert_gt(view.get_visible_mine_count(), 1, "das stehende Bild zeigt die vorgelaufene Form")
