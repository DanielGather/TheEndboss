class_name AbilityIcon
extends Control
## Das gezeichnete Symbol einer Fähigkeit in der Leiste (neu): Es gibt keine Bilder und die Schrift
## hat keine Emoji, deshalb zeichnet der Baustein aus Kreisen, Bögen und einem Dreieck, was der
## Fähigkeit am ähnlichsten sieht: Feuerball = Kugel mit Flammenschweif, Feuerwelle = Ringe um einen
## Punkt, Flammenmantel = Aura um die Figur, Meteorschauer = Fels mit Schweif. Alle Maße sind
## Anteile der Kantenlänge, das Symbol wächst also mit dem Feld.

var _ability_id: DungeonAbility.Id = DungeonAbility.Id.FIREBALL
var _color: Color = Color.WHITE


## Zeigt das Symbol dieser Fähigkeit in dieser Farbe.
func show_ability(ability_id: DungeonAbility.Id, color: Color) -> void:
	_ability_id = ability_id
	_color = color
	queue_redraw()


func get_ability_id() -> DungeonAbility.Id:
	return _ability_id


func _draw() -> void:
	var edge := minf(size.x, size.y)
	if edge <= 0.0:
		return
	match _ability_id:
		DungeonAbility.Id.FIREBALL:
			_draw_fireball(edge)
		DungeonAbility.Id.FIREWAVE:
			_draw_firewave(edge)
		DungeonAbility.Id.FLAME_CLOAK:
			_draw_flame_cloak(edge)
		DungeonAbility.Id.METEOR_SHOWER:
			_draw_meteor(edge)
		DungeonAbility.Id.FIRESTORM:
			_draw_firestorm(edge)
		DungeonAbility.Id.EMBER_QUAKE:
			_draw_ember_quake(edge)
		DungeonAbility.Id.WORLD_BLAZE:
			_draw_world_blaze(edge)
		DungeonAbility.Id.CHAIN_LIGHTNING:
			_draw_chain_lightning(edge)
		DungeonAbility.Id.PULSE:
			_draw_pulse(edge)
		DungeonAbility.Id.FROST_LANCE:
			_draw_frost_lance(edge)
		DungeonAbility.Id.EMBER_BEAM:
			_draw_ember_beam(edge)
		DungeonAbility.Id.EMBER_SPIRITS:
			_draw_ember_spirits(edge)
		DungeonAbility.Id.RUNE_MINE:
			_draw_rune_mine(edge)


## Ein gezackter Blitz von oben links nach unten rechts, an seinen Enden zwei getroffene Punkte.
func _draw_chain_lightning(edge: float) -> void:
	var bolt := PackedVector2Array(
		[
			Vector2(0.14, 0.16) * edge,
			Vector2(0.46, 0.42) * edge,
			Vector2(0.36, 0.52) * edge,
			Vector2(0.66, 0.74) * edge,
			Vector2(0.58, 0.62) * edge,
			Vector2(0.86, 0.86) * edge,
		]
	)
	draw_polyline(bolt, _color, 0.1 * edge, true)
	draw_polyline(bolt, _color.lightened(0.6), 0.04 * edge, true)
	for end_point: Vector2 in [bolt[0], bolt[bolt.size() - 1]]:
		draw_circle(end_point, 0.09 * edge, _color.lightened(0.3))


## Eine schräge Eisspitze von unten links nach oben rechts mit kurzem Schaft und zwei Splittern.
func _draw_frost_lance(edge: float) -> void:
	var tip := Vector2(0.86, 0.14) * edge
	var head := PackedVector2Array(
		[tip, Vector2(0.5, 0.36) * edge, Vector2(0.58, 0.44) * edge, Vector2(0.64, 0.5) * edge]
	)
	draw_line(Vector2(0.14, 0.86) * edge, Vector2(0.58, 0.42) * edge, _color, 0.08 * edge, true)
	draw_colored_polygon(head, _color.lightened(0.4))
	for shard: Vector2 in [Vector2(0.24, 0.6), Vector2(0.4, 0.78)]:
		draw_circle(shard * edge, 0.05 * edge, _color.lightened(0.6))


## Ein Strahl von unten links nach oben rechts, der zum Ende hin heller und dicker wird, am Ende ein
## glühender Trefferpunkt.
func _draw_ember_beam(edge: float) -> void:
	var start := Vector2(0.14, 0.86) * edge
	var middle := Vector2(0.5, 0.5) * edge
	var end_point := Vector2(0.8, 0.2) * edge
	draw_line(start, middle, _color, 0.06 * edge, true)
	draw_line(middle, end_point, _color.lightened(0.4), 0.1 * edge, true)
	draw_circle(end_point, 0.12 * edge, _color.lightened(0.6))


## Zwei Glutkugeln mit Schweif, die einander umkreisen.
func _draw_ember_spirits(edge: float) -> void:
	for spirit: Vector2 in [Vector2(0.34, 0.4), Vector2(0.66, 0.62)]:
		var tail := spirit + Vector2(-0.14, 0.1) if spirit.x < 0.5 else spirit + Vector2(0.14, -0.1)
		draw_line(spirit * edge, tail * edge, _color, 0.07 * edge, true)
		draw_circle(spirit * edge, 0.13 * edge, _color)
		draw_circle(spirit * edge, 0.06 * edge, _color.lightened(0.6))


