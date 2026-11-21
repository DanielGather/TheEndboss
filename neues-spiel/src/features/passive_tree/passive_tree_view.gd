class_name PassiveTreeView
extends Control
## Der Passivbaum zum Ansehen und Klicken (Wunsch von Daniel vom 15.11.2026, nach Bildern eines
## Atlas-Baums): dunkler Grund mit Sternen und Leuchten, dünne Verbindungen, kleine Knoten mit
## goldenem Ring, große Knoten mit leuchtendem Kern auf einer Scheibe, Schlüsselknoten mit
## goldenen Zacken, der Start als blaue Rose. Vergebene Knoten und Verbindungen leuchten golden,
## erreichbare pulsieren. Ziehen verschiebt, das Mausrad zoomt um den Zeiger; ein Linksklick ohne
## Ziehen meldet `allocate_requested`, ein Rechtsklick `refund_requested` (Call down, signal up:
## die Seite entscheidet). Der Infokasten am Zeiger nennt Name, Art, Boni und Zustand.
##
## Ein Baustein: Er kennt den `GameState` nicht. Die Seite gibt ihm Baum, vergebene Knoten und freie
## Punkte (`show_tree`). Alle Farben und Maße stehen in der `PassiveTreeUiConfig`.

signal allocate_requested(node_id: String)
signal refund_requested(node_id: String)

## Punkte eines gezeichneten Kreises oder Rings.
const CIRCLE_POINTS: int = 48
## Schichten eines weichen Scheins (mehr = weicher).
const GLOW_LAYERS: int = 6
## Zacken des Schlüsselknotens.
const KEYSTONE_SPIKES: int = 12
## So weit reicht das Leuchten im Hintergrund um den Start, in Einheiten des Baums.
const BACKGROUND_GLOW_RADIUS: float = 1400.0

@export var ui_config: PassiveTreeUiConfig

var _tree: PassiveTree = null
var _allocated: PackedStringArray = PackedStringArray()
var _available_points: int = 0
var _zoom: float = 1.0
var _pan: Vector2 = Vector2.ZERO
var _has_view: bool = false
## Hat der Spieler die Ansicht verschoben oder gezoomt? Bis dahin passt sie sich jeder neuen Größe
## an (`reset_view`).
var _is_view_moved: bool = false
var _soft_dot: GradientTexture2D = null
var _hovered_id: String = ""
var _is_pressing: bool = false
var _is_dragging: bool = false
var _press_position: Vector2 = Vector2.ZERO
var _time_s: float = 0.0
## Sterne als Anteil der Fläche (0 bis 1) und ihre Größe in Pixeln.
var _stars: PackedVector2Array = PackedVector2Array()
var _star_sizes: PackedFloat32Array = PackedFloat32Array()
## Der gerade vergebene Knoten, um den kurz ein Lichtring läuft (leer = keiner), und wie lange noch.
var _flash_node_id: String = ""
var _flash_left_s: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	# Ein Text, damit Godot den Infokasten fragt; den Inhalt liefert `_get_tooltip`.
	tooltip_text = " "
	var star_rng := RandomNumberGenerator.new()
	star_rng.seed = 7
	for _star in ui_config.star_count:
		_stars.append(Vector2(star_rng.randf(), star_rng.randf()))
		_star_sizes.append(star_rng.randf_range(0.6, 1.8))
	_soft_dot = _build_soft_dot()
	resized.connect(_on_resized)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time_s += delta
	if _flash_left_s > 0.0:
		_flash_left_s -= delta
		if _flash_left_s <= 0.0:
			_flash_node_id = ""
	queue_redraw()


## Zeigt diesen Baum mit diesen vergebenen Knoten und freien Punkten. Beim ersten Mal steht der
## Start in der Mitte (`initial_zoom`).
func show_tree(tree: PassiveTree, allocated: PackedStringArray, available_points: int) -> void:
	if _tree != null:
		_flash_new_node(allocated)
	_tree = tree
	_allocated = allocated
	_available_points = available_points
	if not _has_view:
		reset_view()
	queue_redraw()


## Stellt die Ansicht auf den Anfang: der Start in der Mitte, Zoom `initial_zoom`, kleiner, wenn der
## ganze Baum sonst nicht ins Bild passt (Übersicht beim Öffnen).
func reset_view() -> void:
	if _tree == null or size.x <= 0.0 or size.y <= 0.0:
		return
	_zoom = clampf(_find_fitting_zoom(), ui_config.min_zoom, ui_config.max_zoom)
	_pan = Vector2.ZERO
	_has_view = true
	_is_view_moved = false
	queue_redraw()


func get_zoom() -> float:
	return _zoom


