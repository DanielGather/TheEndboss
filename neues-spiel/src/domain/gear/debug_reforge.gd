class_name DebugReforge
extends RefCounted
## Dev-Werkzeug „Werkbank kostenlos“ (PRD Item-Umschmieden 8, Etappe 7): der Besitz, mit dem die
## Werkbank plant, wenn nichts abgebucht werden soll. Er enthält von allem, was ein Schritt kosten
## kann, mindestens so viel, wie der teuerste Schritt braucht: jede Essenz einmal, die Barren jeder
## Herkunft, Geisteressenz für den teuersten Sockel, Knochenstaub, Schwarzglut und die vier
## Boss-Ressourcen. Der `GameState` plant damit und behält danach seinen echten Besitz. Was nirgends
## hineinpasst, fehlt (dann meldet der Schritt das wie sonst). Reine Funktion (Regel 5).


## Der Besitz mit den aufgefüllten Kosten.
static func with_free_resources(holdings: ItemHoldings, content: GameContent) -> ItemHoldings:
	var padded := holdings
	var needs := list_needs(content)
	for item_id in needs:
		var missing := needs[item_id] - padded.count_of(item_id)
		if missing > 0:
			padded = padded.with_material_added(item_id, missing, content).holdings
	return padded


## Was der teuerste Schritt je Item höchstens kostet (Item-ID → Menge); leer ohne `ReforgeConfig`.
static func list_needs(content: GameContent) -> Dictionary[String, int]:
	var needs: Dictionary[String, int] = {}
	var reforge := content.reforge_config
	if reforge == null:
		return needs
	if content.essence_config != null:
		for essence in content.essence_config.essences:
			needs[essence.item_id] = 1
	for origin_ingot in reforge.origin_ingots:
		needs[origin_ingot.ingot_item_id] = reforge.reroll_ingot_count
	var socket_cost := 0
	for cost in reforge.socket_costs:
		socket_cost = maxi(socket_cost, cost)
	needs[reforge.socket_item_id] = socket_cost
	needs[reforge.quality_item_id] = reforge.quality_cost
	if reforge.corruption != null:
		needs[reforge.corruption.currency_item_id] = reforge.corruption.currency_cost
	for resource_id in reforge.get_boss_resource_ids():
		needs[resource_id] = reforge.boss_resource_cost
	return needs
