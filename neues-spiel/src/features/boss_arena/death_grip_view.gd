class_name DeathGripView
extends Node2D
## Der Todesgriff des Deathknight auf dem Boden (PRD Boss2_Deathknight 3.3): Beim Zielen je
## kommender Kette eine Linie zur Figur (mit dem Zielen deckender): vom Boss, in der Fessel der Wut
## von den Stellen im Boden, an denen die Ketten hängen werden. Hängen die Ketten, je eine Linie von
## ihrem Halt zur Figur mit ihrem Glied in der Mitte, das mit seinem Leben durchsichtiger wird, und
## ein Ring um die Figur; in der Fessel markiert ein kleiner Kreis jeden Halt im Boden. Die Szene
## führt nur aus: Sie zeigt, was ihr `show_grip` sagt. Sie liegt im Ursprung der Arena und fängt
## keine Klicks (ein `Node2D`).

## Was gerade zu sehen ist.
enum Look {
	NONE,
	AIM,
	CHAIN,
}

var _config: DeathGripConfig = null
var _look: Look = Look.NONE
## Wo die Linien oder Ketten beginnen (der Boss oder die Halte im Boden).
var _anchors: Array[Vector2] = []
## Das Leben jedes Glieds (0 bis 1), in der Reihenfolge von `_anchors`.
var _fractions: Array[float] = []
var _to: Vector2
var _progress: float = 0.0
var _is_rooted: bool = false


## Farben und Maße aus der Config des Griffs.
func setup(config: DeathGripConfig) -> void:
	_config = config
	queue_redraw()


## Zeigt diesen Griff eines Bosses an dieser Position; beim Zielen reichen die Linien bis zur Figur.
func show_grip(grip: DeathGripAbility, boss_position: Vector2, player_position: Vector2) -> void:
	_look = Look.NONE
	_progress = 0.0
	_anchors.clear()
	_fractions.clear()
	_is_rooted = grip.get_state() == DeathGripAbility.State.ROOTED
	match grip.get_state():
		DeathGripAbility.State.AIMING:
			_look = Look.AIM
			_to = player_position
			_progress = grip.get_aim_progress()
			_anchors = grip.get_aim_anchors(player_position)
			if _anchors.is_empty():
				_anchors.append(boss_position)
		DeathGripAbility.State.BOUND, DeathGripAbility.State.ROOTED:
			_look = Look.CHAIN
			_to = grip.get_bound_center()
			for chain in grip.get_chains():
				_anchors.append(chain.anchor)
				_fractions.append(chain.get_fraction())
	queue_redraw()


func get_look() -> Look:
	return _look


## So viele Linien oder Ketten sind gerade zu sehen.
func get_chain_count() -> int:
	return _anchors.size()


## Die Farbe des ersten Kettenglieds jetzt (das Alpha folgt seinem Leben).
func get_link_color() -> Color:
	return _link_color(_fractions[0] if not _fractions.is_empty() else 0.0)


func _link_color(fraction: float) -> Color:
	var color := _config.link_color
	return Color(color.r, color.g, color.b, color.a * fraction)


func _draw() -> void:
	match _look:
		Look.AIM:
			var color := _config.aim_color
			var faded := Color(color.r, color.g, color.b, color.a * _progress)
			for anchor in _anchors:
				draw_line(anchor, _to, faded, _config.chain_width * 0.5)
		Look.CHAIN:
			_draw_chains()


func _draw_chains() -> void:
	for index in _anchors.size():
		var anchor := _anchors[index]
		draw_line(anchor, _to, _config.chain_color, _config.chain_width)
		if _is_rooted:
			draw_circle(anchor, _config.chain_width * 1.5, _config.bound_color)
		var link := anchor.lerp(_to, 0.5)
		draw_circle(link, _config.chain_hitbox_radius, _link_color(_fractions[index]))
	draw_arc(
		_to, _config.bound_ring_radius, 0.0, TAU, 32, _config.bound_color, _config.chain_width * 0.6
	)
