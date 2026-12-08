class_name AbilityInfo
extends RefCounted
## Was eine Fähigkeit des Dungeons gerade kann, für die Fähigkeiten-Leiste (neu, ohne Vorbild in der
## Referenz): Schaden, Abklingzeit, Radius und was sonst zu ihr gehört. Es rechnet nichts
## selbst: Die
## Zahlen stammen aus denselben Stats, die den Kampf antreiben (`AbilityStats`, `FirewaveStats`,
## `FlameCloakStats`, `MeteorShowerStats`), und ändern sich mit ihnen (Regel 9: Charakterwerte und
## gewählte Upgrades). Ein Wert von 0 heißt "gibt es bei dieser Fähigkeit nicht". Die Abklingzeit
## `cooldown` ist der laufende Takt der Fähigkeit (nur lesen), `cooldown_ms` die Dauer, mit der der
## nächste Takt startet.

## Welche Fähigkeit.
var ability_id: DungeonAbility.Id
## Schaden eines Treffers, Pulses, Ticks oder Meteors (vor Krit).
var damage: float = 0.0
## Dauer der Abklingzeit in Millisekunden, schon mit `cooldown_reduction` (beim Flammenmantel das
## Intervall zwischen zwei Ticks, beim Meteorschauer der Abstand zwischen zwei Schwüngen).
var cooldown_ms: float = 0.0
## Der laufende Takt: wie lange es bis zum nächsten Einsatz dauert.
var cooldown: AbilityCooldown = null
## Chance auf einen kritischen Treffer.
var crit_chance: float = 0.0
## Faktor eines kritischen Treffers.
var crit_damage: float = 0.0
## Radius der Fläche (Feuerwelle, Flammenmantel, Meteorschauer); 0 = keine Fläche.
var radius_px: float = 0.0
## Reichweite der Zielsuche (Feuerball); 0 = keine.
var range_px: float = 0.0
## Schüsse je Einsatz (Feuerball); 0 = kein Schuss.
var projectile_count: int = 0
## Zusätzliche Gegner, die ein Projektil durchschlägt (Feuerball).
var pierce_hit_limit: int = 0
## Radius der Explosion beim Einschlag (Feuerball); 0 = keine Explosion.
var explosion_radius_px: float = 0.0
## Schaden der Explosion relativ zum Treffer (Feuerball).
var explosion_damage_multiplier: float = 0.0
## Meteore je Schwung (Meteorschauer); 0 = kein Schwung.
var strikes_per_spawn: int = 0
## Schaden des Pulses (Feuersturm, `damage` ist dort der Dauerschaden des Wirbels); 0 = kein Puls.
var pulse_damage: float = 0.0
## Radius, auf den sich der Puls ausdehnt (Feuersturm); 0 = kein Puls.
var pulse_radius_px: float = 0.0
## Wie viel Prozent mehr Schaden Gegner im Wirbel von allem nehmen (Feuersturm); 0 = keine.
var vulnerability_percent: float = 0.0
## Schaden der Welle je Einschlag (Glutbeben); 0 = keine.
var ring_damage: float = 0.0
## Radius der Welle je Einschlag (Glutbeben); 0 = keine.
var ring_radius_px: float = 0.0
## Sprünge zu weiteren Gegnern je Wurf (Kettenblitz); 0 = keine.
var jump_count: int = 0
## Zauberrang des Start-Zaubers (PRD Karten, Builds und Entwicklungen 9.2); -1 = ohne Rang (jede
## andere Fähigkeit).
var spell_rank: int = -1
## Ab diesem Rang kommen die Entwicklungen, ab `completion_rank` die Vollendung.
var evolution_rank: int = 0
var completion_rank: int = 0
## Name, Beschreibung und Farbe einer Form in einem anderen Element als Feuer (PRD Karten 11);
## `null` = die der `AbilityListUiConfig`.
var display: AbilityDisplay = null
## Zeile der Treffer je Schauer in diesem Element (mit `{count}`); leer = die der Config.
var strikes_format: String = ""


