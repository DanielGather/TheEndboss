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
## Seit PRD Stäbe/Runen/Passivbaum 7.6: Die Suche lässt Treffer leuchten und dunkelt den Rest ab;
## beim Überfahren zeichnet die Ansicht den kürzesten Weg zum Knoten und nennt seine Punkte und die
## Wert-Vorschau (Gewinn grün, Verlust rot); Ringlinien, Sektorgrenzen und Sektornamen geben
## Orientierung; Fassungen sind eckig und zeigen ihr Relikt als Stein. Gezeichnet wird nur, was im
## Fenster liegt.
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

## Liefert die Wert-Vorschau zu Knoten, die dazukämen (ihre IDs -> `PassivePowerPreview`). Die Seite
## setzt sie; ohne sie zeigt der Infokasten keine Vorschau.
var power_preview_provider: Callable = Callable()
## Liefert zu den Effekten eines Knotens den Hinweis „wirkt nicht mit …“ (`SpellFit`); leer = alles
## wirkt. Ungültig = kein Hinweis.
var spell_fit_provider: Callable = Callable()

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
## Die gerade vergebenen Knoten, um die kurz ein Lichtring läuft und Funken fliegen, und wie lange
## noch.
var _flash_ids: PackedStringArray = PackedStringArray()
var _flash_left_s: float = 0.0
## Die Ringe und Sektoren zur Orientierung (`show_layout`).
var _ring_radii: Array[float] = []
var _zones: Array[PassiveZoneDef] = []
var _outer_radius: float = 0.0
## Die Treffer der Suche; `_is_searching`, solange im Suchfeld etwas steht.
var _search_hits: PackedStringArray = PackedStringArray()
var _is_searching: bool = false
## Der kürzeste Weg zum überfahrenen Knoten (leer, wenn er vergeben ist oder keiner überfahren
## wird).
var _path_preview: PackedStringArray = PackedStringArray()
## Die Relikte in den Fassungen (Knoten-ID -> Stein).
var _socket_gems: Dictionary[String, PassiveSocketGem] = {}
## Die Zeilen des Infokastens, der gerade gezeigt wird (`_make_custom_tooltip`).
var _tooltip_lines: Array[PassiveTooltipLine] = []
## Die Config des Baums (`show_layout`): Sektor-Schwellen, Themen, große Fassung.
var _config: PassiveTreeConfig = null
## Die großen Fassungen (Knoten-IDs), länglich gezeichnet.
var _large_socket_ids: PackedStringArray = PackedStringArray()
## Das Thema der Meisterschaften je großem Knoten (Knoten-ID -> Thema).
var _notable_themes: Dictionary[String, PassiveSpecializationThemeDef] = {}
## Große Knoten, deren Scheibe schimmert (`shimmer_theme_ids`).
var _shimmer_ids: PackedStringArray = PackedStringArray()
## Vergebene große Knoten, deren Thema noch eine offene Wahl hat (`show_open_choices`).
var _open_choice_ids: PackedStringArray = PackedStringArray()
## Der Zähler je Hauptsektor am Außenrand, neu bei jedem `show_tree`/`show_layout`.
var _sector_counters: Dictionary[PassiveZone.Zone, PassiveSectorCounter] = {}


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
			_flash_ids = PackedStringArray()
	queue_redraw()


## Zeigt diesen Baum mit diesen vergebenen Knoten und freien Punkten. Beim ersten Mal steht der
## Start in der Mitte (`initial_zoom`).
func show_tree(tree: PassiveTree, allocated: PackedStringArray, available_points: int) -> void:
	if _tree != null:
		_flash_new_node(allocated)
	_tree = tree
	_allocated = allocated
	_available_points = available_points
	_update_path_preview()
	_update_sector_counters()
	if not _has_view:
		reset_view()
	queue_redraw()


## Die Ringe und Sektoren des Baums für die Orientierung im Hintergrund.
func show_layout(config: PassiveTreeConfig) -> void:
	var is_first_layout := _zones.is_empty()
	_ring_radii = config.ring_radius.duplicate()
	_outer_radius = config.keystone_radius
	_zones.clear()
	for zone_def in config.zones:
		if zone_def != null:
			_zones.append(zone_def)
	_read_specialization_layout(config)
	_update_sector_counters()
	# Die Sektornamen gehören mit ins Bild: beim ersten Mal neu einpassen.
	if is_first_layout and _has_view and not _is_view_moved:
		reset_view()
	queue_redraw()


