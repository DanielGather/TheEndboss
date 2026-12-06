# gdlint: disable=max-public-methods
class_name SoulShepherdState
extends RefCounted
## Der Seelenhirte als Entscheidung (PRD Boss3_Seelenhirte, Abschnitte 2 bis 4 und 7): Leben,
## Phase, Bewegung, Knochenspeer, Grabfeld, Seelenbrand und Animation. Er ist der Koordinator; jede
## Mechanik steht in ihrer eigenen Klasse (`BossMover`, `ArcaneOrbAbility`, `GraveFieldAbility`,
## `Soulburn`, `SoulShepherdAnimation`), hier läuft nur ihre Reihenfolge. Die Szene
## (`SoulShepherdBoss`) zeigt ihn. Zustand eines Echtzeit-Laufs.
##
## Etappe 2: Die Phasen wechseln direkt bei 70 % und 40 % (die Seelenernte dazwischen kommt in
## Etappe 4). Der Schaden der Mechaniken wächst beim Kampfstart mit dem Leben der Figur, das Leben
## der Ziele mit ihrem Schaden (`EncounterScaling`); das Leben des Bosses bleibt fest.
##
## Etappe 3: Die Opferseele (`SacrificeSoulAbility`). Solange ein Portal offen ist oder eine Seele
## lebt, steht der Boss. Kommt sie an, heilt er sich und bekommt einen Stapel Seelenhunger:
## kürzere Abklingzeiten seiner Angriffe (nicht des Takts der Seele) und schnellere Speere.
##
## Etappe 4: Die Seelenernte (`SoulHarvest`) bei 70 % und 40 %. Bis sie beginnt, bleibt das Leben
## auf der Schwelle stehen; die Kampfphase (1 bis 3, an ihr hängen alle Takte) springt erst weiter,
## wenn die Ernte vorbei ist. Ist die Ernte abgeschaltet, wechseln die Phasen direkt (Etappe 2).
##
## Etappe 5: Knochengefängnis (`BoneCageAbility`) und Schildträger (`ShieldBearerAbility`) ab
## Phase 2. Beide ruft der Boss nur im Kampf (nicht in Ernte und Erschöpfung) mit dem Clip `cast`.
## Beginnt eine Ernte, endet das Gefängnis ohne Einschlag; Schildträger bleiben. Solange die Figur
## gefangen ist, kommt kein Grabfeld; Warnungen, die den Käfig berühren, verschwinden beim
## Schließen.
##
## Etappe 6: Seelenflut (`SweepWallAbility` mit eigener Config) ab Phase 3 und einmal in Ernte II,
## sobald deren Zauber `flood_at_cast_fraction` erreicht; Seelen-Paar in Phase 3; Abstandsregel
## (`MechanicGap`) zwischen Gefängnis und Flut; Berserker (`Berserk`) nach `berserk_after_s`
## Kampfzeit. Er beginnt erst, wenn keine Ernte läuft; danach beginnt keine Ernte mehr. Im Berserker
## steht der Boss (Pose `CHANNEL`), wirft weiter Speere und Grabfelder, ruft aber nichts Neues.
## Als Koordinator hat die Klasse mehr als 20 öffentliche Abfragen (gdlint-Regel hier abgeschaltet).

## Was der Boss gerade tut (PRD Abschnitt 7).
enum Stance {
	## Er kämpft (wandert, greift an, ruft Seelen).
	FIGHTING,
	## Seelenernte: Teleport, Anker und Zauber.
	HARVESTING,
	## Nach dem letzten Anker: Er steht, greift nicht an und nimmt mehr Schaden.
	EXHAUSTED,
	## Zeitlimit: Er steht und zaubert tödlich; nichts unterbricht ihn.
	BERSERK,
}

## Entscheidet je Mechanik, ob ihr Treffer die Figur erreicht (nur die Balancing-Simulation setzt
## einen; `null` = jeder Treffer zählt, wie im Spiel). Er wirkt vor dem Seelenbrand.
var hit_filter: PlayerHitFilter = null

