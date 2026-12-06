class_name SaveData
extends RefCounted
## Der gesamte Spielstand als eine typisierte Klasse, Schema-Version 7 (`CharacterSaveData`, Schema
## v5, in characterSave.ts). `to_dict` und `from_dict` sind die einzige Dictionary-Grenze: Nur dort
## gibt es untypisierte Dictionaries, `from_dict` wandelt sofort in typisierte Klassen um und prüft
## die Struktur (`SaveDictReader`) und den Inhalt (`SaveContentCheck`).
##
## Nicht im Spielstand gegenüber Schema v5: `talents`, `activeAction`, `yieldProgress`,
## `accountResourceTotals`, `currentHp` (Beschluss 10), `baseStats`, `revision`. Neu: `boss_records`
## (Beschluss 9) und `boss_loot_claim_count` (Beschluss 27). Version 2 ergänzt Bestzeiten, Dungeon-
## Bestwerte und Spielzeit (Vorbereitung der Rangliste, keine TheIdle-Vorlage); ein Dokument der
## Version 1 hebt `SaveMigration` vor dem Lesen an.
##
## Version 7 (Inventar 2.0, PRD Inventar 6): Es gibt kein Mengen-Inventar mehr. Material liegt als
## Stapel (`count`) in den Rastern und in den Taschen (`bag_contents`, Instanz-ID der Tasche ->
## Einträge); `next_stack_number` liefert die IDs neuer Stapel. Ein Dokument der Version 6 hebt
## `SaveMigration` an; sein altes Mengen-Inventar steht dann kurz als `legacy_inventory` im
## Dokument, `SaveInventoryMigration` legt es nach dem Lesen in Taschen und Lager.
##
## Version 8 (Inventar 2.0, Phase C): Stationen (Schmelzofen) liegen als Items im Lager, die Fächer
## einer Station stehen wie Taschen in `bag_contents` (Name `<Instanz-ID>/<Fach>`). Ein Dokument der
## Version 7 hebt `SaveMigration` an; `from_dict` legt dann die Starter-Stationen ins Lager.
##
## Version 9: Die Schmiede liegt als zweite Station im Lager. Ein Dokument der Version 8 hebt
## `SaveMigration` an; `from_dict` legt wieder die fehlenden Starter-Stationen an.
##
## Version 10: Die Juwelier-Station liegt als dritte Station im Lager. Ein Dokument der Version 9
## hebt `SaveMigration` an; `from_dict` legt wieder die fehlenden Starter-Stationen an.
##
## Version 11 (PRD Feuerball-Talentbaum 7): `ability_mastery` hält je Fähigkeit die kumulativen
## Kills und die gewählten Optionen ihres Talentbaums. Ein Dokument der Version 10 bekommt einen
## leeren Block: Jede Fähigkeit beginnt bei 0 Kills ohne Wahl.
##
## Version 12 (PRD Account-Meilensteine 4.4): `meta_progression` hält die Gesamt-Kills über alle
## Läufe und Kämpfe und die verteilten Meilenstein-Punkte je Charakterwert. Ein Dokument der Version
## 11 bekommt einen leeren Block (0 Kills, keine Punkte).
##
## Version 14 (Passivbaum, Wunsch von Daniel vom 15.11.2026): `meta_progression.passive_nodes` hält
## die vergebenen Knoten; ein Dokument der Version 13 bekommt eine leere Liste.
##
## Version 15 (15.11.2026): Die Account-Meilensteine sind entfallen; `meta_progression` hält nur
## noch Gesamt-Kills und Knoten, `invested_points` fällt bei der Migration weg.
##
## Version 16 (PRD_Beute_Fortschrittskette 5, 14): `meta_progression.loot_pity` hält die Zähler des
## Pech-Ausgleichs der Beute (Schlüssel -> Fehlversuche); ein Dokument der Version 15 bekommt
## leere Zähler.
##
## Version 17 (PRD_Beute_Fortschrittskette 6): `meta_progression.first_iron_found` merkt sich, ob
## das erste Eisenerz gefunden (der Einmal-Hinweis gezeigt) ist; ein Dokument der Version 16 hat es
## noch nicht gefunden.
##
## Version 18 (PRD_Beute_Fortschrittskette 7.5): `account_stats` zählt die gebuchten Dungeon-Läufe
## und die Schatz-Goblins (erschienen, erlegt, entkommen); ein Dokument der Version 17 beginnt bei
## 0.
##
## Version 19 (PRD_Verbrauchsgueter_Verbannen 4.3, 9): `meta_progression.consumables` (Bestand an
## Verbrauchsgütern) und `first_consumable_found`; ein Dokument der Version 18 beginnt leer.
##
## Version 20 (PRD_Sockel_Praegen 10): `meta_progression.relics` (Würfe der Relikte im Lager,
## geprägte Relikte je Item, wartende Funde, Zähler der Instanz-IDs); ein Dokument der Version 19
## beginnt leer.
##
## Version 21 (PRD_Rahmen_Umrandung 5): `meta_progression.frame_types` (gewürfelter Typ je Rahmen);
## ein Dokument der Version 20 beginnt leer, seine Rahmen haben den festen Typ ihrer Instanz-ID.
##
## Version 22 (PRD Essenzen 5): `meta_progression.item_refinements` (Veredelung und Extra-Sockel
## je Stück); ein Dokument der Version 21 beginnt leer und bekommt die fehlenden Starter-Taschen.
##
## Version 23 (PRD Gold 5): `meta_progression.economy` (Gold, Ausbaustufen der Taschen und des
## Lagers); ein Dokument der Version 22 beginnt ohne.
##
## Version 24 (Talentbaum-Umbau): Im Feuerball-Baum gibt es einen neuen Rang 3; die Wahlen ab dem
## alten Rang 3 rücken eins weiter.
##
## Version 27 (PRD Stäbe/Runen/Passivbaum 6): `meta_progression.staff_runes` (die Runen je Stab);
## ein Dokument der Version 26 beginnt ohne, seine vergebenen Knoten des Passivbaums sind frei, und
## es bekommt wie ein neuer Charakter den Starter-Stab mit Fertigkeits-Rune (`StaffStarter`).
##
## Version 28 (PRD Barriere/Schwarzglut/Verderben 6.6): `meta_progression.corrupted_runes` (die
## verderbten Runen als Einzelstücke) und `instance_id` in jedem Runenplatz; ein Dokument der
## Version 27 beginnt ohne verderbte Runen, seine Runenplätze tragen gewöhnliche Runen (leer).
##
## Version 29 (PRD Berufungen und Passivbaum 4.1): `meta_progression.vocation` (gewählte Berufung
## und ihre vergebenen Knoten); ein Dokument der Version 28 beginnt ohne Berufung.
##
## Version 30 (PRD Berufungen und Passivbaum 5.8): gleiche Felder; der Passivbaum hat sieben Cluster
## mehr, ein Dokument der Version 29 beginnt mit leerem Baum (alle Punkte frei, Relikte bleiben).
##
## Version 31 (PRD Berufungen und Passivbaum 5.4): `meta_progression.passive_specializations` (die
## gewählten Meisterschaften je Thema); ein Dokument der Version 30 beginnt ohne Wahl.
##
## Version 32 (PRD Zauber, Auslöser, Runenwörter 4.9): gleiche Felder; der Passivbaum hat den
## Cluster Gefolge mehr, ein Dokument der Version 31 beginnt mit leerem Baum (`SaveMigration`).
##
## Version 33 (PRD Zauber, Auslöser, Runenwörter 5.1): Jeder Runensatz eines Stabs hat zusätzlich
## `bound_skill` (Bindungsplatz) und `trigger` (Auslöser-Platz, `{}` = frei).
##
## Version 34 (PRD Zauber, Auslöser, Runenwörter 6.2): `meta_progression.known_rune_words` (die
## bekannten Runenwörter); ein Dokument der Version 33 beginnt ohne bekanntes Wort.
##
## Seit dem 06.12.2026 lässt sich kein Dokument vor Version 35 mehr laden: Alle Spielstände wurden
## zurückgesetzt, die Kette der Stufen 1 bis 34 in `SaveMigration` ist entfernt (PRD Item-Affixe
## 6.4). Was oben über das Anheben älterer Dokumente steht, ist nur noch Geschichte.
##
## Version 35 (PRD Item-Affixe 6.2): `meta_progression.gear` (je Rüstungs- und Schmuckstück sein
## Grundwert, seine Affixe mit Tier und Wurf, seine Sockel und seine Herkunft). Die erste Version
## nach dem Zurücksetzen; ein Dokument der Version 34 wird abgelehnt.
##
## Version 36 (PRD Item-Affixe 4.6): `meta_progression.gear` hält die Stücke unter `pieces`, dazu
## `pending` (Funde, die auf Platz im Lager warten), `next_number` (Zähler der Instanz-IDs
## `loot-<n>`) und `starter_granted` (gefundene Start-Teile); ein Dokument der Version 35 wird
## angehoben.
##
## Wie die anderen Wertobjekte wird ein `SaveData` nie verändert; `GameState` (Phase 5) ersetzt
## seinen Stand durch ein neues Objekt.