## Die vergebenen großen Knoten, deren Thema noch keine Meisterschaft gewählt hat; sie tragen ein
## Zeichen (PRD Berufungen und Passivbaum 5.4, Etappe 8).
func show_open_choices(notable_ids: PackedStringArray) -> void:
	_open_choice_ids = notable_ids
	queue_redraw()


func get_open_choice_ids() -> PackedStringArray:
	return _open_choice_ids


## Die Radien der Ringlinien.
func get_ring_radii() -> Array[float]:
	return _ring_radii


## Die Namen der Hauptsektoren am Außenrand.
func get_sector_names() -> Array[String]:
	var names: Array[String] = []
	for zone_def in _zones:
		if zone_def.way_bonus != null:
			names.append(zone_def.display_name)
	return names


## Sucht in Namen und Wirkung: Treffer leuchten, der Rest wird abgedunkelt. Eine leere Suche hebt
## das auf. Gibt die Zahl der Treffer zurück.
func set_search(query: String) -> int:
	_is_searching = not query.strip_edges().is_empty()
	_search_hits = PassiveSearch.find(_tree, query, ui_config.bonus_line_format)
	queue_redraw()
	return _search_hits.size()


func get_search_hits() -> PackedStringArray:
	return _search_hits


## Der Weg der Weg-Vorschau zum überfahrenen Knoten (er selbst zuletzt).
func get_path_preview() -> PackedStringArray:
	return _path_preview


## Die Relikte in den Fassungen (Knoten-ID der Fassung -> Stein).
func show_socket_gems(gems: Dictionary[String, PassiveSocketGem]) -> void:
	_socket_gems = gems
	queue_redraw()


func has_socket_gem(node_id: String) -> bool:
	return _socket_gems.has(node_id)


## Zoomt um die Mitte des Fensters (die Knöpfe „Kleiner“ und „Größer“).
func zoom_by(factor: float) -> void:
	_zoom_at(size / 2.0, factor)


## Wie viele Knoten gerade im Fenster liegen (nur die werden gezeichnet).
func count_visible_nodes() -> int:
	var count := 0
	if _tree == null:
		return count
	for node in _tree.get_nodes():
		if _is_on_screen(world_to_screen(node.position), _radius_of(node) * _zoom):
			count += 1
	return count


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
	var fitting := ui_config.initial_zoom
	# Die Sektornamen stehen hinter den Schlüsselknoten, ihr Zähler vom Baum weg daneben; beides
	# gehört mit ins Bild. Die Schrift des Zählers hat eine Mindestgröße in Pixeln, deshalb zweimal.
	for _pass in 2:
		var full_extent := extent
		for zone_def in _zones:
			if zone_def.way_bonus == null:
				continue
			var name_distance := (
				_outer_radius + ui_config.sector_name_offset + ui_config.sector_name_font_size
			)
			var name_position := Vector2.from_angle(deg_to_rad(zone_def.angle_deg)) * name_distance
			var counter_px := (
				(
					maxf(
						ui_config.sector_counter_font_size * fitting,
						ui_config.sector_counter_min_font_size
					)
					* 3.2
				)
				+ maxf(ui_config.sector_pip_radius * fitting, 4.0) * 3.0
			)
			var counter_end := (
				name_position + Vector2(0.0, signf(name_position.y) * counter_px / fitting)
			)
			full_extent = full_extent.max(name_position.abs()).max(counter_end.abs())
		if full_extent.x <= 0.0 or full_extent.y <= 0.0:
			return ui_config.initial_zoom
		fitting = minf(
			ui_config.initial_zoom,
			minf(size.x / (2.0 * full_extent.x), size.y / (2.0 * full_extent.y))
		)
	return fitting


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
	_tooltip_lines = build_tooltip_lines(find_node_at(at_position))
	var texts := PackedStringArray()
	for line in _tooltip_lines:
		texts.append(line.text)
	return "\n".join(texts)


## Der Infokasten als Zeilen mit Farbe (Gewinn grün, Verlust rot), sonst wie der Text.
func _make_custom_tooltip(_for_text: String) -> Object:
	if _tooltip_lines.is_empty():
		return null
	var box := VBoxContainer.new()
	for line in _tooltip_lines:
		var label := Label.new()
		label.text = line.text
		label.theme_type_variation = &"TooltipLabel"
		if line.has_color:
			label.add_theme_color_override(&"font_color", line.color)
		box.add_child(label)
	return box


