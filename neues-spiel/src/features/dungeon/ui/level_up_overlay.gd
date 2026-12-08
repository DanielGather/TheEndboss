class_name LevelUpOverlay
extends Control
## Das Level-up-Overlay (LevelUpOverlay.tsx in TheIdle): "Level Up!" über dem abgedunkelten Lauf
## mit einer Karte je angebotenem Upgrade (`LevelUpCard`: Art, Name, Stärke und Beschreibung aus
## der Config), nebeneinander mit Abstand und so hoch, wie der Bildschirm es zulässt. Wie viele es
## sind, entscheidet die Welt mit dem `UpgradeRoller` (`choices_per_level_up`); das
## Overlay zeigt, was es bekommt.
##
## Es läuft nur, solange der Baum pausiert (`PROCESS_MODE_WHEN_PAUSED`, in der Szene), denn die Welt
## pausiert beim Level-up (`pause_on_level_up`). Bedienung mit der Maus (Klick auf eine Karte) und
## mit der Tastatur: Die erste Karte hat den Fokus, `ui_left`/`ui_right` wechseln (ohne aus der
## Reihe zu laufen), `ui_accept` wählt, die Zifferntasten (`level_up_choice_1` ...) wählen die Karte
## direkt, mit Umschalt (`level_up_banish_1` ...) verbannen sie sie (PRD_Verbrauchsgueter_Verbannen
## 5, nur mit übrigen Verbannungen; darunter Zähler und die Liste der verbannten Karten). Ein
## Wandlungs-Angebot (PRD Fähigkeiten-Wandlung 7.1) hat statt „Neu würfeln“ den Knopf „Wandlung
## ablehnen“ (`level_up_decline`), der erst beim zweiten Druck innerhalb von
## `decline_confirm_ms` ablehnt, und auf jeder Wandlung den Hinweis, welche Verschmelzung sie
## beendet. Direkt
## nach dem Erscheinen sind die Karten kurz gesperrt (`level_up_input_lock_ms`),
## damit kein Klick im Gefecht versehentlich wählt. Es entscheidet nichts: Es meldet die Wahl
## (`upgrade_chosen`), die Welt wendet sie an.

## Der Spieler hat dieses Upgrade gewählt.
signal upgrade_chosen(option_id: String)
## Der Spieler will die Karten neu würfeln.
signal reroll_requested
## Der Spieler will diese Karte verbannen.
signal banish_requested(option_id: String)
## Der Spieler lehnt die Wandlung ab (bestätigt).
signal decline_requested

## Überschrift, Texte, Stärke der Upgrades und Breite der Karten.
@export var ui_config: DungeonUiConfig
## Die Szene einer Karte.
@export var card_scene: PackedScene
## Farben der Seltenheiten.
@export var upgrade_pool: UpgradePoolConfig

var _lock_remaining_ms: float = 0.0
## Die Stelle der zuletzt verbannten Karte: Ihre Nachfolgerin fährt ein (-1 = keine).
var _replaced_index: int = -1
## Wie lange der Ablehnen-Knopf noch auf die Bestätigung wartet, in Millisekunden (0 = nicht).
var _decline_armed_ms: float = 0.0
## Zeigt die Auswahl gerade Entwicklungen oder die Vollendung (statt einer Wandlung)?
var _is_evolution_offer: bool = false

@onready var _margin: MarginContainer = %Margin
@onready var _title_label: Label = %TitleLabel
@onready var _prompt_label: Label = %PromptLabel
@onready var _cards: HBoxContainer = %Cards
@onready var _hint_label: Label = %HintLabel
@onready var _reroll_button: Button = %RerollButton
@onready var _decline_button: Button = %DeclineButton
@onready var _banish_label: Label = %BanishLabel
@onready var _banished_label: Label = %BanishedLabel


