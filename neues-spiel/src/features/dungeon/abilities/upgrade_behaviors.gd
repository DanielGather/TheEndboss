class_name UpgradeBehaviors
extends RefCounted
## Die Sonderverhalten gewählter Upgrades im Lauf (`BehaviorEffect` in PRD Fähigkeiten-Upgrades
## 4.3): Funkenseelen schießen Funken je eingesammeltem Orb, Phönixasche fängt den Tod ab. Aus der
## Welt herausgelöst, damit sie Platz behält. Die Welt gibt den Stand des Bildes und wendet die
## gelieferten Treffer an; die Klasse kennt weder Welt noch Spielstand. Zustand eines Laufs.

## Die Toten eines Bildes (aus `on_deaths`); die Auslöser des Start-Zaubers hören darauf.
signal enemies_died(deaths: Array[EnemyDeath])

## Die Schutz-Effekte der Kunstwerke im aktiven Raster (Funkenschild, Phönixfeder), zu Laufbeginn
## aus dem `GameState`; ihr Zustand gehört zu diesem Lauf.
var defense: ArtworkDefense = ArtworkDefense.new()
## Die Schadens-Effekte der Kunstwerke (Krit-Glut, Schmelzpunkt, Hitzestau, Letzter Funke), ebenso.
var offense: ArtworkOffense = ArtworkOffense.new()
## Die Kunstwerke der Schmiede mit eigener Wirkung (Glutorbit, Rachefeuer, Glühen des Hitzestaus,
## Glutsprung, Aschenwirbel, Glutherz, Feuernova, Glühen des Letzten Funken).
var actives: ArtworkActives = null

## Seelenkette (PRD_Relikte_Katalog 3.4): Anteil am Treffer und Reichweite des Sprungs (0 = aus).
var spark_chain_damage: float = 0.0
var spark_chain_range_px: float = 0.0
var _sparks: SparkField = SparkField.new()
var _spark_view: SparkView
var _phoenix_view: PhoenixView


static func create(spark_view: SparkView, phoenix_view: PhoenixView) -> UpgradeBehaviors:
	var behaviors := UpgradeBehaviors.new()
	behaviors._spark_view = spark_view
	behaviors._phoenix_view = phoenix_view
	var artwork_effects := GameState.get_active_artwork_effects()
	behaviors.defense = ArtworkDefense.create(artwork_effects)
	behaviors.offense = ArtworkOffense.create(artwork_effects)
	behaviors.actives = ArtworkActives.create(artwork_effects, behaviors.offense)
	spark_view.get_parent().add_child(behaviors.actives)
	return behaviors


## Lässt die Optik altern (Blitz, Explosion) und das Funkenschild (Fenster, Nachladen).
func advance_views(delta_ms: float) -> void:
	defense.tick(delta_ms)
	offense.tick(delta_ms)
	_phoenix_view.advance(delta_ms)
	_spark_view.advance(delta_ms)


## "Funkenseelen": Jeder eingesammelte Orb schießt Funken auf die nächsten Gegner. Der Schaden ist
## ein Anteil des effektiven Schadens des Feuerballs (`fireball`). Dazu die Treffer der Kunstwerke
## der Schmiede (Glutorbit, Rachefeuer). Gibt die Treffer dieses Bildes zurück.
func advance_sparks(
	delta_ms: float,
	collected_orbs: int,
	player_position: Vector2,
	targets: Array[TargetCandidate],
	fireball: EffectiveAbilityStats,
	run_bonuses: AbilityEffectTally,
	rng: RandomNumberGenerator
) -> Array[AbilityHit]:
	var artwork_hits: Array[AbilityHit] = []
	if actives != null:
		artwork_hits = actives.advance(delta_ms, player_position, targets, fireball.damage_per_hit)
	var params := run_bonuses.spark_souls_params
	if params == null:
		return artwork_hits
	if collected_orbs > 0:
		_sparks.spawn(
			player_position,
			collected_orbs * run_bonuses.sparks_per_orb,
			run_bonuses.spark_pierce,
			params,
			targets,
			SpellCombatStats.create(
				fireball.damage_per_hit * params.damage_ratio,
				fireball.crit_chance,
				fireball.crit_damage,
				0.0
			),
			rng
		)
		_spark_view.flash_at(player_position)
	var hits := _sparks.advance(delta_ms, targets, params)
	hits.append_array(SparkChain.chain(hits, targets, spark_chain_damage, spark_chain_range_px))
	_spark_view.show_sparks(_sparks.get_sparks(), params)
	hits.append_array(artwork_hits)
	return hits


