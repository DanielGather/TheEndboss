class_name DungeonWaypoints
extends RefCounted
## Der Ablauf der Wegmarken eines Dungeon-Laufs (PRD Karten, Builds und Entwicklungen 10.1):
## Erreicht der Lauf das Level einer Wegmarke, läuft die Welt erst kurz in Zeitlupe
## (`slow_motion_ms` mit `slow_motion_scale`), dann hält das Fenster sie an (`WaypointOverlay`) und
## zeigt die Optionen aus dem `WaypointRoller`. Ablehnen geht nicht. Nach der Wahl folgt, wenn die
## Option einen hat, ihr Folgeschritt im selben Fenster (Opfer in zwei Schritten, Erzwungene
## Verschmelzung) oder er geschieht gleich (Krönung). Danach meldet sie `closed`; `DungeonLevelUps`
## bietet dann das Level-up desselben Levels an. Zustand eines Laufs.

## Die Wegmarke ist fertig gewählt (samt Folgeschritt): Das Level-up darf kommen.
signal closed

enum Step {
	## Keine Wegmarke offen.
	NONE,
	## Die Welt läuft in Zeitlupe, das Fenster kommt gleich.
	SLOW_MOTION,
	## Das Fenster zeigt die Optionen.
	CHOOSE,
	## Das Fenster zeigt den ersten Folgeschritt (Opfer: aufgeben, Verschmelzung: wählen).
	FOLLOW_UP,
	## Opfer, zweiter Schritt: die Karte, die aufsteigt.
	RAISE,
}

var _config: WaypointConfig
var _state: RunUpgradeState
var _overlay: WaypointOverlay
var _context: WaypointContext
var _rng: RandomNumberGenerator
var _pauses_world: bool
var _set_paused: Callable
var _apply_option: Callable
var _step: Step = Step.NONE
var _stage: WaypointStageDef
var _choices: Array[AbilityUpgradeOption] = []
var _picked: WaypointOption
var _sacrificed_id: String = ""
## Zauberbund: die Karten des zweiten Schritts (Karten-ID → Zauber).
var _bond_cards: Dictionary[String, DungeonAbility.Id] = {}
var _slow_motion_left_ms: float = 0.0


## `set_paused(bool)` pausiert den Baum, `apply_option(AbilityUpgradeOption)` wendet eine Wahl an
## (die Welt: Wegmarken-Optionen landen über `RunLeveling.choose_upgrade` in `RunWaypoints`).
static func create(
	config: WaypointConfig,
	state: RunUpgradeState,
	overlay: WaypointOverlay,
	rng: RandomNumberGenerator,
	pauses_world: bool,
	set_paused: Callable,
	apply_option: Callable
) -> DungeonWaypoints:
	var waypoints := DungeonWaypoints.new()
	waypoints._config = config
	waypoints._state = state
	waypoints._overlay = overlay
	waypoints._rng = rng
	waypoints._pauses_world = pauses_world
	waypoints._set_paused = set_paused
	waypoints._apply_option = apply_option
	if config != null:
		state.waypoints.path_resonance_factor = config.path_resonance_factor
	overlay.option_chosen.connect(waypoints.choose)
	return waypoints


## Setzt, was die Wegmarke aus dem Spielstand weiß (Tests, Dev-Schalter); ohne baut sie ihn bei der
## ersten fälligen Wegmarke (`build_context`).
func set_context(context: WaypointContext) -> void:
	_context = context


## Der Spielstand dahinter: freigeschaltete Optionen (Meilensteine aus den `AccountStats`, Kills je
## Zauber aus den Talentbäumen), die Krit-Regel des Stabs (Kritischer Fokus) und die Meisterkarte
## der gewählten Talent-Form (Krönung).
static func build_context(config: WaypointConfig, state: RunUpgradeState) -> WaypointContext:
	var context := WaypointContext.new()
	if config == null:
		return context
	for option_id in list_unlocked_ids(config):
		context.unlocked_ids[option_id] = true
	var start_id := state.build.get_start_ability_id()
	# Die Runen im Stab und die Schlüsselknoten stehen vor den Karten (`get_mastery_effects`).
	var staff_effects := GameState.get_boss_ability_effects()
	var staff_rule := AbilityEffectTally.from_effects(staff_effects).trade_shape.crit_rule
	context.has_crit_rule = staff_rule != TradeShape.CritRule.NORMAL
	context.crowning_option_id = WaypointPacts.find_crowning_option_id(
		state.get_options(), GameState.get_chosen_mastery_node_ids(), start_id
	)
	if GameState.save_data != null:
		var owned := RuneSocketing.list_owned_skill_spells(
			GameState.save_data.holdings, GameState.get_staff_runes(), GameState.game_content
		)
		context.bond_spell_ids.assign(owned.filter(func(id: int) -> bool: return id != start_id))
	return context