var _gameplay: SoulShepherdGameplayConfig
var _visual: SoulShepherdVisualConfig
var _hp: float
## Volles Leben: der Grundwert mal dem Faktor der Stufe.
var _max_hp: float
## Faktor der Stufe auf das Leben aller Ziele (PRD Balancing-Leiter 7).
var _target_hp_multiplier: float = 1.0
var _phase: BossPhase.Phase = BossPhase.Phase.ONE
var _mover: BossMoverState
## Die Speer-Configs mit dem skalierten Schaden, je Phase eine.
var _spear_configs: Array[WarlockArcaneOrbConfig] = []
var _spears: Array[ArcaneOrbAbility] = []
var _grave_field: GraveFieldAbility
var _souls: SacrificeSoulAbility
var _hunger_stacks: int = 0
var _soulburn: Soulburn
var _animation: SoulShepherdAnimation = SoulShepherdAnimation.new()
## Der Zähler der Ziel-Nummern (Seelen, Anker).
var _ids: TargetIds = TargetIds.new()
## Die laufende Seelenernte (`null`: keine).
var _harvest: SoulHarvest = null
## Wie viele Ernten schon begonnen haben (0 bis 2).
var _harvests_started: int = 0
## Leben der Anker und Seelenblitz, mit der Ausrüstung skaliert (stehen beim Kampfstart fest).
var _anchor_hp: float
var _bolt_config: WarlockArcaneOrbConfig
var _cage: BoneCageAbility
var _bearers: ShieldBearerAbility
## Die Seelenflut und ihre Config mit dem skalierten Schaden.
var _flood: SweepWallAbility
var _flood_config: WarlockSweepWallConfig
## Ist die Flut der Ernte II schon gekommen?
var _harvest_flood_done: bool = false
## Wartet eine gewünschte Flut (Debug-Taste)?
var _is_flood_requested: bool = false
var _gap: MechanicGap
var _berserk: Berserk


## Ein neuer Boss mit vollem Leben in Phase 1 auf dieser Position (Mitte des Körpers). `profile`
## ist die Figur beim Kampfstart; danach steht der Schaden der Mechaniken fest.
static func create(
	gameplay: SoulShepherdGameplayConfig,
	visual: SoulShepherdVisualConfig,
	start_position: Vector2,
	profile: PlayerCombatProfile,
	target_hp_multiplier: float = 1.0
) -> SoulShepherdState:
	var boss := SoulShepherdState.new()
	boss._gameplay = gameplay
	boss._visual = visual
	boss._target_hp_multiplier = target_hp_multiplier
	boss._max_hp = gameplay.max_hp * target_hp_multiplier
	boss._hp = boss._max_hp
	boss._mover = BossMoverState.create_at(start_position)
	for spear_config in gameplay.bone_spear:
		var scaled := spear_config.duplicate() as WarlockArcaneOrbConfig
		scaled.damage = boss._scale_damage(spear_config.damage, profile)
		boss._spear_configs.append(scaled)
		boss._spears.append(ArcaneOrbAbility.create(scaled))
	var grave_damage := boss._scale_damage(gameplay.grave_field.damage, profile)
	boss._grave_field = GraveFieldAbility.create(gameplay.grave_field, grave_damage)
	var soul_hp := boss._scale_target_hp(gameplay.sacrifice_soul.hp, profile)
	boss._souls = SacrificeSoulAbility.create(gameplay.sacrifice_soul, soul_hp, boss._ids)
	boss._soulburn = Soulburn.create(gameplay.scaling)
	var harvest := gameplay.soul_harvest
	boss._anchor_hp = boss._scale_target_hp(harvest.anchor_hp, profile)
	boss._bolt_config = harvest.anchor_bolt.duplicate() as WarlockArcaneOrbConfig
	boss._bolt_config.damage = boss._scale_damage(harvest.anchor_bolt.damage, profile)
	var cage := gameplay.bone_cage
	boss._cage = BoneCageAbility.create(
		cage,
		boss._scale_target_hp(cage.hp, profile),
		boss._scale_damage(cage.blast_damage, profile),
		boss._ids
	)
	var bearer_hp := boss._scale_target_hp(gameplay.shield_bearer.hp, profile)
	boss._bearers = ShieldBearerAbility.create(gameplay.shield_bearer, bearer_hp, boss._ids)
	boss._flood_config = gameplay.soul_flood.duplicate() as WarlockSweepWallConfig
	boss._flood_config.damage = boss._scale_damage(gameplay.soul_flood.damage, profile)
	boss._flood = SweepWallAbility.create(boss._flood_config)
	boss._gap = MechanicGap.create(gameplay.min_gap_between_big_mechanics_s)
	boss._berserk = Berserk.create(gameplay.berserk)
	return boss


