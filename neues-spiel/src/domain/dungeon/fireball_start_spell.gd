class_name FireballStartSpell
extends StartSpell
## Der Feuerball als Start-Zauber im Dungeon (PRD Kettenblitz/Pulsschlag 4.1). Er umschließt seine
## Feuerbälle (`DungeonFireballShots`, die die Szene `DungeonFireball` zeigt), ohne ihr Verhalten zu
## ändern: Letzte Glut und Feuertanz (`adapt`), Blinkfeuer und Seelenernte bleiben dort, weil die
## Balancing-Simulation dieselben Feuerbälle ohne Start-Zauber fliegen lässt.

var _shots: DungeonFireballShots


## Die Geschosse gehören (wieder) dem Feuerball, ohne die Zeichen der Frostlanze.
static func create(shots: DungeonFireballShots) -> FireballStartSpell:
	var spell := FireballStartSpell.new()
	spell._shots = shots
	shots.source_id = AbilityHit.SOURCE_FIREBALL
	shots.frost_lance = null
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.FIREBALL


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_FIREBALL


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.fireball


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_fireball(stats, get_cooldown())


## Die Szene tauscht das Blinkfeuer der Feuerbälle beim Start; darum wird es jedes Mal gelesen.
func on_blink() -> void:
	_shots.blink_crits.on_blink()


func adapt(stats: EffectiveAbilityStats, hp_fraction: float) -> EffectiveAbilityStats:
	return _shots.adapt(stats, hp_fraction)
