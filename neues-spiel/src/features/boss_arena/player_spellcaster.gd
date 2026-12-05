class_name PlayerSpellcaster
extends Node2D
## Das Zaubern der Spielfigur im Boss-Kampf (PRD Kettenblitz/Pulsschlag 4.2, aus `BossArena`
## gezogen): Es hält den Start-Zauber (`ArenaSpell`, heute der Feuerball), seine Werte aus den
## Endwerten (`SpellCombatStats`, Regel 9) und die Waffe, die den Feuerball zeigt
## (`FireballWeapon`). Mit einer anderen Fertigkeits-Rune zaubert er statt des Feuerballs einen
## Zauber ohne Flug (`InstantArenaSpell`, z. B. den Kettenblitz); dessen Wurf trifft im nächsten
## Frame mit den Zielen dieses Frames.
## Der Wurfbefehl startet sofort die Abklingzeit und die Cast-Animation der Figur; erst wenn sie
## den Zauber freigibt, zählen Stabspitze, Käfig des Boss und Werte. Treffer und Fehlschüsse meldet
## es per Signal; was sie anrichten, entscheidet die Arena (Regel 10: Call down, signal up). Es
## sitzt in der Welt der Arena (Arena-Koordinaten), damit spätere Zauber dort zeichnen können.
## Schlüsselknoten: Zauberecho wiederholt jeden Wurf nach kurzer Zeit (längere Abklingzeit), Ruhepol
## ändert die Flächen je nach Stillstand. Meisterschaften (PRD Berufungen und Passivbaum 5.4,
## `SpecializationCasting`): jeder n-te Wurf stärker, Krit-Chance bis zum nächsten Krit, ein
## Fehlschuss erstattet Abklingzeit; Feuerbälle und Puls tragen „Geschosse“ und „Flächen“; nach
## einem Blink läuft die Figur schneller.

## Ein Treffer des Zaubers: wo, mit welchem Wurf und welches Ziel (`CombatTarget.target_id`).
signal hit_registered(hit_position: Vector2, damage_roll: DamageRoll, target_id: int)
## Ein Treffer eines Kunstwerk-Effekts am Zauber (Zwillingsfeuer, Glutkern): wie ein Treffer, mit
## dem Anteil am Lebensraub, ohne Fehlschuss-Folgen.
signal effect_hit_registered(
	hit_position: Vector2, damage_roll: DamageRoll, lifesteal_factor: float, target_id: int
)
## Der Zauber hat nichts getroffen und die Arena verlassen: wo.
signal missed(impact_position: Vector2)

## Die Auslöser-Rune des gebundenen Zaubers im Kampf (`null`: keiner); die Fähigkeitsleiste zeigt
## ihre Sperrzeit (Etappe 12).
var trigger_state: TriggerRuneState = null

var _weapon: FireballWeapon = null
var _spell: ArenaSpell = null
var _stats: SpellCombatStats = null
var _player: PlayerCharacter = null
## Sein Käfig begrenzt die Stabspitze (`null`: kein Boss).
var _boss: BossCharacter = null
## Das Spiegelbild schießt mit (gesetzt mit `attach`).
var _actives: ArtworkActives = null
## Würfe eines Zaubers ohne Flug, die die Cast-Animation freigegeben hat; sie treffen im nächsten
## Frame.
var _pending_strikes: Array[PendingStrike] = []
## Optik und Töne eines Zaubers ohne Flug (`null` beim Feuerball, den die Waffe zeigt).
var _fx: StartSpellFx = null
## Der liegende Boden der Rune Verweilen (`null` beim Feuerball).
var _ground_view: EmberPuddlesView = null
## Wo die Figur im vorigen Bild stand und ob sie seitdem stillsteht (Rune Sturmschritt).
var _last_player_position: Vector2 = Vector2.INF
var _is_standing: bool = false
## Das Leben der Figur (gesetzt mit `attach`; `null`: kein Aderlass).
var _vitals: PlayerVitals = null
## Die Regeln der Figur (aus `attach`): Zauberecho, Ruhepol.
var _rules: CharacterRules = CharacterRules.create_empty()
## Die zweiten Würfe des Zauberechos, die noch warten.
var _echoes: SpellEchoQueue = SpellEchoQueue.new()
## Was die Meisterschaften über den Kampf zählen (aus `attach`).
var _casting: SpecializationCasting = SpecializationCasting.create(null)
## Glutstrahl und Glutgeister: ihre vorläufige Optik (`null` bei jedem anderen Zauber), wohin
## gezielt wird und ob `fire` seit dem letzten Frame gehalten wurde (`try_cast_at`).
var _beam_view: EmberBeamView = null
var _spirits_view: EmberSpiritsView = null
## Die vorläufige Optik der Runenmine (`null` bei jedem anderen Zauber).
var _mines_view: RuneMineView = null
var _held_aim: Vector2 = Vector2.ZERO
var _is_fire_held: bool = false
## Der gebundene Zauber eines Boss-Stabs (PRD Zauber, Auslöser, Runenwörter 5.2); `null` = keiner.
var _bound: ArenaBoundCaster = null
## Was etwas auslöst: Auslöser-Rune, Widerhall, Todesfunke, Überladung (PRD 5.3, 5.4).
var _triggers: ArenaTriggers = null


