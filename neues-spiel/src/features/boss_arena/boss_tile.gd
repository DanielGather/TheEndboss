class_name BossTile
extends UiTile
## Die Kachel eines Bosses in der Boss-Auswahl (PRD UI-Überarbeitung, Etappe 5): sein Bild mit einem
## Schein in seiner Akzentfarbe, Name, höchste freie Stufe, Bilanz und die Bewertung als Plakette.
## Bei Hover läuft das Bild, außer mit "Animationen reduzieren". Ein Baustein: Er kennt weder den
## `GameState` noch die Arena, er zeigt, was ihm die `show_*`-Funktionen sagen.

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


## Name, Stufe ("Stufe 2 / 4"; leer = keine Stufen) und Bilanz.
func show_texts(boss_name: String, tier_text: String, record_text: String) -> void:
	_name_label.text = boss_name
	_tier_label.text = tier_text
	_tier_label.visible = not tier_text.is_empty()
	_record_label.text = record_text


## Die Bewertung der höchsten freien Stufe.
func show_rating(word: String, color: Color) -> void:
	_rating_color = color
	_rating_badge.show_rating(word, color)
	_rating_badge.visible = true


## Das Bild des Bosses (Clip, Bildgröße, Vergrößerung und Akzentfarbe aus seinem Eintrag), dahinter
## ein Schein in der Akzentfarbe mit dieser Deckkraft, in einem Bildbereich dieser Höhe.
func show_portrait(entry: BossEntry, glow_alpha: float, height_px: int) -> void:
	_accent_color = entry.accent_color
	_portrait_area.custom_minimum_size.y = height_px
	_glow.texture = build_glow(entry.accent_color, glow_alpha)
	_portrait.show_clip(entry.portrait, entry.portrait_frame_size, entry.portrait_scale)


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
