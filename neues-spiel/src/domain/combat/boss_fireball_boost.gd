class_name BossFireballBoost
extends RefCounted
## Die Features der Schlüsselknoten des Passivbaums für den Feuerball im Boss-Kampf (Wunsch von
## Daniel vom 15.11.2026: „Die Feature-Knoten sollen auch beim Boss wirken“). Dieselben Effekte wie
## im Dungeon (`AbilityEffectTally`), übersetzt in die Arena: mehr Schaden, kürzere Abklingzeit,
## schnellere Feuerbälle, zusätzliche Feuerbälle im Fächer, Durchschlag und Explosion. Die Talente
## der Fähigkeit gelten im Boss-Kampf weiter nicht. Nach `from_effects` wird das Objekt nie
## verändert; ohne Effekte ändert es nichts.

## Faktor auf den Schaden (1 = unverändert).
var damage_factor: float = 1.0
## Faktor auf die Abklingzeit nach der Verringerung aus den Endwerten (1 = unverändert).
var cooldown_multiplier: float = 1.0
## Faktor auf die Fluggeschwindigkeit (1 = unverändert).
var speed_factor: float = 1.0
## Die Schüsse einer Salve: der Standard-Schuss, dann die zusätzlichen Feuerbälle.
var projectile_plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
## Wie viele Ziele ein Feuerball zusätzlich durchschlägt.
var pierce_hits: int = 0
## Radius der Explosion beim Einschlag; 0 = keine Explosion.
var explosion_radius: float = 0.0
## Schaden der Explosion relativ zum Treffer.
var explosion_damage_multiplier: float = 1.0
## So viele Schüsse nach einem Blink sind kritisch (Blinkfeuer); 0 = keine.
var crit_shots_after_blink: int = 0
## Schüsse je Salve (Stabeigenschaft Salve, `CastPattern`); 1 = gleichmäßiger Rhythmus.
var volley_shots: int = 1
## Abstand zwischen zwei Schüssen einer Salve in Millisekunden.
var volley_interval_ms: float = 0.0
## Stabeigenschaft Seelenernte, wenn der Stab sie hat; sonst `null`. Im Boss-Kampf gibt jeder
## Treffer einen Stapel (`BossFireballVolley`).
var soul_harvest: StaffTraitSoulHarvest = null
## Das Element der Treffer (PRD Elemente und Zustände 7): Feuer, außer eine Wechsel-Rune
## wechselt es. Es bestimmt den Zustand am Ziel (`BossConditions`), nicht den Schaden.
var element: Element.Kind = Element.Kind.FIRE
## Zuschlag der Wechsel-Rune auf die Zustandsstärke nur für den Feuerball, als Anteil
## (0,15 = +15 %).
var status_power_bonus: float = 0.0
## Faktor auf Flächen des Zaubers (Radius des Pulsschlags): Flächen-Zuschläge der Runen und
## Schlüsselknoten plus Wirkungsbereich, wie `AbilityCharacterStats.get_area_factor` im Dungeon.
var area_factor: float = 1.0
## Was die Ketten-Runen am Kettenblitz ändern; ohne Rune nichts.
var chain_shape: ChainShape = ChainShape.new()
## Was die Kanal-Runen am Glutstrahl ändern; ohne Rune nichts.
var beam_shape: BeamShape = BeamShape.new()
## Was die Begleiter-Runen an den Glutgeistern ändern; ohne Rune nichts.
var companion_shape: CompanionShape = CompanionShape.new()
## Was die Fallen-Runen an der Runenmine ändern; ohne Rune nichts.
var trap_shape: TrapShape = TrapShape.new()
## Was die auslösenden Unterstützungs-Runen ändern (Widerhall, Todesfunke, Überladung).
var support_triggers: SupportTriggerShape = SupportTriggerShape.new()
## Was die Zusatzregeln der Runenwörter ändern; ohne Wort nichts.
var rune_words: RuneWordShape = RuneWordShape.new()
## Was die Geschoss-Runen an der Bahn der Feuerbälle ändern (Abpraller, Zielsuche).
var projectile_course: ProjectileCourse = ProjectileCourse.new()
## Was die Flächen-Runen am Pulsschlag ändern (liegender Boden, Zug zur Mitte); ohne Rune nichts.
var area_shape: AreaShape = AreaShape.new()
## Was die Tausch-Runen ändern (`PlayerSpellcaster` wendet es auf die Werte aus den Endwerten an).
var trade_shape: TradeShape = TradeShape.new()
## Was die Zusatzboni verderbter Runen ändern (`BossArenaConditions` wendet es an).
var corruption_shape: CorruptionShape = CorruptionShape.new()
## Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.1, `FrostLanceArenaSpell.apply_lance`): Faktor
## auf die Füllung der Frostleiste je Treffer (1 = wie jeder Frost-Treffer) und Zersplittern ihres
## direkten Treffers am spröden Ziel (Anteil, Umkreis; 0 = keins). `BossArenaConditions` wendet es
## an.
var chill_factor: float = 1.0
var shatter_share: float = 0.0
var shatter_radius_px: float = 0.0
## Sind es Geschosse der Frostlanze (nur für die Anzeige, `FireballFlight.is_lance`)?
var is_lance: bool = false

