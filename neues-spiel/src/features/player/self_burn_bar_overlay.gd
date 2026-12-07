class_name SelfBurnBarOverlay
extends ColorRect
## Die brennende Kante auf einem Balken der Oberfläche (die Lebensleiste im HUD des Dungeons; PRD
## Boss-Ressourcen und Unikate 5.4): ein Rechteck über dem Balken, nach oben und zur Seite um den
## Platz der Flammen größer, mit dem Shader der Kante (`SelfBurnMaterial`). Fängt keine Klicks.
## Ohne Brand unsichtbar.

var _burn_material: ShaderMaterial = null
var _look: SelfBurnLook = null
var _fill_share: float = 1.0


## Legt das Rechteck über `bar` (als dessen Kind) mit dem Aussehen `look`.
func attach(bar: Control, look: SelfBurnLook) -> void:
	_look = look
	_burn_material = SelfBurnMaterial.create(look)
	material = _burn_material
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	bar.add_child(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = -look.flame_width * 2.0
	offset_right = look.flame_width * 2.0
	offset_top = -(look.flame_height + 4.0)
	offset_bottom = 0.0
	resized.connect(_place)
	_place()


## Zeigt den Brand bei diesem Füllstand (0 bis 1) oder nimmt ihn weg.
func show_burn(is_burning: bool, fill_share: float) -> void:
	visible = is_burning and _burn_material != null
	_fill_share = clampf(fill_share, 0.0, 1.0)
	_place()


func _place() -> void:
	if _burn_material == null:
		return
	var bar_rect := Rect2(
		Vector2(-offset_left, -offset_top), size - Vector2(offset_right - offset_left, -offset_top)
	)
	SelfBurnMaterial.place(_burn_material, size, bar_rect, _fill_share)
