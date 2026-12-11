# gdlint: disable=max-public-methods
# Eine add_*-Funktion je Effektart; mehr als 20 sind hier gewollt (eine flache Summe).
class_name AbilityEffectTally
extends RefCounted
## Die Summe der gewählten Level-up-Effekte (die Zwischenvariablen in
## `computeEffectiveAbilityStats`, `computeFlameCloakStats` und `computeMeteorShowerStats` in
## TheIdle). Jeder Effekt trägt sich über `AbilityUpgradeEffect.accumulate_into` ein; die
## Berechnungen lesen nur noch diese Felder und fragen nie nach der Art eines Effekts.
##
## Das Objekt hat Zustand und wird nur während des Aufsummierens (`from_effects`) verändert. Die
## Regeln der Referenz stecken in den `add_*`-Methoden: Abklingzeit multipliziert, Prozente und
## Mengen addieren, bei Projektilen, Ring und Explosion geben die Werte des **ersten** Stapels vor
## (alle Stapel einer Option tragen ohnehin dieselben).

## Faktor auf die Abklingzeit, 1 = unverändert (jeder Stapel: mal (1 - Prozent / 100)).
var cooldown_multiplier: float = 1.0
## Zuschlag auf den Schaden in Prozent, additiv.
var damage_bonus_percent: float = 0.0
## Zuschlag auf den Grundschaden, additiv (wirkt vor Skalierung und Prozent).
var flat_damage_bonus: float = 0.0
## Was die Schadens-Preise der Runen vom Schaden übrig lassen (Produkt, 1 = kein Preis).
var damage_price_factor: float = 1.0
## Der Topf „mehr Schaden“ (PRD Karten, Builds und Entwicklungen 4.7): jeder Bonus einzeln
## multipliziert (1 = keiner), mit Grenzen höchstens `UpgradeLimits.max_more_damage_factor`.
var more_damage_factor: float = 1.0
## Zuschlag auf die Fluggeschwindigkeit der Projektile in Prozent, additiv.
var projectile_speed_bonus_percent: float = 0.0
## Faktor auf die Fluggeschwindigkeit nach dem Zuschlag, multiplikativ (Talent Sonnenfeuer).
var projectile_speed_multiplier: float = 1.0
## Anzahl zusätzlicher Projektile ("Doppelschuss"), additiv.
var extra_projectile_count: int = 0
## Winkel-Versatz der zusätzlichen Projektile in Grad (vom ersten Stapel).
var extra_projectile_angle_deg: float = 0.0
## Die Fächer der zusätzlichen Projektile, einer je Stapel in der Reihenfolge der Wahl.
var extra_projectile_fans: Array[ProjectileFan] = []
## Schadensfaktor der zusätzlichen Projektile (vom ersten Stapel), 1 = wie der Standard-Schuss.
var extra_projectile_damage_multiplier: float = 1.0
## Wie viele Ring-Stufen freigeschaltet sind (ein Pick = eine Stufe).
var ring_tier_count: int = 0
## Die Winkel je Ring-Stufe (vom ersten Stapel).
var ring_tier_angles_deg: Array[PackedFloat64Array] = []
## Schadensfaktor der Ring-Projektile (vom ersten Stapel).
var ring_damage_multiplier: float = 1.0
## Zusätzliche Gegner, die ein Projektil durchschlägt, additiv.
var pierce_hit_limit: int = 0
## Radius der Explosion beim Einschlag (vom ersten Stapel), 0 = keine Explosion.
var explosion_radius_px: float = 0.0
## Schadensfaktor der Explosion (vom ersten Stapel).
var explosion_damage_multiplier: float = 1.0
## Die in dieser Reihenfolge freigeschalteten Fähigkeiten (Feuerwelle, Flammenmantel,
## Meteorschauer).
var unlocked_abilities: Array[DungeonAbility.Id] = []
## Zuschlag auf den Radius des Flammenmantels in Prozent, additiv.
var flame_cloak_radius_bonus_percent: float = 0.0
## Zusätzliche Meteore je Spawn-Zeitpunkt, additiv.
var meteor_extra_strikes: int = 0
## Zuschlag auf den Radius der Meteore in Prozent, additiv.
var meteor_radius_bonus_percent: float = 0.0
## Zuschlag auf den Schaden der Meteore in Prozent, additiv.
var meteor_damage_bonus_percent: float = 0.0
## Die Wandlung Weltenbrecher, wenn gewählt (ein Riesenmeteor statt vieler); sonst `null`.
var meteor_worldbreaker: MeteorWorldbreakerEffect = null
## Die Wandlung Sternenregen, wenn gewählt (ein Raster über den ganzen Bereich); sonst `null`.
var meteor_starfall: MeteorStarfallEffect = null
## Die Wandlung Glutkrater, wenn gewählt (Lavafelder an den Einschlägen); sonst `null`.
var meteor_ember_crater: MeteorEmberCraterEffect = null
## Die Wandlungen der Feuerwelle, wenn gewählt (höchstens eine); sonst `null`.
var firewave_shockwave: FirewaveShockwaveEffect = null
var firewave_echo: FirewaveEchoEffect = null
var firewave_heartbeat: FirewaveHeartbeatEffect = null
## Die Wandlungen des Flammenmantels, wenn gewählt (höchstens eine); sonst `null`.
var cloak_heat_up: FlameCloakHeatUpEffect = null
var cloak_corpse_igniter: FlameCloakCorpseIgniterEffect = null
var cloak_ember_armor: FlameCloakEmberArmorEffect = null
## Die Verschmelzung Ewige Glut, wenn gewählt (die Phönixasche lädt sich wieder auf); sonst `null`.
var eternal_ember: EternalEmberEffect = null

