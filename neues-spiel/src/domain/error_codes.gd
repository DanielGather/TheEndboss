class_name ErrorCodes
extends RefCounted
## Alle Fehlercodes an einer Stelle (Regel 6). Der Wert ist immer gleich dem Namen, damit der
## Code im Log und im Spielstand stabil bleibt. Codes aus dem Referenzprojekt (TheIdle) werden
## 1:1 übernommen. Ein neuer Code kommt in der Phase dazu, die ihn zum ersten Mal erzeugt.

# Rezepte (eligibility.ts)
## Das Rezept ist noch nicht freigeschaltet (neu, Daniel 06.12.2026: Die Stationen haben kein
## Level mehr; ein Rezept hängt an einer Dungeon-Stufe, einem Boss oder ist noch gesperrt).
const RECIPE_LOCKED: String = "RECIPE_LOCKED"
const RECIPE_MISSING_MATERIALS: String = "RECIPE_MISSING_MATERIALS"

# Raster (inventoryGrid.ts)
const GRID_ITEM_NOT_FOUND: String = "GRID_ITEM_NOT_FOUND"
const GRID_OUT_OF_BOUNDS: String = "GRID_OUT_OF_BOUNDS"
const GRID_OVERLAP: String = "GRID_OVERLAP"
## Die Bonusfläche eines Rahmens im aktiven Raster berührt die eines anderen (PRD_Rahmen_Umrandung).
const GRID_FRAME_OVERLAP: String = "GRID_FRAME_OVERLAP"
## Ein Item läge nur halb in der Fläche eines Rahmens (aktives Raster, Daniel 23.11.2026).
const GRID_FRAME_PARTIAL: String = "GRID_FRAME_PARTIAL"
const GRID_NO_SPACE: String = "GRID_NO_SPACE"
const GRID_UNKNOWN_ITEM: String = "GRID_UNKNOWN_ITEM"
const GRID_DUPLICATE_INSTANCE: String = "GRID_DUPLICATE_INSTANCE"
# Verschieben zwischen Containern (Taschen, PRD Inventar 4.3, 4.4); neu, nicht in der Referenz.
const GRID_UNKNOWN_CONTAINER: String = "GRID_UNKNOWN_CONTAINER"
const GRID_CONTAINER_REJECTS_ITEM: String = "GRID_CONTAINER_REJECTS_ITEM"
## Ein Relikt soll ins aktive Raster; es wirkt nur geprägt (PRD_Sockel_Praegen 4.5).
const GRID_RELIC_ONLY_MINTED: String = "GRID_RELIC_ONLY_MINTED"
## Ein zweiter Stab soll ins aktive Raster (PRD Stäbe/Runen/Passivbaum 4.1).
const STAFF_ALREADY_ACTIVE: String = "STAFF_ALREADY_ACTIVE"
## Der letzte Stab im Besitz soll zerstört, verkauft oder eingeschmolzen werden.
const STAFF_LAST_ONE: String = "STAFF_LAST_ONE"
## Ein Stab mit Runen darin soll zerstört, verkauft oder eingeschmolzen werden.
const STAFF_HAS_RUNES: String = "STAFF_HAS_RUNES"

