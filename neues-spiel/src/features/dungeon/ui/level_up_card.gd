class_name LevelUpCard
extends MarginContainer
## Eine Karte der Level-up-Auswahl (ein `<button className="dungeon-level-up__choice">` in
## LevelUpOverlay.tsx in TheIdle): Seltenheit (Rahmen und Beschriftung in ihrer Farbe), Art (neue
## Fähigkeit, Verbesserung oder nur Werte, farbig gekennzeichnet), Name, Stufe ("NEU" oder
## "Stufe 2 → 3"), Stärke und Beschreibung eines Upgrades aus der Config. Legendäre Karten und
## Verschmelzungen haben zusätzlich eine wandernde Glanzlinie und fliegen kurz ein. Hat die Option
## ein Bild (`card_background`), liegt es abgedunkelt hinter der Schrift, und die Schrift bekommt
## einen dunklen Umriss. Die
## ganze Karte ist ein Knopf (`%Frame`, fokussierbar: Pfeiltasten und Enter wie die Maus); der
## Inhalt liegt darüber und fängt keine Klicks. Sie entscheidet nichts, sie meldet die Wahl.

## Der Spieler hat dieses Upgrade gewählt (Klick oder Enter).
signal chosen(option_id: String)
## Der Spieler will diese Karte verbannen (Knopf oben rechts, PRD_Verbrauchsgueter_Verbannen 5).
signal banish_requested(option_id: String)

const ShimmerShader = preload("res://src/ui/card_shimmer.gdshader")

var _option_id: String = ""
var _rarity: UpgradeRarity.Rarity = UpgradeRarity.Rarity.COMMON
var _kind: UpgradeKind.Kind = UpgradeKind.Kind.IMPROVEMENT
## Hat die Option ein Kartenbild (der Rahmen zeichnet dann nur den Rand)?
var _has_background: bool = false

@onready var _background: PanelContainer = %Background
@onready var _background_image: TextureRect = %BackgroundImage
@onready var _background_dim: ColorRect = %BackgroundDim
@onready var _frame: Button = %Frame
@onready var _rarity_label: Label = %RarityLabel
@onready var _stage_label: Label = %StageLabel
@onready var _shimmer: ColorRect = %Shimmer
@onready var _kind_badge: PanelContainer = %KindBadge
@onready var _kind_label: Label = %KindLabel
@onready var _name_label: Label = %NameLabel
@onready var _strength_label: Label = %StrengthLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _picks_label: Label = %PicksLabel
@onready var _note_label: Label = %NoteLabel
@onready var _banish_button: Button = %BanishButton


func _ready() -> void:
	_frame.pressed.connect(_on_frame_pressed)
	_banish_button.pressed.connect(func() -> void: banish_requested.emit(_option_id))
	_update_pivot()
	# Hover und Fokus heben die Karte leicht an (PRD UI-Überarbeitung 5.7).
	_frame.mouse_entered.connect(UiMotion.hover.bind(self, true))
	_frame.mouse_exited.connect(UiMotion.hover.bind(self, false))
	_frame.focus_entered.connect(UiMotion.hover.bind(self, true))
	_frame.focus_exited.connect(UiMotion.hover.bind(self, false))