## Dev-Schalter (nur im Debug-Build, Etappe A7): Jede Option gilt als freigeschaltet.
func unlock_all_for_dev() -> void:
	if _context == null:
		_context = build_context(_config, _state)
	for option in _config.get_all_options():
		_context.unlocked_ids[option.id] = true


## Die IDs der Optionen, die der Spielstand freigeschaltet hat (Meilensteine aus den
## `AccountStats`, Kills je Zauber aus den Talentbäumen); auch für den Hinweis nach dem Lauf.
static func list_unlocked_ids(config: WaypointConfig) -> PackedStringArray:
	var unlocked_ids := PackedStringArray()
	if config == null or not GameState.has_game():
		return unlocked_ids
	var milestones := GameState.get_account_stats().milestones
	for option in config.get_all_options():
		var spell_kills: Dictionary[String, int] = {}
		if option.unlock != null and option.unlock.kind == UnlockConditionDef.Kind.SPELL_KILLS:
			for spell_id in option.unlock.get_spell_ids():
				var progress := GameState.get_mastery_progress(StringName(spell_id))
				spell_kills[spell_id] = progress.total_kills
		if option.is_unlocked(milestones, spell_kills):
			unlocked_ids.append(option.id)
	return unlocked_ids


## „Neue Wegmarke: …“ nach dem Lauf, je Option, die seit `unlocked_before` frei ist (wie
## `DungeonUnlockHint`); leer, wenn keine dazukam.
static func describe_new_unlocks(
	config: WaypointConfig, unlocked_before: PackedStringArray
) -> String:
	var lines := PackedStringArray()
	if config == null:
		return ""
	var unlocked_now := list_unlocked_ids(config)
	for option in config.get_all_options():
		if unlocked_now.has(option.id) and not unlocked_before.has(option.id):
			lines.append(config.unlocked_hint_format.format({"option": option.label}))
	return "\n".join(lines)


## Ist eine Wegmarke offen (Zeitlupe oder Fenster)?
func is_open() -> bool:
	return _step != Step.NONE


## Zeigt das Fenster gerade eine Wahl (die Welt steht)?
func is_choosing() -> bool:
	return _step != Step.NONE and _step != Step.SLOW_MOTION


## Öffnet die Wegmarke, die bis zu diesem Level fällig ist (erst Zeitlupe, dann Fenster). Eine
## ohne passende Option verfällt. Gibt zurück, ob jetzt eine Wegmarke offen ist (auch eine schon
## offene).
func open_due(level: int) -> bool:
	if is_open():
		return true
	var stage := WaypointRoller.find_due_stage(_config, _state, level)
	if stage != null and _context == null:
		_context = build_context(_config, _state)
	while stage != null:
		_state.waypoints.mark_offered(stage.level)
		var choices := WaypointRoller.roll(stage, _config, _state, _context, _rng)
		if not choices.is_empty():
			_stage = stage
			_choices.assign(choices)
			_step = Step.SLOW_MOTION
			_slow_motion_left_ms = _config.slow_motion_ms
			if _slow_motion_left_ms <= 0.0:
				_present()
			return true
		stage = WaypointRoller.find_due_stage(_config, _state, level)
	return false


## Ein Frame (das Delta der Welt vor der Zeitlupe, in Millisekunden): Die Zeitlupe läuft ab, dann
## kommt das Fenster. Gibt zurück, wie schnell die Welt in diesem Frame läuft (1 = normal).
func advance(delta_ms: float) -> float:
	if _step != Step.SLOW_MOTION:
		return 1.0
	_slow_motion_left_ms -= delta_ms
	if _slow_motion_left_ms <= 0.0:
		_present()
	return _config.slow_motion_scale