func _ready() -> void:
	visible = false
	_title_label.text = ui_config.level_up_title.to_upper()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, ui_config.level_up_screen_margin_px)
	_cards.add_theme_constant_override(&"separation", ui_config.level_up_card_gap_px)
	_reroll_button.pressed.connect(_request_reroll)
	_decline_button.pressed.connect(_request_decline)


func _process(delta: float) -> void:
	advance(delta * 1000.0)


## Die Eingabesperre läuft ab (das Delta in Millisekunden); danach reagieren die Karten, und die
## erste hat den Fokus.
func advance(delta_ms: float) -> void:
	if _decline_armed_ms > 0.0:
		_decline_armed_ms = maxf(0.0, _decline_armed_ms - delta_ms)
		if _decline_armed_ms <= 0.0:
			_update_decline_text()
	if _lock_remaining_ms <= 0.0:
		return
	_lock_remaining_ms = maxf(0.0, _lock_remaining_ms - delta_ms)
	if _lock_remaining_ms <= 0.0:
		_unlock_cards()


## Wie lange die Karten noch gesperrt sind, in Millisekunden.
func get_lock_remaining_ms() -> float:
	return _lock_remaining_ms


## Zifferntasten wählen die Karte mit dieser Nummer, sobald die Sperre vorbei ist.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or _lock_remaining_ms > 0.0:
		return
	if event.is_action_pressed(&"level_up_reroll"):
		get_viewport().set_input_as_handled()
		_request_reroll()
		return
	if event.is_action_pressed(&"level_up_decline") and _decline_button.visible:
		get_viewport().set_input_as_handled()
		_request_decline()
		return
	var cards := get_cards()
	for card_index in cards.size():
		var banish_action := StringName("level_up_banish_%d" % (card_index + 1))
		if event.is_action_pressed(banish_action) and cards[card_index].is_banish_shown():
			get_viewport().set_input_as_handled()
			_on_banish_requested(cards[card_index].get_option_id())
			return
	for card_index in cards.size():
		if event.is_action_pressed(StringName("level_up_choice_%d" % (card_index + 1))):
			get_viewport().set_input_as_handled()
			_on_card_chosen(cards[card_index].get_option_id())
			return


## Zeigt je Option eine Karte; `level` ist das erreichte Level, `pick_counts` (Option-ID → wie oft
## in diesem Lauf gewählt) füllt die Anzeige, wie oft eine Option noch geht. Die erste Karte
## bekommt den Fokus.
func show_choices(
	options: Array[AbilityUpgradeOption], level: int, pick_counts: Dictionary[String, int] = {}
) -> void:
	_clear()
	_prompt_label.text = ui_config.level_up_prompt_format.format({"level": str(level)})
	for option in options:
		var card := card_scene.instantiate() as LevelUpCard
		_cards.add_child(card)
		card.show_option(option, ui_config, pick_counts.get(option.id, 0), upgrade_pool)
		card.chosen.connect(_on_card_chosen)
	_fit_cards(options.size())
	_link_focus()
	_hint_label.text = _build_hint(options.size())
	visible = true
	AudioService.set_paused_ducking(true)
	_lock_remaining_ms = ui_config.level_up_input_lock_ms
	if _lock_remaining_ms > 0.0:
		for card in get_cards():
			card.set_locked(true)
	else:
		_unlock_cards()
	_play_legendary_sound(options)


## Zeigt die Karten dieses Laufs samt Knopf zum Neu-Würfeln (Config plus Würfelmarken), den Knöpfen
## zum Verbannen, dem Zähler und der Liste der verbannten Karten (`all_options` für deren Namen und
## die Verschmelzungen). Ohne Pause (`pauses_world` falsch) liefe das Overlay sonst nicht
## (`PROCESS_MODE_WHEN_PAUSED`) und nähme keine Wahl.
func show_run_choices(
	options: Array[AbilityUpgradeOption],
	leveling: RunLeveling,
	pauses_world: bool,
	all_options: Array[AbilityUpgradeOption] = []
) -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED if pauses_world else Node.PROCESS_MODE_ALWAYS
	var is_new_level_up := not visible
	show_choices(options, leveling.get_offered_level(), leveling.get_pick_counts())
	var state := leveling.get_upgrades()
	show_rerolls(
		UpgradeRoller.get_rerolls_left(state, upgrade_pool),
		upgrade_pool.rerolls_per_run + state.extra_rerolls
	)
	_show_banishing(state, all_options)
	_show_transformation_offer(options, state, all_options)
	if _replaced_index >= 0 and _replaced_index < get_cards().size():
		get_cards()[_replaced_index].play_entry(ui_config)
	_replaced_index = -1
	if is_new_level_up:
		_play_level_up_sound()


