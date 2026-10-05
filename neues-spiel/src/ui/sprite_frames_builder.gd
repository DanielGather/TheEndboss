class_name SpriteFramesBuilder
extends RefCounted
## Baut die `SpriteFrames` für einen `AnimatedSprite2D` aus den Clips einer Figur (Datei,
## Bildnummern, fps, loop). Dünn: Die Rechtecke rechnet `SpriteSheetMath`, hier werden sie nur in
## Godot-Objekte gefasst. Jedes Bild ist eine `AtlasTexture` (Region des Sheets, die Pixel werden
## nicht kopiert). Der Standardfilter in `project.godot` ist Nearest, die Pixel bleiben scharf. Wird
## auch vom Dungeon (Phase 8) benutzt.


## `SpriteFrames` mit einer Animation je Clip, benannt nach dem Schlüssel. Die Dauer jedes Bildes
## ist 1, die Geschwindigkeit (fps) gibt allein den Takt. Die Clips müssen gültig sein
## (`SpriteClipDef.validate`).
static func build(clips: Dictionary[StringName, SpriteClipDef], frame_size: int) -> SpriteFrames:
	var sprite_frames := SpriteFrames.new()
	# Eine neue `SpriteFrames` bringt eine leere Animation "default" mit.
	sprite_frames.remove_animation(&"default")
	for animation_name in clips:
		var clip := clips[animation_name]
		sprite_frames.add_animation(animation_name)
		sprite_frames.set_animation_speed(animation_name, clip.fps)
		sprite_frames.set_animation_loop(animation_name, clip.loop)
		for frame_rect in SpriteSheetMath.get_frame_rects(clip.frames, frame_size):
			var frame_texture := AtlasTexture.new()
			frame_texture.atlas = clip.sheet
			frame_texture.region = Rect2(frame_rect)
			sprite_frames.add_frame(animation_name, frame_texture)
	return sprite_frames
