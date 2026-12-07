class_name SelfBurnEdge
extends Node2D
## Die brennende Kante der Lebensleiste über der Figur (PRD Boss-Ressourcen und Unikate 5.4,
## Selbstbrand): ein Rechteck um die Leiste mit dem Shader der Kante (`SelfBurnMaterial`) und
## Funken, die von der Kante aufsteigen. Kind der `PlayerHealthBar` (Ursprung = Körpermitte der
## Figur); sie ruft `show_burn` jedes Bild. Ohne Brand unsichtbar. Mit „Animationen reduzieren“
## fliegen keine Funken.

## Aussehen (Farben, Flammen, Funken).
@export var look: SelfBurnLook

var _burn_material: ShaderMaterial = null
var _sparks: CPUParticles2D = null
var _quad: Rect2 = Rect2()
var _fill_share: float = -1.0
var _is_burning: bool = false
var _sparks_allowed: bool = true
var _white: ImageTexture = null


## Zeigt den Brand an der Leiste `bar_rect` (relativ zur Körpermitte) mit diesem Füllstand; ohne
## Brand (`is_burning` falsch) verschwindet alles.
func show_burn(is_burning: bool, bar_rect: Rect2, fill_share: float) -> void:
	if look == null:
		return
	if _burn_material == null:
		_build()
	_is_burning = is_burning
	visible = is_burning
	_sparks.emitting = is_burning and _sparks_allowed and fill_share > 0.0
	if not is_burning:
		return
	var margin := Vector2(look.flame_width * 2.0, look.flame_height + 4.0)
	var quad := Rect2(
		bar_rect.position - margin, bar_rect.size + Vector2(margin.x * 2.0, margin.y + 4.0)
	)
	var share := clampf(fill_share, 0.0, 1.0)
	_sparks.position = Vector2(bar_rect.position.x + bar_rect.size.x * share, bar_rect.position.y)
	if quad == _quad and is_equal_approx(share, _fill_share):
		return
	_quad = quad
	_fill_share = share
	SelfBurnMaterial.place(
		_burn_material, quad.size, Rect2(bar_rect.position - quad.position, bar_rect.size), share
	)
	queue_redraw()


## Brennt die Kante gerade?
func is_burning() -> bool:
	return _is_burning


## Fliegen gerade Funken (nie mit „Animationen reduzieren“)?
func are_sparks_emitting() -> bool:
	return _sparks != null and _sparks.emitting


func _build() -> void:
	_burn_material = SelfBurnMaterial.create(look)
	material = _burn_material
	_sparks_allowed = not InterfaceService.is_motion_reduced() and look.edge_spark_count > 0
	_sparks = SelfBurnSparks.build(look, maxi(look.edge_spark_count, 1), 0.6)
	_sparks.emission_rect_extents = Vector2(1.0, 2.0)
	_sparks.initial_velocity_min = look.spark_rise_speed * 0.4
	_sparks.initial_velocity_max = look.spark_rise_speed
	add_child(_sparks)
	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	_white = ImageTexture.create_from_image(image)


func _draw() -> void:
	if _white != null and _quad.has_area():
		draw_texture_rect(_white, _quad, false)