# Runen einsetzen und herausnehmen (PRD Stäbe/Runen/Passivbaum 5.2); neu, nicht in der Referenz.
const RUNE_UNKNOWN_STAFF: String = "RUNE_UNKNOWN_STAFF"
const RUNE_NOT_OWNED: String = "RUNE_NOT_OWNED"
const RUNE_WRONG_KIND: String = "RUNE_WRONG_KIND"
const RUNE_UNKNOWN_SLOT: String = "RUNE_UNKNOWN_SLOT"
const RUNE_SLOT_OCCUPIED: String = "RUNE_SLOT_OCCUPIED"
const RUNE_SLOT_EMPTY: String = "RUNE_SLOT_EMPTY"
const RUNE_DUPLICATE_SUPPORT: String = "RUNE_DUPLICATE_SUPPORT"
const RUNE_NO_STORAGE_SPACE: String = "RUNE_NO_STORAGE_SPACE"
## Der Platz gehört zu einer gefräßigen Rune links daneben (PRD Barriere/Schwarzglut/Verderben 6.4).
const RUNE_SLOT_BLOCKED: String = "RUNE_SLOT_BLOCKED"
## Eine gefräßige Rune braucht den Platz rechts daneben frei (PRD Barriere/Schwarzglut/Verderben).
const RUNE_VORACIOUS_NO_SPACE: String = "RUNE_VORACIOUS_NO_SPACE"
## Dieselbe Fertigkeits-Rune soll in Haupt- und Bindungsplatz stecken (PRD Zauber, Auslöser,
## Runenwörter 5.1).
const RUNE_BOUND_SAME_SPELL: String = "RUNE_BOUND_SAME_SPELL"
## Bindungs- oder Auslöser-Platz in einem Stab, der keinen hat (nur Boss-Stäbe haben sie).
const RUNE_NO_BOUND_SLOT: String = "RUNE_NO_BOUND_SLOT"
## Eine Auslöser-Rune außerhalb des Auslöser-Platzes oder eine andere Rune darin.
const RUNE_WRONG_TRIGGER_SLOT: String = "RUNE_WRONG_TRIGGER_SLOT"
## Eine Runentafel soll gelesen werden, aber alle Runenwörter sind schon bekannt (PRD Zauber,
## Auslöser, Runenwörter 6.2).
const RUNE_TABLET_NOTHING_TO_REVEAL: String = "RUNE_TABLET_NOTHING_TO_REVEAL"
## Ein Lauf oder Boss-Kampf soll ohne Stab im aktiven Raster starten.
const RUN_NO_STAFF: String = "RUN_NO_STAFF"
## Im Stab des aktiven Rasters steckt keine Fertigkeits-Rune.
const RUN_NO_SKILL_RUNE: String = "RUN_NO_SKILL_RUNE"
# Runen verschmelzen (PRD Stäbe/Runen/Passivbaum 5.8).
const RUNE_MERGE_NOT_POSSIBLE: String = "RUNE_MERGE_NOT_POSSIBLE"
const RUNE_MERGE_TOP_LEVEL: String = "RUNE_MERGE_TOP_LEVEL"
const RUNE_MERGE_MISSING_MATERIALS: String = "RUNE_MERGE_MISSING_MATERIALS"
const RUNE_MERGE_NO_SPACE: String = "RUNE_MERGE_NO_SPACE"
## Eine verderbte Rune ist ein Einzelstück und lässt sich nicht verschmelzen (PRD
## Barriere/Schwarzglut/Verderben 6.1).
const RUNE_MERGE_CORRUPTED: String = "RUNE_MERGE_CORRUPTED"
# Rune verderben (PRD Barriere/Schwarzglut/Verderben 6.1): schon verderbt, keine
# Unterstützungs-Rune, keine Schwarzglut, kein freies Feld für das Einzelstück.
const RUNE_ALREADY_CORRUPTED: String = "RUNE_ALREADY_CORRUPTED"
const RUNE_CORRUPT_NOT_SUPPORT: String = "RUNE_CORRUPT_NOT_SUPPORT"
const RUNE_CORRUPT_NO_CURRENCY: String = "RUNE_CORRUPT_NO_CURRENCY"
const RUNE_CORRUPT_NO_SPACE: String = "RUNE_CORRUPT_NO_SPACE"
# Rune zerlegen (PRD Barriere/Schwarzglut/Verderben 5.1): keine Unterstützungs-Rune im Besitz,
# Stufe zu niedrig, kein Platz für die Schwarzglut.
const RUNE_DISMANTLE_NOT_POSSIBLE: String = "RUNE_DISMANTLE_NOT_POSSIBLE"
const RUNE_DISMANTLE_LEVEL_TOO_LOW: String = "RUNE_DISMANTLE_LEVEL_TOO_LOW"
const RUNE_DISMANTLE_NO_SPACE: String = "RUNE_DISMANTLE_NO_SPACE"
## Eine Fertigkeits-Rune soll zerstört werden (seit dem Shop-Umbau nie erlaubt).
const RUNE_SKILL_KEPT: String = "RUNE_SKILL_KEPT"
## Die Runen der Stäbe im Spielstand haben nicht die erwartete Form.
const SAVE_INVALID_STAFF_RUNES: String = "SAVE_INVALID_STAFF_RUNES"
## Die gewürfelten Werte der Ausrüstung im Spielstand haben nicht die erwartete Form oder passen
## nicht zum Inhalt: unbekannter Affix, Grundwert ohne Charakterwert, Tier passt nicht zur Art des
## Affixes (PRD Item-Affixe 6.2).
const SAVE_INVALID_GEAR_AFFIXES: String = "SAVE_INVALID_GEAR_AFFIXES"
## Gewürfelte Werte gehören zu einer Instanz, die es nicht gibt oder die weder Rüstung noch
## Schmuck ist.
const SAVE_GEAR_AFFIXES_UNKNOWN_INSTANCE: String = "SAVE_GEAR_AFFIXES_UNKNOWN_INSTANCE"
## Die verderbten Runen im Spielstand haben nicht die erwartete Form (PRD
## Barriere/Schwarzglut/Verderben 6.6).
const SAVE_INVALID_CORRUPTED_RUNES: String = "SAVE_INVALID_CORRUPTED_RUNES"
## Eine verderbte Rune im Lager oder in einem Runenplatz passt nicht zu ihren Daten (keine, andere
## Rune oder Stufe, an zwei Stellen, Instanz-ID nie vergeben).
const SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE: String = "SAVE_CORRUPTED_RUNE_UNKNOWN_INSTANCE"
## Eine verderbte Rune im Spielstand hat einen unbekannten Zusatzbonus oder ein Element, das nicht
## zu ihrem Bonus passt.
const SAVE_CORRUPTED_RUNE_UNKNOWN_BONUS: String = "SAVE_CORRUPTED_RUNE_UNKNOWN_BONUS"
const TRANSFER_SAME_CONTAINER: String = "TRANSFER_SAME_CONTAINER"
const STACK_MERGE_INVALID: String = "STACK_MERGE_INVALID"
const QUICK_MOVE_NO_PLACE: String = "QUICK_MOVE_NO_PLACE"