## Zuschlag auf die Fläche (Radius) von Flächen und Auren in Prozent, additiv.
var area_bonus_percent: float = 0.0
## Zusätzlicher Schaden in Prozent, den Gegner im Flammenmantel von allem nehmen, additiv.
var cloak_vulnerability_percent: float = 0.0
## Zeit bis zum zweiten Puls der Feuerwelle in Millisekunden; 0 = kein zweiter Puls.
var firewave_second_wave_delay_ms: float = 0.0
## Die Werte von "Funkenseelen" (die höchste gewählte Stufe); `null` ohne das Upgrade.
var spark_souls_params: SparkSoulsParams = null
## Funken je eingesammeltem Orb (Stufe von "Funkenseelen").
var sparks_per_orb: int = 0
## Wie viele weitere Gegner ein Funke durchschlägt.
var spark_pierce: int = 0
## Phönixasche, wenn gewählt, sonst `null`.
var phoenix_ash: PhoenixAshEffect = null
## Zuschlag auf die Bewegungsgeschwindigkeit der Figur in Prozent, additiv.
var move_speed_bonus_percent: float = 0.0
## Zuschlag auf die Krit-Chance in Prozentpunkten, additiv.
var crit_chance_bonus_percent: float = 0.0
## Zuschlag auf den Krit-Schaden in Prozentpunkten, additiv.
var crit_damage_bonus_percent: float = 0.0
## Krit-Chance nur für Fähigkeiten mit bestimmten Tags in Prozentpunkten (PRD Karten 5.2,
## „Präzise Geschosse“); gilt je Fähigkeit, nicht für den Lauf wie `crit_chance_bonus_percent`.
var tagged_crit_chance_bonus_percent: float = 0.0
## Krit-Schaden in Prozentpunkten aus Karten mit Tags (Glutfokus), nur für diese Fähigkeit.
var tagged_crit_damage_bonus_percent: float = 0.0
## Geschosse weniger je Wurf, nie unter eins (Preis der Karte Engführung, PRD Karten 5.4).
var projectile_count_reduction: int = 0
## Weniger maximales Leben in Prozent (Preis der Karte Gläserne Macht), additiv.
var max_life_price_percent: float = 0.0
## Die Regeln der Bedingungs-Karten am Treffer (PRD Karten 5.3).
var card_hit_rules: CardHitRules = CardHitRules.new()
## Mechanik-Karten (PRD 7): die Teile ohne fertige Form; `resolve_into` trägt sie ein.
var card_mechanics: CardMechanics = CardMechanics.new()
## Element-Karten für Feuer und Blitz (PRD 8.1), für jede Quelle des Elements im Lauf.
var card_element_rules: CardElementRules = CardElementRules.new()
## Die Entwicklung oder Vollendung des Start-Zaubers (PRD Karten 9.4); `null` = keine.
var spell_evolution: SpellEvolutionEffect = null
## Die Verschmelzung des Start-Zaubers (PRD Karten 9.5); `null` = keine.
var spell_fusion: SpellFusionEffect = null
## Zuschlag auf den Aufsammelradius der EXP-Orbs in Prozent, additiv.
var pickup_radius_bonus_percent: float = 0.0
## Zusätzliche Regeneration in Leben pro Sekunde, additiv.
var hp_regen_bonus: float = 0.0
## So viele Schüsse des Feuerballs nach einem Blink sind kritisch (Blinkfeuer), additiv.
var crit_shots_after_blink: int = 0
## Die Sonderverhalten der Feuerball-Talente (Versengen, Weitschuss, Rückstoß); die Talent-Effekte
## tragen sich dort ein.
var fireball_talents: FireballTalents = FireballTalents.new()
## Hitzekern: Zuschlag auf alle Flächen des Feuerballs in Prozent, additiv (PRD Karten 9.2).
var fireball_area_bonus_percent: float = 0.0
## Schüsse je Salve (Stabeigenschaft Salve); 1 = gleichmäßiger Rhythmus.
var volley_shots: int = 1
## Abstand zwischen zwei Schüssen einer Salve in Millisekunden.
var volley_interval_ms: float = 0.0
## Zeitversatz zwischen gebündelten Geschossen in Millisekunden (Stabeigenschaft Brennglas): Die
## zusätzlichen Geschosse fliegen nacheinander in die Richtung des ersten. 0 = Fächer und Ring.
var focused_projectile_delay_ms: float = 0.0
## Anteil seines Schadens, den ein gebündeltes zusätzliches Geschoss macht (Brennglas; 1 = voll).
var focused_extra_damage_share: float = 1.0
## Das Element einer Wechsel-Rune statt des eigenen der Fähigkeit; NONE = keine Wechsel-Rune.
var converted_element: Element.Kind = Element.Kind.NONE
## Zuschlag der Wechsel-Rune auf die Zustandsstärke nur für diese Fähigkeit, in Prozent.
var status_power_bonus_percent: float = 0.0
## Zuschlag der Zauberkarten (Pulsglut, Strahlglut) auf die Zustandsstärke, in Prozent; zählt zur
## Wechsel-Rune dazu.
var card_status_power_percent: float = 0.0
## Was die Ketten-Runen am Kettenblitz ändern (Verzweigung, Gabelblitz, Überspannung).
var chain_shape: ChainShape = ChainShape.new()
## Die Sonderverhalten der Kettenblitz-Talente; die Talent-Effekte tragen sich dort ein.
var chain_talents: ChainLightningTalents = ChainLightningTalents.new()
## Die Sonderverhalten der Pulsschlag-Talente; die Talent-Effekte tragen sich dort ein.
var pulse_talents: PulseTalents = PulseTalents.new()
## Die Sonderverhalten der Frostlanzen-Talente; die Talent-Effekte tragen sich dort ein.
var lance_talents: FrostLanceTalents = FrostLanceTalents.new()
## Was die Kanal-Runen am Glutstrahl ändern (Bündelung, Streulicht).
var beam_shape: BeamShape = BeamShape.new()
## Die Sonderverhalten der Glutstrahl-Talente; die Talent-Effekte tragen sich dort ein.
var beam_talents: EmberBeamTalents = EmberBeamTalents.new()
## Die Sonderverhalten der Glutgeister-Talente; die Talent-Effekte tragen sich dort ein.
var spirit_talents: EmberSpiritsTalents = EmberSpiritsTalents.new()
## Die Sonderverhalten der Runenminen-Talente; die Talent-Effekte tragen sich dort ein.
var mine_talents: RuneMineTalents = RuneMineTalents.new()
## Was die Begleiter-Runen an den Glutgeistern ändern (Rudel, Opferglut).
var companion_shape: CompanionShape = CompanionShape.new()
## Was die Fallen-Runen an der Runenmine ändern (Kettenzündung).
var trap_shape: TrapShape = TrapShape.new()
## Was die auslösenden Unterstützungs-Runen ändern (Widerhall, Todesfunke, Überladung).
var support_triggers: SupportTriggerShape = SupportTriggerShape.new()
## Was die Zusatzregeln der Runenwörter ändern (PRD Zauber, Auslöser, Runenwörter 6).
var rune_words: RuneWordShape = RuneWordShape.new()
## Was die Geschoss-Runen an der Bahn der Geschosse ändern (Abpraller, Zielsuche).
var projectile_course: ProjectileCourse = ProjectileCourse.new()
## Was die Flächen-Runen am Pulsschlag ändern (Verweilen, Strudel).
var area_shape: AreaShape = AreaShape.new()
## Was die Tausch-Runen am Zauber ändern (Blutmagie, Sturmschritt, Kalte Präzision, Alles auf Krit,
## Lebensquell).
var trade_shape: TradeShape = TradeShape.new()
## Faktor auf jede Heilung der Figur (Pakt Lebenspakt), multipliziert; 1 = unverändert.
var healing_factor: float = 1.0
## Pfad Hüter: Faktor auf den Radius der Auren im Stand (1 = keiner) und wie lange die Figur dafür
## stillstehen muss (Millisekunden).
var standing_aura_factor: float = 1.0
var standing_aura_ms: float = 0.0
## Was die Zusatzboni verderbter Runen am Zauber ändern (`CorruptionBonusEffect`).
var corruption_shape: CorruptionShape = CorruptionShape.new()

