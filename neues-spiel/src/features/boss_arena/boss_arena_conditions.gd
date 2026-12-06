class_name BossArenaConditions
extends RefCounted
## Brand, Schock und Frostleiste im Boss-Kampf (PRD Elemente und Zustände 6.6), aus `BossArena`
## ausgelagert, damit die Arena nicht wächst. Entscheiden tut `BossConditions`; hier steht, was die
## Arena dafür weiß: das Element der Treffer (der Feuerball nach `BossFireballBoost`, Kunstwerke
## immer Feuer), die Zustandsstärke aus den Endwerten (Regel 9, beim Kampfstart), das volle Leben
## der Ziele und welche Ziele es noch gibt. Dazu die schlichte Frostleiste unter der Lebensleiste
## des Bosses (oder unter dem Übungsziel); die richtige Optik kommt mit Etappe 7.
##
## Nur der Boss selbst (und das Übungsziel) hat eine Frostleiste: Von Dienern, Ankern, Käfig und
## Kette kennt die Arena kein volles Leben. Brand und Schock wirken an allen Zielen, die Schaden
## nehmen.
##
## Optik (Etappe 7): Der Körper des Bosses zeigt seine Zustände mit dem Shader der Zustände
## (`ConditionLookMaterial`, größeres Muster); die Schadenszahlen haben die Farbe des Elements, ein
## Krit auf den geschockten Boss ist größer, Brand-Takte erscheinen je Ziel zusammengefasst.
##
## Etappe 7a: Höhepunkte aus dem Pool (`ElementHighlightPool`, in der Ebene der Zahlen): Ein Krit
## auf das geschockte Ziel holt einen Blitzeinschlag, ein Treffer auf den spröden Boss schlägt
## kleine Eissplitter heraus, und wenn „spröde“ endet, springt das Eis ab (Zerspringen). Beginnt ein
## Zustand am Boss, klingt sein Ton (`ConditionCues`).
##
## Zusatzboni verderbter Runen (PRD Barriere/Schwarzglut/Verderben 6.4, `BossFireballBoost.
## corruption_shape`), nur an Treffern des Zaubers, nicht an Kunstwerken: Im Boss-Kampf zählt jedes
## Ziel als Boss (Großwildjäger mehr Schaden, kein Gnadenstoß). Erstschlag und der Zuschlag des
## Gnadenstoßes brauchen das Leben des Ziels, das nur der Boss selbst (und das Übungsziel) zeigt.
## Elementgeprägt kommt auf den Treffer (hier hat Schaden kein Element) und legt den Zustand des
## fremden Elements auf; Nachbrenner verlängert alle Zustände des Zaubers. Jeder Krit löst
## Schildfunke und Blutquell aus (Heilung mal der Heilungsminderung von Boss und Stufe).
##
## Regeln der Figur (PRD Berufungen und Passivbaum 4.2–4.4, `ArenaRuleEffects`, ab `attach_player`):
## mehr Schaden nach Leben und Ziel auf jeden Treffer, stärkere Zustände, Sturmfront, Feuertod,
## Donnerschlag und die Kernregeln des Frostwebers; deren Schaden kommt mit den Brand-Takten zurück.
##
## Frostlanze (PRD Zauber, Auslöser, Runenwörter 4.1, aus `BossFireballBoost`): Ihre Treffer füllen
## die Frostleiste mehrfach. Trifft sie direkt (`note_direct_hit`, der `hit_registered` des
## Zaubernden) ein Ziel, das schon vor dem Treffer spröde war, zerspringt Eis: Die Scherben
## (`FrostShatter`) kommen im nächsten Bild mit den Brand-Takten zurück, mit dem Faktor von Spröde,
## und schlagen Eissplitter heraus.

## Kein Ziel (für den direkten Treffer, der noch auf seine Meldung wartet).
const NO_TARGET: int = -1000000

