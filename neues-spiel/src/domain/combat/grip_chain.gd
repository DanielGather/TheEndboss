class_name GripChain
extends RefCounted
## Eine Kette des Todesgriffs (`DeathGripAbility`): Sie hängt an `anchor` (beim Zug am Boss, in der
## Fessel der Wut im Boden) und hält die Figur; ihr Glied liegt in der Mitte dazwischen und lässt
## sich zerschießen. Neu, ohne Vorbild in TheIdle (Wunsch von Daniel vom 21.11.2026). Zustand eines
## Echtzeit-Laufs.

## Die Nummer des Glieds als Ziel des Feuerballs (ab 1; der Boss hat 0).
var target_id: int
## Wo die Kette hängt.
var anchor: Vector2
## Das Leben des Glieds.
var hp: float
## Das volle Leben des Glieds.
var max_hp: float


static func create(chain_target_id: int, chain_anchor: Vector2, chain_hp: float) -> GripChain:
	var chain := GripChain.new()
	chain.target_id = chain_target_id
	chain.anchor = chain_anchor
	chain.hp = chain_hp
	chain.max_hp = chain_hp
	return chain


## Das Leben des Glieds als Bruchteil (0 bis 1).
func get_fraction() -> float:
	return hp / max_hp if max_hp > 0.0 else 0.0


## Wo das Glied liegt: in der Mitte zwischen `anchor` und der Figur bei `held_at`.
func get_link_center(held_at: Vector2) -> Vector2:
	return anchor.lerp(held_at, 0.5)