## Knöpfe zum Verbannen je Karte, der Zähler (nur, wenn der Lauf Verbannungen hat) und die Liste
## der verbannten Karten.
func _show_banishing(state: RunUpgradeState, all_options: Array[AbilityUpgradeOption]) -> void:
	var cards := get_cards()
	for card_index in cards.size():
		var option := _find_option(all_options, cards[card_index].get_option_id())
		var key := InputActionText.get_key_text(StringName("level_up_banish_%d" % (card_index + 1)))
		var tooltip := ui_config.banish_tooltip_format.format({"key": key})
		var fusions: Array[String] = []
		if option != null:
			fusions = UpgradeRoller.find_fusions_needing(option, all_options)
		if not fusions.is_empty():
			var warning := ui_config.banish_fusion_warning_format.format(
				{"fusions": ", ".join(fusions)}
			)
			tooltip += "\n" + warning
		var is_banishable := (
			option != null and UpgradeRoller.can_banish(option, state, upgrade_pool)
		)
		cards[card_index].show_banish(is_banishable, ui_config.banish_button_text, tooltip)
		if not cards[card_index].banish_requested.is_connected(_on_banish_requested):
			cards[card_index].banish_requested.connect(_on_banish_requested)
	var banishes_total := upgrade_pool.base_banishes_per_run + state.extra_banishes
	_banish_label.visible = banishes_total > 0
	_banish_label.text = ui_config.banishes_format.format(
		{"left": str(UpgradeRoller.get_banishes_left(state, upgrade_pool))}
	)
	var names: Array[String] = []
	for banished_id in state.get_banished_ids():
		var banished := _find_option(all_options, banished_id)
		names.append(banished.label if banished != null else banished_id)
	_banished_label.visible = not names.is_empty()
	_banished_label.text = ui_config.banished_list_format.format({"names": ", ".join(names)})


## Ein Wandlungs-Angebot: Aufforderung mit dem Namen der Fähigkeit, Ablehnen statt Neu würfeln,
## kein Zähler der Verbannungen, auf jeder Wandlung der Hinweis auf die Verschmelzungen, die sie
## beendet. Sonst ist der Ablehnen-Knopf weg.
func _show_transformation_offer(
	options: Array[AbilityUpgradeOption],
	state: RunUpgradeState,
	all_options: Array[AbilityUpgradeOption]
) -> void:
	var is_offer := UpgradeRoller.is_decision_offer(options)
	_decline_button.visible = is_offer
	_decline_armed_ms = 0.0
	_is_evolution_offer = is_offer and not UpgradeRoller.is_transformation_offer(options)
	if not is_offer:
		return
	_reroll_button.visible = false
	_banish_label.visible = false
	if _is_evolution_offer:
		_show_evolution_prompt(options, state, all_options)
		return
	var ability_name := ""
	for option in options:
		if option.is_transformation():
			var base := _find_option(all_options, option.transforms_option_id)
			ability_name = base.label if base != null else option.transforms_option_id
			break
	_prompt_label.text = ui_config.transformation_prompt_format.format({"ability": ability_name})
	_decline_button.tooltip_text = ui_config.decline_tooltip
	_update_decline_text()
	for card in get_cards():
		var option := _find_option(all_options, card.get_option_id())
		if option == null or not option.is_transformation():
			continue
		var lost := UpgradeRoller.find_fusions_lost_by(option, state, all_options)
		if not lost.is_empty():
			card.show_note(
				ui_config.banish_fusion_warning_format.format({"fusions": ", ".join(lost)})
			)