var _conditions: BossConditions = BossConditions.create(null)
var _config: StatusEffectConfig = null
var _boss: BossCharacter = null
var _practice_target: PracticeTarget = null
var _fireball_element: Element.Kind = Element.Kind.FIRE
var _fireball_status_bonus: float = 0.0
## Die Zusatzboni verderbter Runen des Zaubers und Schildfunke/Blutquell dieses Kampfs.
var _corruption: CorruptionShape = CorruptionShape.new()
var _rewards: CorruptionRewards = CorruptionRewards.new()
## Die Regeln der Figur in diesem Kampf (leer bis `attach_player`).
var _rule_effects: ArenaRuleEffects = null
## Die Figur (für Meisterschaften, die Ziele in ihrer Nähe zählen); `null` = keine.
var _player: Node2D = null
## Zustandsstärke der Figur beim Kampfstart (0,5 = +50 %).
var _status_power: float = 0.0
var _frost_bar: FrostGaugeBar = null
## Maße und Farben der Frostleiste (am Boss so breit wie seine Lebensleiste), dieselben mit der
## Farbe von Spröde.
var _frost_bar_config: HealthBarConfig = null
var _brittle_bar_config: HealthBarConfig = null
## Material der Zustände am Körper des Bosses und sein Sprite (`null` = keine Optik).
var _boss_material: ShaderMaterial = null
var _body_sprite: CanvasItem = null
## Kampfzeit für das Sammeln der Brand-Zahlen, die gesammelten Takte und wohin sie kommen.
var _clock_ms: float = 0.0
var _tick_numbers: TickNumberBatcher = null
var _number_scene: PackedScene = null
var _number_layer: Node = null
## Element und Schock-Krit des Treffers, dessen Zahl als Nächstes erscheint (`boost_hit`).
var _number_element: Element.Kind = Element.Kind.FIRE
var _is_shock_crit: bool = false
## War das Ziel des Treffers, dessen Zahl als Nächstes erscheint, spröde?
var _is_brittle_hit: bool = false
var _elements: ElementConfig = null
var _highlights: ElementHighlightPool = null
## Die Zustände des Bosses im letzten Bild (für Töne und das Zerspringen).
var _boss_snapshot: ConditionSnapshot = null
## Frostlanze: Faktor auf die Frostleiste, Anteil und Umkreis des Zersplitterns (0 = keins).
var _chill_factor: float = 1.0
var _shatter_share: float = 0.0
var _shatter_radius_px: float = 0.0
## Das Ziel des letzten Treffers des Zaubers, sein Schaden (nach den Angriffs-Regeln der Figur, vor
## Spröde) und ob es davor spröde war, bis seine Meldung als direkter Treffer kommt
## (`note_direct_hit`).
var _last_hit_id: int = NO_TARGET
var _last_hit_damage: float = 0.0
var _was_last_hit_brittle: bool = false
## Zersplittern, das im nächsten Bild trifft: am Ziel `target_id` mit `damage` je Scherbe.
var _pending_shatters: Array[BossConditions.BurnTick] = []
## Das Bild des Zersplitterns (PRD Zauber, Auslöser, Runenwörter 4.10), in der Ebene der Zahlen.
var _shatter_fx: FrostShatterFx = null
## Ist der Zauber ein Begleiter-Zauber (Tag Begleiter, die Glutgeister)? Dann zählen seine Treffer
## für Herdenführer als Treffer der Begleiter (PRD Zauber, Auslöser, Runenwörter 4.9).
var _is_companion_spell: bool = false
## Der gebundene Zauber (PRD Zauber, Auslöser, Runenwörter 5.2): die Features des Start-Zaubers und
## seine, und ob jeder ein Begleiter-Zauber ist (`null`: kein gebundener). Solange
## `use_bound_spell(true)` gilt, rechnen Treffer mit seinen.
var _main_boost: BossFireballBoost = null
var _is_main_companion: bool = false
var _bound_boost: BossFireballBoost = null
var _is_bound_companion: bool = false


## `config` leer: kein Zustand. `boost` gibt Element und Zuschlag des Feuerballs, `boss` oder
## `practice_target` (eines davon, sonst keins) die Ziele, `elements` das Aussehen der Zustände.
static func create(
	config: StatusEffectConfig,
	boost: BossFireballBoost,
	status_power: float,
	boss: BossCharacter,
	practice_target: PracticeTarget,
	elements: ElementConfig = null
) -> BossArenaConditions:
	var arena_conditions := BossArenaConditions.new()
	arena_conditions._conditions = BossConditions.create(config)
	arena_conditions._rule_effects = ArenaRuleEffects.create(arena_conditions._conditions)
	arena_conditions._config = config
	arena_conditions._main_boost = boost
	arena_conditions._use_boost(boost)
	arena_conditions._status_power = status_power
	arena_conditions._shatter_radius_px = boost.shatter_radius_px
	arena_conditions._boss = boss
	arena_conditions._practice_target = practice_target
	arena_conditions._install_frost_bar()
	arena_conditions._boss_material = ConditionLookMaterial.build(elements, true)
	arena_conditions._elements = elements
	if boss != null:
		arena_conditions._body_sprite = boss.get_body_sprite()
	return arena_conditions