# Juwelier: Rahmen herstellen (neu, nach dem Muster der Schmiede)
const JEWELCRAFTING_UNKNOWN_RECIPE: String = "JEWELCRAFTING_UNKNOWN_RECIPE"
const JEWELCRAFTING_MISSING_MATERIALS: String = "JEWELCRAFTING_MISSING_MATERIALS"
const JEWELCRAFTING_STORAGE_FULL: String = "JEWELCRAFTING_STORAGE_FULL"

# Boss-Beute abholen (bossLootClaim.ts)
const BOSS_LOOT_UNKNOWN_BOSS: String = "BOSS_LOOT_UNKNOWN_BOSS"
const BOSS_LOOT_ITEM_NOT_DROPPABLE: String = "BOSS_LOOT_ITEM_NOT_DROPPABLE"
const BOSS_LOOT_NO_STORAGE_SPACE: String = "BOSS_LOOT_NO_STORAGE_SPACE"

# Beute-Tabellen (neu, PRD_Beute_Fortschrittskette 5): ein Schlüssel ohne Regel im Pech-Ausgleich.
const LOOT_UNKNOWN_PITY_KEY: String = "LOOT_UNKNOWN_PITY_KEY"

# Boss-Ergebnis buchen (neu: in TheIdle schreibt der Server es, reportBossEncounterResult)
const BOSS_RESULT_UNKNOWN_BOSS: String = "BOSS_RESULT_UNKNOWN_BOSS"
## Ein Boss-Ergebnis nennt eine Stufe, die der Boss nicht hat (neu, PRD Balancing-Leiter 7.1).
const BOSS_RESULT_INVALID_TIER: String = "BOSS_RESULT_INVALID_TIER"
# Schaffbarkeit eines Bosses ohne Ausrüstung (neu, PRD Boss3_Seelenhirte, Abschnitt 12)
const BOSS_NOT_FEASIBLE: String = "BOSS_NOT_FEASIBLE"

# Schmelzen (neu: in TheIdle schmilzt die Zeit-Engine, processing.ts). Freischaltung und Material
# nutzen RECIPE_LOCKED und RECIPE_MISSING_MATERIALS.
const SMELTING_UNKNOWN_RECIPE: String = "SMELTING_UNKNOWN_RECIPE"
const SMELTING_UNKNOWN_OUTPUT_ITEM: String = "SMELTING_UNKNOWN_OUTPUT_ITEM"
const SMELTING_INVENTORY_FULL: String = "SMELTING_INVENTORY_FULL"