## Die Aufforderung im Angebot der Entwicklungen oder der Vollendung (PRD Karten 9.3).
func _show_evolution_prompt(
	options: Array[AbilityUpgradeOption],
	state: RunUpgradeState,
	all_options: Array[AbilityUpgradeOption]
) -> void:
	_prompt_label.text = ui_config.evolution_prompt_text
	var has_fusion := options.any(
		func(option: AbilityUpgradeOption) -> bool: return option.is_spell_fusion()
	)
	if options[0].is_completion() and has_fusion:
		_prompt_label.text = ui_config.both_prompt_text
	elif options[0].is_completion():
		var chosen := _find_option(all_options, state.evolutions.get_chosen())
		_prompt_label.text = ui_config.completion_prompt_format.format(
			{"evolution": chosen.label if chosen != null else ""}
		)
	elif has_fusion:
		_prompt_label.text = ui_config.spell_fusion_prompt_text
	_decline_button.tooltip_text = ui_config.decline_evolution_tooltip
	_update_decline_text()


## Wartet der Ablehnen-Knopf gerade auf die Bestätigung?
func is_decline_armed() -> bool:
	return _decline_armed_ms > 0.0


## Ist der Ablehnen-Knopf zu sehen (Wandlungs-Angebot)?
func is_decline_shown() -> bool:
	return _decline_button.visible


## Erster Druck: Der Knopf fragt nach; zweiter Druck innerhalb von `decline_confirm_ms`: ablehnen.
func _request_decline() -> void:
	if not visible or _lock_remaining_ms > 0.0 or not _decline_button.visible:
		return
	if _decline_armed_ms <= 0.0:
		_decline_armed_ms = ui_config.decline_confirm_ms
		_update_decline_text()
		return
	_decline_armed_ms = 0.0
	_update_decline_text()
	decline_requested.emit()


func _update_decline_text() -> void:
	var template := ui_config.decline_button_format
	if _is_evolution_offer:
		template = ui_config.decline_evolution_button_format
	if _decline_armed_ms > 0.0:
		template = ui_config.decline_confirm_format
	_decline_button.text = template.format(
		{"key": InputActionText.get_key_text(&"level_up_decline")}
	)


## Die Zeile mit den verbannten Karten, die gerade zu sehen ist (leer ohne).
func get_banished_text() -> String:
	return _banished_label.text if _banished_label.visible else ""


func _on_banish_requested(option_id: String) -> void:
	if not visible or _lock_remaining_ms > 0.0:
		return
	for card_index in get_cards().size():
		if get_cards()[card_index].get_option_id() == option_id:
			_replaced_index = card_index
	banish_requested.emit(option_id)


static func _find_option(
	all_options: Array[AbilityUpgradeOption], option_id: String
) -> AbilityUpgradeOption:
	for option in all_options:
		if option.id == option_id:
			return option
	return null


## Zeigt den Knopf zum Neu-Würfeln mit den übrigen Versuchen; bei 0 ist er gesperrt. Ohne
## Versuche im Lauf (`total` 0) fehlt er ganz.
func show_rerolls(left: int, total: int) -> void:
	_reroll_button.visible = total > 0
	_reroll_button.disabled = left <= 0
	_reroll_button.text = (
		ui_config
		. level_up_reroll_format
		. format(
			{
				"key": InputActionText.get_key_text(&"level_up_reroll"),
				"left": str(left),
				"total": str(total),
			}
		)
	)


## Eine Karte wurde gewählt (Klick, Enter oder Zifferntaste): Ton, dann die Meldung an die Welt.
func _on_card_chosen(option_id: String) -> void:
	AudioService.play(SoundEvent.Id.UI_POP)
	upgrade_chosen.emit(option_id)


