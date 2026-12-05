class_name RuneCatalog
extends Resource
## Alle Runen (PRD Stäbe/Runen/Passivbaum 5) und ihre Regeln. Jede Rune ist zugleich ein Item im
## Lager (`RuneItemDef`); die Items entstehen aus den Definitionen, nicht als einzelne `.tres`.

## Stufen, Verschmelzen, Namen der Items.
@export var config: RuneConfig
## Wortlaute und Aussehen des Runen-Fensters und der Infokästen.
@export var ui: RuneUiConfig
## Woher Runen fallen: Truhen und Boss-Sieg.
@export var drops: RuneDropConfig
## Schwarzglut: Item, Quellen und Zerlegen einer Rune (PRD Barriere/Schwarzglut/Verderben 5).
@export var black_ember: BlackEmberConfig
## Verderben: Kosten, Ausgänge und Zusatzboni (PRD Barriere/Schwarzglut/Verderben 6).
@export var corruption: RuneCorruptionConfig
## Wie ein gebundener Zauber wirkt, wenn ein Auslöser ihn zündet (PRD Zauber, Auslöser,
## Runenwörter 5.2).
@export var bound_spell: BoundSpellConfig
## Optik der Auslöser: Lichtfaden, Widerhall, Nova, Überladung (PRD Zauber, Auslöser, Runenwörter
## 5.5, Etappe 12).
@export var trigger_look: TriggerFxLook
## Die Runenwörter: Runenfolgen mit Zusatzregel (PRD Zauber, Auslöser, Runenwörter 6).
@export var words: RuneWordCatalog
## Die Fertigkeits-Runen.
@export var skill_runes: Array[SkillRuneDef] = []
## Die Unterstützungs-Runen in der Reihenfolge des Regeln-Fensters.
@export var support_runes: Array[SupportRuneDef] = []
## Die Auslöser-Runen für den Auslöser-Platz der Boss-Stäbe (PRD Zauber, Auslöser, Runenwörter
## 5.3), in der Reihenfolge des Regeln-Fensters.
@export var trigger_runes: Array[TriggerRuneDef] = []

var _items: Dictionary[String, RuneItemDef] = {}
var _corrupted_items: Dictionary[String, CorruptedRuneItemDef] = {}
var _trigger_items: Dictionary[String, TriggerRuneItemDef] = {}


## Die Fertigkeits-Rune mit dieser Kennung, oder `null`.
func get_skill_rune(rune_id: StringName) -> SkillRuneDef:
	for rune in skill_runes:
		if rune != null and rune.id == rune_id:
			return rune
	return null


## Die Unterstützungs-Rune mit dieser Kennung, oder `null`.
func get_support_rune(rune_id: StringName) -> SupportRuneDef:
	for rune in support_runes:
		if rune != null and rune.id == rune_id:
			return rune
	return null


## Die Auslöser-Rune mit dieser Kennung, oder `null`.
func get_trigger_rune(rune_id: StringName) -> TriggerRuneDef:
	for rune in trigger_runes:
		if rune != null and rune.id == rune_id:
			return rune
	return null


## Die Item-IDs aller Auslöser-Runen: jede auf jeder Stufe bis `RuneConfig.max_level`.
func get_trigger_item_ids() -> Array[String]:
	var item_ids: Array[String] = []
	for rune in trigger_runes:
		if rune == null or config == null:
			continue
		for level in range(1, config.max_level + 1):
			item_ids.append(TriggerRuneItemDef.item_id_for(rune.id, level))
	return item_ids


## Das Item einer Auslöser-Rune mit dieser ID, oder `null`.
func get_trigger_item(item_id: String) -> TriggerRuneItemDef:
	if _items.is_empty():
		_build_items()
	return _trigger_items.get(item_id)


## Die Item-IDs aller Runen: erst die Fertigkeits-Runen, dann jede Unterstützungs-Rune auf jeder
## Stufe.
func get_item_ids() -> Array[String]:
	var item_ids: Array[String] = []
	for rune in skill_runes:
		if rune != null:
			item_ids.append(RuneItemDef.skill_item_id(rune.id))
	for rune in support_runes:
		if rune == null or config == null:
			continue
		for level in range(1, config.max_level + 1):
			item_ids.append(RuneItemDef.support_item_id(rune.id, level))
	return item_ids


## Das Item mit dieser ID (einmal erzeugt, dann dasselbe), oder `null`, wenn es keine Rune ist.
func get_item(item_id: String) -> RuneItemDef:
	if _items.is_empty():
		_build_items()
	return _items.get(item_id)


## Das Item einer verderbten Rune mit dieser ID (PRD Barriere/Schwarzglut/Verderben 6.6), oder
## `null`.
func get_corrupted_item(item_id: String) -> CorruptedRuneItemDef:
	if _items.is_empty():
		_build_items()
	return _corrupted_items.get(item_id)


