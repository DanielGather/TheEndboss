class_name TalentFormPreview
extends PanelContainer
## Die kleine, laufende Vorschau einer Form im Infokasten des Talente-Screens (PRD Talentbäume der
## Zauber 8): Hat das gezeigte Talent eine Form (Formwahl des Kettenblitzes, Pulsschlags, seit
## Etappe 13a auch der Frostlanze und des Glutstrahls, seit 13b der Glutgeister und der Runenmine
## über `TalentPreviewSpell`), wirkt in einem
## eigenen `SubViewport` der echte Zauber mit diesem Talent alle `cast_interval_ms` auf stille
## Übungsziele, mit seiner echten Optik (`StartSpellFx`, Shader und Licht), stumm und ohne Krit. Die
## Ziele nehmen keinen Schaden. Mit „Animationen reduzieren“ ein stehendes Bild kurz nach dem Wurf.
## Ohne Form unsichtbar. Werte aus `TalentFormPreviewConfig`.

## Die Zauber mit Talentbäumen und Formen (ihre Quelle = ihr Feld im `DungeonAbilitiesConfig`).
const PREVIEW_ABILITY_IDS: Array[StringName] = [
	AbilityHit.SOURCE_CHAIN_LIGHTNING,
	AbilityHit.SOURCE_PULSE,
	AbilityHit.SOURCE_FROST_LANCE,
	AbilityHit.SOURCE_EMBER_BEAM,
	AbilityHit.SOURCE_EMBER_SPIRITS,
	AbilityHit.SOURCE_RUNE_MINE,
]

var _config: TalentFormPreviewConfig = null
var _abilities: DungeonAbilitiesConfig = null
var _elements: ElementConfig = null
var _viewport: SubViewport = null
var _stage: Node2D = null
## Der Hintergrund ganz unten: Die Optik liegt teils unter der Bühne (Boden-Effekte mit kleinerem
## `z_index`) und würde sonst von ihm verdeckt.
var _backdrop: Node2D = null
var _heading: Label = null
var _fx: StartSpellFx = null
var _spell: InstantStartSpell = null
## Frostlanze, Glutstrahl, Glutgeister und Runenmine (eigene Optik statt `StartSpellFx`); `null`
## sonst.
var _other: TalentPreviewSpell = null
var _stats: EffectiveAbilityStats = null
var _targets: Array[TargetCandidate] = []
var _figure: Vector2 = Vector2.ZERO
var _home: Vector2 = Vector2.ZERO
var _since_cast_ms: float = 0.0
var _walk_time_s: float = 0.0
var _shown_node: MasteryNodeDef = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Baut die Fläche; `abilities` und `elements` aus dem `GameContent`.
func setup(
	config: TalentFormPreviewConfig, abilities: DungeonAbilitiesConfig, elements: ElementConfig
) -> void:
	_config = config
	_abilities = abilities
	_elements = elements
	_rng.seed = 1
	var box := VBoxContainer.new()
	add_child(box)
	_heading = Label.new()
	_heading.text = config.heading_text
	_heading.theme_type_variation = &"AccentLabel"
	box.add_child(_heading)
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = Vector2(config.size_px)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(holder)
	_viewport = SubViewport.new()
	_viewport.size = config.size_px
	_viewport.transparent_bg = false
	holder.add_child(_viewport)
	_stage = Node2D.new()
	_stage.scale = Vector2.ONE * config.world_scale
	_stage.draw.connect(_draw_stage)
	_viewport.add_child(_stage)
	_backdrop = Node2D.new()
	_backdrop.z_index = RenderingServer.CANVAS_ITEM_Z_MIN
	_backdrop.draw.connect(_draw_backdrop)
	_stage.add_child(_backdrop)
	visible = false
	set_process(false)


## Zeigt die Vorschau für dieses Talent des Baums `ability_id` in der Akzentfarbe `accent`; ohne
## Form unsichtbar. Derselbe Knoten noch einmal läuft weiter.
func show_node(node: MasteryNodeDef, ability_id: StringName, accent: Color) -> void:
	if node == _shown_node and visible:
		return
	_shown_node = node
	_clear()
	var ability := _find_ability(ability_id)
	if node == null or ability == null or not _has_form(ability, node):
		visible = false
		set_process(false)
		return
	_build(ability, node)
	_set_border(accent)
	visible = true
	_cast()
	_warm_up()
	set_process(true)


## Die Optik, die gerade läuft (`null` ohne Form; für Tests).
func get_fx() -> StartSpellFx:
	return _fx