## Version des Dokuments. Eine andere Version lehnt `from_dict` ab (UNKNOWN_SAVE_SCHEMA_VERSION).
const SCHEMA_VERSION: int = 36

# Namen der Felder im Dokument. Die Schreib- und die Leserichtung nutzen dieselben Namen.
const KEY_SCHEMA_VERSION: String = "schema_version"
const KEY_SKILLS: String = "skills"
const KEY_BAG_CONTENTS: String = "bag_contents"
const KEY_NEXT_STACK_NUMBER: String = "next_stack_number"
const KEY_ACTIVE_GRID: String = "active_grid"
const KEY_STORAGE_GRID: String = "storage_grid"
const KEY_ACCOUNT_STATS: String = "account_stats"
const KEY_ITEM_UPGRADES: String = "item_upgrades"
const KEY_BOSS_RECORDS: String = "boss_records"
const KEY_BOSS_LOOT_CLAIM_COUNT: String = "boss_loot_claim_count"
const KEY_DUNGEON_PROGRESS: String = "dungeon_progress"
const KEY_ITEM_QUALITIES: String = "item_qualities"
const KEY_ITEM_ARTWORK_EFFECTS: String = "item_artwork_effects"
const KEY_QUALITY_PITY: String = "quality_pity"
const KEY_ABILITY_MASTERY: String = "ability_mastery"
const KEY_META_PROGRESSION: String = "meta_progression"

