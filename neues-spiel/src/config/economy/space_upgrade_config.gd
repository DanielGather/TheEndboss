class_name SpaceUpgradeConfig
extends Resource
## Taschen und Lager für Gold vergrößern (PRD Gold 3.4): Taschen wachsen je Stufe um Zeilen, das
## Lager hat je Stufe eine feste Größe. Die Zahl der Preise ist die Zahl der Stufen.

@export_group("Taschen")
## Preis je Stufe einer Tasche.
@export var bag_prices: Array[int] = []
## Zusätzliche Zeilen je Stufe einer Tasche.
@export var bag_rows_per_level: int = 1
## Faktor auf die Preise einzelner Taschen (Item-ID -> Faktor, sonst 1), abgerundet.
@export var bag_price_factors: Dictionary[String, float] = {}

@export_group("Lager")
## Preis je Stufe des Lagers.
@export var storage_prices: Array[int] = []
## Größe des Lagers je Stufe (Spalten, Zeilen), so viele wie Preise. Wird von Stufe zu Stufe nie
## kleiner.
@export var storage_sizes: Array[Vector2i] = []


## Der Preis der Stufe nach `level` für diese Tasche (nur unter der letzten Stufe).
func get_bag_price(item_id: String, level: int) -> int:
	return floori(bag_prices[level] * bag_price_factors.get(item_id, 1.0))


## Prüft sich selbst (Regel 8). Leere Liste = gültig.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for prices_name: String in ["bag_prices", "storage_prices"]:
		var prices: Array[int] = get(prices_name)
		if prices.is_empty():
			problems.append("%s braucht mindestens eine Stufe." % prices_name)
		for price in prices:
			if price < 1:
				problems.append("%s: Preise sind mindestens 1 (ist %d)." % [prices_name, price])
	problems.append_array(
		ConfigChecks.find_positive_problems("bag_rows_per_level", bag_rows_per_level)
	)
	if storage_sizes.size() != storage_prices.size():
		problems.append("storage_sizes braucht so viele Einträge wie storage_prices.")
	for index in range(1, storage_sizes.size()):
		if not _contains(storage_sizes[index], storage_sizes[index - 1]):
			problems.append("storage_sizes[%d] ist kleiner als die Stufe davor." % index)
	for item_id in bag_price_factors:
		problems.append_array(
			ConfigChecks.find_positive_problems(
				"bag_price_factors[%s]" % item_id, bag_price_factors[item_id]
			)
		)
	return problems


## Gehören die Faktoren zu Taschen, die es gibt, und ist Stufe 1 mindestens das Lager ohne Ausbau?
func find_content_problems(game_content: GameContent) -> Array[String]:
	var problems: Array[String] = []
	for item_id in bag_price_factors:
		if not game_content.get_item(item_id) is BagItemDef:
			problems.append('bag_price_factors: "%s" ist keine Tasche.' % item_id)
	var base_size := game_content.inventory_grid_config.storage_grid_size
	if not storage_sizes.is_empty() and not _contains(storage_sizes[0], base_size):
		problems.append("storage_sizes[0] ist kleiner als das Lager ohne Ausbau.")
	return problems


static func _contains(outer: Vector2i, inner: Vector2i) -> bool:
	return outer.x >= inner.x and outer.y >= inner.y
