class_name UniqueFindMoment
extends VBoxContainer
## Der Moment, in dem nach einem Boss-Sieg ein Unikat fällt (PRD Boss-Ressourcen und Unikate 5.5):
## im Ergebnis-Bildschirm über der Auswahl die Überschrift in der Farbe der Seltenheit, je Fund das
## Symbol vor einem Licht in seiner Akzentfarbe (Shader mit Strahlen und Aufleuchten, Funken), der
## Name mit Qualität in der Akzentfarbe, Effekt und rot der Preis; bei vollem Lager der Hinweis,
## dass das Stück wartet. Dazu einmal der Ton `LEGENDARY_CARD`. Ohne Fund unsichtbar. Alle Werte und
## Texte in der `UniqueConfig`; „Animationen reduzieren“: Strahlen still, keine Funken;
## „Blitzen verringern“: kein Aufleuchten, Licht gedämpft.

const GLOW_SHADER: Shader = preload("res://src/features/boss_arena/unique_find_glow.gdshader")
## Farbe des heißen Kerns im Licht.
const CORE_COLOR: Color = Color(1.0, 0.92, 0.7)

## Die Szene des Symbols eines Items.
@export var item_icon_scene: PackedScene

var _glows: Array[ShaderMaterial] = []
var _sparks: Array[CPUParticles2D] = []
var _icons: Array[ItemIcon] = []
var _name_texts: Array[String] = []
var _waiting_label: Label = null


func _ready() -> void:
	visible = false


## Zeigt diese Funde (leer = nichts). `waiting`: die davon, die im vollen Lager warten.
func show_finds(
	drops: Array[GearDrop],
	content: GameContent,
	waiting: Array[GearDrop] = [],
	is_motion_reduced: bool = InterfaceService.is_motion_reduced(),
	is_flashing_reduced: bool = InterfaceService.is_flashing_reduced()
) -> void:
	_clear()
	visible = not drops.is_empty()
	if drops.is_empty():
		return
	var config := content.gear_affixes.unique
	var title := Label.new()
	title.text = config.find_title
	title.theme_type_variation = &"DetailTitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override(&"font_color", config.rarity_color)
	add_child(title)
	for drop in drops:
		var item := content.get_item(drop.item_id) as GridEquipmentItemDef
		if item != null and item.is_unique():
			add_child(_build_row(drop, item, content, is_motion_reduced, is_flashing_reduced))
			# Das Symbol kennt seine Knoten erst im Baum.
			_icons.back().show_item(item, true)
	_waiting_label = Label.new()
	_waiting_label.text = config.find_waiting_text
	_waiting_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waiting_label.visible = not waiting.is_empty()
	add_child(_waiting_label)
	AudioService.play(SoundEvent.Id.LEGENDARY_CARD)
	if not is_flashing_reduced:
		_flash(config.find_flash_s)


## Die Namen der gezeigten Funde (mit Qualität).
func get_name_texts() -> Array[String]:
	return _name_texts.duplicate()


## Steht der Hinweis auf ein wartendes Stück da?
func is_waiting_shown() -> bool:
	return visible and _waiting_label != null and _waiting_label.visible


## Das Licht hinter dem ersten Fund (für Tests), oder `null`.
func get_glow_material() -> ShaderMaterial:
	return _glows[0] if not _glows.is_empty() else null


## Fliegen Funken (nie mit „Animationen reduzieren“)?
func are_sparks_emitting() -> bool:
	for sparks in _sparks:
		if sparks.emitting:
			return true
	return false


