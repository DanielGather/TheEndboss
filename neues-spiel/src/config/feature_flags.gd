class_name FeatureFlags
extends Resource
## Der zentrale Ein-Aus-Schalter für jedes Feature-Modul (FEATURE_FLAGS in features.config.ts in
## TheIdle). Ein Flag auf false nimmt das Modul aus der Navigation der Hauptszene (Phase 5b); mehr
## darf dafür nicht nötig sein. Es gibt keinen Hintergrundbetrieb mehr, der sonst mit abzuschalten
## wäre. Die Features sind ein Enum (Regel 4): Holzfäller, Bergbau und Sägewerk entfallen mit dem
## Idle-Spiel (Beschluss 19), es bleiben die Module des Spiels (mit Juwelier und Talenten acht).
##
## Ein neues Feature = ein Eintrag in `Feature`, ein Feld hier und ein Zweig in `is_enabled`.

enum Feature {
	SMELTING,
	SMITHING,
	JEWELCRAFTING,
	BOSS,
	DUNGEON,
	CHARACTER,
	PROFILE,
	## Talentbäume der Fähigkeiten (am Ende, damit die gespeicherten Nummern der übrigen bleiben).
	TALENTS,
	## Charakter-Level und Passivbaum (Wunsch von Daniel vom 15.11.2026; am Ende, siehe oben).
	PASSIVE_TREE,
	## Gold und Shop (PRD Gold, 24.11.2026; am Ende, siehe oben).
	SHOP,
	## Enzyklopädie (Wunsch von Daniel vom 24.11.2026; am Ende, siehe oben).
	ENCYCLOPEDIA,
	## Berufungen (PRD Berufungen und Passivbaum 4.5; am Ende, siehe oben).
	VOCATIONS,
}

@export_group("Features")
## Schmelze: Rohstoffe zu Barren verarbeiten.
@export var smelting: bool = true
## Schmiede: Station im Lager, nimmt Barren auf (stellt seit dem Item-Umbau nichts her).
@export var smithing: bool = true
## Juwelier: aus Barren Rahmen herstellen. Aus = auch der Rahmenbonus der Ausrüstung ist aus.
@export var jewelcrafting: bool = true
## Boss-Kämpfe (Boss-Auswahl: Warlock, Deathknight) mit Beute-Auswahl.
@export var boss: bool = true
## Dungeon: einzige Rohstoffquelle des Spiels.
@export var dungeon: bool = true
## Charakter-Screen: Werte, Ausrüstungsraster und Upgrades.
@export var character: bool = true
## Profil: Account-Stats und Fortschritt zurücksetzen.
@export var profile: bool = true
## Talente: Talentbäume der Fähigkeiten, freigeschaltet durch ihre Kills.
@export var talents: bool = true
## Passivbaum: Charakter-Level und Punkte im Baum.
@export var passive_tree: bool = true
## Shop: Waren für Gold kaufen, Ausrüstung verkaufen.
@export var shop: bool = true
## Enzyklopädie: das Nachschlagewerk mit allen Regeln.
@export var encyclopedia: bool = true
## Berufung: die eine große Wahl über dem Passivbaum (gesperrt bis zum ersten Deathknight-Sieg).
@export var vocations: bool = true

@export_group("Inventar 2.0")
## Phase A (PRD Inventar, Taschen, Stationen): Schriftzug, Farbe und Zusatzzeilen im Infokasten
## der Items im Raster. Aus = die Items zeigen wie bisher nur ihr Symbol. Kein Modul der
## Navigation, deshalb nicht im Enum `Feature`.
@export var inventory_labels: bool = true
## Phase C: Schmelzofen (und später Schmiede, Juwelier) sind Items im Lager, die ein Arbeitsfenster
## öffnen. An = die Navigations-Einträge dieser Stationen verschwinden. Aus = alles wie vor Phase C.
## Kein Modul der Navigation, deshalb nicht im Enum `Feature`.
@export var stations_in_inventory: bool = true


func is_enabled(feature: Feature) -> bool:
	var enabled := false
	match feature:
		Feature.SMELTING:
			enabled = smelting
		Feature.SMITHING:
			enabled = smithing
		Feature.JEWELCRAFTING:
			enabled = jewelcrafting
		Feature.BOSS:
			enabled = boss
		Feature.DUNGEON:
			enabled = dungeon
		Feature.CHARACTER:
			enabled = character
		Feature.PROFILE:
			enabled = profile
		Feature.TALENTS:
			enabled = talents
		Feature.PASSIVE_TREE:
			enabled = passive_tree
		Feature.SHOP:
			enabled = shop
		Feature.ENCYCLOPEDIA:
			enabled = encyclopedia
		Feature.VOCATIONS:
			enabled = vocations
		_:
			assert(false, "Unbekanntes Feature: %d" % feature)
	return enabled


## Ersetzt eine Station im Lager (Flag `stations_in_inventory`) das Navigations-Modul dieses
## Features? Schmelzofen, Schmiede und Juwelier.
func is_replaced_by_station(feature: Feature) -> bool:
	return (
		stations_in_inventory
		and feature in [Feature.SMELTING, Feature.SMITHING, Feature.JEWELCRAFTING]
	)


## Die eingeschalteten Features in der Reihenfolge des Enums (das ist die Reihenfolge der
## Navigation).
func get_enabled_features() -> Array[Feature]:
	var enabled_features: Array[Feature] = []
	for feature: Feature in Feature.values():
		if is_enabled(feature):
			enabled_features.append(feature)
	return enabled_features


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if get_enabled_features().is_empty():
		problems.append(
			"mindestens ein Feature muss eingeschaltet sein (die Navigation wäre leer)."
		)
	return problems