## Für die Arena: die Config aus dem Dungeon-Inhalt (`status_effects`), die Zustandsstärke aus den
## Endwerten, die Features des Zaubers von `caster`; seine direkten Treffer melden sich hier.
static func for_arena(
	caster: PlayerSpellcaster, boss: BossCharacter, practice_target: PracticeTarget
) -> BossArenaConditions:
	var boost := caster.get_boost()
	var content := GameState.game_content
	var config: StatusEffectConfig = null
	var elements: ElementConfig = null
	var spell_tags := 0
	if content != null and content.dungeon != null:
		config = content.dungeon.status_effects
		elements = content.element_config
		spell_tags = content.dungeon.abilities.get_ability_tags().get(caster.get_ability_id(), 0)
	var status_power := GameState.get_final_stats().status_power.total
	var arena_conditions := create(config, boost, status_power, boss, practice_target, elements)
	arena_conditions._is_companion_spell = (spell_tags & AbilityTag.Tag.COMPANION) != 0
	arena_conditions._is_main_companion = arena_conditions._is_companion_spell
	caster.hit_registered.connect(arena_conditions.note_direct_hit)
	if caster.get_bound() != null:
		caster.get_bound().attach_conditions(arena_conditions)
	return arena_conditions


## Der gebundene Zauber des Stabs: seine Features (Element, Zuschlag, Frostlanze) und ob er ein
## Begleiter-Zauber ist. Den Umkreis des Zersplitterns hat nur eine Frostlanze; er gilt für beide.
func set_bound_spell(boost: BossFireballBoost, is_companion: bool) -> void:
	_bound_boost = boost
	_is_bound_companion = is_companion
	_shatter_radius_px = maxf(_shatter_radius_px, boost.shatter_radius_px)


## Ab jetzt gemeldete Treffer gehören dem gebundenen Zauber (`is_bound`) oder wieder dem
## Start-Zauber: Element, Zuschlag, Zusatzboni, Frostlanze und Begleiter wechseln mit.
func use_bound_spell(is_bound: bool) -> void:
	var boost := _bound_boost if is_bound else _main_boost
	if boost == null:
		return
	_use_boost(boost)
	_is_companion_spell = _is_bound_companion if is_bound else _is_main_companion


## Element, Zuschlag, Zusatzboni und Frostlanze der Treffer aus diesen Features.
func _use_boost(boost: BossFireballBoost) -> void:
	_fireball_element = boost.element
	_fireball_status_bonus = boost.status_power_bonus
	_corruption = boost.corruption_shape
	_chill_factor = boost.chill_factor
	_shatter_share = boost.shatter_share


## Ab jetzt gelten das Leben und die Regeln dieser Figur (`ArenaRuleEffects`); `player` ist die
## Figur in der Arena (`null` = keine).
func attach_player(vitals: PlayerVitals, player: Node2D = null) -> void:
	_rule_effects.attach_player(vitals)
	_player = player


## Der Wurf eines Treffers mit Schock (Krit auf das geschockte Ziel), Spröde, den Regeln der Figur
## und den Zusatzboni des Zaubers; der eigene Faktor des Ziels kommt danach dazu (der Boss wendet
## ihn selbst an). Merkt sich Element (Kunstwerke Feuer) und Schock-Krit für die Zahl dieses
## Treffers (`show_number`).
func boost_hit(target_id: int, damage_roll: DamageRoll, is_artwork: bool = false) -> DamageRoll:
	_number_element = Element.Kind.FIRE if is_artwork else _fireball_element
	var target := _conditions.get_target(target_id)
	_is_shock_crit = (
		target != null and target.shock.get_crit_damage_factor(damage_roll.is_crit) > 1.0
	)
	_is_brittle_hit = target != null and target.frost.is_brittle()
	var factor := (
		_conditions.get_hit_factor(target_id, damage_roll.is_crit)
		* _rule_effects.get_damage_factor(
			target_id,
			_number_element,
			_clock_ms,
			damage_roll.is_crit,
			_is_companion_spell and not is_artwork
		)
	)
	if not is_artwork:
		factor *= _get_corruption_factor(target_id)
	if factor == 1.0:
		return damage_roll
	var boosted := DamageRoll.create(damage_roll.damage * factor, damage_roll.is_crit)
	boosted.meter_source = damage_roll.meter_source
	return boosted