## Die Optik, die gerade läuft, auch für Frostlanze (`DungeonFireball`) und Glutstrahl
## (`EmberBeamView`); `null` ohne Form.
func get_view() -> Node2D:
	if _other != null:
		return _other.get_view()
	return _fx


func _process(delta: float) -> void:
	_advance(minf(delta * 1000.0, _config.max_frame_delta_ms))
	# „Animationen reduzieren“: Kurz nach dem Wurf bleibt das Bild stehen.
	if InterfaceService.is_motion_reduced() and _since_cast_ms >= _config.still_frame_ms:
		set_process(false)


## Die Form braucht Zeit, bis sie sichtbar wird: still vorlaufen lassen
## (`TalentPreviewSpell.warmup_ms`).
func _warm_up() -> void:
	if _other == null:
		return
	var left_ms := _other.warmup_ms
	while left_ms > 0.0:
		var step_ms := minf(left_ms, _config.max_frame_delta_ms)
		_advance(step_ms)
		left_ms -= step_ms


func _advance(delta_ms: float) -> void:
	if _other != null:
		_other.advance(delta_ms, _figure, _targets)
		_since_cast_ms += delta_ms
		var interval_ms := _other.cast_interval_ms
		if interval_ms <= 0.0:
			interval_ms = _config.cast_interval_ms
		if _since_cast_ms >= interval_ms:
			_cast()
		_stage.queue_redraw()
		return
	if _spell == null:
		return
	_walk(delta_ms)
	var chain := _spell as ChainLightningStartSpell
	if chain != null:
		chain.advance_ground(delta_ms, _targets)
		ChainLightningFx.show_late_strikes(_fx, chain, _stats.element)
	var pulse := _spell as PulseStartSpell
	if pulse != null:
		for fired in pulse.advance_pulses(delta_ms, _targets):
			(_fx as PulseFx).show_pulse(
				fired, DungeonSpellcaster.impacts_of(fired.hits), _stats.element
			)
	_fx.advance(delta_ms / 1000.0)
	_since_cast_ms += delta_ms
	if _since_cast_ms >= _config.cast_interval_ms:
		_cast()
	_stage.queue_redraw()


func _cast() -> void:
	_since_cast_ms = 0.0
	if _other != null:
		_other.cast(_figure, _targets)
		return
	var struck := _spell.strike(_stats, _figure, _targets[0].id, _targets, _rng)
	var chain := _spell as ChainLightningStartSpell
	if chain != null:
		_fx.show_strike(_figure, _figure, chain.get_last_strike_impacts(), 0.0, _stats.element)
		return
	(_fx as PulseFx).show_pulse(
		(_spell as PulseStartSpell).get_last_pulse(),
		DungeonSpellcaster.impacts_of(struck),
		_stats.element
	)


## Die Feuerwalze braucht eine Laufrichtung: Die Figur pendelt langsam hin und her.
func _walk(delta_ms: float) -> void:
	if not (_spell is PulseStartSpell):
		return
	_walk_time_s += delta_ms / 1000.0
	var span := _config.walk_span_px
	var angle := _walk_time_s * _config.walk_speed_px_per_s / span
	_figure = _home + Vector2(sin(angle) * span, 0.0)
	_spell.note_figure_position(_figure)


func _build(ability: AbilityDef, node: MasteryNodeDef) -> void:
	if (
		ability is FrostLanceConfig
		or ability is EmberBeamConfig
		or ability is EmberSpiritsConfig
		or ability is RuneMineConfig
	):
		_build_other(ability, node)
		return
	var is_chain := ability is ChainLightningConfig
	var ability_id := DungeonAbility.Id.CHAIN_LIGHTNING if is_chain else DungeonAbility.Id.PULSE
	_fx = StartSpellFx.create_for(ability_id, _abilities, _elements)
	_fx.is_muted = true
	_stage.add_child(_fx)
	# Erst im Baum abschalten (beim Eintreten schaltet Godot `_process` sonst wieder ein): Die Zeit
	# der Optik gibt nur die Vorschau vor.
	_fx.set_process(false)
	_stats = AbilityStats.compute(
		ability,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		node.effects
	)
	_home = _config.chain_figure_position if is_chain else _config.pulse_figure_position
	_figure = _home
	var offsets := _config.chain_target_offsets if is_chain else _config.pulse_target_offsets
	for index in offsets.size():
		_targets.append(
			TargetCandidate.create("t%d" % index, _home + offsets[index], _config.target_radius)
		)
	if is_chain:
		_spell = ChainLightningStartSpell.create(_abilities.chain_lightning, 0)
	else:
		_spell = PulseStartSpell.create(_abilities.pulse, 0)
	# Zuletzt nach rechts gelaufen: Die Feuerwalze zeigt zu den Zielen.
	_spell.note_figure_position(_figure + Vector2.LEFT)
	_spell.note_figure_position(_figure)