## Ein freigegebener Wurf eines Zaubers ohne Flug: von wo, wohin, mit welchen Werten.
class PendingStrike:
	var origin: Vector2
	var aim_point: Vector2
	var stats: SpellCombatStats


## Ein Zaubernder für diese Figur: mit `spell`, ohne ihn mit dem Start-Zauber der Fertigkeits-Rune
## im Stab (der Feuerball dieser Waffe oder der Kettenblitz).
static func create(
	weapon: FireballWeapon, player: PlayerCharacter, spell: ArenaSpell = null
) -> PlayerSpellcaster:
	var caster := PlayerSpellcaster.new()
	caster.name = "PlayerSpellcaster"
	caster._weapon = weapon
	caster._player = player
	caster._spell = spell if spell != null else _create_start_spell(weapon)
	var content := GameState.game_content
	caster._fx = StartSpellFx.create_for(
		caster._spell.get_ability_id(), content.dungeon.abilities, content.element_config
	)
	if caster._fx != null:
		caster._fx.put_above_targets()
		caster.add_child(caster._fx)
	if caster._spell is EmberBeamArenaSpell:
		caster._beam_view = EmberBeamView.create(content.dungeon.abilities.ember_beam)
		caster._beam_view.put_above_targets()
		caster.add_child(caster._beam_view)
	if caster._spell is EmberSpiritsArenaSpell:
		caster._spirits_view = EmberSpiritsView.create(content.dungeon.abilities.ember_spirits)
		caster._spirits_view.put_above_targets()
		caster.add_child(caster._spirits_view)
	if caster._spell is RuneMineArenaSpell:
		var mines := content.dungeon.abilities.rune_mine
		caster._mines_view = RuneMineView.create(mines, mines.arena_fuse_ms)
		caster._mines_view.put_above_targets()
		caster.add_child(caster._mines_view)
	if caster._spell is InstantArenaSpell:
		caster._ground_view = EmberPuddlesView.new()
		caster._ground_view.uses_arena_depth = true
		caster.add_child(caster._ground_view)
	weapon.hit_registered.connect(caster.hit_registered.emit)
	weapon.effect_hit_registered.connect(caster.effect_hit_registered.emit)
	weapon.fireball_missed.connect(caster.missed.emit)
	caster.hit_registered.connect(caster._on_own_hit)
	caster.missed.connect(caster._on_own_miss)
	var bound_spell := GameState.get_bound_spell()
	caster._bound = ArenaBoundCaster.create_for(bound_spell, weapon, player, caster)
	if caster._bound != null:
		caster.add_child(caster._bound)
	caster._triggers = ArenaTriggers.create(caster, caster._bound, bound_spell)
	caster.trigger_state = caster._triggers.get_rune_state()
	caster._add_trigger_fx(bound_spell)
	return caster


