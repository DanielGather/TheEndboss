class_name DeathGripView
extends Node2D
## Der Todesgriff des Deathknight auf dem Boden (PRD Boss2_Deathknight 3.3): Beim Zielen eine Linie
## vom Boss in Richtung der Figur, so lang wie die Kette reicht (mit dem Zielen deckender). Fliegt
## die Kette, eine Linie vom Wurfpunkt zur Spitze. Ist die Figur gefesselt, die Kette vom Boss zu
## ihr, ein Ring um sie und die Fläche des Todesstoßes, die sich mit der Fessel füllt; hat sie sich
## losgerissen, bleibt nur die Fläche. Die Szene führt nur aus: Sie zeigt, was ihr `show_grip`
## sagt. Sie liegt im Ursprung der Arena und fängt keine Klicks (ein `Node2D`).

## Was gerade zu sehen ist.
enum Look {
	NONE,
	AIM,
	CHAIN,
	BOUND,
	ESCAPED,
}

var _config: DeathGripConfig = null
var _look: Look = Look.NONE
var _from: Vector2
var _to: Vector2
var _progress: float = 0.0


## Farben und Maße aus der Config des Griffs.
func setup(config: DeathGripConfig) -> void:
	_config = config
	queue_redraw()


## Zeigt diesen Griff eines Bosses an dieser Position.
func show_grip(grip: DeathGripAbility, boss_position: Vector2) -> void:
	_look = Look.NONE
	_progress = 0.0
	match grip.get_state():
		DeathGripAbility.State.AIMING:
			_look = Look.AIM
			_from = boss_position
			_to = boss_position + grip.get_direction() * _config.chain_range
			_progress = grip.get_aim_progress()
		DeathGripAbility.State.FLYING:
			_look = Look.CHAIN
			_from = grip.get_origin()
			_to = grip.get_head()
		DeathGripAbility.State.BOUND:
			_look = Look.BOUND if grip.is_player_bound() else Look.ESCAPED
			_from = boss_position
			_to = grip.get_bound_center()
			_progress = grip.get_hold_progress()
	queue_redraw()


func get_look() -> Look:
	return _look


## Die Farbe der Fläche des Todesstoßes jetzt (das Alpha wächst mit der Fessel).
func get_strike_color() -> Color:
	var color := _config.strike_color
	return Color(color.r, color.g, color.b, color.a * _progress)


func _draw() -> void:
	match _look:
		Look.AIM:
			var color := _config.aim_color
			var faded := Color(color.r, color.g, color.b, color.a * _progress)
			draw_line(_from, _to, faded, _config.chain_width * 0.5)
		Look.CHAIN:
			draw_line(_from, _to, _config.chain_color, _config.chain_width)
			draw_circle(_to, _config.chain_radius, _config.chain_color)
		Look.BOUND:
			draw_circle(_to, _config.strike_radius, get_strike_color())
			draw_line(_from, _to, _config.chain_color, _config.chain_width)
			draw_arc(
				_to,
				_config.bound_ring_radius,
				0.0,
				TAU,
				32,
				_config.bound_color,
				_config.chain_width * 0.6
			)
		Look.ESCAPED:
			draw_circle(_to, _config.strike_radius, get_strike_color())
