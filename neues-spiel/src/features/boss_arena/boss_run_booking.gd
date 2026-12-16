class_name BossRunBooking
extends RefCounted
## Das Buchen des Ergebnisses eines Boss-Kampfs in den Spielstand (aus `BossArena` ausgelöst, damit
## die Arena Platz behält): Schaden, Spielzeit und besiegte Ziele (`GameState.record_combat_totals`)
## und das Ergebnis gegen den Boss (`record_boss_result`). Gebucht wird erst am Ende, nie während
## des Kampfes; der Schaden zählt auch bei einer Niederlage. Ein Fehlschlag (unbekannter Boss, kein
## Spiel geladen) kann nur ein Fehler der Daten oder des Codes sein: Er wird mit Code geloggt, nie
## mit Spielstandinhalten. Nach einem Sieg zieht `book_victory_loot` die Item-Auswahl und bucht das
## Material des Bosses samt Rune und Schwarzglut, dazu mit Glück ein Unikat.


## Bucht den Kampf. `defeated_targets`: die besiegten Ziele (der Boss, beim Seelenhirten auch
## Opferseelen und Schildträger); sie zählen als Kills des Start-Zaubers (Kills je Zauber, PRD
## Kettenblitz/Pulsschlag F1), auch wenn der gebundene Zauber den letzten Treffer setzt: Die Arena
## merkt sich nicht, wessen Treffer getötet hat (PRD Talentbäume der Zauber, Etappe 1), und für das
## Charakter-Level. Gibt die Berichte für den Ergebnis-Bildschirm
## zurück. `tier` ist die Stufe des Kampfs (PRD Balancing-Leiter 7.1).
static func book(
	boss_id: String,
	is_victory: bool,
	damage_dealt: float,
	fight_time_ms: int,
	defeated_targets: int,
	tier: int = 1
) -> CombatRunReports:
	var spell_source := DungeonAbility.get_source_id(GameState.get_start_ability_id())
	var spell_kills_before := GameState.get_mastery_progress(spell_source).total_kills
	var total_kills_before := GameState.get_meta_progression().total_kill_count
	var active_rows_before := _get_active_rows()
	var unlocked_before := DungeonUnlockHint.list_unlocked()
	var spell_kills: Dictionary[StringName, int] = {}
	if defeated_targets > 0:
		spell_kills[spell_source] = defeated_targets
	_log_failure(
		GameState.record_combat_totals(
			CombatRunTotals.create(damage_dealt, 0, fight_time_ms, 0, spell_kills, defeated_targets)
		),
		"Schaden",
		boss_id
	)
	_log_failure(
		GameState.record_boss_result(
			boss_id,
			is_victory,
			fight_time_ms,
			int(Time.get_unix_time_from_system()),
			BuildInfoAdapter.get_version(),
			tier
		),
		"Ergebnis",
		boss_id
	)
	var skill_rune_hint := GameState.grant_owed_skill_runes().describe(
		GameState.game_content.runes.ui
	)
	var tablet_hint := GameState.grant_owed_rune_tablets().describe(GameState.game_content)
	return CombatRunReports.create(
		GameState.build_mastery_report(spell_source, spell_kills_before),
		GameState.build_level_up_report(total_kills_before),
		"",
		DungeonUnlockHint.join(
			PackedStringArray(
				[
					DungeonUnlockHint.describe_new(unlocked_before),
					_describe_grown_grid(active_rows_before),
					skill_rune_hint,
					tablet_hint
				]
			)
		)
	)


static func _get_active_rows() -> int:
	return GameState.save_data.holdings.growth.active_rows if GameState.has_game() else 0


## Der Hinweis, wenn dieser Sieg das aktive Raster vergrößert hat (PRD Gold 3.4b); sonst leer.
static func _describe_grown_grid(rows_before: int) -> String:
	if _get_active_rows() <= rows_before:
		return ""
	var game_content := GameState.game_content
	var grid_size := (
		GameState.save_data.holdings.get_container_def(ContainerIds.ACTIVE, game_content).size
	)
	return game_content.inventory_grid_config.active_grid_growth.unlocked_format.format(
		{"width": grid_size.x, "height": grid_size.y}
	)


## Nach einem Sieg (PRD_Beute_Fortschrittskette 4.5): zieht die Item-Auswahl wie bisher, würfelt
## danach mit demselben Zufall das Material des Bosses (so bleibt die Auswahl, wie sie war), legt es
## sofort in Taschen und Lager wie die Dungeon-Beute und merkt sich das erste Eisenerz. Zuletzt,
## zusätzlich zur Auswahl, der Fund eines Unikats (`_book_uniques`). `loot_multiplier`: der
## Beute-Bonus der Bedingungen auf Materialmenge, Runen- und Unikat-Chance.
static func book_victory_loot(
	encounter: BossEncounterConfig,
	tier: int,
	rng: RandomNumberGenerator,
	loot_multiplier: float = 1.0
) -> BossVictoryLoot:
	var offer := roll_loot_offer(encounter, tier, rng)
	var material := _roll_material(encounter, tier, rng, loot_multiplier)
	_log_failure(GameState.collect_dungeon_loot(material), "Material", encounter.boss_id)
	var hint := GameState.note_first_iron(material)
	var uniques := _book_uniques(encounter.boss_id, tier, rng, loot_multiplier)
	return BossVictoryLoot.create(offer, material, hint, uniques)


