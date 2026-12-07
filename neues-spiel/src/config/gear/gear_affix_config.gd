class_name GearAffixConfig
extends Resource
## Alle Affixe der Ausrüstung und die Pools je Item-Art (PRD Item-Affixe 4.1 bis 4.4). Ein Stück
## hat einen Grundwert und zwei Affixe; jeder der drei Plätze würfelt sein Tier im Fenster seiner
## Quelle (`GearSourceDef`) und darin seinen Wert.

## Die Item-Arten mit Grundwert und Affixen: Rüstung und Schmuck, nicht Stäbe und Rahmen.
const GEAR_SLOTS: Array[GridEquipmentItemDef.EquipmentSlot] = [
	GridEquipmentItemDef.EquipmentSlot.HEAD,
	GridEquipmentItemDef.EquipmentSlot.CHEST,
	GridEquipmentItemDef.EquipmentSlot.SHOULDERS,
	GridEquipmentItemDef.EquipmentSlot.LEGS,
	GridEquipmentItemDef.EquipmentSlot.HANDS,
	GridEquipmentItemDef.EquipmentSlot.FEET,
	GridEquipmentItemDef.EquipmentSlot.NECK,
	GridEquipmentItemDef.EquipmentSlot.RING,
]
## So viele Affixe trägt ein Stück neben seinem Grundwert.
const AFFIXES_PER_PIECE: int = 2

@export_group("Affixe")
## Alle Affixe. Jede `id` kommt einmal vor.
@export var affixes: Array[GearAffixDef] = []

@export_group("Pools")
## Je Item-Art ein Pool mit ihren Grundwerten und Affixen.
@export var pools: Array[GearAffixPoolDef] = []

@export_group("Start")
## Die sicheren Start-Teile einer neuen Figur (PRD 4.6): Die ersten Gegner, die sie tötet, lassen
## sie in dieser Reihenfolge fallen. Leer = keine.
@export var starter_pieces: Array[GearStarterPieceDef] = []

@export_group("Wartende Funde")
## Zeile im Inventar, wenn gefundene Ausrüstung keinen Platz im Lager hatte; Platzhalter `{count}`.
@export var pending_format: String = "{count} gefundene Ausrüstungsteile warten auf Platz im Lager"
## Dieselbe Zeile für genau ein Stück; Platzhalter `{count}`.
@export
var pending_one_format: String = "{count} gefundenes Ausrüstungsteil wartet auf Platz im Lager"
## Knopf daneben.
@export var pending_button_text: String = "Ins Lager legen"

@export_group("Würfeln")
## Der Grundwert eines Stücks ist so viel mal größer als derselbe Wert als Affix. Beispiel: 1,5.
@export var base_value_factor: float = 1.5
## Wie viel seltener ein Tier ist als das nächstschlechtere im selben Fenster (über 0, höchstens
## 1). Mit 0,5 fallen drei Tiers im Verhältnis 4 : 2 : 1 vom schlechtesten zum besten.
@export var better_tier_weight_factor: float = 0.5