## Die Wahl im Fenster: im ersten Schritt eine Option der Wegmarke, danach eine Karte ihres
## Folgeschritts.
func choose(option_id: String) -> void:
	var chosen := _find_choice(option_id)
	if chosen == null or not is_choosing():
		return
	match _step:
		Step.CHOOSE:
			_choose_option(chosen as WaypointOption)
		Step.FOLLOW_UP:
			_choose_follow_up(chosen)
		Step.RAISE:
			_state.give_up(_sacrificed_id)
			_apply_option.call(chosen)
			_close()


## Die Optionen oder Karten, die das Fenster gerade zeigt (eine Kopie; leer ohne Wahl).
func get_choices() -> Array[AbilityUpgradeOption]:
	return _choices.duplicate() if is_choosing() else [] as Array[AbilityUpgradeOption]


func _choose_option(option: WaypointOption) -> void:
	_picked = option
	_apply_option.call(option)
	match option.follow_up:
		WaypointOption.FollowUp.SACRIFICE:
			_show(
				Step.FOLLOW_UP, _config.sacrifice_prompt_text, WaypointPacts.find_sacrifices(_state)
			)
		WaypointOption.FollowUp.FORCED_FUSION:
			_show(
				Step.FOLLOW_UP,
				_config.fusion_prompt_text,
				WaypointPacts.find_forced_fusions(_state)
			)
		WaypointOption.FollowUp.SPELL_BOND:
			_show(Step.FOLLOW_UP, _config.bond_prompt_text, _build_bond_cards(option))
		WaypointOption.FollowUp.CROWNING:
			for _stage_index in WaypointPacts.CROWNING_STAGE:
				var master := WaypointPacts.find_crowning(_state, _context)
				if master == null:
					break
				_apply_option.call(master)
			_close()
		_:
			_close()


func _choose_follow_up(card: AbilityUpgradeOption) -> void:
	if _picked.follow_up == WaypointOption.FollowUp.SPELL_BOND:
		_state.waypoints.bond(_bond_cards[card.id], _state.build)
		_close()
		return
	if _picked.follow_up != WaypointOption.FollowUp.SACRIFICE:
		_apply_option.call(card)
		_close()
		return
	_sacrificed_id = card.id
	_show(Step.RAISE, _config.raise_prompt_text, WaypointPacts.find_raises(_state, card.id))


## Zauberbund, zweiter Schritt: je Zauber der übrigen Fertigkeits-Runen eine Karte in der Farbe
## der Option (`bond`); sie wird keine Karte des Laufs, die Wahl bindet den Zauber.
func _build_bond_cards(bond: WaypointOption) -> Array[AbilityUpgradeOption]:
	_bond_cards.clear()
	var abilities := GameState.game_content.dungeon.abilities
	var percent := {"percent": UpgradeStrengthTexts.format_number(_config.bond_damage_percent)}
	var cards: Array[AbilityUpgradeOption] = []
	for ability_id in _context.bond_spell_ids:
		if _state.waypoints.bond_ability_ids.has(ability_id):
			continue
		var card := WaypointOption.new()
		card.id = "%s_%s" % [bond.id, DungeonAbility.get_source_id(ability_id)]
		card.label = abilities.get_start_spell_def(ability_id).display_name
		card.description = _config.bond_card_description.format(percent)
		card.accent_color = bond.accent_color
		card.rarity = bond.rarity
		var strength := WaypointActionEffect.new()
		strength.strength_text = _config.bond_strength_format.format(percent)
		card.effect = strength
		_bond_cards[card.id] = ability_id
		cards.append(card)
	return cards


## Nach der Zeitlupe: die Welt anhalten, die Optionen zeigen.
func _present() -> void:
	_set_paused.call(_pauses_world)
	_show(Step.CHOOSE, _config.choose_prompt_text, _choices.duplicate())


func _show(step: Step, prompt: String, choices: Array[AbilityUpgradeOption]) -> void:
	if choices.is_empty():
		_close()
		return
	_step = step
	_choices.assign(choices)
	_overlay.show_step(
		_stage.level, _stage.title, prompt, _choices, _pauses_world, _state.get_pick_counts()
	)


func _close() -> void:
	_step = Step.NONE
	_choices.clear()
	_picked = null
	_sacrificed_id = ""
	_bond_cards.clear()
	_overlay.hide_step()
	_set_paused.call(false)
	closed.emit()


func _find_choice(option_id: String) -> AbilityUpgradeOption:
	for choice in _choices:
		if choice.id == option_id:
			return choice
	return null
