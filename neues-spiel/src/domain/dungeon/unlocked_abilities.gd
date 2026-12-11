class_name UnlockedAbilities
extends RefCounted
## Die freigeschalteten Fähigkeiten eines Dungeon-Laufs: Feuerwelle, Flammenmantel, Meteorschauer
## und der Feuersturm, die Verschmelzung der ersten beiden, mit ihrem Takt
## (`updateUnlockedAbilities` in TheIdle). Aus der Welt herausgelöst, damit sie Platz für weitere
## Fähigkeiten behält und die Balancing-Simulation sie ohne Szene laufen lassen kann. Die Welt gibt
## je Bild den Stand der Figur und der Upgrades (`AbilityFrame`) und wendet die gelieferten Treffer
## an; was zu sehen ist, geht an eine `UnlockedAbilitiesDisplay` (in der Welt die Ansichten, in der
## Simulation nichts). Die Klasse selbst kennt weder Welt noch Spielstand. Zustand eines Laufs.

## Radius der Fläche, in der Gegner mehr Schaden nehmen (Stufe 5 des Flammenmantels, Feuersturm),
## 0 ohne eine solche Fläche. Die Mitte ist die Figur.
var vulnerability_radius_px: float = 0.0
## Wie viel Prozent mehr Schaden Gegner in dieser Fläche von allem nehmen.
var vulnerability_percent: float = 0.0
## Wie weit der Feuersturm Gegner in diesem Bild zur Figur zieht (Gegner-ID → Verschiebung). Die
## Welt wendet es an.
var pulls: Dictionary[String, Vector2] = {}
## Die Wellen der Feuerwelle dieses Bildes und ihr Schaden je Welle (für die Aschekrone).
var firewave_pulses: Array[AreaPulse] = []
var firewave_pulse_damage: float = 0.0
## Je Takt des Flammenmantels in diesem Bild, der jemanden traf, ein Getroffener (für die
## Gewitterkrone, PRD Karten 9.5).
var flame_cloak_tick_targets: Array[String] = []
## Die Takte des Flammenmantels in diesem Bild, die jemanden trafen (Dornenmantel, Sonnenkorona).
var flame_cloak_pulses: Array[AreaPulse] = []
## Die Einschläge des Meteorschauers in diesem Bild und sein Umkreis (Feuerdrachen).
var meteor_impacts: Array[Vector2] = []
var meteor_radius_px: float = 0.0
## Faktor auf den Schaden an der Figur (Glutpanzer: weniger), 1 = unverändert. Die Welt wendet
## ihn an.
var player_damage_taken_factor: float = 1.0

var _abilities: DungeonAbilitiesConfig
var _limits: UpgradeLimits
var _firewave: AreaPulseAbility = null
var _flame_cloak: AreaPulseAbility = null
var _meteor_shower: MeteorShowerAbility = null
var _firestorm: FirestormAbility = null
var _ember_quake: MeteorShowerAbility = null
var _world_blaze_storm: FirestormAbility = null
var _world_blaze_meteors: MeteorShowerAbility = null
var _display: UnlockedAbilitiesDisplay
var _heat: HeatStacks = HeatStacks.new()
var _corpses: CorpseExplosions = CorpseExplosions.new()
## Was der letzte Schritt der Gegner gebracht hat (Leichenzünder, Glutpanzer); `advance`
## verbraucht es.
var _pending_deaths: Array[Vector2] = []
var _pending_melee_ids: Array[String] = []
## Flächen- und Aura-Karten (PRD Karten, Builds und Entwicklungen 7).
var _card_area: CardAreaHits = CardAreaHits.new()
var _card_aura: CardAuraEffects = CardAuraEffects.new()
## Das Element der Formen im Lauf (PRD Karten, Builds und Entwicklungen 11); die Simulation: Feuer.
var _form_element: Element.Kind = Element.Kind.FIRE
## Wie lange die Figur schon stillsteht (Pfad Hüter, PRD Karten 10.2), in Millisekunden.
var _standing_ms: float = 0.0
var _last_player_position: Vector2 = Vector2.INF