@export_group("Anzeige")
## Zeile eines Charakterwerts im Infokasten; Platzhalter `{name}` (Name des Werts) und `{value}`
## (Wert mit Vorzeichen und Einheit), z. B. "Leben +31". Effekt-Affixe nehmen ihre `description`.
@export var stat_line_format: String = "{name} {value}"
## Tier und Bereich hinter dem Wert; Platzhalter `{tier}`, `{min}` und `{max}`, z. B. "(T2, 30–39)",
## und `{frame}` (leer oder `frame_format`). Der Bereich ist der rohe Bereich des Tiers, beim
## Grundwert mal `base_value_factor`.
@export var tier_format: String = "(T{tier}, {min}–{max}{frame})"
## Wie `tier_format`, für ein Stück ab Qualität Gut: Der Wert vorne enthält dann die Qualität, die
## Klammer nennt den Aufschlag; Platzhalter dazu `{quality}` (Prozent ohne Zeichen), z. B.
## "(T2, 30–39 · +20 % Qualität)" (Daniel 07.12.); dazu `{frame}` wie bei `tier_format`.
@export var quality_tier_format: String = "(T{tier}, {min}–{max} · +{quality} % Qualität{frame})"
## Der Rahmen in der Klammer, wenn ein Rahmen den Wert dieser Zeile verstärkt (der Wert vorne
## enthält ihn dann, wie in den Endwerten); Platzhalter `{frame}` (Prozent ohne Zeichen), z. B.
## " · +15 % Rahmen" (Daniel 07.12.). Ohne Rahmenbonus steht nichts.
@export var frame_format: String = " · +{frame} % Rahmen"
## Farbe des Tier-Vermerks je Tier, Index 0 = T1 (bester) bis Index 5 = T6: eine Familie in Rosa,
## von kräftig (T1) bis gedämpft (T6). Rosa, weil Grau, Grün, Blau, Violett und Gold schon die
## Qualitäten tragen und Rot Gefahr heißt. Die Farbe ist nie der einzige Träger: „T2“ steht immer
## als Text daneben.
@export var tier_colors: Array[Color] = [
	Color(1.0, 0.42, 0.78),
	Color(0.95, 0.50, 0.79),
	Color(0.89, 0.56, 0.78),
	Color(0.82, 0.60, 0.75),
	Color(0.76, 0.62, 0.72),
	Color(0.70, 0.63, 0.68),
]
## Hintergrund des Infokastens (Theme `TooltipPanel`), gegen den `validate` die Tier-Farben prüft.
## Ein halb durchsichtiger Hintergrund wird über Weiß gelegt gerechnet (der ungünstigste Fall).
@export var tooltip_background_color: Color = Color(0, 0, 0, 0.9019608)
## Kleinster Kontrast der Tier-Farben zum Hintergrund (Regel 14: 4,5 : 1).
@export var min_tier_contrast: float = 4.5
## Überschrift des Blocks im Charakter-Fenster mit den Effekt- und Regel-Affixen des aktiven
## Rasters.
@export var bonus_panel_title: String = "Weitere Boni"

@export_group("Unikate")
## Aussehen und Texte der Unikate (PRD Boss-Ressourcen und Unikate 5.1). Pflicht, sobald ein Item
## ein Unikat ist.
@export var unique: UniqueConfig


## Der Affix mit dieser ID, oder `null`.
func get_affix(affix_id: StringName) -> GearAffixDef:
	for affix in affixes:
		if affix != null and affix.id == affix_id:
			return affix
	return null


## Der Pool dieser Item-Art, oder `null` (Stäbe, Rahmen).
func get_pool(equipment_slot: GridEquipmentItemDef.EquipmentSlot) -> GearAffixPoolDef:
	for pool in pools:
		if pool != null and pool.equipment_slot == equipment_slot:
			return pool
	return null


## Die Farbe des Tier-Vermerks für `tier` (1 bis 6); ohne Eintrag Weiß.
func get_tier_color(tier: int) -> Color:
	if tier < 1 or tier > tier_colors.size():
		return Color.WHITE
	return tier_colors[tier - 1]


## Der Hintergrund des Infokastens über Weiß gelegt: der hellste Grund, den der Text haben kann.
func get_tooltip_background_over_white() -> Color:
	return Color.WHITE.lerp(Color(tooltip_background_color, 1.0), tooltip_background_color.a)


