class_name EnemySpriteFixture
extends RefCounted
## Test-Hilfe für die Sprite-Configs der Gegner: Sheets und Clips aus erzeugten Bildern (kein
## Verweis auf Dateien in `assets/`), damit ein Ablehnungsfall gezielt etwas kaputt macht. Die
## echten Dateien prüfen die Tests der Klassen (`ResourceScan` plus die Werte der Referenz).

const FRAME_SIZE: int = 100


## Ein Sheet aus `frame_count` leeren Bildern (eine Zeile, `FRAME_SIZE` px je Bild).
static func build_sheet(frame_count: int) -> Texture2D:
	var image := Image.create(frame_count * FRAME_SIZE, FRAME_SIZE, false, Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(image)


## Ein Clip über die Bilder 1 bis `frame_count` eines passenden Sheets, einmal abgespielt.
static func build_clip(frame_count: int, loop: bool = false) -> SpriteClipDef:
	var clip := SpriteClipDef.new()
	clip.sheet = build_sheet(frame_count)
	var frame_numbers: Array[int] = []
	for frame_number in range(1, frame_count + 1):
		frame_numbers.append(frame_number)
	clip.frames = frame_numbers
	clip.fps = 10.0
	clip.loop = loop
	return clip


## Ein gültiger Nahkämpfer: Walk 8 Bilder, Tod 4, Angriff 7 (Schlag bei Bild 4).
static func build_melee() -> MeleeSpriteDef:
	var sprite_def := MeleeSpriteDef.new()
	sprite_def.walk = build_clip(8, true)
	sprite_def.death = build_clip(4)
	sprite_def.attack = build_clip(7)
	return sprite_def


## Ein gültiger Schütze: Walk 8, Tod 4, Angriff 9 (Pfeil bei Bild 7), Pfeil-Bild 100 x 100.
static func build_ranged() -> RangedSpriteDef:
	var sprite_def := RangedSpriteDef.new()
	sprite_def.walk = build_clip(8, true)
	sprite_def.death = build_clip(4)
	sprite_def.attack = build_clip(9)
	sprite_def.arrow_texture = build_sheet(1)
	return sprite_def


## Ein gültiger Magier: Schweben 6, Tod 6, Cast aus drei Abschnitten, Strahl mit drei Bildern.
static func build_mage() -> MageSpriteDef:
	var sprite_def := MageSpriteDef.new()
	sprite_def.walk = build_clip(6, true)
	sprite_def.death = build_clip(6)
	sprite_def.cast_windup = build_clip(3)
	sprite_def.cast_active = build_clip(2)
	sprite_def.cast_recoil = build_clip(2)
	sprite_def.beam_texture = build_sheet(3)
	return sprite_def


## Ein gültiger Spucker: Walk 8, Tod 8, Spucken 8 (Bild 5 spuckt), 10 Bilder pro Sekunde.
static func build_spitter() -> SpitterSpriteDef:
	var sprite_def := SpitterSpriteDef.new()
	sprite_def.walk = build_clip(8, true)
	sprite_def.death = build_clip(8)
	sprite_def.cast = build_clip(8)
	sprite_def.release_frame = 5
	sprite_def.mouth_offset_px = Vector2(28.0, -41.0)
	sprite_def.scale = 2.0
	return sprite_def


static func problems_of(sprite_def: EnemySpriteDef) -> String:
	return " ".join(sprite_def.validate())
