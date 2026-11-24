class_name ShopConfig
extends Resource
## Das feste Angebot des Shops (PRD Gold 3.3): Es ist immer alles da, nichts füllt sich auf.

@export_group("Angebot")
## Die Waren in der Reihenfolge der Anzeige.
@export var offers: Array[ShopOfferDef] = []

@export_group("Platz")
## Taschen und Lager vergrößern; `null` = nicht im Angebot.
@export var space: SpaceUpgradeConfig

@export_group("Regeln-Fenster")
## Texte der Seite „Gold und Shop“.
@export var info: ShopInfoConfig


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for index in offers.size():
		var offer := offers[index]
		if offer == null:
			problems.append("offers[%d] fehlt." % index)
			continue
		for problem in offer.validate():
			problems.append("offers[%d]: %s" % [index, problem])
		if seen.has(offer.get_id()):
			problems.append('offers[%d]: "%s" ist doppelt.' % [index, offer.get_id()])
		seen[offer.get_id()] = true
	if info == null:
		problems.append("info fehlt.")
	else:
		for problem in info.validate():
			problems.append("info: %s" % problem)
	if space != null:
		for problem in space.validate():
			problems.append("space: %s" % problem)
	return problems


## Passt das Angebot zum Inhalt? Waren sind nur Taschen (einzeln), Materialien und Verbrauchsgüter,
## nie Ausrüstung (PRD Gold 6).
func find_content_problems(game_content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	for offer in offers:
		if offer == null:
			continue
		if offer.is_consumable():
			var catalog := game_content.consumables
			if catalog == null or not catalog.has_consumable(offer.consumable_id):
				problems.append('"%s" ist kein Verbrauchsgut.' % offer.consumable_id)
			continue
		var item := game_content.get_item(offer.item_id)
		if not (item is BagItemDef or item is StackableItemDef):
			problems.append('"%s" ist weder Tasche noch Material.' % offer.item_id)
		elif item is BagItemDef and offer.quantity != 1:
			problems.append('Die Tasche "%s" gibt es nur einzeln.' % offer.item_id)
	if space != null:
		problems.append_array(space.find_content_problems(game_content))
	return problems