var _multiplicative_cooldown: float = 1.0
var _additive_cooldown_percent: float = 0.0
var _has_additional_projectiles: bool = false
var _has_ring: bool = false
var _has_explosion: bool = false
var _min_damage_factor: float = 0.0


## Die Summe über die Effekte in der Reihenfolge der Wahl (dieselbe ID mehrfach = Stapel).
## Mit `limits` (sonst `null` = ohne Grenzen) gelten danach die Grenzen der Upgrades.
static func from_effects(
	effects: Array[AbilityUpgradeEffect], limits: UpgradeLimits = null
) -> AbilityEffectTally:
	var tally := AbilityEffectTally.new()
	for effect in effects:
		effect.accumulate_into(tally)
	tally.card_mechanics.resolve_into(tally)
	tally._apply_fireball_area()
	if limits != null:
		tally.apply_limits(limits)
	tally.companion_shape.inherit_from(tally)
	return tally


## Hitzekern nach allen Talenten: Explosion, Größe des Balls und Pfützen wachsen um denselben
## Faktor (Sonnenfeuer und Flächenbrand setzen ihre Werte, darum erst hier).
func _apply_fireball_area() -> void:
	if fireball_area_bonus_percent == 0.0:
		return
	var factor := 1.0 + fireball_area_bonus_percent / 100.0
	explosion_radius_px *= factor
	fireball_talents.size_multiplier *= factor
	fireball_talents.puddle_radius_bonus_percent = (
		((1.0 + fireball_talents.puddle_radius_bonus_percent / 100.0) * factor - 1.0) * 100.0
	)