func get_hp() -> float:
	return _hp


func get_max_hp() -> float:
	return _max_hp


## Das Leben als Bruchteil des vollen Lebens (0 bis 1).
func get_hp_fraction() -> float:
	return _hp / _max_hp


func is_defeated() -> bool:
	return _hp <= 0.0


## Wie viele Nebenziele (Opferseelen, Schildträger) in diesem Kampf getötet wurden, für den
## Feuerball-Talentbaum. Anker und Käfig sind keine Kreaturen und zählen nicht.
func get_killed_add_count() -> int:
	return _souls.get_killed_count() + _bearers.get_killed_count()


func get_phase() -> BossPhase.Phase:
	return _phase


## Die Mitte des Körpers (der Anker im Bild).
func get_position() -> Vector2:
	return _mover.position


func get_velocity() -> Vector2:
	return _mover.velocity


## Der Kollisionskreis (Feuerball und Kontakt).
func get_hitbox() -> CircleHitbox:
	return CircleHitbox.create(_mover.position, _gameplay.hitbox_radius)


## Wo der Knochenspeer die Hand verlässt (mit dem Blick gespiegelt).
func _get_muzzle_position() -> Vector2:
	return _mover.position + _visual.get_muzzle_offset(_animation.facing_right)


## Der Knochenspeer je Phase (nur lesen; den Takt führt `advance`).
func get_spears() -> Array[ArcaneOrbAbility]:
	return _spears.duplicate()


## Das Grabfeld (nur lesen).
func get_grave_field() -> GraveFieldAbility:
	return _grave_field


## Die Opferseelen (nur lesen; Schaden an ihnen über `take_damage_on`).
func get_souls() -> SacrificeSoulAbility:
	return _souls


## Das Knochengefängnis (nur lesen; Schaden am Käfig über `take_damage_on`).
func get_bone_cage() -> BoneCageAbility:
	return _cage


## Die Schildträger (nur lesen; Schaden an ihnen über `take_damage_on`).
func get_shield_bearers() -> ShieldBearerAbility:
	return _bearers


## Die Seelenflut (nur lesen; den Takt führt `advance`).
func get_soul_flood() -> SweepWallAbility:
	return _flood


## Der Berserker (nur lesen).
func get_berserk() -> Berserk:
	return _berserk


## Der Kreis, in dem die Figur bleiben muss (Knochengefängnis; `null`: frei).
func get_player_constraint() -> PlayerConstraint:
	return _cage.get_constraint()


## Die Kreise, die Kontaktschaden machen: der Boss (solange er ein Ziel ist) und die Schildträger.
## Ein besiegter Boss hat keine.
func get_contact_hitboxes() -> Array[CircleHitbox]:
	var hitboxes: Array[CircleHitbox] = []
	if is_defeated():
		return hitboxes
	if is_targetable():
		hitboxes.append(get_hitbox())
	hitboxes.append_array(_bearers.get_contact_hitboxes())
	return hitboxes


## Wie viele Stapel Seelenhunger der Boss hat.
func get_hunger_stacks() -> int:
	return _hunger_stacks


