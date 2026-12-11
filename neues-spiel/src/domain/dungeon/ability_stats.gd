class_name AbilityStats
extends RefCounted
## Wendet Charakterwerte und gewählte Level-up-Upgrades auf die Basis-Fähigkeit an
## (`computeEffectiveAbilityStats.ts` in TheIdle, PRD_Dungeon_Survival_Modus Abschnitt 5.2 und
## 5.3). Eine reine Funktion ohne Szene und Zeit (Regel 5): Alles Nötige kommt als Parameter, die
## Eingaben bleiben unverändert. Die Werte der drei freischaltbaren Fähigkeiten berechnen
## `FirewaveStats`, `FlameCloakStats` und `MeteorShowerStats` auf demselben Weg.

## Alle Tag-Bits gesetzt: Der Aufrufer filtert nicht nach Tags.
const ALL_TAGS: int = -1


## Nur die Upgrade-Effekte, die für diese Fähigkeit gelten (`ANY` oder genau sie), und, bei einem
## Tag-Filter des Effekts, deren Tags (`ability_tags`) dazu passen, in der
## Reihenfolge der Wahl. `chosen_upgrade_ids` darf dieselbe ID mehrfach enthalten (Stapel, PRD 5.3:
## "kein 'bereits gewählt'-Mechanismus"); eine unbekannte ID wird übersprungen. `leading_effects`
## stehen davor (was der Passivbaum dieser Fähigkeit gibt, schon nach Tags gefiltert).
static func select_applicable_upgrade_effects(
	ability_id: DungeonAbility.Id,
	chosen_upgrade_ids: Array[String],
	all_upgrade_options: Array[AbilityUpgradeOption],
	ability_tags: int = ALL_TAGS,
	leading_effects: Array[AbilityUpgradeEffect] = []
) -> Array[AbilityUpgradeEffect]:
	var option_by_id: Dictionary[String, AbilityUpgradeOption] = {}
	for option in all_upgrade_options:
		option_by_id[option.id] = option

	var effects: Array[AbilityUpgradeEffect] = leading_effects.duplicate()
	var stack_by_id: Dictionary[String, int] = {}
	for upgrade_id in chosen_upgrade_ids:
		stack_by_id[upgrade_id] = stack_by_id.get(upgrade_id, 0) + 1
		var option: AbilityUpgradeOption = option_by_id.get(upgrade_id)
		if option == null or not option.applies_to(ability_id):
			continue
		var stack_effect := option.get_effect_for_stack(stack_by_id[upgrade_id])
		if not stack_effect.applies_to_tags(ability_tags):
			continue
		effects.append(stack_effect)
	return effects


## Nur die Effekte, die zu einer Fähigkeit mit diesen Tags passen (z. B. von den Knoten des
## Passivbaums: „Schaden mit Flächen“ erreicht kein Geschoss).
static func filter_by_tags(
	effects: Array[AbilityUpgradeEffect], ability_tags: int
) -> Array[AbilityUpgradeEffect]:
	var fitting: Array[AbilityUpgradeEffect] = []
	for effect in effects:
		if effect.applies_to_tags(ability_tags):
			fitting.append(effect)
	return fitting


