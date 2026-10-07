class_name DeathknightState
extends RefCounted
## Der Deathknight als Entscheidung: Leben und Kollisionskreis eines Boss, der still in der Arena
## steht. Neu, ohne Vorbild in TheIdle. Die Szene (`DeathknightBoss`) zeigt ihn. Zustand eines
## Echtzeit-Laufs: Er gehört nie in den Spielstand, der Kampf endet mit einem Ergebnis. Alle Zahlen
## stehen in der `DeathknightConfig`; Fähigkeiten und Bewegung kommen später hinzu.

var _config: DeathknightConfig
var _position: Vector2
var _hp: float


## Ein neuer Boss mit vollem Leben auf dieser Position (Mitte des Körpers).
static func create(config: DeathknightConfig, start_position: Vector2) -> DeathknightState:
	var boss := DeathknightState.new()
	boss._config = config
	boss._position = start_position
	boss._hp = config.max_hp
	return boss


func get_hp() -> float:
	return _hp


func get_max_hp() -> float:
	return _config.max_hp


## Das Leben als Bruchteil des vollen Lebens (0 bis 1).
func get_hp_fraction() -> float:
	return _hp / _config.max_hp


## Ist das Leben aufgebraucht?
func is_defeated() -> bool:
	return _hp <= 0.0


## Die Mitte des Körpers.
func get_position() -> Vector2:
	return _position


## Der Kollisionskreis: Er gilt für Kontaktschaden und Treffer des Feuerballs.
func get_hitbox() -> CircleHitbox:
	return CircleHitbox.create(_position, _config.hitbox_radius)


## Schaden am Boss: Das Leben sinkt höchstens bis 0.
func take_damage(amount: float) -> void:
	_hp = maxf(0.0, _hp - amount)


## Heilt den Boss, höchstens bis zum vollen Leben. Ein besiegter Boss wird nicht geheilt.
func heal(amount: float) -> void:
	if is_defeated():
		return
	_hp = minf(_config.max_hp, _hp + amount)


## Heilung bei Fehlschuss: `miss_count` Feuerbälle haben die Arena verlassen, ohne zu treffen; jeder
## heilt `miss_heal_percent_of_max_hp` Prozent des vollen Lebens, mehrere summieren sich.
func heal_on_player_miss(miss_count: int) -> void:
	if miss_count <= 0:
		return
	var heal_per_miss := (_config.miss_heal_percent_of_max_hp / 100.0) * _config.max_hp
	heal(heal_per_miss * miss_count)
