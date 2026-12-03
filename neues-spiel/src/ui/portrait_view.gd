class_name PortraitView
extends Control
## Ein Bild mit Schein (PRD GUI-Untermenüs P8): der Clip einer Figur vor einem runden Schein in der
## Akzentfarbe des Inhalts, für den Kopf der Detailfenster (Dungeon; Boss folgt mit P9). Die Größe
## gibt die einbindende Szene über `custom_minimum_size` vor; was übersteht, wird abgeschnitten. Das
## Bild läuft nur, wenn `set_playing(true)` es will. Ein Baustein ohne Configs.

@onready var _glow: TextureRect = %Glow
@onready var _portrait: SpritePortrait = %Portrait


## Das Bild: dieser Clip (Bildgröße des Sheets, Vergrößerung; null = nur der Schein; `smooth` =
## geglättet statt Pixel-Art), dahinter ein Schein in der Akzentfarbe mit dieser Deckkraft.
func show_portrait(
	clip: SpriteClipDef,
	frame_size: int,
	pixel_scale: float,
	accent_color: Color,
	glow_alpha: float,
	smooth: bool = false
) -> void:
	_glow.texture = PortraitTile.build_glow(accent_color, glow_alpha)
	if clip != null and _portrait.get_clip() != clip:
		_portrait.show_clip(clip, frame_size, pixel_scale, smooth)


## Lässt das Bild laufen oder hält es an (z. B. nur, solange das Fenster offen ist).
func set_playing(is_playing: bool) -> void:
	_portrait.playing = is_playing


func get_portrait() -> SpritePortrait:
	return _portrait
