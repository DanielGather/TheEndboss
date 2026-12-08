class_name EffectiveAbilityStats
extends RefCounted
## Charakterwerte und gewählte Upgrades, schon auf die Basis-Fähigkeit angewendet
## (`EffectiveAbilityStats` in abilityTypes.ts in TheIdle; Ergebnis von `AbilityStats.compute`).
## Nach `create` wird das Objekt nie verändert. `behavior` und `aoeRadiusPx` der Referenz fehlen,
## weil sie nichts liest (NOTES.md).

## Schaden eines Treffers des Standard-Schusses (vor Krit).
var damage_per_hit: float
## Zeit zwischen automatischen Schüssen in Millisekunden, nie unter 0.
var cooldown_ms: float
## Maximale Reichweite der Zielsuche in Einheiten.
var range_px: float
## Fluggeschwindigkeit in Einheiten pro Sekunde; 0 = sofort.
var projectile_speed_px: float
## Chance auf einen kritischen Treffer (aus den Charakterwerten).
var crit_chance: float
## Faktor eines kritischen Treffers (aus den Charakterwerten).
var crit_damage: float
## Lebensraub (aus den Charakterwerten).
var lifesteal: float
## Alle Schüsse einer Aktivierung, immer mindestens der Standard-Schuss (Winkel 0, Faktor 1) an
## erster Stelle; danach die Projektile von "Doppelschuss", dann die des "Feuerrings".
var projectiles: Array[AbilityProjectilePlan]
## Zusätzliche Gegner, die ein Projektil durchschlägt (0 = kein Durchschlag).
var pierce_hit_limit: int
## Radius um den Einschlagspunkt für zusätzlichen Flächenschaden (0 = keine Explosion).
var explosion_radius_px: float
## Schaden der Explosion relativ zum auslösenden Treffer; nur relevant, wenn der Radius größer
## als 0 ist.
var explosion_damage_multiplier: float
## Die Sonderverhalten der Feuerball-Talente; ohne Talent alle aus.
var talents: FireballTalents
## Schüsse je Salve (Stabeigenschaft Salve, `CastPattern`); 1 = gleichmäßiger Rhythmus.
var volley_shots: int
## Abstand zwischen zwei Schüssen einer Salve in Millisekunden.
var volley_interval_ms: float
## Das Element der Treffer (aus den Tags der Fähigkeit, `AbilityTraits.get_element`); NONE ohne.
var element: Element.Kind = Element.Kind.NONE
## Zuschlag auf die Zustandsstärke nur für diese Fähigkeit (Wechsel-Rune), 0,15 = +15 %.
var status_power_bonus: float = 0.0
## Faktor auf Flächen des Zaubers (Radius des Pulsschlags): Wirkungsbereich plus Flächen-Zuschläge
## (`AbilityCharacterStats.get_area_factor`), 1 = unverändert.
var area_factor: float = 1.0
## Was die Ketten-Runen am Kettenblitz ändern; ohne Rune nichts.
var chain_shape: ChainShape = ChainShape.new()
## Die Sonderverhalten der Kettenblitz-Talente (nur im Dungeon); ohne Talent alle aus.
var chain_talents: ChainLightningTalents = ChainLightningTalents.new()
## Die Sonderverhalten der Pulsschlag-Talente (nur im Dungeon); ohne Talent alle aus.
var pulse_talents: PulseTalents = PulseTalents.new()
## Die Sonderverhalten der Frostlanzen-Talente (nur im Dungeon); ohne Talent alle aus.
var lance_talents: FrostLanceTalents = FrostLanceTalents.new()
## Was die Kanal-Runen am Glutstrahl ändern; ohne Rune nichts.
var beam_shape: BeamShape = BeamShape.new()
## Die Sonderverhalten der Glutstrahl-Talente (nur im Dungeon); ohne Talent alle aus.
var beam_talents: EmberBeamTalents = EmberBeamTalents.new()
## Die Sonderverhalten der Glutgeister-Talente (nur im Dungeon); ohne Talent alle aus.
var spirit_talents: EmberSpiritsTalents = EmberSpiritsTalents.new()
## Die Sonderverhalten der Runenminen-Talente (nur im Dungeon); ohne Talent alle aus.
var mine_talents: RuneMineTalents = RuneMineTalents.new()
## Was die Begleiter-Runen an den Glutgeistern ändern; ohne Rune nichts.
var companion_shape: CompanionShape = CompanionShape.new()
## Was die Fallen-Runen an der Runenmine ändern; ohne Rune nichts.
var trap_shape: TrapShape = TrapShape.new()
## Was die auslösenden Unterstützungs-Runen ändern (Widerhall, Todesfunke, Überladung); ohne Rune
## nichts.
var support_triggers: SupportTriggerShape = SupportTriggerShape.new()
## Was die Zusatzregeln der Runenwörter ändern; ohne Wort nichts.
var rune_words: RuneWordShape = RuneWordShape.new()
## Was die Geschoss-Runen an der Bahn der Geschosse ändern; ohne Rune nichts.
var projectile_course: ProjectileCourse = ProjectileCourse.new()
## Was die Flächen-Runen am Pulsschlag ändern (liegender Boden, Zug zur Mitte); ohne Rune nichts.
var area_shape: AreaShape = AreaShape.new()
## Was die Tausch-Runen ändern; Schaden und Krit sind schon eingerechnet, es bleiben der Abzug im
## Stillstand, die Sperre der Krits nach einem Blink und die Heilung der Regeneration.
var trade_shape: TradeShape = TradeShape.new()
## Was die Zusatzboni verderbter Runen am Zauber ändern; `null` = keine. Die Quellen geben es
## ihren Treffern mit (`AbilityHit.corruption`).
var corruption_shape: CorruptionShape = null
## Die Entwicklung des Start-Zaubers (seine Träger, PRD Karten 9.4); `null` = keine.
var spell_evolution: SpellEvolutionEffect = null
## Die Verschmelzung des Start-Zaubers (Glutring, Gewitterkrone, PRD Karten 9.5); `null` = keine.
var spell_fusion: SpellFusionEffect = null


