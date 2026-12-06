class_name ItemSockets
extends RefCounted
## Die Sockel einer Item-Instanz (PRD_Sockel_Praegen 5): wie viele es hat (`SocketRules`; bei einem
## gefundenen Stück die gespeicherte Zahl aus `GearAffixStore`) und welche Relikte darauf geprägt
## sind, in Sockel-Reihenfolge. Was über die Zahl der Sockel hinausgeht (nach einer
## Config-Änderung), passt nicht mehr und wirkt nicht. Rein.

## Die Zahl der Sockel.
var count: int = 0
## Die geprägten Relikte in Sockel-Reihenfolge.
var minted: Array[MintedRelic] = []
## Je geprägtes Relikt: passt es noch (liegt es ganz innerhalb von `count`)?
var fits: Array[bool] = []
## Je geprägtes Relikt: wie viele Sockel es belegt.
var costs: Array[int] = []
## Höchstens so viele Relikte, egal wie viele Sockel frei sind (0 = keine Grenze; die große Fassung
## des Passivbaums trägt ein Relikt).
var max_relics: int = 0


static func of(
	instance_id: String,
	item: ItemDef,
	quality: ItemQuality.Tier,
	relics: RelicHoldings,
	game_content: GameContent,
	extra_sockets: int = 0,
	gear: GearAffixStore = null
) -> ItemSockets:
	var socket_count := SocketRules.count_for(
		item, quality, game_content.socket_config, extra_sockets
	)
	# Ein gefundenes Stück hat seine Sockelzahl beim Fund gewürfelt (PRD Item-Affixe 4.7).
	var item_affixes := gear.get_affixes(instance_id) if gear != null else null
	if item_affixes != null:
		socket_count = mini(item_affixes.socket_count, game_content.socket_config.max_sockets)
	return with_count(instance_id, socket_count, relics, game_content)


## Die Sockel eines Trägers mit fester Sockelzahl (z. B. einer Fassung des Passivbaums).
static func with_count(
	instance_id: String, socket_count: int, relics: RelicHoldings, game_content: GameContent
) -> ItemSockets:
	var sockets := ItemSockets.new()
	sockets.count = socket_count
	var used := 0
	for minted_relic in relics.get_sockets(instance_id):
		var relic := game_content.relics.get_relic(minted_relic.relic_id)
		var cost := relic.socket_cost() if relic != null else 1
		used += cost
		sockets.minted.append(minted_relic)
		sockets.costs.append(cost)
		sockets.fits.append(used <= sockets.count)
	return sockets


## Wie viele Sockel belegt sind (auch über `count` hinaus).
func get_used() -> int:
	var used := 0
	for cost in costs:
		used += cost
	return used


## Wie viele Sockel frei sind (0, wenn schon `max_relics` Relikte darin stecken).
func get_free() -> int:
	if max_relics > 0 and minted.size() >= max_relics:
		return 0
	return maxi(count - get_used(), 0)