## Zeigt diese Option; die Stärke kommt aus ihrem Effekt (`describe_strength`), die Art ebenfalls
## (`get_kind`), Texte und Farben der Art aus der `ui_config`. `picks_taken` ist, wie oft die
## Option in diesem Lauf schon gewählt wurde (für die Anzeige, wie oft sie noch geht).
func show_option(
	option: AbilityUpgradeOption,
	ui_config: DungeonUiConfig,
	picks_taken: int = 0,
	pool: UpgradePoolConfig = null
) -> void:
	_option_id = option.id
	_rarity = option.rarity
	var shown_rarity := UpgradeRarity.Rarity.FUSION if option.is_spell_fusion() else option.rarity
	var rarity_color := (pool if pool != null else UpgradePoolConfig.new()).get_color(shown_rarity)
	_rarity_label.text = (
		ui_config.rarity_completion_text
		if option.is_completion()
		else ui_config.get_rarity_text(shown_rarity)
	)
	_rarity_label.add_theme_color_override(&"font_color", rarity_color)
	_stage_label.text = ui_config.get_stage_text(picks_taken)
	# Karten ohne Wahl-Grenze (Schaden, AOE-Radius, Tempo in mehreren Seltenheiten) haben keine
	# Stufe: Jede Seltenheit ist eine eigene Option.
	_stage_label.visible = option.has_pick_limit()
	var stack_effect := option.get_effect_for_stack(picks_taken + 1)
	_kind = stack_effect.get_kind()
	var kind_color := ui_config.get_kind_color(_kind)
	_name_label.text = option.label
	_strength_label.text = stack_effect.describe_strength(ui_config.strength_texts)
	_strength_label.add_theme_color_override(&"font_color", kind_color)
	_description_label.text = option.description
	show_note("")
	_picks_label.text = ui_config.get_picks_text(option, picks_taken)
	_kind_label.text = ui_config.get_kind_text(_kind)
	_kind_label.add_theme_color_override(&"font_color", ui_config.upgrade_kind_badge_text_color)
	_kind_badge.add_theme_stylebox_override(&"panel", _build_badge_style(kind_color))
	_has_background = option.card_background != null
	_tint_frame(rarity_color, _has_background)
	_show_background(option.card_background, ui_config)
	custom_minimum_size.x = ui_config.level_up_card_min_width_px
	var is_special := UpgradeRarity.is_special(option.rarity)
	_shimmer.visible = is_special
	if is_special:
		_start_shimmer(ui_config, rarity_color)
		_play_entry(ui_config)


## Zeigt einen Warnhinweis auf der Karte (Wandlung: „Feuersturm ist danach nicht mehr möglich“,
## PRD Fähigkeiten-Wandlung 7.1); leer blendet ihn aus.
func show_note(note: String) -> void:
	_note_label.text = note
	_note_label.visible = not note.is_empty()


## Der Warnhinweis, der gerade zu sehen ist (leer ohne).
func get_note() -> String:
	return _note_label.text if _note_label.visible else ""


## Zeigt den Knopf zum Verbannen (nur, wenn die Karte jetzt verbannt werden darf) mit Text und
## Tooltip.
func show_banish(is_banishable: bool, button_text: String, tooltip: String) -> void:
	_banish_button.visible = is_banishable
	_banish_button.text = button_text
	_banish_button.tooltip_text = tooltip


func is_banish_shown() -> bool:
	return _banish_button.visible


## Eine Option der Wegmarke: Rahmen und Seltenheit in ihrer Akzentfarbe (Regel 14), ohne die Zeile,
## wie oft sie wählbar ist (jede höchstens einmal je Lauf).
func show_waypoint(accent: Color) -> void:
	_tint_frame(accent, _has_background)
	_rarity_label.add_theme_color_override(&"font_color", accent)
	_picks_label.visible = false


## Die Karte fährt ein (nach dem Verbannen ihrer Vorgängerin).
func play_entry(ui_config: DungeonUiConfig) -> void:
	_play_entry(ui_config)


## Sperrt oder gibt die Karte frei (gegen versehentliche Klicks direkt nach dem Erscheinen).
func set_locked(is_locked: bool) -> void:
	_frame.disabled = is_locked
	_banish_button.disabled = is_locked


## Die Seltenheit der gezeigten Option.
func get_rarity() -> UpgradeRarity.Rarity:
	return _rarity


## Die Art der gezeigten Option.
func get_kind() -> UpgradeKind.Kind:
	return _kind


func get_option_id() -> String:
	return _option_id