## Knopf und Taste wirken erst nach der Eingabesperre und nur, solange Versuche übrig sind.
func _request_reroll() -> void:
	if not visible or _lock_remaining_ms > 0.0 or _reroll_button.disabled:
		return
	reroll_requested.emit()


func hide_choices() -> void:
	visible = false
	AudioService.set_paused_ducking(false)
	_clear()


## Gibt die Karten frei; die erste hat den Fokus.
func _unlock_cards() -> void:
	var cards := get_cards()
	for card in cards:
		card.set_locked(false)
	if not cards.is_empty():
		cards[0].get_button().grab_focus()


## Der Hinweis zur Bedienung mit den Tasten aus der InputMap (Regel 3).
func _build_hint(card_count: int) -> String:
	var last_action := StringName("level_up_choice_%d" % maxi(card_count, 1))
	var keys: Dictionary[String, String] = {
		"previous": InputActionText.get_key_text(&"ui_left"),
		"next": InputActionText.get_key_text(&"ui_right"),
		"accept": InputActionText.get_key_text(&"ui_accept"),
		"numbers":
		(
			"%s-%s"
			% [
				InputActionText.get_key_text(&"level_up_choice_1"),
				InputActionText.get_key_text(last_action)
			]
		),
	}
	return ui_config.level_up_hint_format.format(keys)


## Der Level-up-Ton über den `AudioService` (Ereignis `LEVEL_UP`): einmal je Level-up, nicht beim
## Neu-Würfeln (da ist das Overlay schon sichtbar).
func _play_level_up_sound() -> void:
	AudioService.play(SoundEvent.Id.LEVEL_UP)


## Eine legendäre Karte oder Verschmelzung kündigt sich mit dem Ereignis `LEGENDARY_CARD` an.
func _play_legendary_sound(options: Array[AbilityUpgradeOption]) -> void:
	for option in options:
		if UpgradeRarity.is_special(option.rarity):
			AudioService.play(SoundEvent.Id.LEGENDARY_CARD)
			return


## Die Karten, die gerade zu sehen sind, in der Reihenfolge der Auswahl.
func get_cards() -> Array[LevelUpCard]:
	var cards: Array[LevelUpCard] = []
	for child in _cards.get_children():
		cards.append(child as LevelUpCard)
	return cards


## Die Tastatur bleibt in der Reihe der Karten: links und rechts der Nachbar (am Rand die Karte
## selbst), oben und unten die Karte selbst. Sonst liefe der Fokus aus dem Overlay heraus.
func _link_focus() -> void:
	var cards := get_cards()
	for card_index in cards.size():
		var button := cards[card_index].get_button()
		var left_button := cards[maxi(card_index - 1, 0)].get_button()
		var right_button := cards[mini(card_index + 1, cards.size() - 1)].get_button()
		button.focus_neighbor_left = button.get_path_to(left_button)
		button.focus_neighbor_right = button.get_path_to(right_button)
		button.focus_neighbor_top = NodePath(".")
		button.focus_neighbor_bottom = NodePath(".")
		button.focus_next = button.get_path_to(right_button)
		button.focus_previous = button.get_path_to(left_button)


## `remove_child` vor `queue_free`: Der Klick einer Karte löst über die Welt das Schließen aus,
## die Karte liegt dabei noch auf dem Stack.
func _clear() -> void:
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()


## Mehr Karten als `level_up_cards_at_full_width` teilen sich deren Breite: Die Mindestbreite jeder
## Karte schrumpft, damit alle nebeneinander auf den Bildschirm passen.
func _fit_cards(count: int) -> void:
	if count <= ui_config.level_up_cards_at_full_width:
		return
	var width := (
		float(ui_config.level_up_card_min_width_px * ui_config.level_up_cards_at_full_width)
		/ float(count)
	)
	for card in _cards.get_children():
		(card as Control).custom_minimum_size.x = width