## Die Zeilen des Infokastens eines Knotens: Name, Art, Werte, Beschreibung, bei einer Fassung ihr
## Relikt, dann der Weg dorthin mit seinen Punkten, die Wert-Vorschau und der Zustand. Leer ohne
## Knoten.
func build_tooltip_lines(node_id: String) -> Array[PassiveTooltipLine]:
	var lines: Array[PassiveTooltipLine] = []
	var node := _tree.find_node(node_id) if _tree != null else null
	if node == null:
		return lines
	lines.append(PassiveTooltipLine.create(node.display_name))
	# Eine Fassung heißt schon wie ihre Art.
	if _kind_text(node.kind) != node.display_name:
		lines.append(PassiveTooltipLine.create(_kind_text(node.kind)))
	for bonus_line in PassiveBonusText.build_lines(
		node.stats, node.percent_stats, ui_config.bonus_line_format
	):
		lines.append(PassiveTooltipLine.create(bonus_line))
	if not node.description.is_empty():
		lines.append(PassiveTooltipLine.create(node.description))
	if spell_fit_provider.is_valid() and not node.effects.is_empty():
		var fit_text := spell_fit_provider.call(node.effects) as String
		if not fit_text.is_empty():
			lines.append(PassiveTooltipLine.create(fit_text))
	if node.kind == PassiveNode.Kind.SOCKET:
		lines.append_array(_build_socket_lines(node_id))
	lines.append_array(_build_theme_lines(node_id))
	var path := _tree.path_to(_allocated, node_id)
	if path.size() > 1:
		lines.append(PassiveTooltipLine.create(_path_text(path.size())))
	lines.append_array(_build_preview_lines(path))
	lines.append_array(_build_threshold_lines(path))
	lines.append(PassiveTooltipLine.create(_state_text(node.id)))
	return lines


func _build_socket_lines(node_id: String) -> Array[PassiveTooltipLine]:
	var lines: Array[PassiveTooltipLine] = []
	var gem: PassiveSocketGem = _socket_gems.get(node_id)
	if gem == null:
		lines.append(PassiveTooltipLine.create(ui_config.socket_empty_text))
		return lines
	for index in gem.lines.size():
		if index == 0:
			lines.append(PassiveTooltipLine.create_colored(gem.lines[index], gem.color))
		else:
			lines.append(PassiveTooltipLine.create(gem.lines[index]))
	return lines


func _path_text(point_count: int) -> String:
	if point_count > _available_points:
		return ui_config.path_points_missing_format.format(
			{"count": str(point_count), "free": str(_available_points)}
		)
	return ui_config.path_points_format.format({"count": str(point_count)})


## Die Wert-Vorschau für diesen Weg (der Knoten oder der ganze Weg dorthin): nur was sich ändert.
func _build_preview_lines(path: PackedStringArray) -> Array[PassiveTooltipLine]:
	var lines: Array[PassiveTooltipLine] = []
	if path.is_empty() or not power_preview_provider.is_valid():
		return lines
	var preview := power_preview_provider.call(path) as PassivePowerPreview
	if preview == null or not preview.has_change():
		return lines
	var changes: Dictionary[String, float] = {
		ui_config.preview_power_format: preview.power_change,
		ui_config.preview_dps_format: preview.dps_change_percent,
		ui_config.preview_ehp_format: preview.ehp_change_percent,
	}
	for line_format in changes:
		var change := changes[line_format]
		if is_zero_approx(snappedf(change, 0.1)):
			continue
		var value := ("%+.1f" % change).replace(".", ",").replace("-", "−")
		var color := ui_config.preview_gain_color if change > 0.0 else ui_config.preview_loss_color
		lines.append(PassiveTooltipLine.create_colored(line_format.format({"value": value}), color))
	return lines


## Ein großer Knoten nennt das Thema seiner Meisterschaft und, ob dort eine Wahl wartet.
func _build_theme_lines(node_id: String) -> Array[PassiveTooltipLine]:
	var lines: Array[PassiveTooltipLine] = []
	var theme: PassiveSpecializationThemeDef = _notable_themes.get(node_id, null)
	if theme == null:
		return lines
	lines.append(
		PassiveTooltipLine.create(
			ui_config.specialization_notable_format.format({"theme": theme.display_name})
		)
	)
	if _open_choice_ids.has(node_id):
		lines.append(
			PassiveTooltipLine.create_colored(
				ui_config.specialization_pending_text, ui_config.preview_gain_color
			)
		)
	return lines


