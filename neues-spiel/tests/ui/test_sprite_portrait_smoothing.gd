extends GutTest

# PRD_Dungeon2_Friedhof: Das Kachelbild zeichnet Pixel-Art scharf (Nearest), eine HD-Figur
# geglättet (Linear, `EnemySpriteDef.smooth_filter`). Der Ghul dient hier nur als Clip.

const GHOUL_SPRITE: MeleeSpriteDef = preload("res://src/config/dungeon/ghoul_sprite.tres")


func test_pixel_art_stays_sharp_and_a_smooth_sprite_is_drawn_linear() -> void:
	var portrait := SpritePortrait.new()
	add_child_autofree(portrait)

	portrait.show_clip(GHOUL_SPRITE.walk, GHOUL_SPRITE.frame_size, 1.0)
	assert_eq(portrait.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)

	portrait.show_clip(GHOUL_SPRITE.walk, GHOUL_SPRITE.frame_size, 1.0, true)
	assert_eq(portrait.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR)