static func from_fireball(
	stats: EffectiveAbilityStats, cooldown_state: AbilityCooldown
) -> AbilityInfo:
	var info := AbilityInfo.new()
	info.ability_id = DungeonAbility.Id.FIREBALL
	info.damage = stats.damage_per_hit
	info.cooldown_ms = stats.cooldown_ms
	info.cooldown = cooldown_state
	info.crit_chance = stats.crit_chance
	info.crit_damage = stats.crit_damage
	info.range_px = stats.range_px
	info.projectile_count = stats.projectiles.size()
	info.pierce_hit_limit = stats.pierce_hit_limit
	info.explosion_radius_px = stats.explosion_radius_px
	info.explosion_damage_multiplier = stats.explosion_damage_multiplier
	return info


## Die Frostlanze als Start-Zauber: wie der Feuerball ein Geschoss (Reichweite, Geschosse,
## Durchschlag, Explosion), mit eigener Fähigkeit.
static func from_frost_lance(
	stats: EffectiveAbilityStats, cooldown_state: AbilityCooldown
) -> AbilityInfo:
	var info := from_fireball(stats, cooldown_state)
	info.ability_id = DungeonAbility.Id.FROST_LANCE
	return info


## Der Kettenblitz als Start-Zauber: Schaden des ersten Treffers, Reichweite, Sprünge.
static func from_chain_lightning(
	stats: EffectiveAbilityStats, cooldown_state: AbilityCooldown, jumps: int
) -> AbilityInfo:
	var info := _from_spell(DungeonAbility.Id.CHAIN_LIGHTNING, stats, cooldown_state)
	info.range_px = stats.range_px
	info.jump_count = jumps
	return info


## Der Glutstrahl als Start-Zauber: Schaden eines Takts (ohne Aufheizen), der Takt und die
## Reichweite mit den Kanal-Runen.
static func from_ember_beam(
	stats: EffectiveAbilityStats, cooldown_state: AbilityCooldown, beam_range: float
) -> AbilityInfo:
	var info := _from_spell(DungeonAbility.Id.EMBER_BEAM, stats, cooldown_state)
	info.range_px = beam_range
	return info


## Die Glutgeister als Start-Zauber: Schaden eines Stoßes, der Angriffstakt, der Umkreis der
## Zielsuche und die Zahl der Geister (als Schüsse je Einsatz).
static func from_ember_spirits(
	stats: EffectiveAbilityStats, cooldown_state: AbilityCooldown, spirit_count: int
) -> AbilityInfo:
	var info := _from_spell(DungeonAbility.Id.EMBER_SPIRITS, stats, cooldown_state)
	info.range_px = stats.range_px
	info.projectile_count = spirit_count
	return info


## Die Runenmine als Start-Zauber: Schaden einer Explosion, der Takt des Legens und der Umkreis der
## Explosion mit Wirkungsbereich und Flächen-Runen.
static func from_rune_mine(
	stats: EffectiveAbilityStats, cooldown_state: AbilityCooldown, explosion_radius: float
) -> AbilityInfo:
	var info := _from_spell(DungeonAbility.Id.RUNE_MINE, stats, cooldown_state)
	info.radius_px = explosion_radius
	return info


## Der Pulsschlag als Start-Zauber: Schaden in der Mitte und der Radius mit Wirkungsbereich.
static func from_pulse(
	stats: EffectiveAbilityStats, cooldown_state: AbilityCooldown, pulse_radius: float
) -> AbilityInfo:
	var info := _from_spell(DungeonAbility.Id.PULSE, stats, cooldown_state)
	info.radius_px = pulse_radius
	return info


static func _from_spell(
	ability: DungeonAbility.Id, stats: EffectiveAbilityStats, cooldown_state: AbilityCooldown
) -> AbilityInfo:
	var info := AbilityInfo.new()
	info.ability_id = ability
	info.damage = stats.damage_per_hit
	info.cooldown_ms = stats.cooldown_ms
	info.cooldown = cooldown_state
	info.crit_chance = stats.crit_chance
	info.crit_damage = stats.crit_damage
	return info