## Die effektiven Werte der Fähigkeit. Reihenfolge der Schadensrechnung (die Referenz begründet sie
## in den Kommentaren): erst der Grundschaden plus "Grundschaden erhöhen" (Variante A, damit die
## Skalierung und der Prozent-Zuschlag den Flat-Anteil mitnehmen), dann mal `attack_damage` relativ
## zum Basiswert, dann der Prozent-Zuschlag. Die Abklingzeit: die Formel der Charakterwerte
## (`Cooldown`), danach jedes Upgrade multiplikativ.
##
## `mastery_effects` sind die gewählten Talente der Fähigkeit (PRD Feuerball-Talentbaum 4.2): Sie
## folgen denselben Regeln und stehen vor den Upgrades des Laufs (Basis → Talente → Lauf-Upgrades).
static func compute(
	ability_def: AbilityDef,
	character_stats: AbilityCharacterStats,
	applied_effects: Array[AbilityUpgradeEffect],
	limits: UpgradeLimits = null,
	mastery_effects: Array[AbilityUpgradeEffect] = []
) -> EffectiveAbilityStats:
	var all_effects: Array[AbilityUpgradeEffect] = mastery_effects.duplicate()
	all_effects.append_array(applied_effects)
	var tally := AbilityEffectTally.from_effects(all_effects, limits)

	var cooldown_ms := (
		Cooldown.calculate_cooldown_ms(
			ability_def.base_cooldown_ms / 1000.0, character_stats.cooldown_reduction
		)
		* tally.cooldown_multiplier
	)

	# PRD 5.2: "nicht direkt attackDamage als Ersatz, sondern als Multiplikator".
	var effective_base_damage := (
		ability_def.get_base_damage(character_stats.attack_damage_baseline)
		+ tally.flat_damage_bonus
	)
	# Tausch-Runen (PRD Kettenblitz/Pulsschlag 6): Leben und Regeneration zählen als
	# Angriffsschaden, bevor er skaliert; Sturmschritt und Alles auf Krit sind ein Faktor.
	var trade := tally.trade_shape
	var attack_damage := trade.get_attack_damage(
		character_stats.attack_damage, character_stats.max_hp, character_stats.hp_regen
	)
	var base_damage_per_hit := (
		effective_base_damage * attack_damage / character_stats.attack_damage_baseline
	)

	# Gilt für jeden Schuss gleichermaßen (auch für die zusätzlichen Projektile), weil deren
	# `damage_multiplier` relativ zu `damage_per_hit` gilt.
	var damage_per_hit := (
		base_damage_per_hit
		* tally.get_damage_factor(character_stats.attack_increased_percent)
		* trade.get_damage_factor(character_stats.move_speed, character_stats.move_speed_baseline)
		* trade.get_crit_focus_factor(tally.get_raw_crit_chance(character_stats.crit_chance))
	)

	var evolution := tally.spell_evolution
	var volley_shots := tally.volley_shots
	var volley_interval_ms := tally.volley_interval_ms
	if evolution != null and evolution.carrier == SpellEvolutionEffect.Carrier.SALVO:
		cooldown_ms /= evolution.rate_factor
		volley_shots = evolution.count
		volley_interval_ms = evolution.spread_ms / (evolution.count - 1)
	if evolution != null and evolution.carrier == SpellEvolutionEffect.Carrier.STEADY_DISCHARGE:
		cooldown_ms /= evolution.rate_factor
		damage_per_hit *= evolution.get_damage_factor()
	if evolution != null and evolution.carrier == SpellEvolutionEffect.Carrier.STEP_PULSE:
		cooldown_ms /= evolution.rate_factor

	var effective := EffectiveAbilityStats.create(
		damage_per_hit,
		maxf(0.0, cooldown_ms),
		ability_def.base_range_px,
		(
			ability_def.projectile_speed_px
			* (1.0 + tally.projectile_speed_bonus_percent / 100.0)
			* tally.projectile_speed_multiplier
		),
		tally.get_crit_chance(character_stats.crit_chance),
		trade.get_crit_damage(
			character_stats.crit_damage + tally.tagged_crit_damage_bonus_percent / 100.0
		),
		character_stats.lifesteal,
		build_projectile_plans(tally),
		tally.pierce_hit_limit,
		tally.explosion_radius_px * character_stats.get_area_factor(),
		tally.explosion_damage_multiplier,
		tally.fireball_talents,
		volley_shots,
		volley_interval_ms
	)
	effective.element = ability_def.traits.get_element()
	if tally.converted_element != Element.Kind.NONE:
		effective.element = tally.converted_element
	effective.status_power_bonus = (
		(tally.status_power_bonus_percent + tally.card_status_power_percent) / 100.0
	)
	effective.area_factor = character_stats.get_area_factor(tally.area_bonus_percent)
	effective.chain_shape = tally.chain_shape
	effective.chain_talents = tally.chain_talents
	effective.pulse_talents = tally.pulse_talents
	effective.lance_talents = tally.lance_talents
	effective.beam_shape = tally.beam_shape
	effective.beam_talents = tally.beam_talents
	effective.spirit_talents = tally.spirit_talents
	effective.mine_talents = tally.mine_talents
	effective.companion_shape = tally.companion_shape
	effective.trap_shape = tally.trap_shape
	effective.support_triggers = tally.support_triggers
	effective.rune_words = tally.rune_words
	effective.projectile_course = tally.projectile_course
	effective.area_shape = tally.area_shape
	effective.trade_shape = trade
	if tally.corruption_shape.has_any():
		effective.corruption_shape = tally.corruption_shape
	effective.spell_evolution = evolution
	effective.spell_fusion = tally.spell_fusion
	return effective