## `initial_zoom` oder der größte Zoom, bei dem jeder Knoten samt der Scheibe eines großen Knotens
## um den Start herum ins Bild passt, je nachdem, was kleiner ist.
func _find_fitting_zoom() -> float:
	var padding := ui_config.notable_radius * ui_config.notable_plate_scale
	var extent := Vector2.ZERO
	for node in _tree.get_nodes():
		extent = extent.max(node.position.abs() + Vector2.ONE * padding)
	if extent.x <= 0.0 or extent.y <= 0.0:
		return ui_config.initial_zoom
	var fitting := minf(size.x / (2.0 * extent.x), size.y / (2.0 * extent.y))
	return minf(ui_config.initial_zoom, fitting)


func world_to_screen(world_position: Vector2) -> Vector2:
	return size / 2.0 + _pan + world_position * _zoom


## Der Knoten unter diesem Punkt der Fläche (leer, wenn keiner).
func find_node_at(screen_position: Vector2) -> String:
	if _tree == null:
		return ""
	var best_id := ""
	var best_distance := INF
	for node in _tree.get_nodes():
		var distance := world_to_screen(node.position).distance_to(screen_position)
		if distance <= _radius_of(node) * _zoom + 3.0 and distance < best_distance:
			best_distance = distance
			best_id = node.id
	return best_id


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_on_mouse_moved(event as InputEventMouseMotion)
		return
	if not event is InputEventMouseButton:
		return
	var mouse_position := (event as InputEventMouseButton).position
	if event.is_action_pressed(&"passive_zoom_in"):
		_zoom_at(mouse_position, ui_config.zoom_step)
	elif event.is_action_pressed(&"passive_zoom_out"):
		_zoom_at(mouse_position, 1.0 / ui_config.zoom_step)
	elif event.is_action_pressed(&"passive_allocate"):
		_is_pressing = true
		_is_dragging = false
		_press_position = mouse_position
	elif event.is_action_released(&"passive_allocate"):
		var node_id := find_node_at(mouse_position)
		if _is_pressing and not _is_dragging and not node_id.is_empty():
			allocate_requested.emit(node_id)
		_is_pressing = false
		_is_dragging = false
	elif event.is_action_pressed(&"passive_refund"):
		var refund_id := find_node_at(mouse_position)
		if not refund_id.is_empty():
			refund_requested.emit(refund_id)
	else:
		return
	accept_event()


func _get_tooltip(at_position: Vector2) -> String:
	var node := _tree.find_node(find_node_at(at_position)) if _tree != null else null
	if node == null:
		return ""
	var lines: Array[String] = [node.display_name, _kind_text(node.kind)]
	lines.append_array(
		PassiveBonusText.build_lines(node.stats, node.percent_stats, ui_config.bonus_line_format)
	)
	if not node.description.is_empty():
		lines.append(node.description)
	lines.append(_state_text(node.id))
	return "\n".join(lines)


func _on_mouse_moved(motion: InputEventMouseMotion) -> void:
	if _is_pressing:
		if not _is_dragging:
			var moved := motion.position.distance_to(_press_position)
			_is_dragging = moved > ui_config.drag_threshold_px
		if _is_dragging:
			_pan += motion.relative
			_is_view_moved = true
	var hovered := find_node_at(motion.position)
	if hovered != _hovered_id:
		_hovered_id = hovered
	queue_redraw()


func _zoom_at(screen_position: Vector2, factor: float) -> void:
	var anchor := (screen_position - size / 2.0 - _pan) / _zoom
	_zoom = clampf(_zoom * factor, ui_config.min_zoom, ui_config.max_zoom)
	_pan = screen_position - size / 2.0 - anchor * _zoom
	_is_view_moved = true
	queue_redraw()


func _on_resized() -> void:
	if not _is_view_moved:
		reset_view()


func _draw() -> void:
	_draw_background()
	if _tree == null:
		return
	for node in _tree.get_nodes():
		if node.kind == PassiveNode.Kind.NOTABLE:
			_draw_plate(world_to_screen(node.position), _radius_of(node) * _zoom)
	for link in _tree.get_links():
		_draw_link(link[0], link[1])
	for node in _tree.get_nodes():
		_draw_node(node)