## Hält Abklingzeit, Schaden und Fläche in den Grenzen (PRD_Dungeon_Skalierung 12; der Schaden seit
## den Preisen der Runen, die Fläche seit ihren Radius-Preisen). Die zusätzlichen Geschosse haben
## seit PRD Barriere/Schwarzglut/Verderben 6.3 keine Grenze mehr.
func apply_limits(limits: UpgradeLimits) -> void:
	cooldown_multiplier = maxf(cooldown_multiplier, limits.min_cooldown_multiplier)
	area_bonus_percent = maxf(area_bonus_percent, (limits.min_area_factor - 1.0) * 100.0)
	_min_damage_factor = limits.min_damage_factor
	more_damage_factor = minf(more_damage_factor, limits.max_more_damage_factor)


## Der Faktor auf den Schaden aus allen Zuschlägen und Abzügen (1 = unverändert); nie negativ und
## mit Grenzen nie unter `UpgradeLimits.min_damage_factor`. `extra_percent` kommt in denselben
## Topf (Prozente der Ausrüstung, PRD Schadensrechnung wie in PoE). Der Topf „mehr Schaden“
## multipliziert danach.
func get_damage_factor(extra_percent: float = 0.0) -> float:
	return (
		maxf(
			_min_damage_factor,
			(1.0 + (damage_bonus_percent + extra_percent) / 100.0) * damage_price_factor
		)
		* more_damage_factor
	)