## Die Optik der Auslöser über den Zielen (Etappe 12): Lichtfaden des gebundenen Zaubers, Widerhall,
## Nova und Überladung.
func _add_trigger_fx(bound_spell: BoundSpell) -> void:
	var catalog := GameState.game_content.runes
	if catalog == null or catalog.trigger_look == null:
		return
	var spell_id := bound_spell.ability_id if bound_spell != null else DungeonAbility.Id.FIREBALL
	var fx := TriggerFxView.create(catalog, _player, spell_id)
	fx.z_index = catalog.trigger_look.arena_z_index
	add_child(fx)
	_triggers.fx = fx
	if _bound != null:
		_bound.trigger_fx = fx


## Der gebundene Zauber des Stabs (er wirkt nur, wenn ein Auslöser ihn zündet); `null` = keiner.
func get_bound() -> ArenaBoundCaster:
	return _bound


## Boss und Kunstwerke des Kampfs, sobald es sie gibt: Das Spiegelbild schießt mit der Waffe mit.
## `vitals`: das Leben der Figur (Aderlass zahlt damit, Glaskern setzt seinen Faktor).
func attach(boss: BossCharacter, actives: ArtworkActives, vitals: PlayerVitals = null) -> void:
	_boss = boss
	_actives = actives
	_vitals = vitals
	if vitals != null:
		_rules = vitals.get_rules()
		vitals.damage_taken_factor = CorruptionCast.get_damage_taken_factor(
			get_boost().corruption_shape
		)
		_give_specialization(_rules.get_specialization())
	actives.mirror_shot_requested.connect(_weapon.launch_echo)
	_put_ground_below_bodies()


## Die Meisterschaften an Würfe, Feuerbälle (Geschosse, Flächen), Puls und Minen (Flächen).
func _give_specialization(specialization: SpecializationRules) -> void:
	_casting = SpecializationCasting.create(specialization.casting)
	_weapon.get_volley().specialization = specialization
	var pulse := _spell as PulseArenaSpell
	if pulse != null:
		pulse.specialization = specialization.area
	var mines := _spell as RuneMineArenaSpell
	if mines != null:
		mines.specialization = specialization.area


## Ein eigener Treffer des Zaubers (Meisterschaft „Geduld“); die des gebundenen Zaubers zählen
## nicht.
func _on_own_hit(_hit_position: Vector2, damage_roll: DamageRoll, _target_id: int) -> void:
	if _bound != null and _bound.is_reporting():
		return
	_casting.note_hit(damage_roll.is_crit)


## Ein eigener Fehlschuss (Meisterschaft „Zweite Chance“): Ein Teil der Abklingzeit kommt zurück.
func _on_own_miss(_impact_position: Vector2) -> void:
	if _bound != null and _bound.is_reporting():
		return
	shorten_cooldown(_casting.take_miss_refund_ms(get_cooldown_duration_ms()))


## Der Boden der Rune Verweilen liegt direkt über dem Boden der Arena (dem ersten Kind der Welt),
## also unter der Figur, dem Boss und seinen Dienern, nicht halbdurchsichtig über ihnen.
func _put_ground_below_bodies() -> void:
	var world := _player.get_parent()
	if _ground_view == null or world == null or world.get_child_count() == 0:
		return
	_ground_view.reparent(world, false)
	world.move_child(_ground_view, mini(1, world.get_child_count() - 1))


## Die Werte aus den Endwerten, neu bei jeder Änderung (`GameState.stats_changed`), mit den
## Tausch-Runen (Leben, Regeneration und Tempo als Schaden, Krit-Regeln).
func refresh_stats(final_stats: FinalStats) -> void:
	_stats = get_boost().trade_shape.apply_to_combat_stats(
		SpellCombatStats.from_final_stats(final_stats),
		final_stats.max_hp.total,
		final_stats.hp_regen.total,
		final_stats.move_speed.total,
		GameState.game_content.character_config.move_speed.default_value
	)
	if _bound != null:
		_bound.refresh_stats(final_stats)


## Faktor auf die Heilung der Regeneration (Rune Lebensquell: halb), sonst 1.
func get_regen_heal_factor() -> float:
	return get_boost().trade_shape.regen_heal_factor


func get_stats() -> SpellCombatStats:
	return _stats


## Ist der Zauber bereit?
func can_cast() -> bool:
	return _spell.can_cast()