## Ohne `display` zeigt nichts (Simulation).
static func create(
	abilities: DungeonAbilitiesConfig,
	limits: UpgradeLimits,
	display: UnlockedAbilitiesDisplay = UnlockedAbilitiesDisplay.new()
) -> UnlockedAbilities:
	var unlocked := UnlockedAbilities.new()
	unlocked._abilities = abilities
	unlocked._limits = limits
	unlocked._display = display
	return unlocked


## Stellt die Fähigkeiten auf diesen Stand: Neue werden angelegt (`unlockAbility`), jede einmal;
## eine, die nicht mehr dabei ist (von einer Verschmelzung ersetzt), verschwindet samt ihrer
## Ansicht.
func sync(unlocked_ids: Array[DungeonAbility.Id]) -> void:
	if unlocked_ids.has(DungeonAbility.Id.FIREWAVE) and _firewave == null:
		_firewave = AreaPulseAbility.new()
	if unlocked_ids.has(DungeonAbility.Id.FLAME_CLOAK) and _flame_cloak == null:
		_flame_cloak = AreaPulseAbility.new()
	if unlocked_ids.has(DungeonAbility.Id.METEOR_SHOWER) and _meteor_shower == null:
		_meteor_shower = MeteorShowerAbility.new()
	if unlocked_ids.has(DungeonAbility.Id.FIRESTORM) and _firestorm == null:
		_firestorm = FirestormAbility.new()
	if unlocked_ids.has(DungeonAbility.Id.EMBER_QUAKE) and _ember_quake == null:
		_ember_quake = MeteorShowerAbility.new()
		_ember_quake.meter_owner = DamageMeterSource.OWNER_EMBER_QUAKE
	if unlocked_ids.has(DungeonAbility.Id.WORLD_BLAZE) and _world_blaze_storm == null:
		_world_blaze_storm = FirestormAbility.new()
		_world_blaze_meteors = MeteorShowerAbility.new()
		_world_blaze_meteors.meter_owner = DamageMeterSource.OWNER_WORLD_BLAZE
	if not unlocked_ids.has(DungeonAbility.Id.METEOR_SHOWER) and _meteor_shower != null:
		_meteor_shower = null
		_display.show_meteor_zones([] as Array[HazardZone])
		_display.show_meteor_lava([] as Array[EmberPuddle])
	if not unlocked_ids.has(DungeonAbility.Id.FIREWAVE):
		_firewave = null
	if not unlocked_ids.has(DungeonAbility.Id.FLAME_CLOAK) and _flame_cloak != null:
		_flame_cloak = null
		_display.hide_flame_cloak()
	if not unlocked_ids.has(DungeonAbility.Id.FIRESTORM) and _firestorm != null:
		_firestorm = null
		_display.hide_firestorm()


## Ab jetzt haben die Formen dieses Element (`RunBuild.get_form_element`): Treffer, Anzeige, Optik
## und die Namen der Zeilen im Damage-Meter `meter` (ohne Meter: keine). Zu Beginn jedes Laufs.
func use_form_element(element: Element.Kind, meter: DamageMeterTally = null) -> void:
	_form_element = element
	var variant := _abilities.get_form_variant(element)
	_display.use_form_look(variant.look if variant != null else null)
	if meter == null:
		return
	meter.owner_names.clear()
	for ability_id in DungeonAbilitiesConfig.FORM_OPTION_IDS:
		var form_display := _abilities.get_form_display(ability_id, element)
		if form_display != null:
			var owner_id := DamageMeterSource.owner_of_ability(ability_id)
			meter.owner_names[owner_id] = form_display.display_name


## Merkt sich, wer im letzten Schritt der Gegner gestorben ist und wer die Figur im Nahkampf
## getroffen hat (Wandlungen Leichenzünder und Glutpanzer); das nächste `advance` verbraucht es.
func note_horde_step(step: HordeStep) -> void:
	for death in step.deaths:
		_pending_deaths.append(death.position)
	_pending_melee_ids.append_array(step.melee_attacker_ids)


