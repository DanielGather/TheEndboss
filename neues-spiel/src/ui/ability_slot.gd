class_name AbilitySlot
extends VBoxContainer
## Ein Platz der Fähigkeitenleiste: ein quadratischer Rahmen mit dem Symbol der Fähigkeit (oder
## einem Ersatzzeichen, solange es kein Bild gibt), darunter die Taste aus der InputMap (Regel 3).
## Klingt die Fähigkeit ab, deckt eine dunkle Fläche das Symbol ab und schrumpft von oben nach
## unten; ab `min_remaining_text_ms` steht die Restzeit in ganzen Sekunden darauf. Ein freier Platz
## (für eine spätere Fähigkeit) ist abgeblendet und zeigt nur die Taste. Der Platz des gebundenen
## Zaubers sieht ohne gebundenen Zauber genauso aus (`set_available`) und blitzt kurz auf, wenn sein
## Auslöser zündet (`flash`).
##
## Ein Baustein: Er kennt weder den `GameState` noch die Arena. Wer ihn einsetzt, sagt ihm den
## Platz (`show_slot`) und je Frame die Abklingzeit (`show_cooldown`). Er fängt keine Klicks.

var _slot_def: AbilityBarSlotDef = null
var _config: AbilityBarConfig = null
## Ein Bild statt des `icon` des Platzes (der gewählte Start-Zauber); `null` = das des Platzes.
var _icon_override: Texture2D = null
## Steht die Fähigkeit gerade zur Verfügung? Ohne sieht der Platz frei aus (gebundener Zauber).
var _is_available: bool = true
## Die Fläche des Aufblitzens über dem Symbol (entsteht in `_ready`) und ihr Verblassen.
var _flash_overlay: ColorRect = null
var _flash_tween: Tween = null

@onready var _frame: PanelContainer = %Frame
@onready var _icon: TextureRect = %Icon
@onready var _placeholder: Label = %Placeholder
@onready var _cooldown_overlay: ColorRect = %CooldownOverlay
@onready var _cooldown_label: Label = %CooldownLabel
@onready var _key_label: Label = %KeyLabel


func _ready() -> void:
	_flash_overlay = ColorRect.new()
	_flash_overlay.name = "FlashOverlay"
	_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_overlay.visible = false
	_frame.add_child(_flash_overlay)
	_refresh()


## Zeigt diesen Platz mit dem Aussehen der Config. Vor dem Einhängen gespeichert, in `_ready`
## angewandt.
func show_slot(slot_def: AbilityBarSlotDef, config: AbilityBarConfig) -> void:
	_slot_def = slot_def
	_config = config
	if is_node_ready():
		_refresh()


## Zeigt dieses Bild statt des `icon` des Platzes; `null` = wieder das des Platzes.
func show_icon(texture: Texture2D) -> void:
	if texture == _icon_override:
		return
	_icon_override = texture
	if is_node_ready():
		_refresh()


## Steht die Fähigkeit zur Verfügung? Ohne sieht der Platz wie ein freier aus.
func set_available(is_available: bool) -> void:
	if is_available == _is_available:
		return
	_is_available = is_available
	if is_node_ready():
		_refresh()


## Lässt den Platz in `color` aufblitzen und in `duration_ms` verblassen.
func flash(color: Color, duration_ms: float) -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_overlay.color = color
	_flash_overlay.visible = color.a > 0.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_overlay, "color:a", 0.0, duration_ms / 1000.0)
	_flash_tween.tween_callback(_flash_overlay.hide)


## Blitzt der Platz gerade?
func is_flashing() -> bool:
	return _flash_overlay != null and _flash_overlay.visible and _flash_overlay.color.a > 0.0


## Das Bild, das der Platz gerade zeigt (`null` ohne Bild).
func get_icon() -> Texture2D:
	return _icon.texture


## Der Platz, den der Baustein zeigt (`null` vor `show_slot`).
func get_slot_def() -> AbilityBarSlotDef:
	return _slot_def


## Die Abklingzeit: `progress` 1 = gerade benutzt, 0 = bereit (`AbilityCooldown.get_progress`),
## dazu die Restzeit in Millisekunden für die Zahl.
func show_cooldown(progress: float, remaining_ms: float) -> void:
	var covered_fraction := clampf(progress, 0.0, 1.0) if remaining_ms > 0.0 else 0.0
	_cooldown_overlay.visible = covered_fraction > 0.0
	_cooldown_overlay.anchor_top = 1.0 - covered_fraction
	_cooldown_label.text = format_remaining(remaining_ms, _config.min_remaining_text_ms)
	_cooldown_label.visible = not _cooldown_label.text.is_empty()


## Die Restzeit als Zahl auf dem Platz: ganze Sekunden, aufgerundet ("5", ..., "1"); unter
## `min_text_ms` (und bei 0) leer.
static func format_remaining(remaining_ms: float, min_text_ms: float) -> String:
	if remaining_ms <= 0.0 or remaining_ms < min_text_ms:
		return ""
	return str(ceili(remaining_ms / 1000.0))


func _refresh() -> void:
	if _slot_def == null or _config == null:
		return
	var frame_size := Vector2(_config.slot_size_px, _config.slot_size_px)
	_frame.custom_minimum_size = frame_size
	_icon.custom_minimum_size = Vector2(_config.icon_size_px, _config.icon_size_px)
	_cooldown_overlay.color = _config.cooldown_overlay_color
	_key_label.text = InputActionText.get_key_text(_slot_def.action)

	var icon := _icon_override if _icon_override != null else _slot_def.icon
	var has_ability := _slot_def.has_ability() and _is_available
	var has_icon := has_ability and icon != null
	_icon.texture = icon if has_icon else null
	_icon.visible = has_icon
	_placeholder.text = _slot_def.placeholder_text if has_ability else ""
	_placeholder.visible = has_ability and not has_icon
	_frame.modulate.a = 1.0 if has_ability else _config.empty_slot_alpha
	show_cooldown(0.0, 0.0)