# Schmelzofen (Station, PRD Inventar 5.2); neu, nicht in der Referenz.
const SMELTER_UNKNOWN_STATION: String = "SMELTER_UNKNOWN_STATION"
const SMELTER_NO_ORE: String = "SMELTER_NO_ORE"
const SMELTER_INPUT_FULL: String = "SMELTER_INPUT_FULL"
const SMELTER_NOTHING_TO_SMELT: String = "SMELTER_NOTHING_TO_SMELT"
const SMELTER_OUTPUT_FULL: String = "SMELTER_OUTPUT_FULL"
const SMELTER_OUTPUT_EMPTY: String = "SMELTER_OUTPUT_EMPTY"

# Schmiede (Station, PRD Inventar 5.3); neu, nicht in der Referenz.
const FORGE_UNKNOWN_STATION: String = "FORGE_UNKNOWN_STATION"
const FORGE_NO_INGOTS: String = "FORGE_NO_INGOTS"
const FORGE_INPUT_FULL: String = "FORGE_INPUT_FULL"
const FORGE_MISSING_ADDITIVE: String = "FORGE_MISSING_ADDITIVE"
const FORGE_OUTPUT_FULL: String = "FORGE_OUTPUT_FULL"
const FORGE_OUTPUT_EMPTY: String = "FORGE_OUTPUT_EMPTY"

# Juwelier-Station (PRD Inventar 5.5); neu, nicht in der Referenz.
const JEWELER_UNKNOWN_STATION: String = "JEWELER_UNKNOWN_STATION"
const JEWELER_NO_INGOTS: String = "JEWELER_NO_INGOTS"
const JEWELER_INPUT_FULL: String = "JEWELER_INPUT_FULL"
const JEWELER_OUTPUT_FULL: String = "JEWELER_OUTPUT_FULL"
const JEWELER_OUTPUT_EMPTY: String = "JEWELER_OUTPUT_EMPTY"