## Level und XP von Schmelzen und Schmieden.
var skills: SkillSet
## Alles, was der Spieler besitzt: aktives Raster, Lager, Taschen-Inhalte und der Zähler der
## Stapel-IDs.
var holdings: ItemHoldings
## Items im aktiven Raster (zählen für die Charakterwerte).
var active_grid: Array[GridItemEntry]:
	get:
		return holdings.active_grid
## Items im Lager (Material als Stapel, Taschen, Ausrüstung).
var storage_grid: Array[GridItemEntry]:
	get:
		return holdings.storage_grid
## All-Time-Zähler (gefertigte Stücke, Schaden, Kills).
var account_stats: AccountStats
## Upgrade-Stufe je Item-Instanz (Instanz-ID -> Stufe). Eine fehlende Instanz hat Stufe 0.
var item_upgrades: Dictionary[String, int] = {}
## Versuche und Siege je Boss (`boss_id` -> `BossRecord`).
var boss_records: Dictionary[String, BossRecord] = {}
## Wie oft Boss-Beute abgeholt wurde; liefert die Instanz-IDs `boss-loot-<n>`.
var boss_loot_claim_count: int
## Höchste geschaffte und zuletzt gewählte Stufe je Dungeon (`dungeon_id` ->
## `DungeonProgressEntry`).
## Ein Dungeon ohne Eintrag hat keinen Fortschritt.
var dungeon_progress: Dictionary[String, DungeonProgressEntry] = {}
## Qualitätsstufe je Item-Instanz (Instanz-ID -> `ItemQuality.Tier` als Zahl). Eine fehlende Instanz
## ist Normal. Nur Instanzen mit Qualitätswurf stehen hier (PRD Crafting-Qualität 6).
var item_qualities: Dictionary[String, int] = {}
## Kunstwerk-Effekt je Item-Instanz (Instanz-ID -> Effekt-ID), nur bei Kunstwerken.
var item_artwork_effects: Dictionary[String, String] = {}
## Mitleids-Zähler je Beruf: Herstellungen mit Qualitätswurf ohne mindestens Meisterwerk. Ein Beruf
## ohne Eintrag steht auf 0.
var quality_pity: Dictionary[Skills.SkillType, int] = {}
## Fortschritt je Fähigkeit in ihrem Talentbaum (`AbilityHit.source_ability_id` ->
## `AbilityMasteryProgress`). Eine Fähigkeit ohne Eintrag hat 0 Kills und keine Wahl.
var ability_mastery: Dictionary[StringName, AbilityMasteryProgress] = {}
## Gesamt-Kills (Charakter-Level) und vergebene Knoten des Passivbaums.
var meta_progression: MetaProgressionState