## Ein Bonus im Topf „mehr Schaden“: multipliziert (30 % und 40 % ergeben Faktor 1,82).
func add_more_damage(percent: float) -> void:
	more_damage_factor *= 1.0 + percent / 100.0


## Der Schadens-Preis einer Rune: Er nimmt seinen Anteil vom Rest (`DamagePriceEffect`).
func add_damage_price(percent: float) -> void:
	damage_price_factor *= 1.0 - percent / 100.0


## Multiplikative Stapel multiplizieren den Faktor, additive addieren ihre Prozente (Faktor =
## 1 minus die Summe, nie unter 0); beide Arten zusammen multiplizieren sich.
func add_cooldown_reduction(
	percent: float,
	stacking: CooldownReductionEffect.Stacking = CooldownReductionEffect.Stacking.MULTIPLICATIVE
) -> void:
	if stacking == CooldownReductionEffect.Stacking.ADDITIVE:
		_additive_cooldown_percent += percent
	else:
		_multiplicative_cooldown *= 1.0 - percent / 100.0
	_update_cooldown_multiplier()


## Ein Faktor auf die Abklingzeit (Talent Sonnenfeuer: 1,5 = länger), multiplikativ wie ein
## multiplikativer Stapel.
func add_cooldown_factor(factor: float) -> void:
	_multiplicative_cooldown *= factor
	_update_cooldown_multiplier()


func add_projectile_speed_factor(factor: float) -> void:
	projectile_speed_multiplier *= factor


func set_volley(shots: int, interval_ms: float) -> void:
	volley_shots = shots
	volley_interval_ms = interval_ms


func set_focused_projectiles(delay_ms: float, extra_damage_share: float = 1.0) -> void:
	focused_projectile_delay_ms = delay_ms
	focused_extra_damage_share = extra_damage_share


func add_damage_bonus(percent: float) -> void:
	damage_bonus_percent += percent


func add_projectile_speed_bonus(percent: float) -> void:
	projectile_speed_bonus_percent += percent


func add_area_bonus(percent: float) -> void:
	area_bonus_percent += percent


func add_cloak_vulnerability(percent: float) -> void:
	cloak_vulnerability_percent += percent


func add_second_wave(delay_ms: float) -> void:
	firewave_second_wave_delay_ms = delay_ms


func set_spark_souls(params: SparkSoulsParams, sparks: int, pierce: int) -> void:
	spark_souls_params = params
	sparks_per_orb = sparks
	spark_pierce = pierce


func add_pickup_radius_bonus(percent: float) -> void:
	pickup_radius_bonus_percent += percent


func add_move_speed_bonus(percent: float) -> void:
	move_speed_bonus_percent += percent


func add_crit_chance_bonus(percent: float) -> void:
	crit_chance_bonus_percent += percent


func add_crit_damage_bonus(percent: float) -> void:
	crit_damage_bonus_percent += percent


func add_tagged_crit_chance_bonus(percent: float) -> void:
	tagged_crit_chance_bonus_percent += percent


## Die Krit-Chance der Fähigkeit aus der der Figur (`base`, Anteil): plus die Punkte der Karten mit
## Tags, höchstens 1, und 0, wenn die Fähigkeit nie kritisch trifft.
func get_crit_chance(base: float) -> float:
	return trade_shape.get_crit_chance(get_raw_crit_chance(base))


