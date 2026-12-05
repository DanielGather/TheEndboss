extends GutTest

# Neu (PRD Talentbäume der Zauber 8, Etappe 13b): Die Formen der Glutgeister sind im Kampf zu sehen.
# Der Koloss ist ein großer Geist und stampft (Ring im Umkreis seines Stoßes), die Geister des
# Geisterschwarms sind eigene, kleinere Geister, die beim Erlöschen auseinanderstieben, die
# Irrlichter schießen sichtbare Glutkugeln, die Lichterbrut lässt Irrlichter stehen. Ohne Bild der
# Talente (Boss-Kampf) bleibt alles wie bisher. Stumm geschaltet spielt die Ansicht keinen Ton.

const CONFIG_PATH: String = "res://src/config/dungeon/ember_spirits_config.tres"
const FRAME_MS: float = 16.0

var _config: EmberSpiritsConfig
var _view: EmberSpiritsView


func before_all() -> void:
	_config = load(CONFIG_PATH) as EmberSpiritsConfig


func before_each() -> void:
	_view = EmberSpiritsView.create(_config)
	add_child_autofree(_view)
	_view.set_process(false)


func after_each() -> void:
	AudioTestHelper.restore()


func _pack(count: int) -> EmberSpiritPack:
	var pack := EmberSpiritPack.new()
	pack.advance(FRAME_MS, count, 10000.0, 1000.0, 600.0, false)
	return pack


func _picture(form: EmberSpiritsTalents.Form) -> EmberSpiritsPicture:
	var picture := EmberSpiritsPicture.new()
	picture.form = form
	return picture


func test_the_colossus_is_drawn_large_and_stomps_in_its_radius() -> void:
	var picture := _picture(EmberSpiritsTalents.Form.COLOSSUS)
	picture.colossus_radius_px = 50.0

	_view.show_spirits(
		FRAME_MS,
		Vector2.ZERO,
		_pack(1),
		PackedVector2Array([Vector2(100, 0)]),
		PackedVector2Array(),
		picture
	)

	assert_eq(_view.get_body_scale(), _config.look.colossus_body_scale)
	assert_eq(_view.get_form_fx().get_stomp_count(), 1)
	_view.advance(_config.look.stomp_ms / 1000.0 + 0.01)
	assert_eq(_view.get_form_fx().get_stomp_count(), 0, "der Ring vergeht")


func test_without_picture_nothing_changes() -> void:
	_view.show_spirits(
		FRAME_MS,
		Vector2.ZERO,
		_pack(2),
		PackedVector2Array([Vector2(100, 0)]),
		PackedVector2Array()
	)

	assert_eq(_view.get_body_scale(), 1.0)
	assert_eq(_view.get_form_fx().get_stomp_count(), 0)
	assert_eq(_view.get_form_fx().get_orb_count(), 0)


func test_wisp_orbs_and_brood_are_shown() -> void:
	var picture := _picture(EmberSpiritsTalents.Form.WISPS)
	picture.orb_positions = PackedVector2Array([Vector2(30, 0), Vector2(60, 10)])
	picture.orb_directions = PackedVector2Array([Vector2.RIGHT, Vector2.RIGHT])
	picture.wisp_positions = PackedVector2Array([Vector2(90, 0)])

	_view.show_spirits(
		FRAME_MS, Vector2.ZERO, _pack(2), PackedVector2Array(), PackedVector2Array(), picture
	)

	assert_eq(_view.get_form_fx().get_orb_count(), 2)
	assert_eq(_view.get_form_fx().get_wisp_count(), 1)
	assert_eq(_view.get_body_scale(), 1.0)


func test_a_fading_swarm_spirit_bursts_into_sparks() -> void:
	var pack := _pack(2)
	pack.add_temporary(100.0)
	pack.advance(FRAME_MS, 2, 10000.0, 1000.0, 600.0, false)
	_view.show_spirits(FRAME_MS, Vector2.ZERO, pack, PackedVector2Array(), PackedVector2Array())
	assert_eq(_view.get_visible_spirit_count(), 3, "der Geist des Schwarms ist zu sehen")
	var sparks_before := _view.get_spark_count()

	pack.advance(200.0, 2, 10000.0, 1000.0, 600.0, false)
	_view.show_spirits(200.0, Vector2.ZERO, pack, PackedVector2Array(), PackedVector2Array())

	assert_eq(_view.get_visible_spirit_count(), 2)
	assert_gt(_view.get_spark_count(), sparks_before, "er stiebt auseinander")


func test_a_muted_view_is_silent() -> void:
	AudioTestHelper.install_probe(
		(
			[SoundEvent.Id.EMBER_SPIRITS_STRIKE, SoundEvent.Id.EMBER_SPIRITS_BURST]
			as Array[SoundEvent.Id]
		)
	)
	_view.is_muted = true

	_view.show_spirits(
		FRAME_MS,
		Vector2.ZERO,
		_pack(2),
		PackedVector2Array([Vector2(100, 0)]),
		PackedVector2Array([Vector2(50, 0)])
	)

	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_SPIRITS_STRIKE), 0)
	assert_eq(AudioTestHelper.count_voices(SoundEvent.Id.EMBER_SPIRITS_BURST), 0)
