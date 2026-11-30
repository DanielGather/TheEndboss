class_name AbilityFrame
extends RefCounted
## Was die freigeschalteten Fähigkeiten in einem Bild von der Welt brauchen (`UnlockedAbilities`):
## die Charakterwerte, die Upgrade-Effekte je Fähigkeit, die Summe aller Wahlen, die Lage der Figur
## und der Zufall des Laufs. Nach `create` nie verändert.

## Die Charakterwerte für die Fähigkeiten (Regel 9).
var character_stats: AbilityCharacterStats
## Liefert zu einer Fähigkeit (`DungeonAbility.Id`) die für sie geltenden Upgrade-Effekte.
var effects_for: Callable
## Die Summe aller gewählten Effekte (z. B. der zweite Puls der Feuerwelle).
var run_bonuses: AbilityEffectTally
## Wo die Figur steht.
var player_position: Vector2
## Die Größe der Welt.
var world_size: Vector2
## Die linke obere Ecke der Welt (des Spielbereichs, `PlayArea`; auf der unendlichen Karte läuft
## er mit der Figur).
var world_origin: Vector2 = Vector2.ZERO
## Der Zufall des Laufs.
var rng: RandomNumberGenerator


static func create(
	frame_character_stats: AbilityCharacterStats,
	frame_effects_for: Callable,
	frame_run_bonuses: AbilityEffectTally,
	frame_player_position: Vector2,
	frame_world_size: Vector2,
	frame_rng: RandomNumberGenerator,
	frame_world_origin: Vector2 = Vector2.ZERO
) -> AbilityFrame:
	var frame := AbilityFrame.new()
	frame.character_stats = frame_character_stats
	frame.effects_for = frame_effects_for
	frame.run_bonuses = frame_run_bonuses
	frame.player_position = frame_player_position
	frame.world_size = frame_world_size
	frame.rng = frame_rng
	frame.world_origin = frame_world_origin
	return frame