## Der Wurfbefehl auf diesen Zielpunkt: Die Abklingzeit startet sofort, die Cast-Animation gibt den
## Zauber frei. Während der Abklingzeit geschieht nichts. Glutstrahl und Glutgeister merken sich
## nur, dass `fire` gehalten wird und wohin; der Strahl brennt, die Geister folgen dem Befehl im
## nächsten `advance`.
func try_cast_at(aim_point: Vector2) -> void:
	if _spell is EmberBeamArenaSpell or _spell is EmberSpiritsArenaSpell:
		_held_aim = aim_point
		_is_fire_held = true
		return
	if not _spell.can_cast():
		return
	_spell.start_cooldown(_stats.cooldown_reduction)
	var echo := _rules.get_spell_echo()
	if echo != null:
		var cooldown := _spell.get_cooldown()
		cooldown.start_ms(cooldown.get_remaining_ms() * echo.get_cooldown_factor())
	_player.play_cast(aim_point.x - _player.position.x, func() -> void: launch_at(aim_point))


## Die Cast-Animation gibt den Wurf frei (PRD Barriere/Schwarzglut/Verderben 6.4): Aderlass zahlt
## Leben (mit Geisterhaut die Barriere; reicht sie nicht, fällt der Wurf aus), Instabil lässt ihn
## ausfallen (er verpufft sichtbar an der Stabspitze) oder doppelt kommen (die zweite Kopie leicht
## gedreht). Mit Zauberecho kommen dieselben Kopien nach kurzer Zeit noch einmal, ohne Kosten.
func launch_at(aim_point: Vector2) -> void:
	var shape := get_boost().corruption_shape
	var copies := 0
	if CorruptionCast.pay_cost(shape, _vitals):
		copies = CorruptionCast.roll_copies(shape, _weapon.rng)
	if copies == 0:
		CastFizzle.spawn(_player.get_parent(), _player.get_muzzle_position())
		return
	_launch_copies(aim_point, copies, shape)
	_casting.count_cast()
	_triggers.on_cast(_player.position)
	var echo := _rules.get_spell_echo()
	if echo != null:
		_echoes.add(echo.echo_delay_ms, func() -> void: _launch_copies(aim_point, copies, shape))


func _launch_copies(aim_point: Vector2, copies: int, shape: CorruptionShape) -> void:
	for copy in copies:
		_launch_copy(CorruptionCast.aim_of_copy(aim_point, _player.position, copy, shape))


## Der Feuerball startet an der Stabspitze und fliegt von dort GERADE auf den Zielpunkt (nicht
## parallel zur Linie Körpermitte-Ziel). Sitzt die Figur in einem Käfig (Bewegungsgrenze des
## Boss), startet er höchstens auf dessen Rand: Ihre Feuerbälle treffen die Käfigwand.
func _launch_copy(aim_point: Vector2) -> void:
	var muzzle := _player.get_muzzle_position()
	var direction_rad := Aim.launch_angle_rad(_player.position, muzzle, aim_point)
	muzzle = _clamp_to_cage(muzzle)
	var stats := _adapt_stats()
	var instant := _spell as InstantArenaSpell
	if instant != null:
		var strike := PendingStrike.new()
		strike.origin = instant.get_origin(muzzle, _player.position)
		strike.aim_point = aim_point
		strike.stats = stats
		_pending_strikes.append(strike)
		return
	_weapon.launch(muzzle, direction_rad, stats)
	_actives.on_fireball_launched(aim_point, stats)