## Ist diese Fähigkeit in diesem Lauf freigeschaltet? Der Feuerball ist es immer.
func is_unlocked(ability_id: DungeonAbility.Id) -> bool:
	if ability_id == DungeonAbility.BASE_ABILITY:
		return true
	var abilities: Dictionary[DungeonAbility.Id, Object] = {
		DungeonAbility.Id.FIREWAVE: _firewave,
		DungeonAbility.Id.FLAME_CLOAK: _flame_cloak,
		DungeonAbility.Id.METEOR_SHOWER: _meteor_shower,
		DungeonAbility.Id.FIRESTORM: _firestorm,
		DungeonAbility.Id.EMBER_QUAKE: _ember_quake,
		DungeonAbility.Id.WORLD_BLAZE: _world_blaze_storm,
	}
	return abilities.get(ability_id) != null


## Ein Schritt aller freigeschalteten Fähigkeiten: je ihr Takt. Gibt alle Treffer dieses Bildes
## zurück, die die Welt wie die des Feuerballs anwendet. `enemies` sind die Ziele nach den Treffern
## des Feuerballs.
func advance(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	firewave_pulses.clear()
	flame_cloak_tick_targets.clear()
	flame_cloak_pulses.clear()
	meteor_impacts.clear()
	_track_standing(delta_ms, frame.player_position)
	var hits: Array[AbilityHit] = []
	vulnerability_radius_px = 0.0
	vulnerability_percent = 0.0
	pulls = {}
	_display.advance_firewave(delta_ms)
	if _firewave != null:
		var wave_hits := _advance_firewave(delta_ms, enemies, frame)
		AbilityHit.tag_all(wave_hits, _abilities.firewave.traits.lifesteal_coefficient)
		_claim(wave_hits, DamageMeterSource.OWNER_FIREWAVE)
		hits.append_array(
			_shape_area(_with_element(wave_hits), enemies, frame, DungeonAbility.Id.FIREWAVE)
		)
	player_damage_taken_factor = 1.0
	if _flame_cloak != null:
		var cloak_hits := _advance_flame_cloak(delta_ms, enemies, frame)
		AbilityHit.tag_all(cloak_hits, _abilities.flame_cloak.traits.lifesteal_coefficient)
		cloak_hits.append_array(_advance_cloak_transformations(delta_ms, enemies, frame))
		_claim(cloak_hits, DamageMeterSource.OWNER_FLAME_CLOAK)
		hits.append_array(
			_shape_area(_with_element(cloak_hits), enemies, frame, DungeonAbility.Id.FLAME_CLOAK)
		)
	_pending_deaths.clear()
	_pending_melee_ids.clear()
	if _meteor_shower != null:
		var meteor_hits := _advance_meteor_shower(delta_ms, enemies, frame)
		AbilityHit.tag_all(meteor_hits, _abilities.meteor_shower.traits.lifesteal_coefficient)
		_claim(meteor_hits, DamageMeterSource.OWNER_METEOR_SHOWER)
		hits.append_array(
			_shape_area(_with_element(meteor_hits), enemies, frame, DungeonAbility.Id.METEOR_SHOWER)
		)
	if _firestorm != null:
		var storm_stats := _compute_firestorm(frame)
		var storm_hits := _advance_firestorm(
			_firestorm, storm_stats, delta_ms, enemies, frame, DamageMeterSource.OWNER_FIRESTORM
		)
		hits.append_array(_with_element(storm_hits))
	if _world_blaze_storm != null:
		var blaze_hits := _advance_world_blaze(delta_ms, enemies, frame)
		hits.append_array(_with_element(blaze_hits))
	if _ember_quake != null:
		var quake_hits := _advance_ember_quake(delta_ms, enemies, frame)
		hits.append_array(_with_element(quake_hits))
	hits.append_array(_card_area.advance(delta_ms))
	return hits


## Wirbelsog und Bebenecho an den Flächentreffern der Fähigkeit `ability_id` (ihre Karten).
func _shape_area(
	hits: Array[AbilityHit],
	enemies: Array[TargetCandidate],
	frame: AbilityFrame,
	ability_id: DungeonAbility.Id
) -> Array[AbilityHit]:
	var tally := AbilityEffectTally.from_effects(frame.effects_for.call(ability_id))
	var cards := tally.card_mechanics
	_card_area.shape(
		hits, enemies, tally.area_shape.pull_px, cards.area_echo_percent, cards.area_echo_delay_ms
	)
	return hits


## Gibt den Treffern ohne Meter-Quelle die Zeile `owner_id` mit dem Teil `part_id` (Damage-Meter)
## und gibt sie zurück.
static func _claim(
	hits: Array[AbilityHit],
	owner_id: StringName,
	part_id: StringName = DamageMeterSource.PART_DIRECT
) -> Array[AbilityHit]:
	return AbilityHit.claim_meter_all(hits, DamageMeterSource.create(owner_id, part_id))


## Die Treffer mit dem Element der Formen im Lauf (PRD Karten 11: vom Start-Zauber, Feuer, Frost
## oder Blitz); die Wandlungen des Flammenmantels (Leichenzünder, Glutpanzer) gehören zu ihm.
func _with_element(hits: Array[AbilityHit]) -> Array[AbilityHit]:
	return AbilityHit.set_element_all(hits, _form_element)


## Verkürzt die laufenden Abklingzeiten aller freigeschalteten Fähigkeiten (Krit-Glut).
func shorten_cooldowns(reduction_ms: float) -> void:
	var abilities: Array[Object] = [
		_firewave,
		_flame_cloak,
		_meteor_shower,
		_firestorm,
		_ember_quake,
		_world_blaze_storm,
		_world_blaze_meteors,
	]
	for ability in abilities:
		if ability != null:
			ability.get_cooldown().shorten(reduction_ms)


## Die freigeschalteten Fähigkeiten nach dem Feuerball, jede mit ihren aktuellen Zahlen (dieselben
## Stats wie im Kampf, Regel 9), in der Reihenfolge der Freischaltung.
func build_infos(frame: AbilityFrame) -> Array[AbilityInfo]:
	var infos: Array[AbilityInfo] = []
	if _firewave != null:
		infos.append(AbilityInfo.from_firewave(_compute_firewave(frame), _firewave.get_cooldown()))
	if _flame_cloak != null:
		infos.append(
			AbilityInfo.from_flame_cloak(_compute_flame_cloak(frame), _flame_cloak.get_cooldown())
		)
	if _meteor_shower != null:
		infos.append(
			AbilityInfo.from_meteor_shower(
				_compute_meteor_shower(frame), _meteor_shower.get_cooldown()
			)
		)
	if _firestorm != null:
		infos.append(
			AbilityInfo.from_firestorm(_compute_firestorm(frame), _firestorm.get_cooldown())
		)
	if _ember_quake != null:
		infos.append(
			AbilityInfo.from_ember_quake(_compute_ember_quake(frame), _ember_quake.get_cooldown())
		)
	if _world_blaze_storm != null:
		var blaze := AbilityInfo.from_firestorm(
			_compute_firestorm(frame, DungeonAbility.Id.WORLD_BLAZE),
			_world_blaze_storm.get_cooldown()
		)
		blaze.ability_id = DungeonAbility.Id.WORLD_BLAZE
		blaze.strikes_per_spawn = _compute_world_blaze_meteors(frame).strikes_per_spawn
		infos.append(blaze)
	var variant := _abilities.get_form_variant(_form_element)
	for info in infos:
		info.display = _abilities.get_form_display(info.ability_id, _form_element)
		info.strikes_format = variant.strikes_format if variant != null else ""
	return infos


## Die Feuerwelle: ein Puls im Takt, auf Stufe 5 gefolgt von einem zweiten.
func _advance_firewave(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var hits: Array[AbilityHit] = []
	var stats := _compute_firewave(frame)
	var damage := SpellCombatStats.create(
		stats.damage_per_pulse, stats.crit_chance, stats.crit_damage, 0.0
	)
	var pulse := _firewave.advance(
		delta_ms,
		stats.cooldown_ms,
		frame.player_position,
		stats.radius_px,
		enemies,
		damage,
		frame.rng
	)
	firewave_pulse_damage = stats.damage_per_pulse
	if pulse != null:
		_transform_firewave_pulse(pulse, stats, enemies)
		firewave_pulses.append(pulse)
		_display.show_firewave_pulse(pulse)
		hits.append_array(pulse.hits)
		if frame.run_bonuses.firewave_second_wave_delay_ms > 0.0:
			_firewave.schedule_follow_up(frame.run_bonuses.firewave_second_wave_delay_ms)
	var follow_up := _firewave.advance_follow_up(
		delta_ms, frame.player_position, stats.radius_px, enemies, damage, frame.rng
	)
	if follow_up != null:
		_transform_firewave_pulse(follow_up, stats, enemies)
		firewave_pulses.append(follow_up)
		_display.show_firewave_pulse(follow_up)
		hits.append_array(follow_up.hits)
	if stats.echo != null:
		var echo_damage := SpellCombatStats.create(
			stats.damage_per_pulse * stats.echo.echo_damage_multiplier,
			stats.crit_chance,
			stats.crit_damage,
			0.0
		)
		for echo in _firewave.advance_echoes(delta_ms, enemies, echo_damage, frame.rng):
			_display.show_firewave_pulse(echo)
			hits.append_array(
				_claim(echo.hits, DamageMeterSource.OWNER_FIREWAVE, DamageMeterSource.PART_ECHO)
			)
	return hits


## Die Wandlungen der Feuerwelle an einem Puls: Druckwelle stößt weg, Nachhall plant den Rücklauf.
func _transform_firewave_pulse(
	pulse: AreaPulse, stats: FirewaveStats, enemies: Array[TargetCandidate]
) -> void:
	if stats.knockback_px > 0.0:
		HitPush.push_away(pulse.hits, enemies, pulse.center, stats.knockback_px)
		pulse.pushes = true
	if stats.echo != null:
		_firewave.schedule_echo(pulse.center, pulse.radius, stats.echo.echo_delay_ms)


## Der Meteorschauer: Schwünge in Spielernähe mit den Werten seiner Stufen (mehr Meteore, größerer
## Radius, mehr Schaden), Schaden am Basiswert von `attack_damage` (Regel 9).
func _advance_meteor_shower(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var stats := _compute_meteor_shower(frame)
	var hits := _meteor_shower.advance(
		delta_ms,
		stats,
		_abilities.meteor_shower,
		frame.player_position,
		frame.world_size,
		enemies,
		frame.rng,
		frame.world_origin
	)
	_display.show_meteor_zones(_meteor_shower.get_zones(), stats.warning_alpha_scale)
	_display.show_meteor_lava(_meteor_shower.get_lava())
	meteor_impacts.append_array(_meteor_shower.get_last_impacts())
	meteor_radius_px = stats.radius_px
	return hits


## Der Flammenmantel: passive Aura, tickt unabhängig vom Feuerball; ihr Radius wächst mit
## "größerer Radius" (`FlameCloakStats` mit den Effekten, die für ihn gelten). Auf Stufe 5 nehmen
## Gegner darin mehr Schaden.
func _advance_flame_cloak(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var stats := _compute_flame_cloak(frame)
	_display.show_flame_cloak(frame.player_position, stats.radius_px, delta_ms)
	vulnerability_radius_px = stats.radius_px
	vulnerability_percent = frame.run_bonuses.cloak_vulnerability_percent
	var damage := SpellCombatStats.create(
		stats.damage_per_tick, stats.crit_chance, stats.crit_damage, 0.0
	)
	var pulse := _flame_cloak.advance(
		delta_ms,
		stats.tick_interval_ms,
		frame.player_position,
		stats.radius_px,
		enemies,
		damage,
		frame.rng
	)
	var hits: Array[AbilityHit] = []
	var was_hit := not _pending_melee_ids.is_empty()
	if _card_aura.should_retaliate(stats.cards, delta_ms, was_hit) and pulse == null:
		pulse = _flame_cloak.pulse_now(
			frame.player_position, stats.radius_px, enemies, damage, frame.rng
		)
	if pulse != null:
		if not pulse.hits.is_empty():
			flame_cloak_tick_targets.append(pulse.hits[0].target_id)
			flame_cloak_pulses.append(pulse)
		if stats.heat_up != null:
			_heat.heat(pulse.hits, stats.heat_up.bonus_per_tick_percent, stats.heat_up.max_stacks)
		hits.append_array(pulse.hits)
		hits.append_array(
			CardAuraEffects.second_layer_hits(
				stats.cards, frame.player_position, stats.radius_px, enemies, stats.damage_per_tick
			)
		)
		CardAuraEffects.slow(stats.cards, hits, stats.tick_interval_ms)
	return hits


## Die Wandlungen des Flammenmantels (PRD Fähigkeiten-Wandlung 4.3): Glut an aufgeheizten Gegnern,
## Explosionen der in der Aura Gestorbenen, Glutpanzer (weniger Schaden, Rückschaden). Die Treffer
## tragen ihren eigenen Lebensraub-Koeffizienten.
func _advance_cloak_transformations(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var stats := _compute_flame_cloak(frame)
	var hits: Array[AbilityHit] = []
	if stats.heat_up != null:
		_show_heat(enemies, stats.heat_up)
	if stats.corpse_igniter != null:
		var igniter := stats.corpse_igniter
		var centers := _corpses.explode(
			delta_ms, _pending_deaths, frame.player_position, stats.radius_px, igniter
		)
		if not centers.is_empty():
			_display.show_cloak_explosions(centers, igniter.explosion_radius_px)
			var explosion_hits := CorpseExplosions.hit_enemies(
				centers,
				enemies,
				igniter.explosion_radius_px,
				stats.damage_per_tick * igniter.explosion_damage_ratio,
				igniter.lifesteal_coefficient
			)
			hits.append_array(
				_claim(
					explosion_hits,
					DamageMeterSource.OWNER_FLAME_CLOAK,
					DamageMeterSource.PART_CORPSE_EXPLOSION
				)
			)
	if stats.ember_armor != null:
		var armor := stats.ember_armor
		player_damage_taken_factor = 1.0 - armor.damage_taken_reduction_percent / 100.0
		for attacker_id in _pending_melee_ids:
			var thorn := AbilityHit.create(
				attacker_id, stats.damage_per_tick * armor.thorns_damage_ratio
			)
			thorn.lifesteal_coefficient = armor.thorns_lifesteal_coefficient
			thorn.meter_source = DamageMeterSource.create(
				DamageMeterSource.OWNER_FLAME_CLOAK, DamageMeterSource.PART_EMBER_ARMOR
			)
			hits.append(thorn)
	return hits


## Zeigt die Glut an den aufgeheizten Gegnern (Stärke = Stapel / Höchstzahl).
func _show_heat(enemies: Array[TargetCandidate], heat_up: FlameCloakHeatUpEffect) -> void:
	var positions: Array[Vector2] = []
	var levels: Array[float] = []
	for enemy in enemies:
		var stacks := _heat.get_stacks(enemy.id)
		if stacks > 0:
			positions.append(enemy.position)
			levels.append(float(stacks) / heat_up.max_stacks)
	_display.show_cloak_heat(positions, levels)


## Der Feuersturm: Wirbel und Puls. Die Gegner im Wirbel sind anfälliger, die vom Puls getroffenen
## werden beim Zurückziehen gesaugt (`pulls`). `meter_owner`: seine Zeile im Damage-Meter
## (Feuersturm oder Weltenbrand).
func _advance_firestorm(
	storm: FirestormAbility,
	stats: FirestormStats,
	delta_ms: float,
	enemies: Array[TargetCandidate],
	frame: AbilityFrame,
	meter_owner: StringName
) -> Array[AbilityHit]:
	var step := storm.advance(delta_ms, frame.player_position, stats, enemies, frame.rng)
	_display.show_firestorm(
		frame.player_position, stats.radius_px, step.scale, delta_ms, step.reached_peak
	)
	vulnerability_radius_px = stats.radius_px * step.scale
	vulnerability_percent = stats.vulnerability_percent
	pulls = step.pulls
	var hits: Array[AbilityHit] = []
	var config := _abilities.firestorm
	hits.append_array(AbilityHit.tag_all(step.tick_hits, config.traits.lifesteal_coefficient))
	hits.append_array(AbilityHit.tag_all(step.pulse_hits, config.pulse_lifesteal_coefficient))
	_claim(step.tick_hits, meter_owner, DamageMeterSource.PART_VORTEX)
	_claim(step.pulse_hits, meter_owner, DamageMeterSource.PART_PULSE)
	return hits


## Das Glutbeben: Meteore wie der Meteorschauer auf Stufe 5; jeder Einschlag schickt eine
## Feuerwelle vom Einschlagspunkt aus (gezeigt mit den Ansichten von Meteorschauer und Feuerwelle).
func _advance_ember_quake(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var config := _abilities.ember_quake
	var stats := _compute_ember_quake(frame)
	var meteor_hits := _ember_quake.advance(
		delta_ms,
		stats.meteors,
		_abilities.meteor_shower,
		frame.player_position,
		frame.world_size,
		enemies,
		frame.rng,
		frame.world_origin
	)
	_display.show_meteor_zones(_ember_quake.get_zones(), stats.meteors.warning_alpha_scale)
	var hits := AbilityHit.tag_all(meteor_hits, config.traits.lifesteal_coefficient)
	_claim(hits, DamageMeterSource.OWNER_EMBER_QUAKE, DamageMeterSource.PART_METEOR)
	var ring_damage := SpellCombatStats.create(
		stats.ring_damage, stats.meteors.crit_chance, stats.meteors.crit_damage, 0.0
	)
	for impact in _ember_quake.get_last_impacts():
		var roll := FireballDamage.roll_fireball_damage(ring_damage, frame.rng)
		var ring_hits: Array[AbilityHit] = []
		for target_id in Targeting.find_enemies_in_radius(impact, enemies, stats.ring_radius_px):
			ring_hits.append(AbilityHit.create(target_id, roll.damage))
		var ring := AreaPulse.create(impact, stats.ring_radius_px, ring_hits)
		ring.tint = config.accent_color
		_display.show_firewave_pulse(ring)
		AbilityHit.tag_all(ring_hits, config.ring_lifesteal_coefficient)
		hits.append_array(
			_claim(ring_hits, DamageMeterSource.OWNER_EMBER_QUAKE, DamageMeterSource.PART_RING)
		)
	return hits


func _compute_ember_quake(frame: AbilityFrame) -> EmberQuakeStats:
	var config := _abilities.ember_quake
	return EmberQuakeStats.compute(
		config,
		_abilities,
		frame.character_stats,
		_stage_effects(config.meteor_option_id),
		_stage_effects(config.wave_option_id),
		frame.effects_for.call(DungeonAbility.Id.EMBER_QUAKE),
		_limits
	)


func _compute_firewave(frame: AbilityFrame) -> FirewaveStats:
	return FirewaveStats.compute(
		_abilities.firewave,
		frame.character_stats,
		frame.effects_for.call(DungeonAbility.Id.FIREWAVE),
		_limits
	)


## Mit dem Pfad Hüter im Stand der größere Radius (der Mantel ist die Aura des Laufs).
func _compute_flame_cloak(frame: AbilityFrame) -> FlameCloakStats:
	var stats := FlameCloakStats.compute(
		_abilities.flame_cloak,
		frame.character_stats,
		frame.effects_for.call(DungeonAbility.Id.FLAME_CLOAK),
		_limits
	)
	if frame.run_bonuses != null:
		stats.radius_px *= frame.run_bonuses.get_standing_aura_factor(_standing_ms)
	return stats


## Steht die Figur still (gleiche Stelle wie im letzten Bild), wächst die Zeit im Stand, sonst
## beginnt sie von vorn.
func _track_standing(delta_ms: float, player_position: Vector2) -> void:
	if player_position.is_equal_approx(_last_player_position):
		_standing_ms += delta_ms
	else:
		_standing_ms = 0.0
	_last_player_position = player_position


func _compute_meteor_shower(frame: AbilityFrame) -> MeteorShowerStats:
	return MeteorShowerStats.compute(
		_abilities.meteor_shower,
		frame.character_stats,
		frame.effects_for.call(DungeonAbility.Id.METEOR_SHOWER),
		_limits
	)


## Der Weltenbrand: ein Feuersturm wie der Vorgänger, dazu Meteore im Ring zwischen
## `inner_radius_ratio` mal Wirbel-Radius und der Puls-Reichweite, in der Akzentfarbe angekündigt.
func _advance_world_blaze(
	delta_ms: float, enemies: Array[TargetCandidate], frame: AbilityFrame
) -> Array[AbilityHit]:
	var storm_stats := _compute_firestorm(frame, DungeonAbility.Id.WORLD_BLAZE)
	var hits := _advance_firestorm(
		_world_blaze_storm,
		storm_stats,
		delta_ms,
		enemies,
		frame,
		DamageMeterSource.OWNER_WORLD_BLAZE
	)
	var meteors := _compute_world_blaze_meteors(frame)
	var config := _abilities.world_blaze
	meteors.spawn_ring_inner_px = storm_stats.radius_px * config.inner_radius_ratio
	meteors.spawn_ring_outer_px = storm_stats.radius_px * storm_stats.pulse_scale
	var meteor_hits := _world_blaze_meteors.advance(
		delta_ms,
		meteors,
		_abilities.meteor_shower,
		frame.player_position,
		frame.world_size,
		enemies,
		frame.rng,
		frame.world_origin
	)
	_display.show_meteor_zones(_world_blaze_meteors.get_zones(), 1.0, config.accent_color)
	AbilityHit.tag_all(meteor_hits, config.traits.lifesteal_coefficient)
	hits.append_array(
		_claim(meteor_hits, DamageMeterSource.OWNER_WORLD_BLAZE, DamageMeterSource.PART_METEOR)
	)
	return hits


## Die Meteore des Weltenbrands: der Meteorschauer auf Stufe 5 mit den allgemeinen Karten, stärker
## und öfter.
func _compute_world_blaze_meteors(frame: AbilityFrame) -> MeteorShowerStats:
	var config := _abilities.world_blaze
	var effects: Array[AbilityUpgradeEffect] = _stage_effects(config.meteor_option_id)
	effects.append_array(frame.effects_for.call(DungeonAbility.Id.WORLD_BLAZE))
	var stats := MeteorShowerStats.compute(
		_abilities.meteor_shower, frame.character_stats, effects, _limits
	)
	stats.damage_per_strike *= config.meteor_damage_ratio
	stats.spawn_interval_ms *= config.interval_multiplier
	return stats


func _compute_firestorm(
	frame: AbilityFrame, ability_id: DungeonAbility.Id = DungeonAbility.Id.FIRESTORM
) -> FirestormStats:
	var config := _abilities.firestorm
	return FirestormStats.compute(
		config,
		_abilities,
		frame.character_stats,
		_stage_effects(config.cloak_option_id),
		_stage_effects(config.wave_option_id),
		frame.effects_for.call(ability_id),
		_limits,
		maxf(_compute_flame_cloak(frame).radius_px, _compute_firewave(frame).radius_px)
	)


## Die Effekte aller Stufen einer Option (bis zur höchsten): das Maß, an dem der Feuersturm den
## Schaden seiner Vorgänger auf Stufe 5 misst.
func _stage_effects(option_id: String) -> Array[AbilityUpgradeEffect]:
	var option := _abilities.get_upgrade(option_id)
	return option.get_effects_up_to_stack(option.max_picks_per_run)