static func create(
	skill_set: SkillSet,
	item_holdings: ItemHoldings,
	stats: AccountStats,
	upgrade_levels: Dictionary[String, int],
	records: Dictionary[String, BossRecord],
	claim_count: int,
	progress: Dictionary[String, DungeonProgressEntry] = {},
	qualities: Dictionary[String, int] = {},
	artwork_effects: Dictionary[String, String] = {},
	pity_counters: Dictionary[Skills.SkillType, int] = {},
	mastery: Dictionary[StringName, AbilityMasteryProgress] = {},
	meta: MetaProgressionState = null
) -> SaveData:
	assert(skill_set != null, "Der Spielstand braucht einen Skill-Stand.")
	assert(item_holdings != null, "Der Spielstand braucht seinen Besitz.")
	assert(stats != null, "Der Spielstand braucht die Account-Stats.")
	assert(claim_count >= 0, "Der Zähler der Beute-Abholungen ist nie negativ: %d" % claim_count)
	var save_data := SaveData.new()
	save_data.skills = skill_set
	save_data.holdings = item_holdings
	save_data.account_stats = stats
	save_data.item_upgrades = upgrade_levels
	save_data.boss_records = records
	save_data.boss_loot_claim_count = claim_count
	save_data.dungeon_progress = progress
	save_data.item_qualities = qualities
	save_data.item_artwork_effects = artwork_effects
	save_data.quality_pity = pity_counters
	save_data.ability_mastery = mastery
	save_data.meta_progression = meta if meta != null else MetaProgressionState.create_empty()
	return save_data


## Ein neuer Charakter (`create-character` in TheIdle): beide Skills auf Level 1, leeres aktives
## Raster, die Starter-Items und Taschen im Lager (`InventoryGrid.build_starter_storage_grid`),
## alle Zähler null.
static func create_new(game_content: GameContent) -> SaveData:
	return StaffStarter.ensure(
		create(
			SkillSet.create_initial(),
			ItemHoldings.create([], InventoryGrid.build_starter_storage_grid(game_content)),
			AccountStats.create_empty(),
			{},
			{},
			0
		),
		game_content
	)


## Ein Neustart von ganz vorne, der nur die Statistik behält (Daniel, 30.11.2026): Alles ist wie bei
## `create_new`, nur die Account-Stats (Spielzeit, Schaden, Kills, Bestwerte) und je Boss Versuche,
## Siege und Bestzeit stammen von hier. Die geschafften Boss-Stufen, Freischaltungen, Talentbäume
## und Funde der Enzyklopädie gehen; Level und Passivbaum nach der Config
## (`MetaProgressionReset.on_soft_reset`).
func restarted_keeping_records(game_content: GameContent) -> SaveData:
	var restarted := (
		SaveData
		. create_new(game_content)
		. with_account_stats(account_stats)
		. with_boss_records(BossRecord.without_cleared_tiers(boss_records))
		. with_meta_progression(
			MetaProgressionReset.on_soft_reset(
				meta_progression, game_content.meta_progression.reset
			)
		)
	)
	# Die Meta-Progression kommt von hier; der neue Starter-Stab braucht wieder seine Rune.
	return StaffStarter.ensure(restarted, game_content)