## Ein Runenzeichen am Boden: ein Ring mit Kreuz und hellem Kern.
func _draw_rune_mine(edge: float) -> void:
	var center := Vector2(0.5, 0.56) * edge
	draw_arc(center, 0.3 * edge, 0.0, TAU, 24, _color, 0.07 * edge, true)
	draw_line(
		center + Vector2(-0.3, 0.0) * edge, center + Vector2(0.3, 0.0) * edge, _color, 0.05 * edge
	)
	draw_line(
		center + Vector2(0.0, -0.3) * edge, center + Vector2(0.0, 0.3) * edge, _color, 0.05 * edge
	)
	draw_circle(center, 0.1 * edge, _color.lightened(0.6))


## Ein heller Kern mit zwei Wellen: der Puls um die Figur, innen kräftig, außen schwach.
func _draw_pulse(edge: float) -> void:
	var center := Vector2(0.5, 0.5) * edge
	draw_arc(center, 0.44 * edge, 0.0, TAU, 32, Color(_color, 0.5), 0.05 * edge, true)
	draw_arc(center, 0.3 * edge, 0.0, TAU, 32, _color, 0.08 * edge, true)
	draw_circle(center, 0.15 * edge, _color)
	draw_circle(center, 0.07 * edge, _color.lightened(0.7))


## Kugel oben rechts, der Schweif läuft nach unten links.
func _draw_fireball(edge: float) -> void:
	var ball_center := Vector2(0.64, 0.38) * edge
	var tail := PackedVector2Array(
		[Vector2(0.1, 0.92) * edge, Vector2(0.38, 0.2) * edge, Vector2(0.82, 0.62) * edge]
	)
	draw_colored_polygon(tail, _color.darkened(0.25))
	draw_circle(ball_center, 0.3 * edge, _color)
	draw_circle(ball_center, 0.15 * edge, _color.lightened(0.55))


## Drei Ringe um einen Punkt: der Puls geht von der Figur nach außen.
func _draw_firewave(edge: float) -> void:
	var center := Vector2(0.5, 0.5) * edge
	draw_circle(center, 0.1 * edge, _color.lightened(0.4))
	for ring_radius: float in [0.22, 0.34, 0.46]:
		draw_arc(center, ring_radius * edge, 0.0, TAU, 32, _color, 0.06 * edge, true)


## Eine halbtransparente Fläche mit Rand um einen Punkt: die Aura um die Figur.
func _draw_flame_cloak(edge: float) -> void:
	var center := Vector2(0.5, 0.5) * edge
	draw_circle(center, 0.46 * edge, Color(_color, 0.35))
	draw_arc(center, 0.44 * edge, 0.0, TAU, 32, _color, 0.07 * edge, true)
	draw_circle(center, 0.12 * edge, _color.lightened(0.4))


## Glutbeben: ein Fels mit Schweif, unter ihm zwei Wellenringe.
func _draw_ember_quake(edge: float) -> void:
	var impact := Vector2(0.5, 0.66) * edge
	draw_arc(impact, 0.3 * edge, 0.0, TAU, 32, Color(_color, 0.55), 0.05 * edge, true)
	draw_arc(impact, 0.18 * edge, 0.0, TAU, 32, _color, 0.06 * edge, true)
	var rock := Vector2(0.5, 0.4) * edge
	draw_line(rock + Vector2(-0.22, -0.22) * edge, rock, Color(_color, 0.6), 0.1 * edge, true)
	draw_circle(rock, 0.12 * edge, _color.lightened(0.3))


## Weltenbrand: der Wirbel des Feuersturms, auf ihn stürzen zwei Meteore.
func _draw_world_blaze(edge: float) -> void:
	_draw_firestorm(edge)
	for start: Vector2 in [Vector2(0.08, 0.06), Vector2(0.4, 0.02)]:
		var tip := start + Vector2(0.2, 0.26)
		draw_line(start * edge, tip * edge, Color(_color, 0.6), 0.07 * edge, true)
		draw_circle(tip * edge, 0.07 * edge, _color.lightened(0.5))


## Ein Wirbel: Aura mit drei Flammen auf der Kreisbahn.
func _draw_firestorm(edge: float) -> void:
	var center := Vector2(0.5, 0.5) * edge
	draw_circle(center, 0.46 * edge, Color(_color, 0.3))
	draw_arc(center, 0.4 * edge, 0.0, TAU, 32, _color, 0.06 * edge, true)
	for flame_index in 3:
		var flame_position := center + Vector2.from_angle(TAU * flame_index / 3.0) * 0.26 * edge
		draw_circle(flame_position, 0.09 * edge, _color.lightened(0.4))


## Fels unten rechts, der Schweif zieht nach oben links.
func _draw_meteor(edge: float) -> void:
	var rock_center := Vector2(0.64, 0.64) * edge
	var tail := PackedVector2Array(
		[Vector2(0.08, 0.08) * edge, Vector2(0.88, 0.4) * edge, Vector2(0.4, 0.88) * edge]
	)
	draw_colored_polygon(tail, _color.darkened(0.25))
	draw_circle(rock_center, 0.26 * edge, _color)
	draw_circle(rock_center, 0.12 * edge, _color.lightened(0.5))