## Frostlanze, Glutstrahl, Glutgeister bzw. Runenmine mit diesem Talent, Figur und Übungsziele
## aus der Config.
func _build_other(ability: AbilityDef, node: MasteryNodeDef) -> void:
	var stats := _compute_stats(ability, node)
	var offsets := _config.beam_target_offsets
	_home = _config.beam_figure_position
	if ability is FrostLanceConfig:
		_home = _config.lance_figure_position
		offsets = _config.lance_target_offsets
	elif ability is EmberSpiritsConfig:
		_home = _config.spirits_figure_position
		offsets = _config.spirits_target_offsets
	elif ability is RuneMineConfig:
		_home = _config.mine_figure_position
		offsets = _config.mine_target_offsets
	_figure = _home
	for index in offsets.size():
		_targets.append(
			TargetCandidate.create("t%d" % index, _home + offsets[index], _config.target_radius)
		)
	_other = _create_other(ability, stats)


func _create_other(ability: AbilityDef, stats: EffectiveAbilityStats) -> TalentPreviewSpell:
	if ability is FrostLanceConfig:
		var world := Vector2(_config.size_px) / _config.world_scale
		return TalentPreviewLance.create(_stage, ability as FrostLanceConfig, stats, world)
	if ability is EmberSpiritsConfig:
		return TalentPreviewSpirits.create(
			_stage, ability as EmberSpiritsConfig, stats, _config.warmup_ms
		)
	if ability is RuneMineConfig:
		return TalentPreviewMine.create(
			_stage,
			ability as RuneMineConfig,
			stats,
			_config.mine_lay_offsets,
			_config.mine_cast_interval_ms,
			_config.warmup_ms
		)
	return TalentPreviewBeam.create(_stage, ability as EmberBeamConfig, stats)


func _clear() -> void:
	if _other != null:
		var view := _other.get_view()
		_stage.remove_child(view)
		view.queue_free()
	_other = null
	if _fx != null:
		_stage.remove_child(_fx)
		_fx.queue_free()
	_fx = null
	_spell = null
	_targets.clear()
	_walk_time_s = 0.0


func _find_ability(ability_id: StringName) -> AbilityDef:
	if _abilities == null or not PREVIEW_ABILITY_IDS.has(ability_id):
		return null
	# Die Quellen heißen wie die Felder im `DungeonAbilitiesConfig`.
	return _abilities.get(ability_id) as AbilityDef


## Baut das Talent den Zauber um (Form des vierten Rangs)?
static func _has_form(ability: AbilityDef, node: MasteryNodeDef) -> bool:
	var stats := _compute_stats(ability, node)
	return (
		stats.chain_talents.form != ChainLightningTalents.Form.NONE
		or stats.pulse_talents.form != PulseTalents.Form.NONE
		or stats.lance_talents.form != FrostLanceTalents.Form.NONE
		or stats.beam_talents.form != EmberBeamTalents.Form.NONE
		or stats.spirit_talents.form != EmberSpiritsTalents.Form.NONE
		or stats.mine_talents.form != RuneMineTalents.Form.NONE
	)


## Die Werte des Zaubers mit nur diesem Talent (ohne Krit: Die Vorschau zeigt die Form).
static func _compute_stats(ability: AbilityDef, node: MasteryNodeDef) -> EffectiveAbilityStats:
	return AbilityStats.compute(
		ability,
		AbilityCharacterStats.create(10.0, 0.0, 2.0, 0.0, 0.0, 10.0),
		[] as Array[AbilityUpgradeEffect],
		null,
		node.effects
	)


func _set_border(accent: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = _config.background_color
	style.border_color = accent
	style.set_border_width_all(_config.border_px)
	style.set_content_margin_all(_config.border_px + 4)
	add_theme_stylebox_override(&"panel", style)


func _draw_backdrop() -> void:
	var world := Vector2(_config.size_px) / _config.world_scale
	_backdrop.draw_rect(Rect2(Vector2.ZERO, world), _config.background_color)


func _draw_stage() -> void:
	for target in _targets:
		_stage.draw_circle(target.position, target.radius, _config.target_color, true, -1.0, true)
	if _spell != null or _other != null:
		_stage.draw_circle(_figure, _config.figure_radius, _config.figure_color, true, -1.0, true)
