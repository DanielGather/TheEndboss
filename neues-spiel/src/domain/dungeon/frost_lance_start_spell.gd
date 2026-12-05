class_name FrostLanceStartSpell
extends StartSpell
## Die Frostlanze als Start-Zauber im Dungeon (PRD Zauber, Auslöser, Runenwörter 4.1): Sie zielt mit
## dem Takt der Basisklasse von selbst auf den nächsten Gegner und fliegt mit den Geschossen des
## Feuerballs (`DungeonFireballShots`, die die Szene `DungeonFireball` zeigt), also mit allen
## Projektil-Runen, Kunstwerken und Relikten der Geschosse. Eigen sind ihr die Grundwerte der Config
## (langsam, schwer, Frost), der Durchschlag und die Zeichen an ihren Geschossen (doppelte Kälte,
## Zersplittern); beides setzt `create` an die Geschosse. Talente des Feuerballs hat sie nicht; ihre
## eigenen (PRD Talentbäume der Zauber 7.1) tragen die Geschosse (`FrostLanceShots`), Nachsetzen
## verkürzt hier die Abklingzeit. Zustand eines Laufs.

var _shots: DungeonFireballShots
var _config: FrostLanceConfig
## Nachsetzen: beobachtet die ersten Ziele der Lanzen.
var _follow_up: FrostLanceFollowUp = FrostLanceFollowUp.new()


## Die Geschosse gehören ab jetzt der Frostlanze (Quelle ihrer Treffer, Zeichen der Lanze).
static func create(shots: DungeonFireballShots, config: FrostLanceConfig) -> FrostLanceStartSpell:
	var spell := FrostLanceStartSpell.new()
	spell._shots = shots
	spell._config = config
	shots.source_id = AbilityHit.SOURCE_FROST_LANCE
	shots.frost_lance = config
	shots.lance_follow_up = spell._follow_up
	return spell


func get_ability_id() -> DungeonAbility.Id:
	return DungeonAbility.Id.FROST_LANCE


func get_source_id() -> StringName:
	return AbilityHit.SOURCE_FROST_LANCE


func get_ability_def(abilities: DungeonAbilitiesConfig) -> AbilityDef:
	return abilities.frost_lance


func build_info(stats: EffectiveAbilityStats) -> AbilityInfo:
	return AbilityInfo.from_frost_lance(stats, get_cooldown())


## Die Szene tauscht das Blinkfeuer der Geschosse beim Start; darum wird es jedes Mal gelesen.
func on_blink() -> void:
	_shots.blink_crits.on_blink()


## Nachsetzen: Ist das erste Ziel einer Lanze schnell gestorben, wird die laufende Abklingzeit um
## den Anteil des Talents kürzer (einmal je Wurf); dann wie jeder Start-Zauber.
func plan_cast(
	delta_ms: float,
	origin: Vector2,
	enemies: Array[TargetCandidate],
	stats: EffectiveAbilityStats,
	while_no_target: DungeonConfig.NoTargetCooldown
) -> TargetCandidate:
	if _follow_up.advance(delta_ms, enemies):
		var cooldown := auto_cast.cooldown
		var share := stats.lance_talents.follow_up_cooldown_percent / 100.0
		cooldown.shorten(cooldown.get_remaining_ms() * share)
	return super(delta_ms, origin, enemies, stats, while_no_target)


## Die Werte des nächsten Wurfs: der Durchschlag der Lanze kommt zu dem der Runen dazu.
func adapt(stats: EffectiveAbilityStats, _hp_fraction: float) -> EffectiveAbilityStats:
	var adapted := stats.with_damage_factor(1.0)
	adapted.pierce_hit_limit += _config.pierce_count
	return adapted