## Der Stapel, die verderbte Rune oder die Auslöser-Rune mit dieser ID, oder `null`.
func find_item(item_id: String) -> ItemDef:
	var rune_item := get_item(item_id)
	if rune_item != null:
		return rune_item
	var corrupted := get_corrupted_item(item_id)
	return corrupted if corrupted != null else get_trigger_item(item_id)


## Die Form jedes Runen-Items, auch der verderbten (Item-ID -> Form).
func get_item_shapes() -> Dictionary[String, ItemShape]:
	if _items.is_empty():
		_build_items()
	var shapes: Dictionary[String, ItemShape] = {}
	for item_id in _items:
		shapes[item_id] = _items[item_id].get_shape()
	for item_id in _corrupted_items:
		shapes[item_id] = _corrupted_items[item_id].get_shape()
	for item_id in _trigger_items:
		shapes[item_id] = _trigger_items[item_id].get_shape()
	return shapes


## Prüft sich selbst (Regel 8): die Regeln, jede Rune, keine doppelte Kennung.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if config == null:
		problems.append("config fehlt.")
		return problems
	for config_problem in config.validate():
		problems.append("config: %s" % config_problem)
	if drops == null:
		problems.append("drops fehlt.")
	else:
		for drop_problem in drops.validate(self):
			problems.append("drops: %s" % drop_problem)
	if black_ember == null:
		problems.append("black_ember fehlt.")
	else:
		for ember_problem in black_ember.validate(self):
			problems.append("black_ember: %s" % ember_problem)
	if corruption == null:
		problems.append("corruption fehlt.")
	else:
		for corruption_problem in corruption.validate(self):
			problems.append("corruption: %s" % corruption_problem)
	if bound_spell == null:
		problems.append("bound_spell fehlt.")
	else:
		for bound_problem in bound_spell.validate():
			problems.append("bound_spell: %s" % bound_problem)
	if trigger_look == null:
		problems.append("trigger_look fehlt.")
	else:
		for look_problem in trigger_look.validate():
			problems.append("trigger_look: %s" % look_problem)
	if words == null:
		problems.append("words fehlt.")
	else:
		for word_problem in words.validate(self):
			problems.append("words: %s" % word_problem)
	if ui == null:
		problems.append("ui fehlt.")
	else:
		for ui_problem in ui.validate():
			problems.append("ui: %s" % ui_problem)
	if skill_runes.is_empty():
		problems.append("skill_runes ist leer.")
	var seen: Dictionary[StringName, bool] = {}
	for index in skill_runes.size():
		var skill_rune := skill_runes[index]
		if skill_rune == null:
			problems.append("skill_runes[%d] fehlt." % index)
			continue
		for rune_problem in skill_rune.validate():
			problems.append('skill_runes[%d] "%s": %s' % [index, skill_rune.id, rune_problem])
		if seen.has(skill_rune.id):
			problems.append('Kennung "%s" ist doppelt.' % skill_rune.id)
		seen[skill_rune.id] = true
	for index in support_runes.size():
		var support_rune := support_runes[index]
		if support_rune == null:
			problems.append("support_runes[%d] fehlt." % index)
			continue
		for rune_problem in support_rune.validate(config.max_effective_level):
			problems.append('support_runes[%d] "%s": %s' % [index, support_rune.id, rune_problem])
		if seen.has(support_rune.id):
			problems.append('Kennung "%s" ist doppelt.' % support_rune.id)
		seen[support_rune.id] = true
	for index in trigger_runes.size():
		var trigger_rune := trigger_runes[index]
		if trigger_rune == null:
			problems.append("trigger_runes[%d] fehlt." % index)
			continue
		for rune_problem in trigger_rune.validate(config.max_level):
			problems.append('trigger_runes[%d] "%s": %s' % [index, trigger_rune.id, rune_problem])
		if seen.has(trigger_rune.id):
			problems.append('Kennung "%s" ist doppelt.' % trigger_rune.id)
		seen[trigger_rune.id] = true
	return problems


func _build_items() -> void:
	if config == null:
		return
	for rune in skill_runes:
		if rune != null:
			var item := RuneItemDef.create_skill(rune, config)
			_items[item.id] = item
	for rune in support_runes:
		if rune == null:
			continue
		for level in range(1, config.max_level + 1):
			var item := RuneItemDef.create_support(rune, level, config)
			_items[item.id] = item
		for level in range(1, config.max_item_level + 1):
			var corrupted := CorruptedRuneItemDef.create(rune, level, config)
			_corrupted_items[corrupted.id] = corrupted
	for rune in trigger_runes:
		if rune == null:
			continue
		for level in range(1, config.max_level + 1):
			var trigger_item := TriggerRuneItemDef.create(rune, level, config)
			_trigger_items[trigger_item.id] = trigger_item