## Das Dokument (aus der Datei) als Spielstand: erst lesen und die Form prüfen
## (`SaveDictReader`), dann gegen den Inhalt prüfen (`SaveContentCheck`), dann
## die Raster reparieren (`InventoryGrid.repair_grid_layouts`, in der Referenz
## `withRepairedGrids`: Items,
## die nach einer Änderung der Item-Formen über den Rand ragen oder überlappen, rücken an die erste
## freie Stelle; danach Taschen und Fächer, `InventoryGrid.repair_containers`). Erfolg ist ein
## `LoadedSave`, ein Fehlschlag ein `Outcome.failure()` mit
## stabilem `SAVE_*`-Code (siehe `ErrorCodes`). Das übergebene Dokument bleibt unverändert.
## Gegenstück: `to_dict`.
static func from_dict(raw_data: Variant, game_content: GameContent) -> Outcome:
	var read_outcome := SaveDictReader.read(raw_data)
	if not read_outcome.is_ok:
		return read_outcome
	var read_save_data := (read_outcome as LoadedSave).save_data.with_growth(game_content)

	var content_outcome := SaveContentCheck.check(read_save_data, game_content)
	if not content_outcome.is_ok:
		return content_outcome
	read_save_data = StaffRuneCleanup.clean(
		read_save_data._with_repaired_grids(game_content), game_content
	)
	return LoadedSave.create(StaffStarter.ensure(read_save_data, game_content))


## Der Schlüssel eines Skills im Dokument ("smelting", "smithing", "jewelcrafting").
static func get_skill_key(skill_type: Skills.SkillType) -> String:
	return Skills.get_key_name(skill_type).to_lower()