## Die Krit-Chance vor der Krit-Regel (Kritischer Fokus rechnet mit ihr).
func get_raw_crit_chance(base: float) -> float:
	return minf(1.0, base + tagged_crit_chance_bonus_percent / 100.0)


## Der Faktor auf das maximale Leben aus den Preisen der Karten, nie unter 10 %.
func get_max_life_factor() -> float:
	return maxf(0.1, 1.0 - max_life_price_percent / 100.0)


func add_regen_bonus(amount_per_s: float) -> void:
	hp_regen_bonus += amount_per_s


func add_crit_shots_after_blink(shots: int) -> void:
	crit_shots_after_blink += shots


func add_flat_damage_bonus(amount: float) -> void:
	flat_damage_bonus += amount


## `keeps_own_damage`: Der Fächer behält `multiplier` und gibt den gemeinsamen Faktor nicht vor
## (Splitterhandschuhe, PRD Boss-Ressourcen und Unikate 5.2).
func add_additional_projectiles(
	count: int, angle_offset_deg: float, multiplier: float, keeps_own_damage: bool = false
) -> void:
	extra_projectile_count += count
	if keeps_own_damage:
		extra_projectile_fans.append(ProjectileFan.create(count, angle_offset_deg, multiplier))
		return
	extra_projectile_fans.append(ProjectileFan.create(count, angle_offset_deg))
	if _has_additional_projectiles:
		return
	_has_additional_projectiles = true
	extra_projectile_angle_deg = angle_offset_deg
	extra_projectile_damage_multiplier = multiplier


func add_directional_ring_tier(
	tier_angles_deg: Array[PackedFloat64Array], multiplier: float
) -> void:
	ring_tier_count += 1
	if _has_ring:
		return
	_has_ring = true
	ring_tier_angles_deg = tier_angles_deg
	ring_damage_multiplier = multiplier


func add_piercing(additional_hits: int) -> void:
	pierce_hit_limit += additional_hits


func add_explosion(radius_px: float, multiplier: float) -> void:
	if _has_explosion:
		return
	_has_explosion = true
	explosion_radius_px = radius_px
	explosion_damage_multiplier = multiplier


## Eine Wechsel-Rune: Die erste bestimmt Element und Zuschlag, weitere ändern nichts (PRD Elemente
## und Zustände 7: Es wirkt nur die vordere).
func add_element_conversion(element: Element.Kind, bonus_percent: float) -> void:
	if converted_element != Element.Kind.NONE:
		return
	converted_element = element
	status_power_bonus_percent = bonus_percent


## Verzweigung: weitere Sprünge, additiv.
func add_extra_jumps(count: int) -> void:
	chain_shape.extra_jumps += count


## Gabelblitz: weitere Gegner am ersten Einschlag, additiv.
func add_fork_strikes(count: int) -> void:
	chain_shape.fork_count += count


## Überspannung: Es gilt der größte Zuschlag und der größte Abzug (zwei zählen nicht doppelt).
func set_jump_growth(growth_percent: float, first_hit_price_percent: float) -> void:
	chain_shape.jump_growth_percent = maxf(chain_shape.jump_growth_percent, growth_percent)
	chain_shape.first_hit_price_percent = maxf(
		chain_shape.first_hit_price_percent, first_hit_price_percent
	)


## Gewitterherz: Es gelten der größte Verlust und die größte Grenze (zwei zählen nicht doppelt).
func set_storm_heart(loss_percent: float, max_jumps: int) -> void:
	chain_shape.storm_heart_loss_percent = maxf(chain_shape.storm_heart_loss_percent, loss_percent)
	chain_shape.storm_heart_max_jumps = maxi(chain_shape.storm_heart_max_jumps, max_jumps)


## Hüter: der Faktor auf den Radius der Auren, wenn die Figur so lange stillsteht (1 = keiner).
func get_standing_aura_factor(standing_ms: float) -> float:
	if standing_aura_factor <= 1.0 or standing_ms < standing_aura_ms:
		return 1.0
	return standing_aura_factor


