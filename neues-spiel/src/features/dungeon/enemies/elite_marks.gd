class_name EliteMarks
extends Node2D
## Das Aussehen eines Elites (PRD_Dungeon_Skalierung 8.3): ein Ring um den Gegner in der Farbe des
## ersten Affixes, bei mehreren Affixen kleine Farbpunkte darüber, optional ein Leuchten (ein
## breiterer, blasserer Ring). Alle Maße stehen in der `EliteVisualConfig`. Ein eigener Knoten
## über dem Bild des Gegners, getrennt von dessen Darstellung.

## Der Gegner, dessen Ring dies ist.
var enemy: DungeonEnemy = null


func setup(marked_enemy: DungeonEnemy) -> void:
	enemy = marked_enemy
	z_index = 1


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var elite := enemy.elite
	var visual := elite.visual
	var ring_radius := enemy.get_hitbox_radius() + visual.ring_gap_px
	var color := elite.get_outline_color()
	if visual.glow:
		draw_arc(
			Vector2.ZERO,
			ring_radius,
			0.0,
			TAU,
			visual.arc_points,
			Color(color, visual.glow_alpha),
			visual.outline_width_px * visual.glow_width_factor,
			true
		)
	draw_arc(
		Vector2.ZERO, ring_radius, 0.0, TAU, visual.arc_points, color, visual.outline_width_px, true
	)
	_draw_affix_dots(elite, visual, ring_radius)


## Bei mehreren Affixen ein Punkt je Affix in dessen Farbe, nebeneinander über dem Ring.
func _draw_affix_dots(elite: EliteInfo, visual: EliteVisualConfig, ring_radius: float) -> void:
	if elite.affixes.size() < 2:
		return
	var first_x := -visual.dot_spacing_px * (elite.affixes.size() - 1) / 2.0
	for affix_index in elite.affixes.size():
		var dot_center := Vector2(
			first_x + visual.dot_spacing_px * affix_index, -ring_radius - visual.dot_radius_px * 2.0
		)
		draw_circle(dot_center, visual.dot_radius_px, elite.affixes[affix_index].color)