## Der Standard-Schuss, dann die Fächer des Mehrfachschusses, dann die des Rings. Die Zahl hat keine
## Grenze (PRD Barriere/Schwarzglut/Verderben 6.3, Daniel); der Ring nur so viele Stufen, wie seine
## Tabelle hat.
static func build_projectile_plans(tally: AbilityEffectTally) -> Array[AbilityProjectilePlan]:
	var plans: Array[AbilityProjectilePlan] = [AbilityProjectilePlan.create(0.0, 1.0)]
	for fan in tally.extra_projectile_fans:
		for angle_deg in _distribute_additional_projectile_angles(fan.count, fan.angle_deg):
			plans.append(
				AbilityProjectilePlan.create(
					angle_deg, fan.get_damage_multiplier(tally.extra_projectile_damage_multiplier)
				)
			)
	for tier_index in mini(tally.ring_tier_count, tally.ring_tier_angles_deg.size()):
		for angle_deg in tally.ring_tier_angles_deg[tier_index]:
			plans.append(
				AbilityProjectilePlan.create(angle_deg, tally.ring_damage_multiplier, 0.0, true)
			)
	# Engführung (PRD Karten 5.4): die letzten Geschosse fallen weg, eines bleibt immer.
	plans.resize(maxi(1, plans.size() - tally.projectile_count_reduction))
	return _focused(plans, tally)


## Mit der Stabeigenschaft Brennglas (Zeitversatz über 0) fliegen die zusätzlichen Geschosse nicht
## im Fächer oder Ring, sondern nacheinander in die Richtung des ersten: Winkel 0, jedes um den
## Zeitversatz später als das davor, und jedes zusätzliche mit seinem Anteil am Schaden
## (`focused_extra_damage_share`). Ohne sie bleiben die Pläne, wie sie sind.
static func _focused(
	plans: Array[AbilityProjectilePlan], tally: AbilityEffectTally
) -> Array[AbilityProjectilePlan]:
	var delay_ms := tally.focused_projectile_delay_ms
	if delay_ms <= 0.0:
		return plans
	var focused: Array[AbilityProjectilePlan] = []
	for plan_index in plans.size():
		var share := 1.0 if plan_index == 0 else tally.focused_extra_damage_share
		focused.append(
			AbilityProjectilePlan.create(
				0.0, plans[plan_index].damage_multiplier * share, delay_ms * plan_index
			)
		)
	return focused


## Verteilt N Projektile eines Fächers symmetrisch über [-angle, +angle]: bei 2 sind es exakt
## -angle und +angle. Jeder Stapel hat seinen eigenen Fächer (PRD Fähigkeiten-Upgrades 7, Stufe 2:
## ±30° und ±60°). Ein einzelnes Projektil geht auf +angle.
static func _distribute_additional_projectile_angles(
	total_count: int, angle_offset_deg: float
) -> Array[float]:
	var angles: Array[float] = []
	if total_count <= 0:
		return angles
	if total_count == 1:
		angles.append(angle_offset_deg)
		return angles

	for projectile_index in total_count:
		angles.append(
			-angle_offset_deg + (2.0 * angle_offset_deg * projectile_index) / (total_count - 1)
		)
	return angles