static func from_firewave(stats: FirewaveStats, cooldown_state: AbilityCooldown) -> AbilityInfo:
	var info := AbilityInfo.new()
	info.ability_id = DungeonAbility.Id.FIREWAVE
	info.damage = stats.damage_per_pulse
	info.cooldown_ms = stats.cooldown_ms
	info.cooldown = cooldown_state
	info.crit_chance = stats.crit_chance
	info.crit_damage = stats.crit_damage
	info.radius_px = stats.radius_px
	return info


static func from_flame_cloak(
	stats: FlameCloakStats, cooldown_state: AbilityCooldown
) -> AbilityInfo:
	var info := AbilityInfo.new()
	info.ability_id = DungeonAbility.Id.FLAME_CLOAK
	info.damage = stats.damage_per_tick
	info.cooldown_ms = stats.tick_interval_ms
	info.cooldown = cooldown_state
	info.crit_chance = stats.crit_chance
	info.crit_damage = stats.crit_damage
	info.radius_px = stats.radius_px
	return info


static func from_meteor_shower(
	stats: MeteorShowerStats, cooldown_state: AbilityCooldown
) -> AbilityInfo:
	var info := AbilityInfo.new()
	info.ability_id = DungeonAbility.Id.METEOR_SHOWER
	info.damage = stats.damage_per_strike
	info.cooldown_ms = stats.spawn_interval_ms
	info.cooldown = cooldown_state
	info.crit_chance = stats.crit_chance
	info.crit_damage = stats.crit_damage
	info.radius_px = stats.radius_px
	info.strikes_per_spawn = stats.strikes_per_spawn
	return info


static func from_firestorm(stats: FirestormStats, cooldown_state: AbilityCooldown) -> AbilityInfo:
	var info := AbilityInfo.new()
	info.ability_id = DungeonAbility.Id.FIRESTORM
	info.damage = stats.damage_per_tick
	info.pulse_damage = stats.pulse_damage
	info.pulse_radius_px = stats.radius_px * stats.pulse_scale
	info.vulnerability_percent = stats.vulnerability_percent
	info.cooldown_ms = stats.pulse_interval_ms
	info.cooldown = cooldown_state
	info.crit_chance = stats.crit_chance
	info.crit_damage = stats.crit_damage
	info.radius_px = stats.radius_px
	return info


static func from_ember_quake(
	stats: EmberQuakeStats, cooldown_state: AbilityCooldown
) -> AbilityInfo:
	var info := from_meteor_shower(stats.meteors, cooldown_state)
	info.ability_id = DungeonAbility.Id.EMBER_QUAKE
	info.ring_damage = stats.ring_damage
	info.ring_radius_px = stats.ring_radius_px
	return info


## Der Radius, den die Leiste neben der Fähigkeit zeigt: ihre Fläche, beim Feuerball die Explosion
## (0, wenn es keinen gibt).
func get_display_radius_px() -> float:
	return radius_px if radius_px > 0.0 else explosion_radius_px


## Dieselbe Info mit dem Zauberrang (`rank`) und seinen Stufen aus der Pool-Config.
func with_spell_rank(rank: int, pool: UpgradePoolConfig) -> AbilityInfo:
	spell_rank = rank
	evolution_rank = pool.evolution_spell_rank
	completion_rank = pool.completion_spell_rank
	return self


## Wie viele der Rang-Punkte voll sind: bis zur Entwicklung je Rang einer, danach von vorn bis zur
## Vollendung, ab ihr alle.
func get_filled_rank_dots() -> int:
	if spell_rank >= completion_rank:
		return evolution_rank
	if spell_rank >= evolution_rank:
		return mini(spell_rank - evolution_rank, evolution_rank)
	return maxi(spell_rank, 0)