func _draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), ui_config.background_color)
	var center := world_to_screen(Vector2.ZERO)
	var glow_half := Vector2.ONE * BACKGROUND_GLOW_RADIUS * _zoom
	draw_texture_rect(
		_soft_dot,
		Rect2(center - glow_half, glow_half * 2.0),
		false,
		ui_config.background_glow_color
	)
	for index in _stars.size():
		# Die Sterne wandern beim Verschieben nur leicht mit (Tiefe).
		var star := Vector2(_stars[index].x * size.x, _stars[index].y * size.y) + _pan * 0.15
		star = Vector2(fposmod(star.x, size.x), fposmod(star.y, size.y))
		var twinkle := 0.6 + 0.4 * sin(_time_s * 1.5 + index)
		var color := ui_config.star_color
		color.a *= twinkle
		draw_circle(star, _star_sizes[index], color)
	# Zarte Kreise um den Start wie ein Ornament im Hintergrund.
	var rim := ui_config.plate_rim_color
	rim.a *= 0.35
	for radius: float in [520.0, 1000.0]:
		draw_arc(center, radius * _zoom, 0.0, TAU, CIRCLE_POINTS * 3, rim, 1.5, true)


func _draw_plate(center: Vector2, radius: float) -> void:
	var plate_radius := radius * ui_config.notable_plate_scale
	draw_circle(center, plate_radius, ui_config.plate_color)
	draw_arc(center, plate_radius, 0.0, TAU, CIRCLE_POINTS, ui_config.plate_rim_color, 1.5, true)
	var inner_rim := ui_config.plate_rim_color
	inner_rim.a *= 0.6
	draw_arc(center, plate_radius * 0.72, 0.0, TAU, CIRCLE_POINTS, inner_rim, 1.0, true)


func _draw_link(first_id: String, second_id: String) -> void:
	var first_allocated := PassiveAllocation.is_allocated(first_id, _allocated)
	var second_allocated := PassiveAllocation.is_allocated(second_id, _allocated)
	var color := ui_config.link_color
	var width := ui_config.link_width * _zoom
	if first_allocated and second_allocated:
		color = ui_config.link_allocated_color
		width *= 1.4
	elif (first_allocated or second_allocated) and _available_points > 0:
		color = ui_config.link_reachable_color
	var from := world_to_screen(_tree.find_node(first_id).position)
	var to := world_to_screen(_tree.find_node(second_id).position)
	draw_line(from, to, color, maxf(width, 1.0), true)


func _draw_node(node: PassiveNode) -> void:
	var center := world_to_screen(node.position)
	var radius := _radius_of(node) * _zoom
	var is_allocated := PassiveAllocation.is_allocated(node.id, _allocated)
	var is_reachable := (
		not is_allocated
		and _available_points > 0
		and PassiveAllocation.is_reachable(_tree, node.id, _allocated)
	)
	if is_allocated:
		_draw_glow(center, radius * 2.2, ui_config.allocated_glow_color, 1.0)
	elif is_reachable:
		var pulse := 0.55 + 0.45 * sin(_time_s * 4.0)
		_draw_glow(center, radius * 2.0, ui_config.reachable_glow_color, pulse)
	var alpha := 1.0 if is_allocated or is_reachable else ui_config.locked_alpha
	var ring := ui_config.ring_allocated_color if is_allocated else ui_config.ring_color
	ring.a *= alpha
	match node.kind:
		PassiveNode.Kind.START:
			_draw_start(center, radius, ring)
		PassiveNode.Kind.KEYSTONE:
			_draw_keystone(center, radius, ring, node.color, alpha, is_allocated)
		PassiveNode.Kind.NOTABLE:
			_draw_round_node(center, radius, ring, alpha, is_allocated)
			_draw_core(center, radius * 0.66, node.color, alpha, is_allocated)
		_:
			_draw_round_node(center, radius, ring, alpha, is_allocated)
			var dot := ring
			dot.a *= 0.8
			draw_circle(center, radius * 0.28, dot)
	if node.id == _hovered_id:
		draw_arc(center, radius + 4.0, 0.0, TAU, CIRCLE_POINTS, ui_config.hover_color, 2.0, true)
	if node.id == _flash_node_id:
		_draw_flash(center, radius)


## Der Knoten, um den gerade der Lichtring des Freischaltens läuft (leer = keiner).
func get_flash_node_id() -> String:
	return _flash_node_id


## Ein neu vergebener Knoten leuchtet kurz auf (PRD UI-Überarbeitung 5.5); mit „Animationen
## reduzieren“ nicht.
func _flash_new_node(allocated: PackedStringArray) -> void:
	if InterfaceService.is_motion_reduced():
		return
	for node_id in allocated:
		if not _allocated.has(node_id):
			_flash_node_id = node_id
			_flash_left_s = InterfaceService.get_motion().flash_duration_s