# Spielstand lesen (SaveData.from_dict). Die Codes der Referenz (save-character, characterSave.ts)
# gelten hier mit gleicher Bedeutung; neu sind die, die dort nur ein Typ ausdrückt.
const UNKNOWN_SAVE_SCHEMA_VERSION: String = "UNKNOWN_SAVE_SCHEMA_VERSION"
const SAVE_INVALID_STRUCTURE: String = "SAVE_INVALID_STRUCTURE"
const SAVE_INVALID_ACCOUNT_STATS: String = "SAVE_INVALID_ACCOUNT_STATS"
const SAVE_INVALID_BOSS_RECORDS: String = "SAVE_INVALID_BOSS_RECORDS"
const SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT: String = "SAVE_INVALID_BOSS_LOOT_CLAIM_COUNT"
const SAVE_INVALID_DUNGEON_PROGRESS: String = "SAVE_INVALID_DUNGEON_PROGRESS"
const SAVE_INVALID_ABILITY_MASTERY: String = "SAVE_INVALID_ABILITY_MASTERY"
const SAVE_INVALID_META_PROGRESSION: String = "SAVE_INVALID_META_PROGRESSION"
const SAVE_UNKNOWN_ITEM: String = "SAVE_UNKNOWN_ITEM"
## Der Bestand nennt ein Verbrauchsgut, das es nicht gibt (PRD_Verbrauchsgueter_Verbannen 4.3).
const SAVE_UNKNOWN_CONSUMABLE: String = "SAVE_UNKNOWN_CONSUMABLE"
## Die Relikte im Spielstand haben falsche Schlüssel, Typen oder Würfe (PRD_Sockel_Praegen 5.2).
const SAVE_INVALID_RELICS: String = "SAVE_INVALID_RELICS"
## Ein Relikt im Spielstand gibt es im Katalog nicht.
const SAVE_UNKNOWN_RELIC: String = "SAVE_UNKNOWN_RELIC"
## Würfe oder Sockel gehören zu keiner passenden Instanz (kein Relikt, keine Ausrüstung), oder einem
## Relikt im Lager fehlen seine Würfe.
const SAVE_RELIC_UNKNOWN_INSTANCE: String = "SAVE_RELIC_UNKNOWN_INSTANCE"
## Das Item gibt es nicht oder es hat keine Sockel.
const RELIC_IMPRINT_UNKNOWN_ITEM: String = "RELIC_IMPRINT_UNKNOWN_ITEM"
## Das Relikt liegt nicht im Lager.
const RELIC_IMPRINT_UNKNOWN_RELIC: String = "RELIC_IMPRINT_UNKNOWN_RELIC"
## Den gewählten Sockel gibt es nicht.
const RELIC_IMPRINT_UNKNOWN_SOCKET: String = "RELIC_IMPRINT_UNKNOWN_SOCKET"
## Nicht genug freie Sockel (ein 1×2-Relikt braucht zwei).
const RELIC_IMPRINT_NO_SOCKET: String = "RELIC_IMPRINT_NO_SOCKET"
## Die Kosten fehlen im Inventar.
const RELIC_IMPRINT_MISSING_MATERIALS: String = "RELIC_IMPRINT_MISSING_MATERIALS"
const SAVE_CONTAINER_REJECTS_ITEM: String = "SAVE_CONTAINER_REJECTS_ITEM"
const SAVE_INVALID_STACK_COUNT: String = "SAVE_INVALID_STACK_COUNT"
const SAVE_BAG_CONTENTS_UNKNOWN_BAG: String = "SAVE_BAG_CONTENTS_UNKNOWN_BAG"
const SAVE_INSTANCE_ID_NOT_ISSUED: String = "SAVE_INSTANCE_ID_NOT_ISSUED"
const SAVE_INVALID_ITEM_QUALITIES: String = "SAVE_INVALID_ITEM_QUALITIES"
const SAVE_ITEM_QUALITY_UNKNOWN_INSTANCE: String = "SAVE_ITEM_QUALITY_UNKNOWN_INSTANCE"
const SAVE_ITEM_QUALITY_NOT_ALLOWED: String = "SAVE_ITEM_QUALITY_NOT_ALLOWED"
const SAVE_INVALID_ARTWORK_EFFECT: String = "SAVE_INVALID_ARTWORK_EFFECT"
const SAVE_ARTWORK_EFFECT_UNKNOWN_INSTANCE: String = "SAVE_ARTWORK_EFFECT_UNKNOWN_INSTANCE"
const SAVE_ARTWORK_EFFECT_WITHOUT_ARTWORK: String = "SAVE_ARTWORK_EFFECT_WITHOUT_ARTWORK"

# Spielstand-Datei (neu: in TheIdle speichert Supabase, hier LocalFileSaveRepository)
const BALANCING_EXPORT_FAILED: String = "BALANCING_EXPORT_FAILED"
const SUPABASE_NOT_CONNECTED: String = "SUPABASE_NOT_CONNECTED"
const SAVE_FILE_CORRUPT: String = "SAVE_FILE_CORRUPT"
const SAVE_READ_FAILED: String = "SAVE_READ_FAILED"
const SAVE_WRITE_FAILED: String = "SAVE_WRITE_FAILED"
const SAVE_NO_LOAD_FAILURE: String = "SAVE_NO_LOAD_FAILURE"

# Patchnotes (neu: Versionsvergleich und Einstellungsdatei)
const INVALID_GAME_VERSION: String = "INVALID_GAME_VERSION"
const SETTINGS_WRITE_FAILED: String = "SETTINGS_WRITE_FAILED"

# Spielzustand (GameState). In TheIdle hat jede Aktion ihren eigenen "kein Charakter"-Code
# (SMITHING_NO_CHARACTER, ITEM_UPGRADE_NO_CHARACTER, BOSS_LOOT_NO_CHARACTER); hier gibt es einen.
const GAME_STATE_NOT_LOADED: String = "GAME_STATE_NOT_LOADED"

# Level-up im Dungeon (neu, Upgrade-System)
const UPGRADE_UNKNOWN: String = "UPGRADE_UNKNOWN"

# Item zerstören (neu)
const ITEM_DESTROY_UNKNOWN_INSTANCE: String = "ITEM_DESTROY_UNKNOWN_INSTANCE"
const ITEM_DESTROY_NOT_EQUIPMENT: String = "ITEM_DESTROY_NOT_EQUIPMENT"