static func create(
	hit_damage: float,
	cooldown: float,
	range_value: float,
	projectile_speed: float,
	crit_chance_value: float,
	crit_damage_factor: float,
	lifesteal_value: float,
	projectile_plans: Array[AbilityProjectilePlan],
	pierce_limit: int,
	explosion_radius: float,
	explosion_multiplier: float,
	fireball_talents: FireballTalents = null,
	shots_per_volley: int = 1,
	volley_interval: float = 0.0
) -> EffectiveAbilityStats:
	assert(not projectile_plans.is_empty(), "Mindestens der Standard-Schuss.")
	var stats := EffectiveAbilityStats.new()
	stats.damage_per_hit = hit_damage
	stats.cooldown_ms = cooldown
	stats.range_px = range_value
	stats.projectile_speed_px = projectile_speed
	stats.crit_chance = crit_chance_value
	stats.crit_damage = crit_damage_factor
	stats.lifesteal = lifesteal_value
	stats.projectiles = projectile_plans
	stats.pierce_hit_limit = pierce_limit
	stats.explosion_radius_px = explosion_radius
	stats.explosion_damage_multiplier = explosion_multiplier
	stats.talents = fireball_talents if fireball_talents != null else FireballTalents.new()
	stats.volley_shots = shots_per_volley
	stats.volley_interval_ms = volley_interval
	return stats


## Dieselben Werte mit `factor` mal der Abklingzeit (Feuertanz). Das Original bleibt unverändert.
func with_cooldown_factor(factor: float) -> EffectiveAbilityStats:
	var adapted := with_damage_factor(1.0)
	adapted.cooldown_ms = cooldown_ms * factor
	return adapted


## Dieselben Werte mit `factor` mal den Flächen des Zaubers: Explosion und Pulsschlag (Ruhepol).
## Das Original bleibt unverändert.
func with_area_scale(factor: float) -> EffectiveAbilityStats:
	var adapted := with_damage_factor(1.0)
	adapted.area_factor = area_factor * factor
	adapted.explosion_radius_px = explosion_radius_px * factor
	return adapted


## Dieselben Werte mit `factor` mal dem Schaden (Spiegelbild im Dungeon); alles andere bleibt. Das
## Original bleibt unverändert.
func with_damage_factor(factor: float) -> EffectiveAbilityStats:
	var adapted := create(
		damage_per_hit * factor,
		cooldown_ms,
		range_px,
		projectile_speed_px,
		crit_chance,
		crit_damage,
		lifesteal,
		projectiles,
		pierce_hit_limit,
		explosion_radius_px,
		explosion_damage_multiplier,
		talents,
		volley_shots,
		volley_interval_ms
	)
	adapted.element = element
	adapted.status_power_bonus = status_power_bonus
	adapted.area_factor = area_factor
	adapted.chain_shape = chain_shape
	adapted.chain_talents = chain_talents
	adapted.pulse_talents = pulse_talents
	adapted.lance_talents = lance_talents
	adapted.beam_shape = beam_shape
	adapted.beam_talents = beam_talents
	adapted.spirit_talents = spirit_talents
	adapted.mine_talents = mine_talents
	adapted.companion_shape = companion_shape
	adapted.trap_shape = trap_shape
	adapted.support_triggers = support_triggers
	adapted.rune_words = rune_words
	adapted.projectile_course = projectile_course
	adapted.area_shape = area_shape
	adapted.trade_shape = trade_shape
	adapted.corruption_shape = corruption_shape
	adapted.spell_evolution = spell_evolution
	adapted.spell_fusion = spell_fusion
	return adapted


## Dieselben Werte mit dieser Reichweite der Zielsuche (Pulsschlag: Er sucht selbst im Kreis). Das
## Original bleibt unverändert.
func with_range(range_value: float) -> EffectiveAbilityStats:
	var adapted := with_damage_factor(1.0)
	adapted.range_px = range_value
	return adapted