## Ein Ring, der vom Knoten weg wächst und dabei verblasst.
func _draw_flash(center: Vector2, radius: float) -> void:
	var progress := 1.0 - _flash_left_s / InterfaceService.get_motion().flash_duration_s
	var color := ui_config.ring_allocated_color
	color.a = 1.0 - progress
	draw_arc(center, radius * (1.2 + progress * 1.6), 0.0, TAU, CIRCLE_POINTS, color, 3.0, true)


func _draw_round_node(
	center: Vector2, radius: float, ring: Color, alpha: float, is_allocated: bool
) -> void:
	var fill := ui_config.node_fill_color
	fill.a *= maxf(alpha, 0.85)
	draw_circle(center, radius, fill)
	var ring_width := maxf(radius * (0.26 if is_allocated else 0.2), 1.5)
	draw_arc(center, radius - ring_width / 2.0, 0.0, TAU, CIRCLE_POINTS, ring, ring_width, true)


## Der leuchtende Kern großer Knoten und Schlüsselknoten: weich von außen nach innen heller.
func _draw_core(
	center: Vector2, radius: float, color: Color, alpha: float, is_allocated: bool
) -> void:
	var core := color
	core.a = alpha
	_draw_glow(center, radius * 1.3, core, 0.9 if is_allocated else 0.5)
	draw_circle(center, radius * 0.75, core.darkened(0.35))
	draw_circle(center, radius * 0.5, core)
	var shine := core.lightened(0.6)
	shine.a = alpha * (0.9 if is_allocated else 0.55)
	draw_circle(center + Vector2(-radius, -radius) * 0.18, radius * 0.18, shine)


func _draw_keystone(
	center: Vector2, radius: float, ring: Color, color: Color, alpha: float, is_allocated: bool
) -> void:
	var spikes := PackedVector2Array()
	for index in KEYSTONE_SPIKES * 2:
		var angle := TAU * index / (KEYSTONE_SPIKES * 2) - PI / 2.0
		var spike_radius := radius * (1.3 if index % 2 == 0 else 1.0)
		spikes.append(center + Vector2.from_angle(angle) * spike_radius)
	draw_colored_polygon(spikes, ring)
	_draw_round_node(center, radius * 0.92, ring.darkened(0.2), alpha, is_allocated)
	_draw_core(center, radius * 0.62, color, alpha, is_allocated)


## Der Start: eine blaue Rose mit goldenem Rand und acht Strahlen.
func _draw_start(center: Vector2, radius: float, ring: Color) -> void:
	_draw_glow(center, radius * 2.4, ui_config.start_core_color, 0.6)
	draw_circle(center, radius, ui_config.node_fill_color)
	for index in 8:
		var direction := Vector2.from_angle(TAU * index / 8.0)
		var length := radius * (0.95 if index % 2 == 0 else 0.6)
		draw_line(center, center + direction * length, ring, maxf(radius * 0.08, 1.0), true)
	draw_arc(center, radius, 0.0, TAU, CIRCLE_POINTS, ring, maxf(radius * 0.12, 1.5), true)
	draw_arc(center, radius * 0.55, 0.0, TAU, CIRCLE_POINTS, ui_config.start_core_color, 2.0, true)
	draw_circle(center, radius * 0.22, ui_config.start_core_color.lightened(0.4))


## Ein runder Verlauf von hell in der Mitte zu durchsichtig am Rand (ohne Stufen).
static func _build_soft_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	return texture


## Ein weicher Schein: Kreise von außen nach innen, die sich aufhellen.
func _draw_glow(center: Vector2, radius: float, color: Color, strength: float) -> void:
	for layer in GLOW_LAYERS:
		var layer_color := color
		layer_color.a = color.a * strength / GLOW_LAYERS
		draw_circle(center, radius * (1.0 - float(layer) / GLOW_LAYERS), layer_color)


func _radius_of(node: PassiveNode) -> float:
	match node.kind:
		PassiveNode.Kind.START:
			return ui_config.start_radius
		PassiveNode.Kind.NOTABLE:
			return ui_config.notable_radius
		PassiveNode.Kind.KEYSTONE:
			return ui_config.keystone_radius
	return ui_config.small_radius


func _kind_text(kind: PassiveNode.Kind) -> String:
	match kind:
		PassiveNode.Kind.START:
			return ui_config.kind_start_text
		PassiveNode.Kind.NOTABLE:
			return ui_config.kind_notable_text
		PassiveNode.Kind.KEYSTONE:
			return ui_config.kind_keystone_text
	return ui_config.kind_small_text


func _state_text(node_id: String) -> String:
	if PassiveAllocation.is_allocated(node_id, _allocated):
		return ui_config.state_allocated_text
	if PassiveAllocation.is_reachable(_tree, node_id, _allocated):
		return ui_config.state_reachable_text
	return ui_config.state_locked_text
