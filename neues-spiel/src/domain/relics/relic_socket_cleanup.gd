class_name RelicSocketCleanup
extends RefCounted
## Geprägte Relikte, die nicht mehr in die Sockel ihres Items passen (weil die Sockel-Regel sich
## geändert hat, PRD Essenzen: nur noch Kopf, Schultern, Halskette und Ring), gehen nicht verloren:
## Sie kommen zu den wartenden Funden und von dort ins Lager. Relikte in den Fassungen des
## Passivbaums (Halter "tree:<fassung>") bleiben stehen, solange es die Fassung in der Config gibt,
## auch wenn sie gerade nicht vergeben ist. Rein, kein I/O.


## Die Relikte mit allen unpassenden Prägungen bei den wartenden Funden. Passt alles, kommt
## dasselbe Objekt zurück.
static func release_unfit(
	holdings: ItemHoldings,
	item_qualities: Dictionary[String, int],
	relics: RelicHoldings,
	game_content: GameContent,
	extra_sockets: Dictionary[String, int] = {},
	gear: GearAffixStore = null
) -> RelicHoldings:
	var released := relics
	for instance_id: String in relics.item_sockets:
		if TreeSockets.is_holder(instance_id):
			released = _release_unknown_tree_socket(released, instance_id, game_content)
			continue
		var grid_entry := holdings.find_entry(instance_id)
		if grid_entry == null:
			continue
		var sockets := ItemSockets.of(
			instance_id,
			game_content.get_item(grid_entry.item_id),
			ItemQuality.get_tier(item_qualities, instance_id),
			relics,
			game_content,
			extra_sockets.get(instance_id, 0),
			gear
		)
		if not sockets.fits.has(false):
			continue
		var kept: Array[MintedRelic] = []
		var pending: Array[MintedRelic] = released.pending.duplicate()
		for index in sockets.minted.size():
			if sockets.fits[index]:
				kept.append(sockets.minted[index])
			else:
				pending.append(sockets.minted[index])
		released = released.with_sockets(instance_id, kept).with_pending(pending)
	return released


## Gibt es die Fassung dieses Halters nicht mehr, kommt ihr Relikt zu den wartenden Funden.
static func _release_unknown_tree_socket(
	relics: RelicHoldings, holder: String, game_content: GameContent
) -> RelicHoldings:
	var minted := relics.get_sockets(holder)
	if minted.is_empty() or TreeSockets.is_known(holder, game_content.passive_tree):
		return relics
	var pending: Array[MintedRelic] = relics.pending.duplicate()
	pending.append_array(minted)
	return relics.with_sockets(holder, [] as Array[MintedRelic]).with_pending(pending)