## Nach dem Schaden: Der Treffer legt den Zustand seines Elements auf das Ziel (der Schaden des
## Wurfs `roll` vor Schock, Spröde und dem Faktor des Ziels). Kunstwerke sind immer Feuer und haben
## weder den Zuschlag der Wechsel-Rune noch Zusatzboni. Ein Treffer des Zaubers legt dazu die
## Zustände von Elementgeprägt auf, alle so lang wie der Nachbrenner sagt; ein Krit löst Schildfunke
## und Blutquell an `vitals` aus (`null` = keine Figur).
func register_hit(
	target_id: int, roll: DamageRoll, is_artwork: bool, vitals: PlayerVitals = null
) -> void:
	var max_hp := _get_max_hp(target_id)
	var extra_power := _rule_effects.get_extra_status_power(target_id, roll.is_crit)
	var source := roll.meter_source
	if is_artwork:
		var artwork_power := _status_power + extra_power
		_conditions.apply(
			target_id, Element.Kind.FIRE, artwork_power, roll.damage, max_hp, 1.0, 1.0, 0.0, source
		)
		var fire: Array[Element.Kind] = [Element.Kind.FIRE]
		_rule_effects.on_hit(target_id, roll.damage, fire, artwork_power, _clock_ms, source)
		return
	var power := _status_power + _fireball_status_bonus + extra_power
	var duration := _corruption.condition_duration_factor
	_conditions.apply(
		target_id,
		_fireball_element,
		power,
		roll.damage,
		max_hp,
		duration,
		_chill_factor,
		roll.chill_fill,
		source
	)
	_last_hit_id = target_id
	_last_hit_damage = roll.damage
	_was_last_hit_brittle = _is_brittle_hit
	var foreign := _corruption.get_foreign_imprints(_fireball_element)
	var elements: Array[Element.Kind] = [_fireball_element]
	for element: Element.Kind in foreign:
		elements.append(element)
		_conditions.apply(
			target_id,
			element,
			power,
			roll.damage * foreign[element],
			max_hp,
			duration,
			1.0,
			0.0,
			source
		)
	_rule_effects.on_hit(target_id, roll.damage, elements, power, _clock_ms, source)
	if (
		roll.is_crit
		and not roll.is_minor_tick
		and vitals != null
		and _corruption.has_kill_rewards()
	):
		_rewards.trigger(_corruption, _clock_ms)
		_rewards.pay_out(vitals, _get_healing_multiplier())


## Ein direkter Treffer des Zaubers ist gemeldet (nach `register_hit` desselben Treffers): Trifft
## die Frostlanze ein Ziel, das davor spröde war, zerspringt Eis um es (Anteil des Schadens, den
## `register_hit` bekam). Effekt-Treffer (Explosion, Zwilling) melden sich nicht.
func note_direct_hit(_at: Vector2, roll: DamageRoll, target_id: int) -> void:
	if target_id != _last_hit_id:
		return
	_last_hit_id = NO_TARGET
	if not _was_last_hit_brittle or _shatter_share <= 0.0:
		return
	var shatter := BossConditions.BurnTick.new()
	shatter.target_id = target_id
	shatter.damage = _last_hit_damage * _shatter_share
	shatter.meter_source = DamageMeterSource.part_of(
		roll.meter_source, DamageMeterSource.PART_SHATTER
	)
	_pending_shatters.append(shatter)