# Einschmelzen (neu, PRD Einschmelzen)
const SALVAGE_NOTHING_SELECTED: String = "SALVAGE_NOTHING_SELECTED"
const SALVAGE_UNKNOWN_INSTANCE: String = "SALVAGE_UNKNOWN_INSTANCE"
const SALVAGE_NOT_EQUIPMENT: String = "SALVAGE_NOT_EQUIPMENT"
const SALVAGE_NO_SPACE: String = "SALVAGE_NO_SPACE"

# Umschmieden in der Schmiede (PRD Item-Umschmieden 7), neu, nicht in der Referenz.
## Das Stück trägt keine gewürfelten Werte (Stab, Rahmen), liegt nicht im Besitz oder seine Herkunft
## ist unbekannt.
const REFORGE_NOT_REFORGEABLE: String = "REFORGE_NOT_REFORGEABLE"
## Keine Essenz dieser Stufe im Besitz, oder das Item ist keine Essenz.
const REFORGE_NO_ESSENCE: String = "REFORGE_NO_ESSENCE"
## Zu wenig Barren, Geisteressenz oder Knochenstaub.
const REFORGE_NO_MATERIAL: String = "REFORGE_NO_MATERIAL"
## Diese Item-Art trägt keine Sockel (nur Kopf, Schultern, Hals und Ring).
const REFORGE_NO_SOCKETS_ON_TYPE: String = "REFORGE_NO_SOCKETS_ON_TYPE"
## Das Stück hat schon so viele Sockel, wie erlaubt sind.
const REFORGE_MAX_SOCKETS: String = "REFORGE_MAX_SOCKETS"
## Das Stück ist verderbt: kein Neuwürfeln, kein Qualitäts-Wurf mehr (PRD Item-Umschmieden 6.1).
const REFORGE_ITEM_CORRUPTED: String = "REFORGE_ITEM_CORRUPTED"
## Zu wenig Schwarzglut zum Verderben eines Stücks.
const ITEM_CORRUPT_NO_CURRENCY: String = "ITEM_CORRUPT_NO_CURRENCY"
## Das Stück ist schon verderbt; ein zweites Verderben gibt es nicht.
const ITEM_ALREADY_CORRUPTED: String = "ITEM_ALREADY_CORRUPTED"
## Das Stück ist ein Unikat: kein Neu würfeln, kein Verderben, kein Schritt mit Boss-Ressourcen
## (PRD Boss-Ressourcen und Unikate 5.1); Sockel und Qualität gehen.
const REFORGE_ITEM_UNIQUE: String = "REFORGE_ITEM_UNIQUE"
# Schritte mit Boss-Ressourcen (PRD Boss-Ressourcen und Unikate 4.1), neu, nicht in der Referenz.
## Der gewählte Affix-Platz (oder die gewählte Option) gibt es an diesem Stück nicht.
const REFORGE_INVALID_PLACE: String = "REFORGE_INVALID_PLACE"
## Übertragen: Quelle und Ziel sind dasselbe Stück.
const REFORGE_TRANSFER_SAME_PIECE: String = "REFORGE_TRANSFER_SAME_PIECE"
## Übertragen: Quelle und Ziel sind nicht dieselbe Item-Art (Helm nur auf Helm).
const REFORGE_TRANSFER_WRONG_TYPE: String = "REFORGE_TRANSFER_WRONG_TYPE"
## Übertragen: In der Quelle steckt ein geprägtes Relikt; es muss vorher heraus.
const REFORGE_TRANSFER_SOURCE_HAS_RELICS: String = "REFORGE_TRANSFER_SOURCE_HAS_RELICS"
## Übertragen: Das Ziel trägt den Affix schon (als anderen Affix oder als Grundwert).
const REFORGE_TRANSFER_AFFIX_TAKEN: String = "REFORGE_TRANSFER_AFFIX_TAKEN"
## Übertragen: ein Stückzahl-Affix, den die Herkunft des Ziels nicht fallen lässt.
const REFORGE_TRANSFER_COUNT_NOT_ALLOWED: String = "REFORGE_TRANSFER_COUNT_NOT_ALLOWED"
## Auswählen: Der Pool hat für diesen Platz keinen anderen Affix.
const REFORGE_CHOICE_NO_OPTIONS: String = "REFORGE_CHOICE_NO_OPTIONS"
## Auswählen: Es liegt keine Auswahl bereit, oder das Stück hat sich seitdem geändert.
const REFORGE_CHOICE_EXPIRED: String = "REFORGE_CHOICE_EXPIRED"
## Auswählen: Eine gezeigte Auswahl wartet noch auf die Wahl; erst danach eine neue Seite.
const REFORGE_CHOICE_PENDING: String = "REFORGE_CHOICE_PENDING"
## Werkbank: Im Schritt fehlt noch eine Wahl (die Quelle beim Übertragen, die Option beim
## Auswählen).
const WORKBENCH_SELECTION_MISSING: String = "WORKBENCH_SELECTION_MISSING"