## Die Sektor-Schwellen, die dieser Weg neu erreicht (PRD 5.5): Was im Kampf dazukommt, auch wenn es
## nicht in die Stärke oben zählt.
func _build_threshold_lines(path: PackedStringArray) -> Array[PassiveTooltipLine]:
	var lines: Array[PassiveTooltipLine] = []
	if path.is_empty() or _config == null:
		return lines
	var with_path := _allocated.duplicate()
	with_path.append_array(path)
	var newly := PassiveZoneThresholds.get_newly_reached(
		_config,
		PassiveAllocation.find_nodes(_tree, _allocated),
		PassiveAllocation.find_nodes(_tree, with_path)
	)
	for threshold in newly:
		var text := (
			ui_config
			. threshold_preview_format
			. format(
				{
					"zone": _zone_name(threshold.zone),
					"min": str(threshold.min_points),
					"bonus": PassiveSectorCounter.describe(threshold, ui_config),
				}
			)
		)
		lines.append(PassiveTooltipLine.create_colored(text, ui_config.preview_gain_color))
	if not lines.is_empty():
		lines.append(PassiveTooltipLine.create(ui_config.threshold_preview_note_text))
	return lines


func _zone_name(zone: PassiveZone.Zone) -> String:
	for zone_def in _zones:
		if zone_def.zone == zone and zone_def.way_bonus != null:
			return zone_def.display_name
	return ""


## Liest aus der Config, was die Ansicht über Themen, Schimmer und große Fassungen wissen
## muss (nicht in jedem Bild).
func _read_specialization_layout(config: PassiveTreeConfig) -> void:
	_config = config
	_large_socket_ids = PackedStringArray()
	for socket in config.sockets:
		if socket != null and socket.accepts_large:
			_large_socket_ids.append("socket:%s" % socket.id)
	_notable_themes.clear()
	_shimmer_ids = PackedStringArray()
	for cluster in config.clusters:
		if cluster == null:
			continue
		var theme := config.find_specialization_theme(cluster.specialization_theme)
		if theme == null:
			continue
		var notable_id := "%s:notable" % cluster.id
		_notable_themes[notable_id] = theme
		if ui_config.shimmer_theme_ids.has(theme.id):
			_shimmer_ids.append(notable_id)


func _update_sector_counters() -> void:
	_sector_counters.clear()
	if _config == null or _tree == null:
		return
	_sector_counters = PassiveSectorCounter.build_all(
		_config, PassiveAllocation.find_nodes(_tree, _allocated), ui_config
	)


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
		_update_path_preview()
	queue_redraw()


## Der kürzeste Weg zum überfahrenen Knoten; leer ohne Knoten oder wenn er schon vergeben ist.
func _update_path_preview() -> void:
	_path_preview = PackedStringArray()
	if _tree != null and not _hovered_id.is_empty():
		_path_preview = _tree.path_to(_allocated, _hovered_id)


## Liegt ein Kreis mit diesem Radius um diesen Punkt (in Pixeln) im Fenster?
func _is_on_screen(center: Vector2, radius: float) -> bool:
	return Rect2(Vector2.ZERO, size).grow(radius).has_point(center)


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
	_draw_guides()
	var view_rect := Rect2(Vector2.ZERO, size)
	for node in _tree.get_nodes():
		if node.kind != PassiveNode.Kind.NOTABLE:
			continue
		var plate_radius := _radius_of(node) * _zoom * ui_config.notable_plate_scale
		if _is_on_screen(world_to_screen(node.position), plate_radius):
			_draw_plate(world_to_screen(node.position), _radius_of(node) * _zoom)
			if _shimmer_ids.has(node.id):
				PassiveTreeMarks.draw_shimmer(
					self,
					ui_config,
					world_to_screen(node.position),
					plate_radius,
					node.color,
					_time_s
				)
	for link in _tree.get_links():
		var from := world_to_screen(_tree.find_node(link[0]).position)
		var to := world_to_screen(_tree.find_node(link[1]).position)
		# Nur Verbindungen, deren Rechteck das Fenster schneidet.
		if view_rect.intersects(Rect2(from, Vector2.ZERO).expand(to).grow(4.0)):
			_draw_link(link[0], link[1])
	for node in _tree.get_nodes():
		if _is_on_screen(world_to_screen(node.position), _radius_of(node) * _zoom * 3.0):
			_draw_node(node)