## Das Unikat des Bosses (PRD Boss-Ressourcen und Unikate 5.5, `UniqueFind`): würfelt nach Material,
## Rune und Schwarzglut, speichert den Zähler des Pech-Ausgleichs und legt einen Fund ins Lager; bei
## vollem Lager wartet er (`collect_dungeon_gear`) und gilt trotzdem als gefunden.
static func _book_uniques(
	boss_id: String, tier: int, rng: RandomNumberGenerator, loot_multiplier: float
) -> Array[GearDrop]:
	var content := GameState.game_content
	var drops: Array[GearDrop] = []
	if content.dungeon == null or content.dungeon.pity_rules == null:
		return drops
	var pity := PityState.create(
		content.dungeon.pity_rules, GameState.get_meta_progression().loot_pity
	)
	drops = UniqueFind.roll(boss_id, tier, content, pity, rng, loot_multiplier)
	_log_failure(
		GameState.record_loot_pity(pity.get_persistent_misses()), "Pech-Ausgleich", boss_id
	)
	if not drops.is_empty():
		_log_failure(GameState.collect_dungeon_gear(drops), "Unikat", boss_id)
	return drops


## Die Item-Auswahl nach dem Sieg (`rollBossLootOffer`); `null`, wenn der Boss keine Beute hat. Die
## Stufe bringt mehr Karten und eine bessere Qualität (PRD Balancing-Leiter 7.3).
static func roll_loot_offer(
	encounter: BossEncounterConfig, tier: int, rng: RandomNumberGenerator
) -> BossLootOffer:
	var loot_table := GameState.game_content.get_boss_loot_table(encounter.boss_id)
	if loot_table == null:
		return null
	var tier_def := encounter.tiers.get_tier(tier) if encounter.tiers else null
	if tier_def == null:
		return BossLootOffer.roll(
			loot_table, rng, 0, ItemQuality.Tier.NORMAL, GameState.game_content, tier
		)
	return BossLootOffer.roll(
		loot_table,
		rng,
		tier_def.extra_offered_items,
		tier_def.loot_quality,
		GameState.game_content,
		tier
	)


## Das Material des Bosses (`material_loot`, ohne Pech-Ausgleich).
static func _roll_material(
	encounter: BossEncounterConfig, tier: int, rng: RandomNumberGenerator, loot_multiplier: float
) -> Dictionary[String, int]:
	var material: Dictionary[String, int] = {}
	if encounter.material_loot != null:
		var no_pity := PityState.create(PityRulesConfig.new())
		for rolled_drop in LootRoller.roll(
			encounter.material_loot, tier, loot_multiplier, no_pity, rng
		):
			material[rolled_drop.item_id] = rolled_drop.quantity
	return _with_black_ember(_with_rune(material, tier, rng, loot_multiplier), encounter, tier)


## Dazu mit etwas Glück eine Unterstützungs-Rune (PRD Stäbe/Runen/Passivbaum 5.8), bei jedem Boss,
## auch ohne eigenes Material.
static func _with_rune(
	material: Dictionary[String, int], tier: int, rng: RandomNumberGenerator, loot_multiplier: float
) -> Dictionary[String, int]:
	var rune_item_id := RuneDrop.roll_boss(tier, GameState.game_content.runes, rng, loot_multiplier)
	if not rune_item_id.is_empty():
		material[rune_item_id] = material.get(rune_item_id, 0) + 1
	return material


## Dazu die Schwarzglut des Sieges (PRD Barriere/Schwarzglut/Verderben 5): fest nach der Stufe,
## ein Boss ohne Stufen (der Archivar) gibt seine eigene Menge. Ohne Wurf, die übrige Beute bleibt
## gleich.
static func _with_black_ember(
	material: Dictionary[String, int], encounter: BossEncounterConfig, tier: int
) -> Dictionary[String, int]:
	var catalog := GameState.game_content.runes
	var quantity := BlackEmberDrop.for_boss(tier, encounter.tiers != null, catalog)
	if quantity > 0:
		var item_id := catalog.black_ember.item_id
		material[item_id] = material.get(item_id, 0) + quantity
	return material


static func _log_failure(booking_outcome: Outcome, booked_part: String, boss_id: String) -> void:
	if booking_outcome.is_ok:
		return
	push_error(
		(
			"%s: %s des Boss-Kampfes nicht gebucht (Boss %s). %s"
			% [booking_outcome.code, booked_part, boss_id, booking_outcome.message]
		)
	)