## Die Figur hat Schaden genommen und steht bei `hp_fraction` ihres Lebens (Hitzestau fällt,
## Rachefeuer startet unter seinen Schwellen).
func on_player_damaged(hp_fraction: float) -> void:
	if actives != null:
		actives.on_player_damaged(hp_fraction)


## Kills dieses Bildes (Glutsprung, Glutherz).
func on_deaths(deaths: Array[EnemyDeath]) -> void:
	if actives != null:
		actives.on_deaths(deaths)
	enemies_died.emit(deaths)


## Spiegelbild: Steht das Abbild, schießt es die Salve des Feuerballs (`stats`) mit seinem Anteil am
## Schaden von seiner Stabspitze auf denselben Zielpunkt mit. Seine Feuerbälle zählen nicht als
## eigener Schuss (kein Zwillingsfeuer, kein Glutkern, kein Ton).
func fire_mirror(
	fireball: DungeonFireball,
	stats: EffectiveAbilityStats,
	aim_point: Vector2,
	rng: RandomNumberGenerator
) -> void:
	if actives == null or not actives.is_mirror_standing():
		return
	var muzzle := actives.cast_mirror_toward(aim_point)
	var mirror_stats := stats.with_damage_factor(actives.get_mirror_damage_factor())
	fireball.launch_volley(
		FireballVolley.launch(mirror_stats, (aim_point - muzzle).angle(), muzzle, rng)
	)


## Glutherz: Angekommene Funken heilen die Figur um ihren Anteil am vollen Leben, mit Heilzahl bei
## `number_position`. Gibt zurück, ob sich das Leben geändert hat.
func heal_by_ember_heart(
	vitals: PlayerVitals, numbers: DungeonDamageNumbers, number_position: Vector2
) -> bool:
	if actives == null:
		return false
	var amount := actives.consume_heal_fraction() * vitals.max_hp
	var healed := vitals.heal(amount, PlayerVitals.SOURCE_UPGRADE)
	if healed <= 0.0:
		return false
	numbers.show_number(number_position, healed, DamageNumberKind.Kind.HEAL)
	return true


## Kunstwerk-Effekte auf die Treffer dieses Bildes: Im Letzten Funken wird jeder Treffer zum Krit
## (mit dem Krit-Schaden aus `character_stats`), Schmelzpunkt erhöht den Schaden (die Treffer
## werden verändert), Krit-Glut verkürzt nach Krits die Abklingzeiten des Feuerballs (`fireball`)
## und aller freigeschalteten Fähigkeiten. Treffer des Feuerballs können den Aschenwirbel starten;
## Treffer ohne Schaden (seine Züge) zählen nicht.
func apply_offense(
	hits: Array[AbilityHit],
	fireball: AbilityCooldown,
	unlocked: UnlockedAbilities,
	character_stats: AbilityCharacterStats
) -> void:
	if actives != null:
		actives.on_hits(hits)
	if not offense.has_any():
		return
	for hit in hits:
		if hit.amount <= 0.0:
			continue
		var roll := offense.force_crit(
			DamageRoll.create(hit.amount, hit.is_crit), character_stats.crit_damage
		)
		hit.is_crit = roll.is_crit
		hit.amount = offense.amplify(
			hit.target_id, roll.damage, roll.is_crit, not hit.is_minor_tick
		)
	var reduction_ms := offense.consume_cooldown_reduction_ms()
	if reduction_ms > 0.0:
		fireball.shorten(reduction_ms)
		unlocked.shorten_cooldowns(reduction_ms)


## Nimmt das Funkenschild diesen Treffer auf (statt Schaden)? Verbraucht dann eine Ladung.
func absorb_hit() -> bool:
	return defense.absorb_hit()


## Der Tod wird abgefangen: erst von der Phönixfeder (Kunstwerk), dann von Phönixasche. Jede belebt
## einmal wieder (Leben, Unverwundbarkeit, Explosion; Phönixasche auch mit Zeitlupe), beide
## zusammen also zweimal. Gibt die Wiederbelebung zurück (ihre Treffer wendet die Welt an) oder
## `null`, wenn nichts abgefangen wurde.
func revive_with_phoenix_ash(
	run_bonuses: AbilityEffectTally,
	upgrades: RunUpgradeState,
	vitals: PlayerVitals,
	player_position: Vector2,
	fireball_damage: float
) -> PhoenixRevive:
	var feather_revive := defense.try_revive(vitals, fireball_damage)
	if feather_revive != null:
		AudioService.play(SoundEvent.Id.PLAYER_REVIVED)
		return feather_revive
	var revive := PhoenixRevive.try_revive(run_bonuses, upgrades, vitals, fireball_damage)
	if revive != null:
		AudioService.play(SoundEvent.Id.PLAYER_REVIVED)
		_phoenix_view.play(player_position, revive.effect)
	return revive
