class_name InfoSection
extends RefCounted
## Ein Abschnitt der Dungeon-Info-Box: Überschrift, Zeilen und die Seite (`Category`), auf der er
## im Regeln-Fenster steht. Nach dem Bauen nie verändert.

## Die Seiten des Regeln-Fensters (Reihenfolge der linken Leiste). Ein neuer Inhalt wird hier
## einsortiert, damit der Spieler ihn nachlesen kann; die Beschriftungen stehen in
## `DungeonInfoUiConfig.category_labels` in derselben Reihenfolge.
enum Category {
	OVERVIEW,
	ABILITIES,
	UPGRADES,
	TERMS,
	ENEMIES,
	ELITES,
	AFFIXES,
	DROPS,
	ARTWORK,
	## Die Angriffe eines Bosses (das Boss-Regeln-Fenster des Warlock, `WarlockInfoBuilder`).
	BOSS_ATTACKS,
	## Phasen, Wut und Heilung eines Bosses.
	BOSS_PHASES,
	## Adds und Ziele eines Bosses (Seelenhirte, `SoulShepherdInfoBuilder`).
	BOSS_ADDS,
	## Phasen eines Bosses ohne Wut (Seelenernte, Berserker).
	BOSS_STAGES,
	## Wie ein Boss mit der Ausrüstung wächst und die Faktoren dieses Kampfes.
	BOSS_EQUIPMENT,
	## Die Talentbäume der Fähigkeiten (Ränge, Schwellen, Optionen).
	TALENTS,
	## Spielerstärke und Dungeon-Stufen (PRD Balancing-Leiter).
	LADDER,
	## Charakter-Level und Passivbaum (Wunsch von Daniel vom 15.11.2026).
	PASSIVE_TREE,
	## Was ein Boss nach dem Sieg geben kann: Item-Auswahl mit den Werten der Teile und Material
	## (Wunsch von Daniel vom 20.11.2026, `BossLootInfoBuilder`), im „i“ der Boss-Auswahl.
	BOSS_LOOT,
	## Relikte: Regeln und Katalog (PRD_Sockel_Praegen 7.1, `RelicInfoBuilder`).
	RELICS,
	## Wandlungen der Fähigkeiten auf Stufe 5 (PRD Fähigkeiten-Wandlung 8).
	TRANSFORMATIONS,
	## Einschmelzen von Ausrüstung: Ertrag und Essenz je Qualität (PRD Einschmelzen 5).
	SALVAGE,
	## Essenzen: Zusammenführen und wozu sie dienen (PRD Essenzen 7).
	ESSENCES,
	## Rahmen: Umrandung, Fläche, Typen mit Chance und Wirkung (Daniel 23.11.2026).
	FRAMES,
	## Gold, Verkaufen, Waren und Ausbauten (PRD Gold 4).
	SHOP,
	## Die Bedingungen eines Boss-Kampfs mit Belohnung und Zielstärke (PRD Boss-Bedingungen,
	## `BossTierInfoBuilder`), in der Enzyklopädie dazu alle Bosse im Vergleich.
	BOSS_CONDITIONS,
	## Ab hier Seiten, die es nur in der Enzyklopädie gibt (`EncyclopediaInfoBuilder`).
	FIRST_STEPS,
	CHARACTER_STATS,
	SMELTING,
	SMITHING,
	JEWELCRAFTING,
	QUALITY,
	## Entfallen (Verbessern, PRD Item-Affixe 5), bleibt wegen der gespeicherten Nummern.
	ITEM_UPGRADES,
	INVENTORY,
	PASSIVE_NODES,
	## Stäbe und Runen: Regeln, Stabeigenschaften, jede Rune je Stufe (PRD Stäbe/Runen/Passivbaum
	## 10).
	RUNES,
	## Elemente und Zustände: Elemente, Schwächen und Resistenzen, Brand, Kälte, Schock, gegen Bosse
	## (PRD Elemente und Zustände 9, `ElementInfoBuilder`). Am Ende, weil Seiten als Zahl gespeichert
	## sind (`EncyclopediaChapterDef.categories`).
	ELEMENTS,
	## Schwarzglut und Verderben: Quellen, Zerlegen, Ausgänge mit Chancen, Zusatzboni, Runenstufen über
	## 3, Gold-Kugeln (PRD Barriere/Schwarzglut/Verderben 7, `CorruptionInfoBuilder`). Am Ende wie
	## ELEMENTS.
	CORRUPTION,
	## Berufungen: Regeln, je Berufung alle acht Knoten mit Stamm, Ästen und Kernregeln (PRD
	## Berufungen und Passivbaum 6, `VocationInfoBuilder`). Am Ende wie ELEMENTS.
	VOCATIONS,
	## Zweitzauber und Auslöser: Bindungsplatz, Auslöser-Runen, Sperrzeit, auslösende
	## Unterstützungs-Runen (PRD Zauber, Auslöser, Runenwörter 7, `TriggerInfoBuilder`). Am Ende wie
	## ELEMENTS.
	TRIGGERS,
	## Runenwörter: Regeln, Entdecken mit der Runentafel, je Wort Runenfolge und Stufen, unbekannte als
	## „???“ (PRD Zauber, Auslöser, Runenwörter 6 und 7, `RuneWordInfoBuilder`). Am Ende wie ELEMENTS.
	RUNE_WORDS,
	## Schadensstatistik: was das Damage-Meter zählt, DPS seit Erhalt, effektiver Schaden, Overkill,
	## Begriffe mit „i“ (PRD Damage-Meter A9, `DamageMeterInfoBuilder`). Am Ende wie ELEMENTS.
	DAMAGE_METER,
	## Ausrüstung und Affixe: Aufbau eines Stücks, Tiers mit Bereichen je Affix, Pools je Item-Art,
	## Tier-Fenster je Quelle, Qualität und Sockel beim Fund, Begriffe mit „i“ (PRD Item-Affixe 8,
	## `GearInfoBuilder`). Am Ende wie ELEMENTS.
	ITEM_AFFIXES,
	## Unikate: Regeln für alle, Fund mit Pech-Ausgleich, je Unikat Quelle, Grundwert, Effekt, Preis,
	## Chance und Garantie, Selbstbrand, Begriffe mit „i“ (PRD Boss-Ressourcen und Unikate 7,
	## `UniqueInfoBuilder`). Am Ende wie ELEMENTS.
	UNIQUES,
	## Zauber und Karten: Auswahl mit Plätzen und Resonanz, erhöhter und mehr Schaden, Zauberrang mit
	## Entwicklungen, Vollendungen und Verschmelzungen, Formen je Element (PRD Karten, Builds und
	## Entwicklungen, Etappe A8, `SpellBuildInfoBuilder`). Am Ende wie ELEMENTS.
	SPELL_BUILDS,
	## Wegmarken: Regeln, Pfade, Schlüsselsteine und Pakte mit Freischaltung (PRD Karten, Builds und
	## Entwicklungen 10, `WaypointInfoBuilder`). Am Ende wie ELEMENTS.
	WAYPOINTS,
}

## Die Überschrift.
var heading: String
## Die Seite im Regeln-Fenster.
var category: Category
## Die Zeilen von oben nach unten.
var lines: Array[InfoLine] = []
## Die Farbe der Überschrift (zum Beispiel die Seltenheit); `has_heading_color` sagt, ob es eine
## gibt, sonst gilt die Farbe des Themes.
var heading_color: Color = Color.WHITE
var has_heading_color: bool = false


static func create(section_heading: String, section_category: Category) -> InfoSection:
	var section := InfoSection.new()
	section.heading = section_heading
	section.category = section_category
	return section


## Färbt die Überschrift; gibt den Abschnitt zurück.
func with_heading_color(color: Color) -> InfoSection:
	heading_color = color
	has_heading_color = true
	return self


func add(line: InfoLine) -> void:
	lines.append(line)