## Der Faktor des Seelenhungers auf die Abklingzeiten der Angriffe (1 ohne Stapel).
func get_cooldown_multiplier() -> float:
	return _gameplay.soul_hunger.get_cooldown_multiplier(_hunger_stacks)


## Was der Boss gerade tut.
func get_stance() -> Stance:
	if _berserk.is_active():
		return Stance.BERSERK
	if _harvest == null:
		return Stance.FIGHTING
	if _harvest.get_state() == SoulHarvest.State.EXHAUSTED:
		return Stance.EXHAUSTED
	return Stance.HARVESTING


## Die laufende Seelenernte (`null`: keine; nur lesen).
func get_harvest() -> SoulHarvest:
	return _harvest


## Ist der Boss ein Ziel und macht Kontaktschaden? Nicht, solange er für die Ernte verschwindet.
func is_targetable() -> bool:
	return _harvest == null or _harvest.is_boss_targetable()


## Ist der Boss immun (Seelenernte vom Auftauchen bis zum Abbruch des Zaubers)?
func is_immune() -> bool:
	return _harvest != null and _harvest.is_boss_immune()


## Alle Ziele des Feuerballs: der Boss (Nummer `boss_target_id`, solange er lebt und nicht
## verschwunden ist), die fliegenden Seelen, die lebenden Anker, der geschlossene Käfig und die
## Schildträger.
func get_targets(boss_target_id: int) -> Array[CombatTarget]:
	var targets: Array[CombatTarget] = []
	if not is_defeated() and is_targetable():
		targets.append(CombatTarget.create(boss_target_id, get_hitbox(), CombatTarget.Kind.BOSS))
	targets.append_array(_souls.get_targets())
	if _harvest != null:
		targets.append_array(_harvest.get_targets())
	targets.append_array(_cage.get_targets())
	targets.append_array(_bearers.get_targets())
	return targets


## Schaden an einem Ziel: die Nummer des Bosses trifft ihn, jede andere eine Seele, einen Anker,
## den Käfig oder einen Schildträger (die Nummern sind eindeutig).
func take_damage_on(target_id: int, amount: float, boss_target_id: int) -> void:
	if target_id == boss_target_id:
		take_damage(amount)
		return
	_souls.damage_soul(target_id, amount)
	if _harvest != null:
		_harvest.damage_anchor(target_id, amount)
	_cage.damage_cage(target_id, amount)
	_bearers.damage_bearer(target_id, amount)


## Das Leben eines Ziels aus `get_targets` (PRD Damage-Meter A2): der Boss, eine Seele, ein Anker,
## der Käfig oder ein Schildträger; 0, wenn es das Ziel nicht (mehr) gibt.
func get_target_life(target_id: int, boss_target_id: int) -> float:
	if target_id == boss_target_id:
		return _hp
	for soul in _souls.get_souls():
		if soul.id == target_id:
			return soul.hp
	if _harvest != null:
		for anchor in _harvest.get_anchors():
			if anchor.id == target_id and not anchor.is_destroyed:
				return anchor.hp
	var cage := _cage.get_cage()
	if cage != null and cage.id == target_id:
		return cage.hp
	for bearer in _bearers.get_bearers():
		if bearer.id == target_id:
			return bearer.hp
	return 0.0


## Heilt den Boss, höchstens bis zum vollen Leben. Ein besiegter Boss wird nicht geheilt.
func _heal(amount: float) -> void:
	if is_defeated():
		return
	_hp = minf(_max_hp, _hp + amount)


## Seelenkälte und Seelenbrand (nur lesen).
func get_soulburn() -> Soulburn:
	return _soulburn


## Zustand und Blick des Körpers (nur lesen; `consume_restart` holt die Szene ab).
func get_animation() -> SoulShepherdAnimation:
	return _animation


## Der Faktor auf Regeneration und Lebensraub der Figur in diesem Augenblick.
func get_player_healing_multiplier() -> float:
	return _soulburn.get_healing_multiplier()


