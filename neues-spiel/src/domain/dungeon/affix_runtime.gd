class_name AffixRuntime
extends RefCounted
## Der Zustand eines Affixes an einem lebenden Gegner (Schild, Teleport-Takt): Er läuft mit dem
## Gegner (`DungeonEnemy.advance_affixes`) und kann Schaden aufnehmen. Jede Art ist eine Unterklasse
## (`ShieldRuntime`, `TeleportRuntime`); die Basis tut nichts. Zustand eines Laufs, nie im
## Spielstand.


## Ein Schritt (das gedeckelte Delta in Millisekunden) für diesen Gegner. `player_position` ist die
## Mitte der Figur; der Spielbereich reicht von `world_origin` bis `world_origin + world_size`.
func advance(
	_enemy: DungeonEnemy,
	_delta_ms: float,
	_player_position: Vector2,
	_world_size: Vector2,
	_rng: RandomNumberGenerator,
	_world_origin: Vector2 = Vector2.ZERO
) -> void:
	pass


## Nimmt von einem Treffer auf, was der Affix auffängt, und gibt den Rest zurück, der das Leben
## trifft.
func absorb_damage(amount: float) -> float:
	return amount