## Bündelung: Das Aufheizen addiert sich, die Abzüge von der Reichweite multiplizieren sich.
func add_beam_focus(heat_speed_percent: float, range_price_percent: float) -> void:
	beam_shape.heat_speed_percent += heat_speed_percent
	beam_shape.range_factor *= 1.0 - range_price_percent / 100.0


## Streulicht: Es gelten die meisten Ziele und der höchste Anteil (zwei zählen nicht doppelt).
func set_split_beam(extra_targets: int, damage_percent: float) -> void:
	beam_shape.split_count = maxi(beam_shape.split_count, extra_targets)
	beam_shape.split_damage_percent = maxf(beam_shape.split_damage_percent, damage_percent)


## Rudel: Die Geister addieren sich.
func add_pack(extra_spirits: int) -> void:
	companion_shape.extra_spirits += extra_spirits


## Opferglut: Es gelten die stärkste Explosion und die kürzeste Lebensdauer (zwei zählen nicht
## doppelt).
func set_burnout(lifetime_ms: float, explosion_percent: float, radius_px: float) -> void:
	var shape := companion_shape
	# Nach der Lebenszeit fragen, nicht nach `has_burnout`: Glutzerfall (Karte) explodiert ohne eigene
	# Lebenszeit.
	var is_first := shape.burnout_lifetime_ms <= 0.0
	shape.burnout_lifetime_ms = (
		lifetime_ms if is_first else minf(shape.burnout_lifetime_ms, lifetime_ms)
	)
	shape.burnout_percent = maxf(shape.burnout_percent, explosion_percent)
	shape.burnout_radius_px = maxf(shape.burnout_radius_px, radius_px)


## Kettenzündung: Es gelten der größte Umkreis und der größte Zuschlag (zwei zählen nicht doppelt).
func set_chain_fuse(radius_px: float, bonus_percent: float) -> void:
	trap_shape.chain_radius_px = maxf(trap_shape.chain_radius_px, radius_px)
	trap_shape.chain_bonus_percent = maxf(trap_shape.chain_bonus_percent, bonus_percent)


## Widerhall: Es gelten der größte Anteil und die größte Obergrenze (zwei zählen nicht doppelt).
func set_reverb(damage_percent: float, max_per_second: int) -> void:
	support_triggers.reverb_percent = maxf(support_triggers.reverb_percent, damage_percent)
	support_triggers.reverb_per_second = maxi(support_triggers.reverb_per_second, max_per_second)


## Todesfunke: Es gelten die stärksten Werte (zwei zählen nicht doppelt).
func set_death_spark(damage_percent: float, radius_px: float, max_per_second: int) -> void:
	var shape := support_triggers
	shape.spark_percent = maxf(shape.spark_percent, damage_percent)
	shape.spark_radius_px = maxf(shape.spark_radius_px, radius_px)
	shape.spark_per_second = maxi(shape.spark_per_second, max_per_second)


## Überladung: Es gelten der kürzeste Abstand und die stärksten Werte (zwei zählen nicht doppelt).
func set_overcharge(every_nth_cast: int, damage_percent: float, size_factor: float) -> void:
	var shape := support_triggers
	var is_first := not shape.has_overcharge()
	shape.overcharge_every = (
		every_nth_cast if is_first else mini(shape.overcharge_every, every_nth_cast)
	)
	shape.overcharge_damage_percent = maxf(shape.overcharge_damage_percent, damage_percent)
	shape.overcharge_size_factor = maxf(shape.overcharge_size_factor, size_factor)


## Abpraller: Die Abpraller addieren sich, der Abzug je Abprall kommt vom ersten.
func add_ricochet(bounces: int, damage_loss_percent: float) -> void:
	if projectile_course.bounces == 0:
		projectile_course.bounce_damage_loss_percent = damage_loss_percent
	projectile_course.bounces += bounces


## Zielsuche: Es gilt die stärkste Lenkung.
func set_seeking(turn_deg_per_s: float) -> void:
	projectile_course.seek_turn_deg_per_s = maxf(
		projectile_course.seek_turn_deg_per_s, turn_deg_per_s
	)