## Die Summe der Effekte, aus der der Boost entstand (für den Topf der Prozente).
var _tally: AbilityEffectTally = null


## `limits` sind die Grenzen der Upgrades (`null` = ohne): Mit ihnen fällt der Schaden durch
## die Preise der Runen nie unter den Mindestanteil. `area_of_effect` ist der Wirkungsbereich des
## Charakters (0,2 = +20 %): Er vergrößert die Explosion wie im Dungeon. `base_element` ist das
## Element des Zaubers ohne Wechsel-Rune (der Kettenblitz ist Blitz).
static func from_effects(
	effects: Array[AbilityUpgradeEffect],
	limits: UpgradeLimits = null,
	area_of_effect: float = 0.0,
	base_element: Element.Kind = Element.Kind.FIRE
) -> BossFireballBoost:
	var tally := AbilityEffectTally.from_effects(effects, limits)
	var boost := BossFireballBoost.new()
	boost.damage_factor = tally.get_damage_factor()
	boost._tally = tally
	boost.cooldown_multiplier = tally.cooldown_multiplier
	boost.speed_factor = (
		(1.0 + tally.projectile_speed_bonus_percent / 100.0) * tally.projectile_speed_multiplier
	)
	boost.projectile_plans = AbilityStats.build_projectile_plans(tally)
	boost.pierce_hits = tally.pierce_hit_limit
	boost.explosion_radius = tally.explosion_radius_px * (1.0 + area_of_effect)
	boost.explosion_damage_multiplier = tally.explosion_damage_multiplier
	boost.crit_shots_after_blink = tally.crit_shots_after_blink
	boost.volley_shots = tally.volley_shots
	boost.volley_interval_ms = tally.volley_interval_ms
	boost.soul_harvest = tally.fireball_talents.soul_harvest
	boost.element = base_element
	if tally.converted_element != Element.Kind.NONE:
		boost.element = tally.converted_element
	boost.status_power_bonus = tally.status_power_bonus_percent / 100.0
	boost.area_factor = 1.0 + tally.area_bonus_percent / 100.0 + area_of_effect
	boost.chain_shape = tally.chain_shape
	boost.beam_shape = tally.beam_shape
	boost.companion_shape = tally.companion_shape
	boost.trap_shape = tally.trap_shape
	boost.support_triggers = tally.support_triggers
	boost.rune_words = tally.rune_words
	boost.projectile_course = tally.projectile_course
	boost.area_shape = tally.area_shape
	boost.trade_shape = tally.trade_shape
	boost.corruption_shape = tally.corruption_shape
	return boost


## Die Werte des Feuerballs mit dem Schadensfaktor; Krit und Abklingzeit bleiben, außer
## `is_forced_crit` (Blinkfeuer): dann ist die Krit-Chance 100 %, außer mit Kalter Präzision.
func apply_to_stats(stats: SpellCombatStats, is_forced_crit: bool = false) -> SpellCombatStats:
	return SpellCombatStats.create(
		stats.damage * get_damage_factor_for(stats),
		1.0 if is_forced_crit and trade_shape.allows_crit() else stats.crit_chance,
		stats.crit_damage,
		stats.cooldown_reduction
	)


## Der Faktor auf `stats.damage` (Angriffsschaden mit den Prozenten der Ausrüstung): Die Prozente
## der Ausrüstung liegen mit den Zuschlägen der Runen in einem Topf (PRD Schadensrechnung wie in
## PoE), also Grundwert × (1 + alle Prozente) × Preise. Ohne Prozente der Ausrüstung
## `damage_factor`. Was später auf `damage_factor` kam (Frostlanze: ihr Schadensfaktor), bleibt.
func get_damage_factor_for(stats: SpellCombatStats) -> float:
	var increased := stats.attack_increased_percent
	if increased == 0.0 or _tally == null:
		return damage_factor
	var runes_only := _tally.get_damage_factor()
	if runes_only <= 0.0:
		return damage_factor
	var one_pot := _tally.get_damage_factor(increased) / (1.0 + increased / 100.0)
	return damage_factor * one_pot / runes_only


## Tempo, Durchschlag, Abpraller, Zielsuche und Explosion für einen eben abgeschossenen Feuerball
## (vor einem Kunstwerk wie dem Glutkern, das seine eigene Explosion setzt).
func apply_to_flight(flight: FireballFlight) -> void:
	flight.velocity *= speed_factor
	flight.pierce_hits_remaining = pierce_hits
	flight.is_lance = is_lance
	projectile_course.apply_to(flight)
	RuneWordShots.apply_to(flight, rune_words, rune_words.winter_boss_frost_points)
	if explosion_radius <= 0.0:
		return
	flight.explosion_radius = explosion_radius
	flight.explosion_damage_multiplier = explosion_damage_multiplier