## Bleiben bei dieser Item-Art neben jedem möglichen Grundwert genug Affixe, wenn von den
## Stückzahl-Affixen nur diese fallen dürfen? Eine Quelle (Dungeon, Boss) fragt das für sich.
func find_viability_problems(
	equipment_slot: GridEquipmentItemDef.EquipmentSlot, allowed_count_affix_ids: Array[StringName]
) -> Array[String]:
	var problems: Array[String] = []
	var pool := get_pool(equipment_slot)
	if pool == null:
		return problems
	for base_entry in pool.base_values:
		var usable := 0
		for entry in pool.affixes:
			if entry.affix_id == base_entry.affix_id:
				continue
			var affix := get_affix(entry.affix_id)
			if affix is CountGearAffixDef and not allowed_count_affix_ids.has(entry.affix_id):
				continue
			usable += 1
		if usable < AFFIXES_PER_PIECE:
			problems.append(
				(
					'Item-Art %s: Mit dem Grundwert "%s" bleiben nur %d Affixe (nötig sind %d).'
					% [_slot_name(equipment_slot), base_entry.affix_id, usable, AFFIXES_PER_PIECE]
				)
			)
	return problems


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if unique != null:
		for problem in unique.validate():
			problems.append("unique: %s" % problem)
	var seen_ids: Array[StringName] = []
	for affix_index in affixes.size():
		var affix := affixes[affix_index]
		if affix == null:
			problems.append("affixes[%d] fehlt." % affix_index)
			continue
		for problem in affix.validate():
			problems.append('Affix "%s": %s' % [affix.id, problem])
		if seen_ids.has(affix.id):
			problems.append('Die Affix-ID "%s" kommt mehrfach vor.' % affix.id)
		seen_ids.append(affix.id)
	problems.append_array(_find_pool_problems())
	for starter_index in starter_pieces.size():
		var starter := starter_pieces[starter_index]
		if starter == null:
			problems.append("starter_pieces[%d] fehlt." % starter_index)
			continue
		for problem in starter.validate():
			problems.append("starter_pieces[%d]: %s" % [starter_index, problem])
	for format_name: String in ["pending_format", "pending_one_format"]:
		if not String(get(format_name)).contains("{count}"):
			problems.append('%s braucht den Platzhalter "{count}".' % format_name)
	if pending_button_text.strip_edges().is_empty():
		problems.append("pending_button_text darf nicht leer sein.")
	problems.append_array(
		ConfigChecks.find_positive_problems("base_value_factor", base_value_factor)
	)
	problems.append_array(
		ConfigChecks.find_range_problems(
			"better_tier_weight_factor", better_tier_weight_factor, 0.01, 1.0
		)
	)
	problems.append_array(_find_display_problems())
	return problems


func _find_display_problems() -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(
		ConfigChecks.find_template_problems("stat_line_format", stat_line_format, ["name", "value"])
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"tier_format", tier_format, ["tier", "min", "max", "frame"]
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems(
			"quality_tier_format", quality_tier_format, ["tier", "min", "max", "quality", "frame"]
		)
	)
	problems.append_array(
		ConfigChecks.find_template_problems("frame_format", frame_format, ["frame"])
	)
	if bonus_panel_title.strip_edges().is_empty():
		problems.append("bonus_panel_title darf nicht leer sein.")
	if tier_colors.size() != GearAffixDef.TIER_COUNT:
		problems.append(
			(
				"tier_colors braucht %d Farben (hat %d)."
				% [GearAffixDef.TIER_COUNT, tier_colors.size()]
			)
		)
	var background := get_tooltip_background_over_white()
	for tier in range(1, tier_colors.size() + 1):
		var contrast := ColorContrast.ratio(get_tier_color(tier), background)
		if contrast < min_tier_contrast:
			problems.append(
				(
					"T%d: Die Farbe hat auf dem Infokasten nur %.1f : 1 Kontrast (nötig %.1f)."
					% [tier, contrast, min_tier_contrast]
				)
			)
	return problems


func _find_pool_problems() -> Array[String]:
	var problems: Array[String] = []
	for slot in GEAR_SLOTS:
		if get_pool(slot) == null:
			problems.append("Für die Item-Art %s fehlt ein Pool." % _slot_name(slot))
	var seen_slots: Array[GridEquipmentItemDef.EquipmentSlot] = []
	for pool_index in pools.size():
		var pool := pools[pool_index]
		if pool == null:
			problems.append("pools[%d] fehlt." % pool_index)
			continue
		var prefix := "Pool %s" % _slot_name(pool.equipment_slot)
		if seen_slots.has(pool.equipment_slot):
			problems.append("%s kommt mehrfach vor." % prefix)
		seen_slots.append(pool.equipment_slot)
		for problem in pool.validate():
			problems.append("%s: %s" % [prefix, problem])
		for entry in pool.base_values + pool.affixes:
			if entry != null and entry.affix_id != &"" and get_affix(entry.affix_id) == null:
				problems.append('%s: Den Affix "%s" gibt es nicht.' % [prefix, entry.affix_id])
		for entry in pool.base_values:
			if entry == null or get_affix(entry.affix_id) == null:
				continue
			if not get_affix(entry.affix_id) is StatGearAffixDef:
				problems.append(
					'%s: Der Grundwert "%s" ist kein Charakterwert.' % [prefix, entry.affix_id]
				)
	return problems


func _slot_name(equipment_slot: GridEquipmentItemDef.EquipmentSlot) -> String:
	return GridEquipmentItemDef.EquipmentSlot.keys()[equipment_slot]
