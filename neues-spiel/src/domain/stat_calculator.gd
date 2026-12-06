class_name StatCalculator
extends RefCounted
## Reine, seiteneffektfreie Berechnung der Endwerte (PRD_Charakter_Werte_Ausruestung Abschnitt 5).
## Reihenfolge je Wert:
## 1. summe = basis + Σ flat-Boni
## 2. ergebnis = summe × (1 + Σ percent-Boni)
## 3. ergebnis auf [min, max] aus der `CharacterConfig` begrenzen
##
## Die Configs kommen als Parameter (Regel 5), nichts wird gelesen oder verändert.


## Die Basiswerte jedes Charakters: direkt die Defaults aus der `CharacterConfig`. Bewusst nicht im
## Spielstand gespeichert - eine Änderung der Config wirkt so sofort für jeden Charakter, nicht
## nur für neu angelegte. Liefert jedes Mal einen neuen Block.
static func create_base_stats(character_config: CharacterConfig) -> StatBlock:
	var base_stats := StatBlock.new()
	for definition in Stats.get_definitions():
		var default_value := character_config.get_range(definition.key).default_value
		base_stats.set_value(definition.key, default_value)
	return base_stats


## Die Werte eines Items nach Upgrades: jeder einzelne Wert wächst um `bonus_percent` Prozent
## (0 = unverändert). Eine einzige Stelle dafür (zusammen mit `_upgrade_factor`), damit
## Charakterwerte und Item-Anzeige nie auseinanderlaufen.
## `frame_bonus` ist der Bonus der Rahmen je Wert (0,25 = +25 %, `null` = keiner), `quality_factor`
## der Faktor der Qualität der Instanz (1.0 = Normal), `refine_bonus` die Veredelung durch eine
## Essenz je Wert (`null` = keine). Reihenfolge: Basiswert x Qualität x (1 + Upgrade-%) x
## (1 + Veredelung des Werts) x (1 + Rahmenbonus des Werts).
static func scale_item_stats(
	item_stats: StatBlock,
	bonus_percent: float,
	frame_bonus: StatBlock = null,
	quality_factor: float = 1.0,
	refine_bonus: StatBlock = null
) -> StatBlock:
	var item_factor := quality_factor * _upgrade_factor(bonus_percent)
	var scaled_stats := StatBlock.new()
	for definition in Stats.get_definitions():
		var frame_factor := 1.0
		if frame_bonus != null:
			frame_factor += frame_bonus.get_value(definition.key)
		var refine_factor := 1.0
		if refine_bonus != null:
			refine_factor += refine_bonus.get_value(definition.key)
		scaled_stats.set_value(
			definition.key,
			item_stats.get_value(definition.key) * item_factor * refine_factor * frame_factor
		)
	return scaled_stats


## `equipment_stats_by_item_id` ordnet jeder Ausrüstungs-ID ihre flachen Boni zu. Item-IDs ohne
## Eintrag wirken nicht. `passive_percent` sind die Prozent-Boni des Passivbaums (-0,4 = 40 %
## weniger, Schlüsselknoten Glaskanone), `null` = keine. `frame_flat_bonus` ist der feste Bonus der
## Rahmen-Typen mit Bonus je Feld (`FrameBonusResult.flat_bonus`); er zählt als flacher Bonus und
## als Rahmenbonus, `null` = keiner.
static func compute_stats(
	base_stats: StatBlock,
	active_items: Array[ActiveItem],
	equipment_stats_by_item_id: Dictionary[String, StatBlock],
	character_config: CharacterConfig,
	passive_bonus: StatBlock = null,
	passive_percent: StatBlock = null,
	frame_flat_bonus: StatBlock = null
) -> FinalStats:
	var final_stats := FinalStats.new()
	for definition in Stats.get_definitions():
		var breakdown := _compute_breakdown(
			definition.key,
			base_stats.get_value(definition.key),
			active_items,
			equipment_stats_by_item_id,
			character_config.get_range(definition.key),
			passive_bonus.get_value(definition.key) if passive_bonus != null else 0.0,
			passive_percent.get_value(definition.key) if passive_percent != null else 0.0,
			frame_flat_bonus.get_value(definition.key) if frame_flat_bonus != null else 0.0
		)
		final_stats.set_breakdown(definition.key, breakdown)
	return final_stats


static func _compute_breakdown(
	stat_key: Stats.StatKey,
	base_value: float,
	active_items: Array[ActiveItem],
	equipment_stats_by_item_id: Dictionary[String, StatBlock],
	stat_range: StatRange,
	passive_value: float,
	passive_percent: float,
	frame_flat_value: float
) -> StatBreakdown:
	# Der Passivbaum zählt wie ein flacher Bonus der Ausrüstung (früher die Meilensteine):
	# im Dungeon also gewichtet, nicht wie ein Basiswert.
	var flat_bonus := passive_value + frame_flat_value
	var frame_bonus := frame_flat_value
	# Items geben nur flache Boni; die einzige Quelle für percent_bonus sind Schlüsselknoten des
	# Passivbaums (seit 15.11.2026, Glaskanone).
	var percent_bonus := passive_percent

	for active_item in active_items:
		var item_value := 0.0
		if equipment_stats_by_item_id.has(active_item.item_id):
			item_value = equipment_stats_by_item_id[active_item.item_id].get_value(stat_key)
		if active_item.rolled_stats != null:
			item_value += active_item.rolled_stats.get_value(stat_key)
		if item_value == 0.0:
			continue
		var upgraded_value := (
			item_value
			* active_item.quality_factor
			* _upgrade_factor(active_item.upgrade_bonus_percent)
			* active_item.get_refine_factor(stat_key)
		)
		var frame_factor := active_item.get_frame_factor(stat_key)
		flat_bonus += upgraded_value * frame_factor
		frame_bonus += upgraded_value * (frame_factor - 1.0)

	var total := _clamp_to_range((base_value + flat_bonus) * (1.0 + percent_bonus), stat_range)
	return StatBreakdown.create(
		base_value, flat_bonus, percent_bonus, total, frame_bonus, passive_value
	)


## Faktor eines Upgrade-Bonus: 0 % = 1.0, 15 % = 1.15.
static func _upgrade_factor(bonus_percent: float) -> float:
	return 1.0 + bonus_percent / 100.0


## Erst die Untergrenze, dann die Obergrenze (wie in TheIdle). max_value = INF ist "kein Cap".
static func _clamp_to_range(value: float, stat_range: StatRange) -> float:
	return minf(maxf(value, stat_range.min_value), stat_range.max_value)