## Ein Frame des laufenden Kampfs: Zustände laufen, die fälligen Brand-Takte an Zielen, die es noch
## gibt und die gerade nicht abwehren (`deflect_hit`, z. B. immun), kommen zurück (Stelle: oben am
## Ziel), mit ihnen Explosionen (Feuertod) und Blitzschläge (Donnerschlag). Zustände verschwundener
## Ziele fallen weg; die des Bosses bleiben, auch wenn er gerade nicht zu treffen ist (dann brennt
## er ohne Schaden weiter). `ground_ticks` (der liegende Boden der Rune Verweilen) kommen mit dem
## Faktor von Spröde dazu und laufen danach wie Brand-Takte: kein Treffer, kein Zustand.
func advance(
	delta_ms: float, targets: Array[CombatTarget], ground_ticks: Array[BossConditions.BurnTick] = []
) -> Array[BossConditions.BurnTick]:
	var kept_ids: Array[int] = [BossCharacter.BOSS_TARGET_ID]
	var tops: Dictionary[int, Vector2] = {}
	for target in targets:
		kept_ids.append(target.target_id)
		tops[target.target_id] = target.hitbox.center - Vector2(0.0, target.hitbox.radius)
		if target.target_id == BossCharacter.BOSS_TARGET_ID:
			_show_boss_changes(target.hitbox.center)
	_rule_effects.note_targets(targets, _status_power)
	if _player != null and is_instance_valid(_player):
		_rule_effects.note_player_position(_player.position)
	_conditions.forget_all_except(kept_ids)
	var due: Array[BossConditions.BurnTick] = []
	var all_ticks := _conditions.advance(delta_ms)
	all_ticks.append_array(_rule_effects.take_ticks())
	all_ticks.append_array(_take_shatter_ticks(targets, tops))
	# Eine Meldung kommt im selben Bild wie ihr Treffer; was bis jetzt nicht kam, war keiner.
	_last_hit_id = NO_TARGET
	_show_rule_highlights()
	for ground_tick in ground_ticks:
		ground_tick.damage *= _conditions.get_hit_factor(ground_tick.target_id, false)
		all_ticks.append(ground_tick)
	for tick in all_ticks:
		if not tops.has(tick.target_id):
			continue
		tick.position = tops[tick.target_id]
		if _boss != null and _boss.deflect_hit(tick.target_id, tick.position) != "":
			continue
		due.append(tick)
	_update_frost_bar()
	_update_body_look()
	_clock_ms += delta_ms
	_flush_tick_numbers()
	return due


## Die Zahl am Ziel in `layer` (Szene `scene`): ein Treffer in der Farbe seines Elements (als Krit
## auf den geschockten Boss größer), ein Brand-Takt gesammelt je Ziel (`tick_number_interval_ms`).
func show_number(
	scene: PackedScene,
	layer: Node,
	at: Vector2,
	dealt_roll: DamageRoll,
	target_id: int,
	is_tick: bool
) -> void:
	_number_scene = scene
	_number_layer = layer
	if not is_tick:
		var number := scene.instantiate() as DamageNumber
		number.show_hit(at, dealt_roll, _number_element, _is_shock_crit)
		layer.add_child(number)
		_show_hit_highlights(at)
		return
	if _tick_numbers == null:
		var probe := scene.instantiate() as DamageNumber
		_tick_numbers = TickNumberBatcher.create(
			probe.config.tick_number_interval_ms, probe.config.get_smallest_shown_amount()
		)
		probe.free()
	_tick_numbers.add(target_id, at, dealt_roll.damage, _clock_ms)
	_flush_tick_numbers()


## Die Zustände (nur lesen).
func get_conditions() -> BossConditions:
	return _conditions


## Die Höhepunkte (`null`, solange keine Zahl erschienen ist oder ohne Elemente).
func get_highlights() -> ElementHighlightPool:
	return _highlights


## Die Frostleiste (`null` ohne Config der Leiste oder ohne Ziel mit Lebensleiste).
func get_frost_bar() -> EntityHealthBar:
	return _frost_bar


## Der Schaden an der Figur nach den Regeln der Figur (Frostweber: weniger, solange der Boss Frost
## auf der Leiste hat oder spröde ist); sonst unverändert.
func weaken_player_damage(boss_damage: float) -> float:
	return boss_damage * _rule_effects.get_player_damage_factor()


## Blitzeinschlag beim Krit auf das geschockte Ziel, kleine Eissplitter beim Treffer auf das spröde.
func _show_hit_highlights(at: Vector2) -> void:
	if not _is_shock_crit and not _is_brittle_hit:
		return
	var pool := _get_highlights()
	if pool == null:
		return
	if _is_shock_crit:
		pool.play(Element.Kind.LIGHTNING, at, at)
	if _is_brittle_hit:
		pool.play(Element.Kind.FROST, at, at, true)