# Verkaufen (neu, PRD Gold 3.2): nichts gewählt, keine Ausrüstung in Lager oder Tasche,
# trägt ein geprägtes Relikt.
const SALE_NOTHING_SELECTED: String = "SALE_NOTHING_SELECTED"
const SALE_NOT_SELLABLE: String = "SALE_NOT_SELLABLE"
const SALE_HAS_RELIC: String = "SALE_HAS_RELIC"

# Shop (neu, PRD Gold 3.3): unbekannte Ware, Grenze erreicht, zu wenig Gold, kein Platz.
const SHOP_UNKNOWN_OFFER: String = "SHOP_UNKNOWN_OFFER"
const SHOP_LIMIT_REACHED: String = "SHOP_LIMIT_REACHED"
const SHOP_NOT_ENOUGH_GOLD: String = "SHOP_NOT_ENOUGH_GOLD"
const SHOP_NO_SPACE: String = "SHOP_NO_SPACE"
## Die Fertigkeits-Rune gibt es im Shop erst nach dem ersten Sieg über ihren Boss (PRD
## Kettenblitz/Pulsschlag 5.3).
const SHOP_OFFER_LOCKED: String = "SHOP_OFFER_LOCKED"

# Taschen und Lager vergrößern (neu, PRD Gold 3.4): kein ausbaubarer Container, letzte Stufe.
const SPACE_UPGRADE_UNKNOWN: String = "SPACE_UPGRADE_UNKNOWN"
const SPACE_UPGRADE_MAX_LEVEL: String = "SPACE_UPGRADE_MAX_LEVEL"

# Essenzen zusammenführen (neu, PRD Essenzen 3): zwei Stapel, die sich nicht
# zusammenführen lassen (unbekannt, verschieden, keine Essenz, nicht in derselben
# Essenz-Tasche), höchste Stufe, kein Platz für das Ergebnis, in der Tasche kein Paar.
const ESSENCE_MERGE_NOT_POSSIBLE: String = "ESSENCE_MERGE_NOT_POSSIBLE"
const ESSENCE_MERGE_TOP_TIER: String = "ESSENCE_MERGE_TOP_TIER"
const ESSENCE_MERGE_NO_SPACE: String = "ESSENCE_MERGE_NO_SPACE"
const ESSENCE_MERGE_NOTHING: String = "ESSENCE_MERGE_NOTHING"

# Material einsammeln (neu, 24.11.2026): keine Tasche, die einsammelt; nichts liegt außerhalb.
const BAG_COLLECT_NOT_POSSIBLE: String = "BAG_COLLECT_NOT_POSSIBLE"
const BAG_COLLECT_NOTHING: String = "BAG_COLLECT_NOTHING"

# Talentbäume (neu, PRD Feuerball-Talentbaum)
const MASTERY_UNKNOWN_TREE: String = "MASTERY_UNKNOWN_TREE"
const MASTERY_UNKNOWN_OPTION: String = "MASTERY_UNKNOWN_OPTION"
const MASTERY_RANK_LOCKED: String = "MASTERY_RANK_LOCKED"
const MASTERY_NOT_CONNECTED: String = "MASTERY_NOT_CONNECTED"
const MASTERY_NOT_ENOUGH_GOLD: String = "MASTERY_NOT_ENOUGH_GOLD"

