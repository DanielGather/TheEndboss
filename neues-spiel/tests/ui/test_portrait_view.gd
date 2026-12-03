extends GutTest

# Neu (PRD GUI-Untermenüs P8): `PortraitView` ist das Bild mit Schein in der Akzentfarbe für die
# Kopfzeilen der Detailfenster (Dungeon jetzt, Boss mit P9). Ohne Clip bleibt nur der Schein.

const ViewScene = preload("res://src/ui/portrait_view.tscn")

var _view: PortraitView


func before_each() -> void:
	_view = add_child_autofree(ViewScene.instantiate()) as PortraitView


func test_without_a_clip_only_the_glow_shows() -> void:
	_view.show_portrait(null, 100, 3.0, Color8(0xd6, 0xb1, 0x6a), 0.35)

	assert_null(_view.get_portrait().get_clip())
	assert_not_null((_view.get_node("%Glow") as TextureRect).texture)


func test_a_clip_is_shown_and_only_plays_when_asked() -> void:
	var sprite := load("res://src/config/dungeon/skeleton_melee_sprite.tres") as MeleeSpriteDef

	_view.show_portrait(sprite.walk, sprite.frame_size, 2.0, Color.RED, 0.35)

	assert_eq(_view.get_portrait().get_clip(), sprite.walk)
	assert_false(_view.get_portrait().playing)
	_view.set_playing(true)
	assert_true(_view.get_portrait().playing)


func test_it_clips_its_contents_and_lets_the_mouse_through() -> void:
	assert_true(_view.clip_contents)
	assert_eq(_view.mouse_filter, Control.MOUSE_FILTER_IGNORE)
