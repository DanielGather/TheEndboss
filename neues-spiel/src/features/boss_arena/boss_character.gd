@abstract class_name BossCharacter
extends Node2D
## Was die Boss-Arena von jedem Boss braucht (Warlock, Deathknight): Er beginnt den Kampf auf einer
## Position, bekommt jeden Frame das gedeckelte Delta und gibt den Schaden an der Figur zurück,
## nimmt Schaden und Heilung an, hat einen Kollisionskreis und meldet seinen Tod. Die Arena kennt
## nur diese Schnittstelle (Regel 3 gilt sinngemäß: Ein neuer Boss ändert die Arena nicht); was ein
## Boss sonst kann (Fähigkeiten, Phasen, Optik), steht in seiner eigenen Klasse. Die Wurzel sitzt im
## Ursprung der Arena, ihre Kinder haben Arena-Koordinaten.

## Der Boss hat 0 Leben (einmal je Kampf). Die Arena meldet daraufhin den Sieg.
signal defeated

## Die Zufallsquelle des Boss (Regel 5: als Parameter der Domain, nicht `randf()`). Ein Boss, der
## würfelt, sät sie in `_ready()` aus dem Zufall; ein Test setzt einen mit festem Seed (vor
## `begin`).
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Beginnt den Kampf: Der Boss steht mit vollem Leben auf dieser Position (Mitte des Körpers).
@abstract func begin(start_position: Vector2) -> void

## Ein Frame des Boss. `delta_ms` ist das auf `max_frame_delta_ms` gedeckelte Delta, `player` die
## Hitbox der Figur, `arena_size` die Größe der Arena. Gibt den gesamten Schaden an der Figur in
## diesem Frame zurück; ihn wendet die Arena an. Ein Boss, der nicht begonnen hat oder besiegt ist,
## tut nichts (Schaden 0).
@abstract func advance(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float

## Schaden am Boss (der Feuerball der Spielfigur, Regel 9). Bei 0 Leben ist er besiegt und meldet
## `defeated` (einmal).
@abstract func take_damage(amount: float) -> void

## Heilung bei Fehlschuss: `miss_count` Feuerbälle haben die Arena verlassen, ohne zu treffen.
@abstract func heal_on_player_miss(miss_count: int) -> void

## Der Kollisionskreis des Boss: Er gilt für Kontaktschaden und Treffer des Feuerballs.
@abstract func get_hitbox() -> CircleHitbox

@abstract func is_defeated() -> bool


## Kann der Boss gerade getroffen werden? Ein Boss, der ausgeblendet ist (das Strahlenkreuz des
## Warlock), ist kein Ziel des Feuerballs und macht keinen Kontaktschaden.
func is_targetable() -> bool:
	return true


## Das Leben als Bruchteil des vollen Lebens (0 bis 1).
@abstract func get_hp_fraction() -> float

@abstract func get_max_hp() -> float

## Zeigt die Hitboxen des Boss (Action `debug_toggle`, nur im Debug-Build).
@abstract func set_debug_visible(should_show: bool) -> void