# Passivbaum (neu, Wunsch von Daniel vom 15.11.2026): unbekannter Knoten, schon vergeben, nicht
# angrenzend, kein Punkt frei, nicht vergeben, Startknoten, Zurücknehmen trennt den Baum.
const PASSIVE_UNKNOWN_NODE: String = "PASSIVE_UNKNOWN_NODE"
const PASSIVE_NODE_ALREADY_ALLOCATED: String = "PASSIVE_NODE_ALREADY_ALLOCATED"
const PASSIVE_NODE_NOT_REACHABLE: String = "PASSIVE_NODE_NOT_REACHABLE"
const PASSIVE_NO_POINTS: String = "PASSIVE_NO_POINTS"
const PASSIVE_NODE_NOT_ALLOCATED: String = "PASSIVE_NODE_NOT_ALLOCATED"
const PASSIVE_NODE_IS_START: String = "PASSIVE_NODE_IS_START"
const PASSIVE_REFUND_DISCONNECTS: String = "PASSIVE_REFUND_DISCONNECTS"
## Eine Fassung des Passivbaums nimmt erst ein Relikt an, wenn ihr Knoten vergeben ist.
const PASSIVE_SOCKET_NOT_ALLOCATED: String = "PASSIVE_SOCKET_NOT_ALLOCATED"
## In eine Fassung des Passivbaums passt nur ein 1×1-Relikt.
const RELIC_TOO_LARGE_FOR_TREE_SOCKET: String = "RELIC_TOO_LARGE_FOR_TREE_SOCKET"

# Berufungen (PRD Berufungen und Passivbaum 4.1): noch gesperrt, unbekannte Berufung oder Knoten,
# keine gewählt, schon gewählt (oder dieselbe beim Wechsel), Knoten schon vergeben, Vorgänger nicht
# vergeben, nur eine Kernregel, kein Punkt frei, Knoten nicht vergeben, Zurücknehmen trennt den
# Baum, zu wenig Schwarzglut für den Wechsel.
const VOCATION_LOCKED: String = "VOCATION_LOCKED"
const VOCATION_UNKNOWN: String = "VOCATION_UNKNOWN"
const VOCATION_NOT_CHOSEN: String = "VOCATION_NOT_CHOSEN"
const VOCATION_ALREADY_CHOSEN: String = "VOCATION_ALREADY_CHOSEN"
const VOCATION_NODE_ALREADY_ALLOCATED: String = "VOCATION_NODE_ALREADY_ALLOCATED"
const VOCATION_NODE_NOT_REACHABLE: String = "VOCATION_NODE_NOT_REACHABLE"
const VOCATION_CORE_EXCLUSIVE: String = "VOCATION_CORE_EXCLUSIVE"
const VOCATION_NO_POINTS: String = "VOCATION_NO_POINTS"
const VOCATION_NODE_NOT_ALLOCATED: String = "VOCATION_NODE_NOT_ALLOCATED"
const VOCATION_REFUND_DISCONNECTS: String = "VOCATION_REFUND_DISCONNECTS"
const VOCATION_CHANGE_NO_CURRENCY: String = "VOCATION_CHANGE_NO_CURRENCY"
## Dev-Werkzeug: Alle vergebbaren Berufungspunkte sind schon verdient (oder alle Boss-Stufen
## geschafft).
const VOCATION_DEBUG_NO_POINT_LEFT: String = "VOCATION_DEBUG_NO_POINT_LEFT"
## Dev-Werkzeug „Stück mit Werten“ (Item-Umbau Teil 1, Etappe 11): Item, Grundwert, Affixe, Tiers
## oder Sockel passen nicht zum Pool der Item-Art.
const GEAR_DEBUG_INVALID_PIECE: String = "GEAR_DEBUG_INVALID_PIECE"

# Meisterschaften des Passivbaums (PRD Berufungen und Passivbaum 5.4): unbekanntes Thema, unbekannte
# Meisterschaft im Thema, kein großer Knoten des Themas vergeben, genau diese schon gewählt.
const PASSIVE_SPECIALIZATION_UNKNOWN_THEME: String = "PASSIVE_SPECIALIZATION_UNKNOWN_THEME"
const PASSIVE_SPECIALIZATION_UNKNOWN_OPTION: String = "PASSIVE_SPECIALIZATION_UNKNOWN_OPTION"
const PASSIVE_SPECIALIZATION_LOCKED: String = "PASSIVE_SPECIALIZATION_LOCKED"
const PASSIVE_SPECIALIZATION_ALREADY_CHOSEN: String = "PASSIVE_SPECIALIZATION_ALREADY_CHOSEN"