## Die Scherben des Zersplitterns an den Zielen im Umkreis, mit dem Faktor von Spröde; an jedem
## springt Eis ab.
func _take_shatter_ticks(
	targets: Array[CombatTarget], tops: Dictionary[int, Vector2]
) -> Array[BossConditions.BurnTick]:
	var ticks: Array[BossConditions.BurnTick] = []
	for shatter in _pending_shatters:
		_show_shatter(shatter.target_id, targets)
		ticks.append_array(
			FrostShatter.ticks_in_arena(
				shatter.target_id, shatter.damage, _shatter_radius_px, targets, shatter.meter_source
			)
		)
	_pending_shatters = []
	for tick in ticks:
		tick.damage *= _conditions.get_hit_factor(tick.target_id, false)
		var pool := _get_highlights()
		if pool != null and tops.has(tick.target_id):
			pool.play(Element.Kind.FROST, tops[tick.target_id], tops[tick.target_id], true)
	return ticks


## Blitzschläge (Donnerschlag) und Explosionen (Feuertod) mit den Höhepunkten ihres Elements.
func _show_rule_highlights() -> void:
	var centers := _rule_effects.take_strike_centers()
	var lines := _rule_effects.take_blast_lines()
	if centers.is_empty() and lines.is_empty():
		return
	var pool := _get_highlights()
	if pool == null:
		return
	for center in centers:
		pool.play(Element.Kind.LIGHTNING, center, center)
	for line in lines:
		pool.play(Element.Kind.FIRE, line[0], line[1])


## Töne der Zustände, die am Boss beginnen; endet „spröde“, springt das Eis ab (an `center`).
func _show_boss_changes(center: Vector2) -> void:
	var now := ConditionSnapshot.of_boss_target(
		_conditions.get_target(BossCharacter.BOSS_TARGET_ID)
	)
	for change in now.get_changes_since(_boss_snapshot):
		ConditionCues.play(change)
		if change == ConditionSnapshot.Change.THAWED and _get_highlights() != null:
			_get_highlights().play(Element.Kind.FROST, center, center)
	_boss_snapshot = now


## Das Bild des Zersplitterns um die Mitte des getroffenen Ziels, bis an den Umkreis samt seinem
## Trefferkreis.
func _show_shatter(target_id: int, targets: Array[CombatTarget]) -> void:
	var shatter_fx := _get_shatter_fx()
	if shatter_fx == null:
		return
	for target in targets:
		if target.target_id == target_id:
			shatter_fx.play(target.hitbox.center, _shatter_radius_px + target.hitbox.radius)
			return


## Das Bild des Zersplitterns in der Ebene der Zahlen, sobald es sie gibt (ohne Look der Lanze
## keins).
func _get_shatter_fx() -> FrostShatterFx:
	var content := GameState.game_content
	if _shatter_fx != null or _number_layer == null or content == null or content.dungeon == null:
		return _shatter_fx
	var lance := content.dungeon.abilities.frost_lance
	if lance == null or lance.look == null:
		return null
	_shatter_fx = FrostShatterFx.create(lance.look)
	_number_layer.add_child(_shatter_fx)
	return _shatter_fx


## Der Pool der Höhepunkte in der Ebene der Zahlen, sobald es sie gibt.
func _get_highlights() -> ElementHighlightPool:
	if _highlights == null and _elements != null and _number_layer != null:
		_highlights = ElementHighlightPool.create(_elements)
		_number_layer.add_child(_highlights)
	return _highlights


## Die gesammelten Brand-Zahlen, deren Intervall um ist.
func _flush_tick_numbers() -> void:
	if _tick_numbers == null or _number_layer == null:
		return
	for batched in _tick_numbers.take_due(_clock_ms):
		var number := _number_scene.instantiate() as DamageNumber
		number.show_number(batched.position, batched.amount, DamageNumberKind.Kind.DUNGEON_BURN)
		_number_layer.add_child(number)