## Der Knopf der Karte (für Fokus und Nachbarn der Tastatur).
func get_button() -> Button:
	return _frame


## Die Glanzlinie: ein Shader auf einem Rechteck über der Karte, Farbe der Seltenheit.
func _start_shimmer(ui_config: DungeonUiConfig, rarity_color: Color) -> void:
	var material := ShaderMaterial.new()
	material.shader = ShimmerShader
	material.set_shader_parameter(&"shimmer_color", rarity_color.lightened(0.5))
	material.set_shader_parameter(&"band_width", ui_config.shimmer_width)
	material.set_shader_parameter(&"period_s", ui_config.shimmer_period_ms / 1000.0)
	material.set_shader_parameter(&"strength", ui_config.shimmer_strength)
	_shimmer.material = material


## Die Karte fährt kurz ein: von kleiner und durchsichtig auf ihre Größe. Läuft auch in der Pause.
func _play_entry(ui_config: DungeonUiConfig) -> void:
	if (
		ui_config.card_entry_duration_ms <= 0.0
		or not is_inside_tree()
		or InterfaceService.is_motion_reduced()
	):
		return
	var duration_s := ui_config.card_entry_duration_ms / 1000.0
	modulate.a = 0.0
	scale = Vector2.ONE * ui_config.card_entry_start_scale
	_update_pivot()
	var entry := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel()
	entry.tween_property(self, "modulate:a", 1.0, duration_s)
	(
		entry
		. tween_property(self, "scale", Vector2.ONE, duration_s)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)


## Die Karte skaliert um ihre Mitte (auch beim Anheben durch `UiMotion.hover`).
func _update_pivot() -> void:
	pivot_offset_ratio = Vector2(0.5, 0.5)


## Das Kennzeichen: ein Streifen in der Farbe der Art über die ganze Breite der Karte.
func _build_badge_style(kind_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = kind_color
	style.set_corner_radius_all(4)
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style


## Der Rahmen der Karte nimmt die Farbe der Art an: ruhig dünn, beim Darüberfahren dicker. Auf
## einem Bild zeichnet er nur den Rand; seine halbdurchsichtige Fläche würde das Bild beim
## Darüberfahren fast verdecken.
func _tint_frame(kind_color: Color, has_background: bool) -> void:
	for state: StringName in [&"normal", &"hover", &"hover_pressed", &"pressed"]:
		var tinted := _frame.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		tinted.border_color = kind_color
		tinted.set_border_width_all(2 if state == &"normal" else 4)
		if has_background:
			tinted.draw_center = false
		_frame.add_theme_stylebox_override(state, tinted)


## Das Bild der Option hinter der Schrift: auf die Rundung des Rahmens zugeschnitten (die Fläche von
## `%Background` dient nur als Maske), abgedunkelt, und jede Zeile bekommt einen dunklen Umriss.
## Ohne Bild bleibt die Karte einfarbig.
func _show_background(texture: Texture2D, ui_config: DungeonUiConfig) -> void:
	_background.visible = texture != null
	if texture == null:
		return
	var mask := _frame.get_theme_stylebox(&"normal").duplicate() as StyleBoxFlat
	mask.bg_color = Color.WHITE
	mask.draw_center = true
	mask.set_border_width_all(0)
	mask.set_content_margin_all(0.0)
	_background.add_theme_stylebox_override(&"panel", mask)
	_background_image.texture = texture
	_background_dim.color = ui_config.card_background_dim_color
	for label: Label in [
		_rarity_label,
		_stage_label,
		_name_label,
		_strength_label,
		_description_label,
		_note_label,
		_picks_label,
	]:
		label.add_theme_constant_override(
			&"outline_size", ui_config.card_background_text_outline_px
		)
		label.add_theme_color_override(
			&"font_outline_color", ui_config.card_background_text_outline_color
		)


func _on_frame_pressed() -> void:
	if _frame.disabled:
		return
	chosen.emit(_option_id)