## Ein Frame: Abklingzeit und alles, was der Zauber in der Luft hat (`targets` leer: nichts zu
## treffen). Gibt die Takte seines liegenden Bodens zurück (Rune Verweilen); was sie anrichten,
## entscheidet die Arena wie bei Brand-Takten.
func advance(
	delta_ms: float, play_rect: Rect2, targets: Array[CombatTarget]
) -> Array[BossConditions.BurnTick]:
	_is_standing = _player.position.is_equal_approx(_last_player_position)
	_last_player_position = _player.position
	_triggers.advance(delta_ms, targets, _player.position, _vitals)
	_weapon.advance_in(delta_ms, play_rect, targets)
	_spell.advance(delta_ms)
	_channel_beam(delta_ms, targets)
	_lead_spirits(delta_ms, targets)
	_echoes.advance(delta_ms)
	_release_strikes(targets)
	_tend_mines(delta_ms, targets)
	if _bound != null:
		var muzzle := _clamp_to_cage(_player.get_muzzle_position())
		_bound.advance(delta_ms, play_rect, targets, muzzle)
	var instant := _spell as InstantArenaSpell
	if instant == null:
		return [] as Array[BossConditions.BurnTick]
	var ground_ticks := instant.advance_ground(delta_ms, targets)
	_ground_view.show_puddles(instant.get_ground())
	return ground_ticks


## Die Figur ist geblinkt (Blinkfeuer: die nächsten Würfe sind kritisch; Meisterschaft „Leichter
## Fuß“: kurz schneller; der Blink-Auslöser wirkt am Startpunkt).
func on_blink() -> void:
	_spell.on_blink()
	_triggers.on_blink(_player.position)
	_player.boost_speed_after_blink(_rules)


## Letzter Funke: ein Treffer wird kritisch, mit dem Krit-Schaden der Endwerte (Regel 9).
func force_crit(damage_roll: DamageRoll, offense: ArtworkOffense) -> DamageRoll:
	return offense.force_crit(damage_roll, _stats.crit_damage)


## Krit-Glut verkürzt die laufende Abklingzeit.
func shorten_cooldown(reduction_ms: float) -> void:
	_spell.get_cooldown().shorten(reduction_ms)


func get_ability_id() -> DungeonAbility.Id:
	return _spell.get_ability_id()


func get_cooldown() -> AbilityCooldown:
	return _spell.get_cooldown()


## Die volle Abklingzeit eines Wurfs mit der Verringerung aus den Endwerten (und Zauberecho).
func get_cooldown_duration_ms() -> float:
	var echo := _rules.get_spell_echo()
	var factor := echo.get_cooldown_factor() if echo != null else 1.0
	return _spell.get_cooldown_duration_ms(_stats.cooldown_reduction) * factor


func get_base_cooldown_s() -> float:
	return _spell.get_base_cooldown_s()


## Die Features der Schlüsselknoten und der Wechsel-Rune (Element der Treffer).
func get_boost() -> BossFireballBoost:
	return _spell.get_boost()


## Trefferkreise des Zaubers im Debug-Overlay.
func set_debug_visible(should_show: bool) -> void:
	_weapon.set_debug_visible(should_show)


## Der Start-Zauber der Fertigkeits-Rune im Stab: ein Zauber ohne Flug (auch der Glutstrahl) mit den
## Runen und Schlüsselknoten (Element des Zaubers, außer eine Wechsel-Rune wechselt es), die
## Frostlanze mit einer eigenen Salve in der Waffe, sonst der Feuerball der Waffe.
static func _create_start_spell(weapon: FireballWeapon) -> ArenaSpell:
	var abilities := GameState.game_content.dungeon.abilities
	match GameState.get_start_ability_id():
		DungeonAbility.Id.CHAIN_LIGHTNING:
			return ChainLightningArenaSpell.create(
				abilities.chain_lightning, _create_boost(abilities.chain_lightning)
			)
		DungeonAbility.Id.PULSE:
			return PulseArenaSpell.create(abilities.pulse, _create_boost(abilities.pulse))
		DungeonAbility.Id.FROST_LANCE:
			var lance := abilities.frost_lance
			weapon.use_volley(
				FrostLanceArenaSpell.build_volley(weapon.get_volley(), lance, _create_boost(lance))
			)
			return FrostLanceArenaSpell.create(weapon.get_volley())
		DungeonAbility.Id.EMBER_BEAM:
			return EmberBeamArenaSpell.create(
				abilities.ember_beam, _create_boost(abilities.ember_beam)
			)
		DungeonAbility.Id.EMBER_SPIRITS:
			return EmberSpiritsArenaSpell.create(
				abilities.ember_spirits, _create_boost(abilities.ember_spirits)
			)
		DungeonAbility.Id.RUNE_MINE:
			return RuneMineArenaSpell.create(
				abilities.rune_mine, _create_boost(abilities.rune_mine)
			)
	return FireballArenaSpell.create(weapon.get_volley())