## Sog: Es gelten der größte Umkreis und der stärkste Zug (zwei zählen nicht doppelt; die Abzüge
## vom Tempo multiplizieren sich).
func set_projectile_pull(radius_px: float, speed_px_per_s: float) -> void:
	projectile_course.pull_radius_px = maxf(projectile_course.pull_radius_px, radius_px)
	projectile_course.pull_speed_px_per_s = maxf(
		projectile_course.pull_speed_px_per_s, speed_px_per_s
	)


## Zeitzünder: Es gelten die stärkste Explosion, der größte Umkreis und die längste Verzögerung.
func set_delayed_blast(delay_ms: float, damage_percent: float, radius_px: float) -> void:
	var course := projectile_course
	course.delayed_blast_ms = maxf(course.delayed_blast_ms, delay_ms)
	course.delayed_blast_percent = maxf(course.delayed_blast_percent, damage_percent)
	course.delayed_blast_radius_px = maxf(course.delayed_blast_radius_px, radius_px)


## Verweilen: Es gilt der längste Boden.
func set_lingering(ground: FirePuddleParams) -> void:
	var current := area_shape.ground
	if current == null or ground.duration_ms > current.duration_ms:
		area_shape.ground = ground


## Strudel: Die Züge addieren sich.
func add_pull(pull_px: float) -> void:
	area_shape.pull_px += pull_px


## Blutmagie: Es gilt der größte Anteil am Leben und der größte Preis.
func set_life_damage(life_percent: float, attack_price_percent: float) -> void:
	trade_shape.life_damage_percent = maxf(trade_shape.life_damage_percent, life_percent)
	trade_shape.attack_price_percent = maxf(trade_shape.attack_price_percent, attack_price_percent)


## Lebensquell: Es gilt der größte Anteil der Regeneration und die kleinste Heilung.
func set_regen_damage(regen_percent: float, heal_factor: float) -> void:
	trade_shape.regen_damage_percent = maxf(trade_shape.regen_damage_percent, regen_percent)
	trade_shape.regen_heal_factor = minf(trade_shape.regen_heal_factor, heal_factor)


## Sturmschritt: Es gilt der größte Zuschlag (mit seinem Schritt) und der größte Abzug.
func set_speed_damage(percent_per_step: float, step: float, standstill_price: float) -> void:
	if percent_per_step > trade_shape.speed_damage_percent:
		trade_shape.speed_damage_percent = percent_per_step
		trade_shape.speed_step = step
	trade_shape.standstill_price_percent = maxf(
		trade_shape.standstill_price_percent, standstill_price
	)


## Kalte Präzision oder Alles auf Krit: Die vordere legt die Regel fest; eine Rune mit der anderen
## Regel wirkt danach nicht (Rückgabe false), eine mit derselben schon.
func claim_crit_rule(rule: TradeShape.CritRule) -> bool:
	if trade_shape.crit_rule != TradeShape.CritRule.NORMAL and trade_shape.crit_rule != rule:
		return false
	trade_shape.crit_rule = rule
	return true


## Alles auf Krit: Die Zuschläge addieren sich, der Abzug zählt einmal (der größte).
func add_crit_only(crit_damage_bonus_percent: float, non_crit_price_percent: float) -> void:
	trade_shape.crit_damage_bonus_percent += crit_damage_bonus_percent
	trade_shape.non_crit_price_percent = maxf(
		trade_shape.non_crit_price_percent, non_crit_price_percent
	)


func add_unlocked_ability(ability_id: DungeonAbility.Id) -> void:
	unlocked_abilities.append(ability_id)


func add_flame_cloak_radius_boost(percent: float) -> void:
	flame_cloak_radius_bonus_percent += percent


func add_meteor_shower_extra_strikes(count: int) -> void:
	meteor_extra_strikes += count


func add_meteor_shower_radius_boost(percent: float) -> void:
	meteor_radius_bonus_percent += percent


func add_meteor_shower_damage_boost(percent: float) -> void:
	meteor_damage_bonus_percent += percent


func _update_cooldown_multiplier() -> void:
	cooldown_multiplier = (
		_multiplicative_cooldown * maxf(0.0, 1.0 - _additive_cooldown_percent / 100.0)
	)