## Zur Orientierung: dünne Ringlinien, die Grenzen zwischen den Sektoren und die Sektornamen am
## Außenrand.
func _draw_guides() -> void:
	var center := world_to_screen(Vector2.ZERO)
	for ring_radius in _ring_radii:
		draw_arc(
			center,
			ring_radius * _zoom,
			0.0,
			TAU,
			CIRCLE_POINTS * 3,
			ui_config.guide_line_color,
			1.5,
			true
		)
	var font := get_theme_default_font()
	var font_size := maxi(
		roundi(ui_config.sector_name_font_size * _zoom), ui_config.sector_name_min_font_size
	)
	for zone_def in _zones:
		var direction := Vector2.from_angle(deg_to_rad(zone_def.angle_deg))
		if zone_def.way_bonus == null:
			# Eine Mischzone liegt auf der Grenze zwischen zwei Sektoren.
			draw_line(
				center + direction * _ring_radii[0] * 0.5 * _zoom,
				center + direction * _outer_radius * _zoom,
				ui_config.guide_line_color,
				1.5,
				true
			)
			continue
		var name_color := zone_def.color
		name_color.a = ui_config.sector_name_alpha
		var name_size := font.get_string_size(
			zone_def.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
		)
		var name_center := (
			center + direction * (_outer_radius + ui_config.sector_name_offset) * _zoom
		)
		draw_string(
			font,
			name_center + Vector2(-name_size.x / 2.0, name_size.y / 4.0),
			zone_def.display_name,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			name_color
		)
		if _sector_counters.has(zone_def.zone):
			PassiveTreeMarks.draw_sector_counter(
				self,
				ui_config,
				_sector_counters[zone_def.zone],
				zone_def.color,
				name_center,
				name_size.y,
				font,
				_zoom,
				direction.y < 0.0
			)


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
	if _is_on_path(first_id) and _is_on_path(second_id):
		color = ui_config.path_preview_color
		width *= 1.4
	elif _is_searching:
		color.a *= ui_config.search_dim_alpha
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
	var is_hit := _search_hits.has(node.id)
	if _is_searching and not is_hit:
		alpha *= ui_config.search_dim_alpha
	if is_hit:
		_draw_glow(center, radius * 2.6, ui_config.search_hit_color, 1.0)
	var ring := ui_config.ring_allocated_color if is_allocated else ui_config.ring_color
	if _path_preview.has(node.id):
		ring = ui_config.path_preview_color
	ring.a *= alpha
	match node.kind:
		PassiveNode.Kind.START:
			_draw_start(center, radius, ring)
		PassiveNode.Kind.KEYSTONE:
			_draw_keystone(center, radius, ring, node.color, alpha, is_allocated)
			PassiveTreeMarks.draw_glyph(self, ui_config, node.glyph, center, radius, alpha)
		PassiveNode.Kind.NOTABLE:
			_draw_round_node(center, radius, ring, alpha, is_allocated)
			_draw_core(center, radius * 0.66, node.color, alpha, is_allocated)
			if _open_choice_ids.has(node.id):
				PassiveTreeMarks.draw_open_choice_mark(
					self, ui_config, center, radius, _notable_themes[node.id].accent_color, _time_s
				)
		PassiveNode.Kind.SOCKET:
			var length := ui_config.large_socket_length if _large_socket_ids.has(node.id) else 1.0
			_draw_socket(center, radius, length, ring, alpha, _socket_gems.get(node.id))
		PassiveNode.Kind.WAY:
			# Ein Wegknoten trägt die Farbe seines Sektors.
			_draw_round_node(center, radius, ring, alpha, is_allocated)
			var zone_dot := node.color
			zone_dot.a = alpha
			draw_circle(center, radius * 0.34, zone_dot)
		_:
			_draw_round_node(center, radius, ring, alpha, is_allocated)
			var dot := ring
			dot.a *= 0.8
			draw_circle(center, radius * 0.28, dot)
	if node.id == _hovered_id:
		draw_arc(center, radius + 4.0, 0.0, TAU, CIRCLE_POINTS, ui_config.hover_color, 2.0, true)
	if _flash_ids.has(node.id):
		_draw_flash(center, radius)
		if node.kind == PassiveNode.Kind.KEYSTONE:
			PassiveTreeMarks.draw_keystone_flash(
				self,
				ui_config,
				node,
				center,
				radius,
				1.0 - _flash_left_s / InterfaceService.get_motion().flash_duration_s
			)