## Die Features der Runen und Schlüsselknoten für einen Zauber ohne Flug oder die Frostlanze, mit
## seinem Element.
static func _create_boost(ability: AbilityDef) -> BossFireballBoost:
	return BossFireballBoost.from_effects(
		GameState.get_boss_ability_effects(),
		GameState.get_upgrade_limits(),
		GameState.get_final_stats().area_of_effect.total,
		ability.traits.get_element()
	)


## Sitzt die Figur in einem Käfig (Bewegungsgrenze des Boss), höchstens auf dessen Rand.
func _clamp_to_cage(muzzle: Vector2) -> Vector2:
	var constraint := _boss.get_player_constraint() if _boss != null else null
	if constraint != null and constraint.contains(_player.get_hitbox().center):
		return constraint.clamp_point(muzzle)
	return muzzle


## Die Werte eines Wurfs: Stillstand (Tausch-Runen, Ruhepol) und Meisterschaften.
func _adapt_stats() -> SpellCombatStats:
	var stats := get_boost().trade_shape.apply_standstill(_stats, _is_standing)
	var area_rule := _rules.get_standstill_area()
	if area_rule != null:
		stats = stats.with_area_scale(area_rule.get_area_factor(_is_standing))
	return _triggers.adapt_stats(
		_casting.adapt_combat_stats(stats, get_boost().trade_shape.allows_crit())
	)


## Ein Frame des Glutstrahls (PRD Zauber, Auslöser, Runenwörter 4.2): Wurde `fire` seit dem letzten
## Frame gehalten und gibt es Ziele, brennt er von der Stabspitze zur Maus, sonst geht er aus
## (Loslassen setzt das Aufheizen zurück). Je begonnenem Wurf (jede volle Sekunde) zahlt Aderlass
## (reicht es nicht, geht er aus) und zählt der Wurf für die Meisterschaften. Der erste Takt eines
## Wurfs ist ein Treffer, die übrigen sind Effekt-Treffer mit vollem Lebensraub (Boss-Mechaniken je
## Treffer zählen ihn einmal je Sekunde). Solange er brennt, läuft die Figur langsamer.
func _channel_beam(delta_ms: float, targets: Array[CombatTarget]) -> void:
	var beam := _spell as EmberBeamArenaSpell
	if beam == null:
		return
	var is_held := _is_fire_held and not targets.is_empty()
	_is_fire_held = false
	var muzzle := _clamp_to_cage(_player.get_muzzle_position())
	if not is_held:
		beam.stop()
	else:
		var impacts := beam.channel(
			delta_ms, muzzle, _held_aim, targets, _adapt_stats(), _weapon.rng
		)
		for _cast in beam.take_started_casts():
			if not CorruptionCast.pay_cost(get_boost().corruption_shape, _vitals):
				beam.stop()
				impacts.clear()
				break
			_casting.count_cast()
			_triggers.on_cast(_player.position)
		for impact in impacts:
			var target_id := targets[impact.target_index].target_id
			if impact.is_repeat:
				effect_hit_registered.emit(impact.position, impact.damage_roll, 1.0, target_id)
			else:
				hit_registered.emit(impact.position, impact.damage_roll, target_id)
	_player.channel_speed_factor = beam.get_move_speed_factor()
	_beam_view.show_beam(muzzle, beam.get_beam_ends(), beam.get_heat_fraction())