## Ein neues `SaveData`, in dem genau ein Teil ausgetauscht ist (`with_*`). Alle anderen Teile
## sind dieselben Objekte wie hier (nichts wird kopiert), dieses bleibt unverändert. `GameState`
## ersetzt damit nach jeder Aktion seinen Stand.
func with_skills(new_skills: SkillSet) -> SaveData:
	return SaveData.create(
		new_skills,
		holdings,
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


func with_holdings(new_holdings: ItemHoldings) -> SaveData:
	return SaveData.create(
		skills,
		new_holdings,
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


## Derselbe Stand mit den zusätzlichen Zeilen, die sich aus ihm ergeben (`ContainerGrowth.derive`);
## ohne Änderung derselbe Stand.
func with_growth(game_content: GameContent) -> SaveData:
	var growth := ContainerGrowth.derive(self, game_content)
	if growth.equals(holdings.growth):
		return self
	return with_holdings(growth.apply_to(holdings))


func with_active_grid(new_active_grid: Array[GridItemEntry]) -> SaveData:
	return SaveData.create(
		skills,
		holdings.with_active_grid(new_active_grid),
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


func with_storage_grid(new_storage_grid: Array[GridItemEntry]) -> SaveData:
	return SaveData.create(
		skills,
		holdings.with_storage_grid(new_storage_grid),
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


func with_account_stats(new_account_stats: AccountStats) -> SaveData:
	return SaveData.create(
		skills,
		holdings,
		new_account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


func with_item_upgrades(new_item_upgrades: Dictionary[String, int]) -> SaveData:
	return SaveData.create(
		skills,
		holdings,
		account_stats,
		new_item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


func with_boss_records(new_boss_records: Dictionary[String, BossRecord]) -> SaveData:
	return SaveData.create(
		skills,
		holdings,
		account_stats,
		item_upgrades,
		new_boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


func with_dungeon_progress(new_progress: Dictionary[String, DungeonProgressEntry]) -> SaveData:
	return SaveData.create(
		skills,
		holdings,
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		new_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


func with_boss_loot_claim_count(new_claim_count: int) -> SaveData:
	return SaveData.create(
		skills,
		holdings,
		account_stats,
		item_upgrades,
		boss_records,
		new_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


## Ein neuer Stand mit diesen Qualitätsdaten (Stufen, Kunstwerk-Effekte, Mitleids-Zähler).
func with_quality_data(
	new_item_qualities: Dictionary[String, int],
	new_item_artwork_effects: Dictionary[String, String],
	new_quality_pity: Dictionary[Skills.SkillType, int]
) -> SaveData:
	return SaveData.create(
		skills,
		holdings,
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		new_item_qualities,
		new_item_artwork_effects,
		new_quality_pity,
		ability_mastery,
		meta_progression
	)


func with_ability_mastery(new_mastery: Dictionary[StringName, AbilityMasteryProgress]) -> SaveData:
	return SaveData.create(
		skills,
		holdings,
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		new_mastery,
		meta_progression
	)


func with_meta_progression(new_meta: MetaProgressionState) -> SaveData:
	return SaveData.create(
		skills,
		holdings,
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		new_meta
	)


## Dieser Stand ohne Qualität und Kunstwerk-Effekt der Instanz (beim Zerstören). Der Mitleids-Zähler
## gehört dem Beruf und bleibt. Ohne Eintrag für die Instanz ist es derselbe Stand.
func without_quality_of(instance_id: String) -> SaveData:
	if not item_qualities.has(instance_id) and not item_artwork_effects.has(instance_id):
		return self
	var remaining_qualities: Dictionary[String, int] = item_qualities.duplicate()
	remaining_qualities.erase(instance_id)
	var remaining_effects: Dictionary[String, String] = item_artwork_effects.duplicate()
	remaining_effects.erase(instance_id)
	return with_quality_data(remaining_qualities, remaining_effects, quality_pity)


## Alle Einträge aller Container: das aktive Raster, das Lager, dann die Taschen.
func get_all_grid_entries() -> Array[GridItemEntry]:
	return holdings.get_all_entries()


## Das Dokument für die Datei: nur Zahlen, Texte, Listen und Dictionaries. Eine Kopie, die
## `SaveData` nicht mehr berührt. Gegenstück: `from_dict`.
func to_dict() -> Dictionary:
	var skills_document := {}
	for skill_type: Skills.SkillType in Skills.SkillType.values():
		var progress := skills.get_progress(skill_type)
		skills_document[get_skill_key(skill_type)] = {"level": progress.level, "xp": progress.xp}

	var boss_records_document := {}
	for boss_id in boss_records:
		boss_records_document[boss_id] = {
			"attempts": boss_records[boss_id].attempts,
			"wins": boss_records[boss_id].wins,
			"best_time_ms": boss_records[boss_id].best_time_ms,
			"best_time_at_unix": boss_records[boss_id].best_time_at_unix,
			"best_time_build": boss_records[boss_id].best_time_build,
			"highest_cleared_tier": boss_records[boss_id].highest_cleared_tier,
		}

	var dungeon_progress_document := {}
	for dungeon_id in dungeon_progress:
		dungeon_progress_document[dungeon_id] = {
			"highest_cleared_tier": dungeon_progress[dungeon_id].highest_cleared_tier,
			"last_selected_tier": dungeon_progress[dungeon_id].last_selected_tier,
		}

	return {
		KEY_SCHEMA_VERSION: SCHEMA_VERSION,
		KEY_SKILLS: skills_document,
		KEY_ACTIVE_GRID: _grid_to_array(active_grid),
		KEY_STORAGE_GRID: _grid_to_array(storage_grid),
		KEY_BAG_CONTENTS: _bag_contents_to_dictionary(),
		KEY_NEXT_STACK_NUMBER: holdings.next_stack_number,
		KEY_ACCOUNT_STATS:
		{
			"equipment_crafted_count": account_stats.equipment_crafted_count,
			"total_damage_dealt": account_stats.total_damage_dealt,
			"dungeon_kill_count": account_stats.dungeon_kill_count,
			"dungeon_best_survival_ms": account_stats.dungeon_best_survival_ms,
			"dungeon_best_kills": account_stats.dungeon_best_kills,
			"play_time_ms": account_stats.play_time_ms,
			"dungeon_run_count": account_stats.dungeon_run_count,
			"treasure_goblins_seen": account_stats.treasure_goblins.seen,
			"treasure_goblins_killed": account_stats.treasure_goblins.killed,
			"treasure_goblins_escaped": account_stats.treasure_goblins.escaped,
		},
		KEY_ITEM_UPGRADES: _int_map_to_dictionary(item_upgrades),
		KEY_BOSS_RECORDS: boss_records_document,
		KEY_BOSS_LOOT_CLAIM_COUNT: boss_loot_claim_count,
		KEY_DUNGEON_PROGRESS: dungeon_progress_document,
		KEY_ITEM_QUALITIES: _int_map_to_dictionary(item_qualities),
		KEY_ITEM_ARTWORK_EFFECTS: item_artwork_effects.duplicate(),
		KEY_QUALITY_PITY: _pity_to_dictionary(),
		KEY_ABILITY_MASTERY: _mastery_to_dictionary(),
		KEY_META_PROGRESSION: _meta_to_dictionary(),
	}


## Eine untypisierte Kopie: Das Dokument ist die Grenze zur Datei, dort gibt es keine Typen.
## Dieser Spielstand mit repariertem Raster-Layout; dasselbe Objekt, wenn nichts zu tun war.
func _with_repaired_grids(game_content: GameContent) -> SaveData:
	var layouts := GridLayouts.create(active_grid, storage_grid)
	var repaired_layouts := InventoryGrid.repair_grid_layouts(
		layouts, game_content, holdings.growth
	)
	var repaired_holdings := holdings
	if repaired_layouts != layouts:
		repaired_holdings = (
			holdings
			. with_active_grid(repaired_layouts.active_grid)
			. with_storage_grid(repaired_layouts.storage_grid)
		)
	# Danach Taschen und Fächer: Was dort nicht mehr passt, kommt ins (schon reparierte) Lager.
	repaired_holdings = InventoryGrid.repair_containers(repaired_holdings, game_content)
	if repaired_holdings == holdings:
		return self
	return SaveData.create(
		skills,
		repaired_holdings,
		account_stats,
		item_upgrades,
		boss_records,
		boss_loot_claim_count,
		dungeon_progress,
		item_qualities,
		item_artwork_effects,
		quality_pity,
		ability_mastery,
		meta_progression
	)


func _bag_contents_to_dictionary() -> Dictionary:
	var written_contents := {}
	for bag_id in holdings.bag_contents:
		written_contents[bag_id] = _grid_to_array(holdings.bag_contents[bag_id].entries)
	return written_contents


func _mastery_to_dictionary() -> Dictionary:
	var written_mastery := {}
	for ability_id in ability_mastery:
		var progress := ability_mastery[ability_id]
		written_mastery[String(ability_id)] = {
			"total_kills": progress.total_kills,
			"chosen_option_index": progress.chosen_option_indices.duplicate(),
		}
	return written_mastery


## Gesamt-Kills, Knoten des Passivbaums, Zähler des Pech-Ausgleichs, Merker des ersten Eisenerzes.
func _meta_to_dictionary() -> Dictionary:
	return {
		"total_kill_count": meta_progression.total_kill_count,
		"passive_nodes": Array(meta_progression.passive_node_ids),
		"loot_pity": _int_map_to_dictionary(meta_progression.loot_pity),
		"first_iron_found": meta_progression.first_iron_found,
		"consumables": _int_map_to_dictionary(meta_progression.consumables),
		"first_consumable_found": meta_progression.first_consumable_found,
		"relics": meta_progression.relics.to_dict(),
		"frame_types": meta_progression.frame_types.duplicate(),
		"item_refinements": _refinements_to_dictionary(),
		"economy": meta_progression.economy.to_dict(),
		"found_items": Array(meta_progression.found_item_ids),
		"staff_runes": meta_progression.staff_runes.to_dict(),
		"corrupted_runes": meta_progression.corrupted_runes.to_dict(),
		"vocation": meta_progression.vocation.to_dict(),
		"passive_specializations": meta_progression.passive_specializations.duplicate(),
		"known_rune_words": Array(meta_progression.known_rune_word_ids),
		"gear": meta_progression.gear.to_dict(),
	}


## Die Veredelung für das Dokument (Instanz-ID -> `ItemRefinement.to_dict`).
func _refinements_to_dictionary() -> Dictionary:
	var document := {}
	for instance_id in meta_progression.item_refinements:
		document[instance_id] = meta_progression.item_refinements[instance_id].to_dict()
	return document


func _pity_to_dictionary() -> Dictionary:
	var written_pity := {}
	for skill_type in quality_pity:
		written_pity[get_skill_key(skill_type)] = quality_pity[skill_type]
	return written_pity


static func _int_map_to_dictionary(int_map: Dictionary[String, int]) -> Dictionary:
	var written_map := {}
	for key in int_map:
		written_map[key] = int_map[key]
	return written_map


static func _grid_to_array(grid_entries: Array[GridItemEntry]) -> Array:
	var written_entries := []
	for grid_entry in grid_entries:
		(
			written_entries
			. append(
				{
					"instance_id": grid_entry.instance_id,
					"item_id": grid_entry.item_id,
					"column": grid_entry.column,
					"row": grid_entry.row,
					"rotation_quarter_turns": grid_entry.rotation_quarter_turns,
					"mirrored": grid_entry.is_mirrored,
					"count": grid_entry.count,
				}
			)
		)
	return written_entries