## Schaden am Boss: Immun nimmt er keinen, erschöpft mehr. Das Leben sinkt höchstens bis zur
## Schwelle der nächsten Seelenernte (der Rest verfällt), sonst bis 0; der Boss reagiert.
func take_damage(amount: float) -> void:
	if is_immune():
		return
	_hp = maxf(_get_harvest_floor_hp(), _hp - amount * get_damage_taken_multiplier())
	_animation.trigger_hurt(_visual.hurt_cooldown_ms)


## Mit welchem Faktor ein Treffer den Boss gerade trifft: erschöpft mehr, sonst 1.
func get_damage_taken_multiplier() -> float:
	if get_stance() == Stance.EXHAUSTED:
		return _gameplay.soul_harvest.exhausted_damage_taken_multiplier
	return 1.0


## Debug-Taste „Seelenernte jetzt“: Das Leben sinkt auf die Schwelle der nächsten Ernte (ohne Ernte:
## die der nächsten Phase); sie beginnt im nächsten Schritt wie nach einem Treffer. In Phase 3 und
## während einer Ernte geschieht nichts.
func force_next_harvest() -> void:
	var index := _harvests_started if _gameplay.soul_harvest.enabled else int(_phase) - 1
	if _harvest != null or index >= 2:
		return
	var ratios: Array[float] = [_gameplay.harvest_one_hp_ratio, _gameplay.harvest_two_hp_ratio]
	_hp = minf(_hp, ratios[index] * _max_hp)


## Debug-Taste „Seelenflut jetzt“: Eine Flut kommt unabhängig von Abklingzeit und Phase, sobald der
## Boss ruft und die Abstandsregel sie zulässt (der Wunsch bleibt bis dahin). Abgeschaltet nie.
func request_flood() -> void:
	_is_flood_requested = _flood_config.enabled


## Debug-Taste „Phase 3 jetzt“: sofort Phase 3 ohne Ernte. Eine laufende Ernte endet, es kommt keine
## mehr; das Leben sinkt höchstens auf die Schwelle der Ernte II.
func force_phase_three() -> void:
	if _harvest != null:
		_harvest = null
		_animation.clear_harvest_pose()
	_harvests_started = 2
	_hp = minf(_hp, _gameplay.harvest_two_hp_ratio * _max_hp)
	if _phase != BossPhase.Phase.THREE:
		_enter_phase(BossPhase.Phase.THREE)


