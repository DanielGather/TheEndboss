class_name DungeonSpellBond
extends RefCounted
## Ein Zauber aus Zauberbund (PRD Karten, Builds und Entwicklungen 10.3): Er zaubert neben dem
## Start-Zauber von selbst, auf seiner eigenen Abklingzeit (Grundwert und Abklingzeit-Reduktion der
## Figur, Regel 9), auf den nächsten Gegner in seiner Reichweite, mit
## `WaypointConfig.bond_damage_percent` seines Schadens. Er nutzt den Wurf des gebundenen Zaubers
## (`DungeonBoundCaster`): eigene Instanz, eigene Optik, seine Grundwerte und sein Element; Runen,
## Karten, Zauberrang und Talente gelten nicht für ihn. Wie ein ausgelöster Wurf wirkt er einmal
## je Abklingzeit (Glutstrahl: ein Strahl von `BoundSpellConfig.beam_duration_ms`, Glutgeister: ein
## zusätzlicher Geist). Zustand eines Laufs.

var _caster: DungeonBoundCaster
var _cooldown_left_ms: float = 0.0


static func create(
	ability_id: DungeonAbility.Id,
	damage_percent: float,
	main_view: DungeonFireball,
	player: PlayerCharacter,
	content: DungeonContent,
	rng: RandomNumberGenerator
) -> DungeonSpellBond:
	var config := GameState.game_content.runes.bound_spell.duplicate() as BoundSpellConfig
	config.triggered_damage_percent = damage_percent
	var no_effects: Array[AbilityUpgradeEffect] = []
	var spell := BoundSpell.create(ability_id, null, 0, no_effects, config)
	var bond := DungeonSpellBond.new()
	bond._caster = DungeonBoundCaster.create_for(spell, no_effects, main_view, player, content, rng)
	return bond


## Der Wurf dahinter (für Treffer, Tode und Geister wie beim gebundenen Zauber).
func get_caster() -> DungeonBoundCaster:
	return _caster


## Ein Bild: Ist die Abklingzeit um und steht ein Gegner in Reichweite, wirkt der Zauber auf den
## nächsten; dann läuft der Wurf.
func cast(
	delta_ms: float,
	targets: Array[TargetCandidate],
	figure: Vector2,
	character_stats: AbilityCharacterStats
) -> void:
	_cooldown_left_ms -= delta_ms
	if _cooldown_left_ms <= 0.0:
		var stats := _caster.compute_stats(character_stats)
		var target := _find_nearest(targets, figure, stats.range_px)
		if target != null:
			_caster.fire(target.position, target.id)
			_cooldown_left_ms = stats.cooldown_ms
	_caster.cast(delta_ms, targets, character_stats)


static func _find_nearest(
	targets: Array[TargetCandidate], figure: Vector2, range_px: float
) -> TargetCandidate:
	var nearest: TargetCandidate = null
	var nearest_distance := range_px
	for target in targets:
		var distance := figure.distance_to(target.position)
		if distance <= nearest_distance:
			nearest = target
			nearest_distance = distance
	return nearest