## Ein Frame der Glutgeister (PRD Zauber, Auslöser, Runenwörter 4.3): Sie greifen von selbst an;
## wurde `fire` seit dem letzten Frame gehalten, folgen sie dem Befehl zum Ziel am Mauszeiger.
## Je Angriffstakt (ein Wurf) zahlt Aderlass (reicht es nicht, fällt der Angriff aus) und zählt
## der Wurf für die Meisterschaften. Jeder Stoß ist ein Treffer, Explosionen der Opferglut sind
## Effekt-Treffer.
func _lead_spirits(delta_ms: float, targets: Array[CombatTarget]) -> void:
	var spirits := _spell as EmberSpiritsArenaSpell
	if spirits == null or not _vitals.is_alive():
		return
	var is_commanded := _is_fire_held
	_is_fire_held = false
	var impacts := spirits.lead(
		delta_ms, _player.position, _held_aim, is_commanded, targets, _adapt_stats(), _weapon.rng
	)
	for _cast in spirits.take_started_casts():
		if not CorruptionCast.pay_cost(get_boost().corruption_shape, _vitals):
			impacts.clear()
			break
		_casting.count_cast()
		_triggers.on_cast(_player.position)
	for impact in impacts:
		var target_id := targets[impact.target_index].target_id
		if impact.is_repeat:
			effect_hit_registered.emit(impact.position, impact.damage_roll, 1.0, target_id)
		else:
			hit_registered.emit(impact.position, impact.damage_roll, target_id)
	_spirits_view.show_spirits(
		delta_ms,
		_player.position,
		spirits.get_pack(),
		spirits.take_strike_points(),
		spirits.take_burst_points()
	)


## Ein Frame der Runenmine (PRD Zauber, Auslöser, Runenwörter 4.4): Minen werden scharf und zünden
## bei Berührung durch Boss oder Diener oder von selbst. Der erste Einschlag eines Frames ist ein
## Treffer, die übrigen sind Effekt-Treffer (Boss-Mechaniken je Treffer zählen sie einmal).
func _tend_mines(delta_ms: float, targets: Array[CombatTarget]) -> void:
	var mines := _spell as RuneMineArenaSpell
	if mines == null:
		return
	_emit_impacts(mines.tend(delta_ms, targets), targets)
	_mines_view.show_mines(delta_ms, mines.get_mines(), mines.take_explosions())


## Meldet Einschläge: ein erneuter (`is_repeat`) als Effekt-Treffer mit vollem Lebensraub, sonst
## als Treffer.
func _emit_impacts(impacts: Array[SpellImpact], targets: Array[CombatTarget]) -> void:
	for impact in impacts:
		var target_id := targets[impact.target_index].target_id
		if impact.is_repeat:
			effect_hit_registered.emit(impact.position, impact.damage_roll, 1.0, target_id)
		else:
			hit_registered.emit(impact.position, impact.damage_roll, target_id)


## Die freigegebenen Würfe eines Zaubers ohne Flug treffen jetzt (`targets` leer: ins Leere). Jeder
## Einschlag ist ein Treffer; ein erneuter Einschlag des Kettenblitzes im selben Ziel zählt wie ein
## Effekt-Treffer (voller Lebensraub), damit Boss-Mechaniken je Treffer (Spiegelschild des
## Archivars) ihn nicht mehrfach zählen.
func _release_strikes(targets: Array[CombatTarget]) -> void:
	var instant := _spell as InstantArenaSpell
	if instant == null or _pending_strikes.is_empty():
		return
	var strikes := _pending_strikes
	_pending_strikes = []
	for strike in strikes:
		var impacts := instant.strike(
			strike.origin, strike.aim_point, targets, strike.stats, _weapon.rng
		)
		_show_strike(instant, strike, impacts)
		for link in impacts:
			var target_id := targets[link.target_index].target_id
			if link.is_repeat:
				effect_hit_registered.emit(link.position, link.damage_roll, 1.0, target_id)
			else:
				hit_registered.emit(link.position, link.damage_roll, target_id)


## Die Optik des Start-Zaubers (`null` beim Feuerball).
func get_fx() -> StartSpellFx:
	return _fx


## Zeigt einen Wurf, auch einen ohne Treffer (Blitz ins Leere, Welle ohne Ziel im Kreis).
func _show_strike(
	instant: InstantArenaSpell, strike: PendingStrike, impacts: Array[SpellImpact]
) -> void:
	if _fx == null:
		return
	var pulse := instant as PulseArenaSpell
	var radius := pulse.get_radius() if pulse != null else 0.0
	_fx.show_strike(
		strike.origin,
		strike.aim_point,
		impacts,
		radius,
		get_boost().element,
		get_boost().area_shape.pull_px
	)