## Der Körper des Bosses zeigt Brand, Schock, Reif (Füllung der Frostleiste) und spröde.
func _update_body_look() -> void:
	if _body_sprite == null or not is_instance_valid(_body_sprite):
		return
	var strengths := ConditionStrengths.of_boss_target(
		_conditions.get_target(BossCharacter.BOSS_TARGET_ID)
	)
	ConditionLookMaterial.apply(_body_sprite, _boss_material, strengths, 0.0)


## Der Faktor der Zusatzboni auf einen Treffer des Zaubers: Elementgeprägt (alle Anteile),
## Großwildjäger (jedes Ziel im Boss-Kampf zählt als Boss), dazu Erstschlag und der Zuschlag des
## Gnadenstoßes am Boss selbst oder am Übungsziel (nur dort ist das Leben bekannt).
func _get_corruption_factor(target_id: int) -> float:
	var factor := (
		(1.0 + _corruption.get_total_imprint_share()) * _corruption.get_target_factor(true)
	)
	var life_fraction := _get_life_fraction(target_id)
	if life_fraction >= 0.0:
		factor *= _corruption.get_life_factor(life_fraction, true)
	return factor


## Das Leben des Ziels als Anteil (0 bis 1); -1, wenn die Arena es nicht kennt.
func _get_life_fraction(target_id: int) -> float:
	if _boss != null:
		return _boss.get_hp_fraction() if target_id == BossCharacter.BOSS_TARGET_ID else -1.0
	return _practice_target.state.get_hp_fraction() if _practice_target != null else -1.0


## Heilungsminderung des Bosses und seiner Stufe (wie die übrige Heilung im Kampf).
func _get_healing_multiplier() -> float:
	if _boss == null:
		return 1.0
	return _boss.get_player_healing_multiplier() * _boss.tier_modifiers.player_healing_multiplier


## Das volle Leben für die Frostleiste: der Boss selbst oder das Übungsziel, sonst 0 (keine Leiste).
func _get_max_hp(target_id: int) -> float:
	if _boss != null:
		return _boss.get_max_hp() if target_id == BossCharacter.BOSS_TARGET_ID else 0.0
	return _practice_target.config.max_hp if _practice_target != null else 0.0


## Die Leiste hängt unter der Lebensleiste des Bosses (sie folgt ihr und verschwindet mit ihr) oder
## unter dem Übungsziel.
func _install_frost_bar() -> void:
	if _config == null or _config.frost_bar == null:
		return
	var anchor: Node2D = _practice_target
	var top_y := _practice_target.config.radius if _practice_target != null else 0.0
	_frost_bar_config = _config.frost_bar
	if _boss != null:
		var health_bar := _boss.get_health_bar()
		if health_bar == null or not health_bar.has_config():
			return
		anchor = health_bar
		top_y = health_bar.get_bar_rect().end.y
		# So breit wie die Lebensleiste darüber.
		_frost_bar_config = _config.frost_bar.duplicate() as HealthBarConfig
		_frost_bar_config.width = health_bar.get_bar_rect().size.x
	if anchor == null:
		return
	_brittle_bar_config = _frost_bar_config.duplicate() as HealthBarConfig
	_brittle_bar_config.fill_color = _config.brittle_bar_color
	_frost_bar = FrostGaugeBar.new()
	_frost_bar.look = _config
	_frost_bar.setup(_frost_bar_config)
	_frost_bar.position = Vector2(0.0, top_y + _config.frost_bar_gap + _frost_bar_config.offset_y)
	_frost_bar.visible = false
	anchor.add_child(_frost_bar)


## Sichtbar, solange die Leiste Frost hat, der Boss spröde ist (dann in der Farbe von Spröde mit der
## Restzeit) oder sie danach gesperrt ist (leer, damit man sieht, warum Frost gerade nichts füllt).
func _update_frost_bar() -> void:
	if _frost_bar == null:
		return
	var target := _conditions.get_target(BossCharacter.BOSS_TARGET_ID)
	var gauge: BossFrostGauge = target.frost if target != null else null
	var is_shown := gauge != null and (gauge.frost > 0.0 or gauge.is_brittle() or gauge.is_immune())
	_frost_bar.visible = is_shown
	if not is_shown:
		return
	_frost_bar.is_brittle = gauge.is_brittle()
	_frost_bar.setup(_brittle_bar_config if gauge.is_brittle() else _frost_bar_config)
	_frost_bar.show_fraction(gauge.get_shown_fraction())
