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
	for runtime in enemy.get_affix_runtimes():
		if runtime is ShieldRuntime:
			_draw_shield(runtime, ring_radius)
		elif runtime is TeleportRuntime:
			_draw_teleport_target(runtime)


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


## Das Schild als Bogen um den Ring, im Uhrzeigersinn von oben; er schrumpft mit dem Schild.
func _draw_shield(runtime: ShieldRuntime, ring_radius: float) -> void:
	var fraction := runtime.get_fraction()
	if fraction <= 0.0:
		return
	var segments := maxi(2, ceili(runtime.effect.arc_points * fraction))
	draw_arc(
		Vector2.ZERO,
		ring_radius + runtime.effect.bar_gap_px,
		-PI / 2.0,
		-PI / 2.0 + TAU * fraction,
		segments,
		runtime.color,
		runtime.effect.bar_width_px,
		true
	)


## Der Landepunkt eines angekündigten Sprungs.
func _draw_teleport_target(runtime: TeleportRuntime) -> void:
	if not runtime.is_telegraphing():
		return
	var effect := runtime.effect
	var center := runtime.get_target() - enemy.position
	draw_circle(center, effect.marker_radius_px, Color(runtime.color, effect.marker_fill_alpha))
	draw_arc(
		center,
		effect.marker_radius_px,
		0.0,
		TAU,
		effect.arc_points,
		runtime.color,
		effect.marker_width_px,
		true
	)
