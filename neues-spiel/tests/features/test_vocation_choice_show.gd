extends GutTest

# Nachbesserung 4 (PRD Berufungen und Passivbaum 4.5): Im Wahl-Moment wächst die Karte von ihrer
# Oberkante aus (deckt die Unterzeile darüber nicht zu), und kein Funke liegt über der Karte (Name
# und Text bleiben lesbar). Danach hat die Karte ihren alten Drehpunkt (Hover-Wachsen).

const UI_CONFIG_PATH: String = "res://src/config/meta/vocations/vocation_ui_config.tres"
const STEP_S: float = 0.05

var _show: VocationChoiceShow
var _card: Control


func before_each() -> void:
	var stage := Control.new()
	stage.size = Vector2(1920.0, 1080.0)
	add_child_autofree(stage)
	_card = Control.new()
	_card.position = Vector2(800.0, 350.0)
	_card.size = Vector2(340.0, 520.0)
	_card.pivot_offset_ratio = Vector2(0.5, 0.5)
	stage.add_child(_card)
	_show = VocationChoiceShow.new()
	_show.ui_config = load(UI_CONFIG_PATH) as VocationUiConfig
	_show.size = stage.size
	stage.add_child(_show)


func _play() -> void:
	_show.play(_card, [] as Array[Control], VocationFixture.vocation(&"erste"), null)


func test_the_card_grows_downward_and_keeps_its_top_edge() -> void:
	var top_before := _card.get_global_rect().position.y

	_play()
	_show.advance(_show.ui_config.rise_s)

	assert_gt(_card.scale.x, 1.0, "die Karte ist gewachsen")
	assert_almost_eq(_card.get_global_rect().position.y, top_before, 0.5)


func test_no_spark_lies_on_the_card() -> void:
	_play()
	var seen := 0
	var on_card: Array[Vector2] = []
	while _show.is_running():
		var card_rect := _card.get_global_rect()
		for place in _show.get_spark_places():
			seen += 1
			if card_rect.has_point(place + _show.global_position):
				on_card.append(place)
		_show.advance(STEP_S)

	assert_gt(seen, 0, "es gab Funken")
	assert_eq(on_card, [] as Array[Vector2])


func test_after_the_moment_the_card_has_its_old_pivot() -> void:
	_play()

	_show.skip()

	assert_eq(_card.pivot_offset_ratio, Vector2(0.5, 0.5))
	assert_eq(_show.get_spark_places(), [] as Array[Vector2])