## Ein Frame des Bosses. Reihenfolge: Abstandsregel, Seelenernte (beginnt sie, lösen sich die
## Seelen auf und enden Gefängnis und Flut), Berserker, Opferseelen (ein neues Portal lässt den
## Boss sofort stehen), Bewegung, Phase, Uhr der Animation, Angriffe (sie starten auf der Position
## nach der Bewegung; das Gefängnis vor dem Grabfeld, damit es beim Schließen schon pausiert, und
## vor der Flut), Schildträger, Seelenbrand, zuletzt der Blick. Gibt den Schaden an der Figur
## zurück; ihn wendet der Aufrufer an.
func advance(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	_gap.advance(delta_ms)
	var damage := PlayerHitFilter.apply(
		hit_filter,
		CombatMechanic.Kind.ANCHOR_BOLT,
		_advance_harvest(delta_ms, player, arena_size, rng)
	)
	damage += _advance_berserk(delta_ms)
	if _harvest == null:
		var arrivals := _souls.advance(
			delta_ms, _mover.position, arena_size, _phase, rng, _may_summon()
		)
		for arrival in arrivals:
			_feed_on_soul()
	_move(delta_ms, player, arena_size, rng)
	if not _gameplay.soul_harvest.enabled:
		_advance_phase()
	_animation.advance(
		delta_ms,
		SoulShepherdAnimation.is_moving(_mover.velocity, _visual.stationary_speed_threshold),
		_visual.get_throw_duration_ms(),
		_visual.get_hurt_duration_ms()
	)
	damage += PlayerHitFilter.apply(
		hit_filter, CombatMechanic.Kind.BONE_SPEAR, _advance_spears(delta_ms, player, arena_size)
	)
	damage += PlayerHitFilter.apply(
		hit_filter, CombatMechanic.Kind.BONE_CAGE, _advance_cage(delta_ms, player)
	)
	damage += PlayerHitFilter.apply(
		hit_filter,
		CombatMechanic.Kind.SOUL_FLOOD,
		_advance_flood(delta_ms, player, arena_size, rng)
	)
	damage += PlayerHitFilter.apply(
		hit_filter,
		CombatMechanic.Kind.GRAVE_FIELD,
		_grave_field.advance(delta_ms, player, _phase, get_cooldown_multiplier(), _get_grave_pace())
	)
	_bearers.advance(delta_ms, _mover.position, player, arena_size, _phase, _may_summon(), rng)
	if _bearers.consume_spawned():
		_animation.trigger_cast(_visual.get_cast_duration_ms())
	_soulburn.tick(delta_ms)
	if damage > 0.0:
		_soulburn.register_hit()
	_animation.resolve_facing(
		_mover.position, player.center, _mover.velocity.x, _visual.stationary_speed_threshold
	)
	return damage


## Alle Speere fliegen; werfen darf nur der der aktuellen Phase. Der Wurf lässt den Boss werfen.
func _advance_spears(delta_ms: float, player: CircleHitbox, arena_size: Vector2) -> float:
	var damage := 0.0
	for index in _spears.size():
		var tick := _spears[index].advance(
			delta_ms,
			_get_muzzle_position(),
			player,
			arena_size,
			get_cooldown_multiplier(),
			_visual.get_throw_release_delay_ms(),
			_can_attack(),
			_spear_configs[index].is_available_in(_phase, false)
		)
		if tick.did_cast:
			_animation.trigger_throw()
		damage += tick.damage_to_player
	return damage


## Das Knochengefängnis: Ein neuer Zauber lässt den Boss zaubern; schließt sich der Käfig,
## verschwinden die Warnungen der Grabfelder, die ihn berühren.
func _advance_cage(delta_ms: float, player: CircleHitbox) -> float:
	var damage := _cage.advance(
		delta_ms, player, _phase, get_cooldown_multiplier(), _may_summon(), _gap.allows_start()
	)
	if _cage.consume_cast_started():
		_gap.register_start()
		_animation.trigger_cast(_visual.get_cast_duration_ms())
	if _cage.consume_closed():
		_grave_field.remove_warnings_touching(_cage.get_cage().center, _gameplay.bone_cage.radius)
	return damage


## Die Seelenflut: im Takt ab Phase 3, wenn die Abstandsregel es zulässt, und einmal in Ernte II.
## Ein Start lässt den Boss zaubern.
func _advance_flood(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	var is_harvest_flood := _is_harvest_flood_due()
	if is_harvest_flood:
		_harvest_flood_done = true
		_flood.request_cast()
	if _is_flood_requested:
		_flood.request_cast()
	var tick := _flood.advance(
		delta_ms,
		player,
		arena_size,
		get_cooldown_multiplier(),
		1.0,
		is_harvest_flood or (_may_summon() and _gap.allows_start()),
		_flood_config.is_available_in(_phase, false),
		rng
	)
	if tick.did_cast:
		_is_flood_requested = false
		_gap.register_start()
		_animation.trigger_cast(_visual.get_cast_duration_ms())
	return tick.damage_to_player


## Kommt jetzt die Flut der Ernte II? Einmal, sobald ihr Zauber den Anteil erreicht hat.
func _is_harvest_flood_due() -> bool:
	var config := _gameplay.soul_harvest
	if _harvest_flood_done or not config.flood_in_second_harvest or not _flood_config.enabled:
		return false
	if _harvest == null or _harvests_started < 2:
		return false
	if _harvest.get_state() != SoulHarvest.State.CHANNELING:
		return false
	return _harvest.get_cast_progress() >= config.flood_at_cast_fraction


## Der Berserker beginnt, sobald seine Zeit um ist und keine Ernte läuft; dann hält der Boss die
## Sense. Gibt den Schaden an der Figur zurück (tödlich, wenn der Zauber fertig ist).
func _advance_berserk(delta_ms: float) -> float:
	var damage := _berserk.advance(delta_ms, _harvest == null)
	if _berserk.is_active():
		_animation.set_harvest_pose(SoulShepherdAnimation.State.CHANNEL)
	return damage


## Ruft oder zaubert der Boss Gefängnis, Schildträger, Flut und Seelen? Nur im Kampf (nicht in
## Ernte, Erschöpfung und Berserker).
func _may_summon() -> bool:
	return get_stance() == Stance.FIGHTING


## Die Seelenernte: Sie beginnt, wenn das Leben ihre Schwelle erreicht hat; der Boss kommt mit dem
## Auftauchen in die Mitte; ist sie vorbei, beginnt die nächste Kampfphase. Gibt den Schaden der
## Ernte an der Figur zurück (Seelenblitze, tödlicher Zauber).
func _advance_harvest(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> float:
	if _harvest == null and _is_harvest_due():
		_begin_harvest(arena_size, rng)
	if _harvest == null:
		return 0.0
	var damage := _harvest.advance(delta_ms, player, arena_size)
	if _harvest.consume_arrival():
		_mover = BossMoverState.create_at(_harvest.get_center())
	match _harvest.get_state():
		SoulHarvest.State.TELEPORT_OUT, SoulHarvest.State.MARKER:
			_animation.set_harvest_pose(SoulShepherdAnimation.State.TELEPORT_OUT)
		SoulHarvest.State.TELEPORT_IN:
			_animation.set_harvest_pose(SoulShepherdAnimation.State.TELEPORT_IN)
		SoulHarvest.State.CHANNELING:
			_animation.set_harvest_pose(SoulShepherdAnimation.State.CHANNEL)
		SoulHarvest.State.EXHAUSTED:
			_animation.set_harvest_pose(SoulShepherdAnimation.State.EXHAUSTED)
		SoulHarvest.State.DONE:
			_end_harvest()
	return damage


func _is_harvest_due() -> bool:
	if not _gameplay.soul_harvest.enabled or _harvests_started >= 2 or _berserk.is_active():
		return false
	return _hp <= _get_harvest_floor_hp()


## Opferseelen lösen sich auf, Gefängnis und Flut enden ohne Schaden, die Ernte beginnt; das
## Grabfeld kommt ab jetzt im Takt der Ernte.
func _begin_harvest(arena_size: Vector2, rng: RandomNumberGenerator) -> void:
	_souls.dissolve_all()
	_cage.cancel()
	_flood.cancel()
	_harvest = SoulHarvest.create(
		_gameplay.soul_harvest,
		_harvests_started,
		_anchor_hp,
		_bolt_config,
		arena_size / 2.0,
		_ids,
		rng
	)
	_harvests_started += 1
	_grave_field.shorten_wait_to(
		_gameplay.grave_field.cooldown_s_in_harvest * 1000.0 * get_cooldown_multiplier()
	)


## Die Ernte ist vorbei: die nächste Kampfphase; ihr Speer beginnt mit voller Abklingzeit.
func _end_harvest() -> void:
	_harvest = null
	_animation.clear_harvest_pose()
	_enter_phase(BossPhase.Phase.TWO if _harvests_started == 1 else BossPhase.Phase.THREE)


## Das Leben, unter das es vor der nächsten Ernte nicht sinkt (0, wenn keine mehr kommt).
func _get_harvest_floor_hp() -> float:
	var harvest := _gameplay.soul_harvest
	if not harvest.enabled or _harvests_started >= 2:
		return 0.0
	var ratios: Array[float] = [_gameplay.harvest_one_hp_ratio, _gameplay.harvest_two_hp_ratio]
	return ratios[_harvests_started] * _max_hp


## Greift der Boss gerade an? Nicht beim Teleport und nicht erschöpft (PRD 3.1).
func _can_attack() -> bool:
	if _harvest == null:
		return true
	return _harvest.get_state() == SoulHarvest.State.CHANNELING


func _get_grave_pace() -> GraveFieldAbility.Pace:
	if _gameplay.grave_field.pauses_while_player_caged and _cage.is_player_caged():
		return GraveFieldAbility.Pace.PAUSED
	match get_stance():
		Stance.HARVESTING:
			return GraveFieldAbility.Pace.HARVEST
		Stance.EXHAUSTED:
			return GraveFieldAbility.Pace.PAUSED
	return GraveFieldAbility.Pace.PHASE


## Die Bewegung: Während Ernte und Berserker und solange ein Portal offen ist oder eine Seele lebt,
## steht der Boss („er ruft sie“).
func _move(
	delta_ms: float, player: CircleHitbox, arena_size: Vector2, rng: RandomNumberGenerator
) -> void:
	var is_calling := _gameplay.stops_while_soul_alive and _souls.has_soul()
	if _harvest != null or _berserk.is_active() or is_calling:
		_mover = BossMoverState.create_at(_mover.position)
		return
	_mover = BossMover.tick(
		_mover,
		delta_ms,
		arena_size,
		_gameplay.hitbox_radius,
		player,
		_gameplay.movement,
		1.0,
		false,
		rng
	)


## Eine Seele ist angekommen: Der Boss heilt `heal_percent_of_max_hp` und bekommt einen Stapel
## Seelenhunger (höchstens `max_stacks`); seine Speere werden schneller.
func _feed_on_soul() -> void:
	_heal(_gameplay.sacrifice_soul.heal_percent_of_max_hp / 100.0 * _max_hp)
	var hunger := _gameplay.soul_hunger
	if not hunger.enabled or _hunger_stacks >= hunger.max_stacks:
		return
	_hunger_stacks += 1
	var speed_multiplier := hunger.get_spear_speed_multiplier(_hunger_stacks)
	for index in _spear_configs.size():
		_spear_configs[index].speed_px_per_sec = (
			_gameplay.bone_spear[index].speed_px_per_sec * speed_multiplier
		)


## Wechselt die Phase, wenn das Leben ihre Schwelle erreicht (einseitig). Der Speer der neuen Phase
## beginnt mit seiner vollen Abklingzeit.
func _advance_phase() -> void:
	var phase_for_hp := BossPhase.advance(
		_phase, get_hp_fraction(), _gameplay.get_phase_thresholds()
	)
	if phase_for_hp != _phase:
		_enter_phase(phase_for_hp)


func _enter_phase(phase: BossPhase.Phase) -> void:
	_phase = phase
	var index := _phase - 1
	if index < _spears.size():
		_spears[index] = ArcaneOrbAbility.create(_spear_configs[index])


## Das Leben eines Ziels mit der Ausrüstung der Figur (aus: der Grundwert), mal dem Faktor der
## Stufe (PRD Balancing-Leiter 7).
func _scale_target_hp(base_hp: float, profile: PlayerCombatProfile) -> float:
	var tier_hp := base_hp * _target_hp_multiplier
	if not _gameplay.scaling.enabled:
		return tier_hp
	return EncounterScaling.scale_target_hp(
		tier_hp, profile, _gameplay.scaling.target_hp_scaling_share
	)


## Der Schaden einer Mechanik mit der Ausrüstung der Figur (aus: der Grundwert).
func _scale_damage(base_damage: float, profile: PlayerCombatProfile) -> float:
	if not _gameplay.scaling.enabled:
		return base_damage
	return EncounterScaling.scale_damage(
		base_damage, profile, _gameplay.scaling.damage_scaling_share
	)
