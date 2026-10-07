class_name DeathknightBoss
extends BossCharacter
## Der Deathknight als Szene, der zweite Boss (neu, ohne Vorbild in TheIdle): Sie besitzt den
## Domain-Zustand (`DeathknightState`: Leben und Kollisionskreis), zeigt ihn als Kreis
## (`DeathknightBody`) mit Lebensleiste und meldet seinen Tod. Er steht still in der Mitte der
## Arena, bewegt sich nicht, greift nicht an und fügt nur Kontaktschaden zu (den wendet die Arena
## an, wie beim Warlock); Fähigkeiten und Bewegung kommen später. Ist er besiegt, verschwinden
## Körper und Leiste, und er tut nichts mehr.

## Alle Zahlen: Leben, Heilung, Hitbox, Körper, Lebensleiste, Debug.
@export var config: DeathknightConfig

var _state: DeathknightState = null
var _has_announced_defeat: bool = false

@onready var _body: DeathknightBody = %Body
@onready var _health_bar: EntityHealthBar = %HealthBar


func _ready() -> void:
	_body.setup(config)
	_health_bar.setup(config.health_bar)


## Beginnt den Kampf: Der Boss steht mit vollem Leben auf dieser Position (Mitte des Körpers).
func begin(start_position: Vector2) -> void:
	_state = DeathknightState.create(config, start_position)
	_sync_body_and_bar()


func has_begun() -> bool:
	return _state != null


## Ein Frame: Der Deathknight hat noch keine Fähigkeiten und bewegt sich nicht, es gibt nichts zu
## tun und keinen Schaden an der Figur.
func advance(_delta_ms: float, _player: CircleHitbox, _arena_size: Vector2) -> float:
	return 0.0


## Schaden am Boss (der Feuerball der Spielfigur, Regel 9). Bei 0 Leben ist er besiegt: Körper und
## Leiste verschwinden, und `defeated` wird gemeldet (einmal).
func take_damage(amount: float) -> void:
	if _state == null:
		return
	_state.take_damage(amount)
	_health_bar.show_fraction(_state.get_hp_fraction())
	if _state.is_defeated() and not _has_announced_defeat:
		_announce_defeat()


## Heilung bei Fehlschuss: `miss_count` Feuerbälle haben die Arena verlassen, ohne zu treffen.
func heal_on_player_miss(miss_count: int) -> void:
	if _state == null:
		return
	_state.heal_on_player_miss(miss_count)
	_health_bar.show_fraction(_state.get_hp_fraction())


## Der Kollisionskreis des Boss: Er gilt für Kontaktschaden und Treffer des Feuerballs.
func get_hitbox() -> CircleHitbox:
	return _state.get_hitbox()


func is_defeated() -> bool:
	return _state != null and _state.is_defeated()


func get_hp_fraction() -> float:
	return _state.get_hp_fraction()


func get_max_hp() -> float:
	return _state.get_max_hp()


## Der Domain-Zustand (nur lesen; ändern darf ihn allein die Szene über `take_damage` und
## `heal_on_player_miss`).
func get_state() -> DeathknightState:
	return _state


## Der Körper des Boss.
func get_body() -> DeathknightBody:
	return _body


## Zeigt den Hitbox-Kreis (Action `debug_toggle`, nur im Debug-Build).
func set_debug_visible(should_show: bool) -> void:
	_body.set_hitbox_visible(should_show)


func is_debug_visible() -> bool:
	return _body.is_hitbox_visible()


## Körper und Leiste auf die Position des Boss.
func _sync_body_and_bar() -> void:
	_body.position = _state.get_position()
	_health_bar.position = _state.get_position()
	_health_bar.show_fraction(_state.get_hp_fraction())


func _announce_defeat() -> void:
	_has_announced_defeat = true
	_body.visible = false
	_health_bar.visible = false
	defeated.emit()
