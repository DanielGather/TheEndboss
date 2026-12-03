class_name PortraitTile
extends UiTile
## Eine Kachel mit Bild (PRD UI-Überarbeitung, Etappe 5 für Bosse, Etappe 7 auch für Dungeons): ein
## Clip einer Figur vor einem Schein in der Akzentfarbe des Inhalts, Name, Stufe, Bilanz und die
## Bewertung als Plakette. Bei Hover läuft das Bild, außer mit "Animationen reduzieren". Ein
## Baustein: Er kennt weder den `GameState` noch die Configs, er zeigt, was ihm die
## `show_*`-Funktionen sagen.

var _accent_color: Color = Color.WHITE
var _rating_color: Color = Color.WHITE

@onready var _portrait_area: Control = %PortraitArea
@onready var _glow: TextureRect = %Glow
@onready var _portrait: SpritePortrait = %Portrait
@onready var _name_label: Label = %NameLabel
@onready var _tier_label: Label = %TierLabel
@onready var _record_label: Label = %RecordLabel
@onready var _rating_badge: RatingBadge = %RatingBadge


func _ready() -> void:
	_rating_badge.visible = false
	hover_changed.connect(_on_hover_changed)


## Name, Stufe ("Stufe 2 / 4"; leer = keine Stufen) und Bilanz oder Fortschritt.
func show_texts(boss_name: String, tier_text: String, record_text: String) -> void:
	_name_label.text = boss_name
	_tier_label.text = tier_text
	_tier_label.visible = not tier_text.is_empty()
	_record_label.text = record_text


## Gesperrt (PRD GUI-Untermenüs P14): Die Kachel lässt sich nicht auslösen, ihre Fläche ist dunkler
## (`UiTile`), das Bild ist mit `picture_modulate` abgeblendet, und die Bilanz-Zeile (der Grund)
## steht in normaler statt blasser Textfarbe, damit sie lesbar bleibt.
func show_locked(picture_modulate: Color) -> void:
	is_locked = true
	_portrait_area.modulate = picture_modulate
	_record_label.theme_type_variation = &""


## Hält für die Bilanz-Zeile so viele Zeilen frei, und die Stufenzeile bleibt auch leer stehen:
## Kacheln mit kurzem und langem Text sind dann gleich hoch (PRD GUI-Untermenüs P14).
func reserve_record_lines(line_count: int) -> void:
	_tier_label.visible = true
	var line_spacing := _record_label.get_theme_constant(&"line_spacing")
	_record_label.custom_minimum_size.y = (
		_record_label.get_line_height() * line_count + line_spacing * (line_count - 1)
	)


## Die Bewertung (Wort und Farbe).
func show_rating(word: String, color: Color) -> void:
	_rating_color = color
	_rating_badge.show_rating(word, color)
	_rating_badge.visible = true


## Das Bild: dieser Clip (Bildgröße des Sheets, feste Vergrößerung; null = nur der Schein;
## `smooth` = geglättet statt Pixel-Art), dahinter ein Schein in der Akzentfarbe mit dieser
## Deckkraft, in einem Bildbereich dieser Höhe.
func show_portrait(
	clip: SpriteClipDef,
	frame_size: int,
	pixel_scale: float,
	accent_color: Color,
	glow_alpha: float,
	height_px: int,
	smooth: bool = false
) -> void:
	_accent_color = accent_color
	_portrait_area.custom_minimum_size.y = height_px
	_glow.texture = build_glow(accent_color, glow_alpha)
	if clip != null:
		_portrait.show_clip(clip, frame_size, pixel_scale, smooth)


func get_name_text() -> String:
	return _name_label.text


func get_tier_text() -> String:
	return _tier_label.text


func get_record_text() -> String:
	return _record_label.text


func get_rating_text() -> String:
	return _rating_badge.get_text()


func get_rating_color() -> Color:
	return _rating_color


func get_accent_color() -> Color:
	return _accent_color


func get_portrait() -> SpritePortrait:
	return _portrait


func _on_hover_changed(is_hovered: bool) -> void:
	_portrait.playing = is_hovered and not InterfaceService.is_motion_reduced()


## Ein runder Schein: in der Mitte die Akzentfarbe mit `alpha`, zum Rand durchsichtig (auch das
## Detailfenster nutzt ihn).
static func build_glow(color: Color, alpha: float) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(color, alpha))
	gradient.set_color(1, Color(color, 0.0))
	var glow := GradientTexture2D.new()
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	return glow
