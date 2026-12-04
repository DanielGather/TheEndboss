class_name DungeonBlink
extends RefCounted
## Blink im Dungeon (Wunsch von Daniel vom 15.11.2026; wie `BossArena.try_blink`): springt in die
## gehaltene Bewegungsrichtung um die Sprungweite der `BlinkConfig`, auf die Welt begrenzt, startet
## die Abklingzeit (mit `cooldown_reduction` der Endwerte, Regel 9) und macht die Figur kurz
## unverwundbar. Von Anfang an verfügbar. Die Kunstwerke der Schmiede erfahren davon (Phasenglut,
## Spiegelbild). Aus der Welt herausgelöst, damit sie Platz behält; Zustand eines Laufs.

## Blink mit seiner Abklingzeit (die Anzeige liest sie).
var ability: BlinkAbility
## Der Spielbereich des Laufs, wenn er mitläuft (unendliche Karte); leer = Welt ab (0, 0).
var play_area: PlayArea = null

var _player: PlayerCharacter
var _vitals: PlayerVitals
var _world_size: Vector2
var _actives: ArtworkActives


static func create(
	config: BlinkConfig,
	player: PlayerCharacter,
	vitals: PlayerVitals,
	world_size: Vector2,
	actives: ArtworkActives
) -> DungeonBlink:
	var blink := DungeonBlink.new()
	blink.ability = BlinkAbility.create(config, vitals.get_rules() if vitals != null else null)
	blink._player = player
	blink._vitals = vitals
	blink._world_size = world_size
	blink._actives = actives
	return blink


## Blinkt in die Richtung von `movement_input`, wenn Blink bereit ist und eine Richtung gehalten
## wird. Der Sprung setzt die Figur direkt (wie im Boss-Kampf). Gibt zurück, ob gesprungen wurde.
func try_blink(movement_input: Vector2, cooldown_reduction: float) -> bool:
	var walkable_rect := ArenaGeometry.get_walkable_rect(_player.get_hitbox().radius, _world_size)
	if play_area != null:
		walkable_rect.position += play_area.get_origin()
	var direction := PlayerMovement.normalize_movement_vector(movement_input)
	var jump := ability.use(_player.position, direction, walkable_rect, cooldown_reduction)
	if jump == null:
		return false
	AudioService.play(SoundEvent.Id.BLINK)
	if _actives != null:
		_actives.on_blink(_player.position, jump.target_position)
	_player.position = jump.target_position
	_player.boost_speed_after_blink(_vitals.get_rules() if _vitals != null else null)
	# Wie im Boss-Kampf verkürzt ein Blink eine längere Unverwundbarkeit nicht.
	_vitals.grant_invulnerability(jump.invulnerability_ms)
	return true