## Der zuletzt vergebene Knoten, um den gerade der Lichtring läuft (leer = keiner).
func get_flash_node_id() -> String:
	return _flash_ids[-1] if not _flash_ids.is_empty() else ""


## Alle Knoten, um die gerade der Lichtring läuft (ein ganzer Weg leuchtet zusammen auf).
func get_flash_node_ids() -> PackedStringArray:
	return _flash_ids


func _is_on_path(node_id: String) -> bool:
	return (
		_path_preview.has(node_id)
		or (
			not _path_preview.is_empty()
			and PassiveAllocation.is_allocated(node_id, _allocated)
			and _tree.find_node(_path_preview[0]).neighbor_ids.has(node_id)
		)
	)


## Eine Fassung ist eckig (die große länger, `length` > 1); ein Relikt darin zeigt sie als Stein in
## seiner Farbe.
func _draw_socket(
	center: Vector2, radius: float, length: float, ring: Color, alpha: float, gem: PassiveSocketGem
) -> void:
	var half := Vector2(radius, radius * length)
	var frame := Rect2(center - half, half * 2.0)
	var fill := ui_config.node_fill_color
	fill.a *= maxf(alpha, 0.85)
	draw_rect(frame, fill)
	draw_rect(frame, ring, false, maxf(radius * 0.2, 1.5))
	if gem == null:
		return
	var gem_color := gem.color
	gem_color.a = alpha
	var stone := PackedVector2Array()
	for index in 6:
		var corner := Vector2.from_angle(TAU * index / 6.0 - PI / 2.0) * radius * 0.62
		stone.append(center + Vector2(corner.x, corner.y * length))
	draw_colored_polygon(stone, gem_color)
	draw_circle(center + Vector2(-radius, -radius) * 0.16, radius * 0.14, gem_color.lightened(0.6))


## Neu vergebene Knoten leuchten kurz auf und sprühen Funken (PRD UI-Überarbeitung 5.5, PRD
## Stäbe/Runen/Passivbaum 7.6); mit „Animationen reduzieren“ nicht.
func _flash_new_node(allocated: PackedStringArray) -> void:
	if InterfaceService.is_motion_reduced():
		return
	var new_ids := PackedStringArray()
	for node_id in allocated:
		if not _allocated.has(node_id):
			new_ids.append(node_id)
	if new_ids.is_empty():
		return
	_flash_ids = new_ids
	_flash_left_s = InterfaceService.get_motion().flash_duration_s


## Ein Ring, der vom Knoten weg wächst und dabei verblasst.
func _draw_flash(center: Vector2, radius: float) -> void:
	var motion := InterfaceService.get_motion()
	var progress := 1.0 - _flash_left_s / motion.flash_duration_s
	var color := ui_config.ring_allocated_color
	color.a = 1.0 - progress
	draw_arc(center, radius * (1.2 + progress * 1.6), 0.0, TAU, CIRCLE_POINTS, color, 3.0, true)
	# Funken fliegen vom Knoten weg und verblassen dabei.
	var spark := color.lightened(clampf(motion.flash_brightness - 1.0, 0.0, 1.0))
	for index in ui_config.spark_count:
		var direction := Vector2.from_angle(TAU * index / ui_config.spark_count + PI / 8.0)
		var distance := radius * (1.0 + progress * ui_config.spark_distance)
		draw_circle(center + direction * distance, maxf(radius * 0.12, 1.5), spark)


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
	return ui_config.get_node_radius(node.kind)


func _kind_text(kind: PassiveNode.Kind) -> String:
	return ui_config.get_kind_text(kind)


func _state_text(node_id: String) -> String:
	if PassiveAllocation.is_allocated(node_id, _allocated):
		return ui_config.state_allocated_text
	if PassiveAllocation.is_reachable(_tree, node_id, _allocated):
		return ui_config.state_reachable_text
	return ui_config.state_locked_text