func _build_row(
	drop: GearDrop,
	item: GridEquipmentItemDef,
	content: GameContent,
	is_motion_reduced: bool,
	is_flashing_reduced: bool
) -> HBoxContainer:
	var config := content.gear_affixes.unique
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", config.find_icon_size_px / 3)
	var dim := config.find_reduced_flash_factor if is_flashing_reduced else 1.0
	row.add_child(_build_icon(item, config, is_motion_reduced, dim))
	var look := QualityLook.create_unique(item, drop.quality, content)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_label := Label.new()
	name_label.text = look.name_text
	name_label.theme_type_variation = &"AccentLabel"
	name_label.add_theme_color_override(&"font_color", item.unique.accent_color)
	texts.add_child(name_label)
	_name_texts.append(look.name_text)
	for line in look.lines:
		var line_label := Label.new()
		line_label.text = line
		if look.danger_lines.has(line):
			line_label.theme_type_variation = &"DangerLabel"
		texts.add_child(line_label)
	row.add_child(texts)
	return row


## Das Symbol vor seinem Licht: ein Feld in Größe des Symbols, das Licht größer und mittig dahinter
## (ragt über das Feld hinaus), die Funken darüber.
func _build_icon(
	item: GridEquipmentItemDef, config: UniqueConfig, is_motion_reduced: bool, dim: float
) -> Control:
	var icon_size := float(config.find_icon_size_px)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2.ONE * icon_size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow_size := icon_size * config.find_glow_scale
	var glow := ColorRect.new()
	glow.color = Color.WHITE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.size = Vector2.ONE * glow_size
	glow.position = Vector2.ONE * (icon_size - glow_size) * 0.5
	var glow_material := ShaderMaterial.new()
	glow_material.shader = GLOW_SHADER
	glow_material.set_shader_parameter(&"accent_color", item.unique.accent_color)
	glow_material.set_shader_parameter(&"core_color", CORE_COLOR)
	glow_material.set_shader_parameter(&"glow_alpha", config.find_glow_alpha * dim)
	glow_material.set_shader_parameter(&"ray_alpha", config.find_ray_alpha * dim)
	glow_material.set_shader_parameter(&"ray_count", float(config.find_ray_count))
	var turns_per_s := 0.0 if is_motion_reduced else config.find_ray_turns_per_min / 60.0
	glow_material.set_shader_parameter(&"turns_per_s", turns_per_s)
	glow_material.set_shader_parameter(&"flash", 0.0)
	glow.material = glow_material
	holder.add_child(glow)
	_glows.append(glow_material)
	var sparks := _build_sparks(item.unique.accent_color, config, icon_size)
	sparks.emitting = not is_motion_reduced and config.find_spark_count > 0
	holder.add_child(sparks)
	_sparks.append(sparks)
	var icon := item_icon_scene.instantiate() as ItemIcon
	icon.icon_size_px = config.find_icon_size_px
	holder.add_child(icon)
	_icons.append(icon)
	return holder


func _build_sparks(accent: Color, config: UniqueConfig, icon_size: float) -> CPUParticles2D:
	var sparks := CPUParticles2D.new()
	sparks.amount = maxi(config.find_spark_count, 1)
	sparks.lifetime = config.find_spark_lifetime_s
	sparks.position = Vector2(icon_size * 0.5, icon_size * 0.75)
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(icon_size * 0.5, icon_size * 0.2)
	sparks.direction = Vector2.UP
	sparks.spread = 25.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = icon_size * 0.4
	sparks.initial_velocity_max = icon_size * 0.9
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 4.0
	var ramp := Gradient.new()
	ramp.set_color(0, CORE_COLOR)
	ramp.set_color(1, Color(accent, 0.0))
	sparks.color_ramp = ramp
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sparks.material = additive
	return sparks


## Das Aufleuchten beim Erscheinen: `flash` von 1 auf 0.
func _flash(duration_s: float) -> void:
	for glow_material in _glows:
		glow_material.set_shader_parameter(&"flash", 1.0)
		var tween := create_tween()
		tween.tween_method(
			func(value: float) -> void: glow_material.set_shader_parameter(&"flash", value),
			1.0,
			0.0,
			duration_s
		)


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_glows.clear()
	_sparks.clear()
	_icons.clear()
	_name_texts.clear()
	_waiting_label = null
