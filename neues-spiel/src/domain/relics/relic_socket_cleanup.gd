class_name RelicSocketCleanup
extends RefCounted
## Geprägte Relikte, die nicht mehr in die Sockel ihres Items passen (weil die Sockel-Regel sich
## geändert hat, PRD Essenzen: nur noch Kopf, Schultern, Halskette und Ring), gehen nicht verloren:
## Sie kommen zu den wartenden Funden und von dort ins Lager. Rein, kein I/O.


## Die Relikte mit allen unpassenden Prägungen bei den wartenden Funden. Passt alles, kommt
## dasselbe Objekt zurück.
static func release_unfit(
	holdings: ItemHoldings,
	item_qualities: Dictionary[String, int],
	relics: RelicHoldings,
	game_content: GameContent,
	extra_sockets: Dictionary[String, int] = {}
) -> RelicHoldings:
	var released := relics
	for instance_id: String in relics.item_sockets:
		var grid_entry := holdings.find_entry(instance_id)
		if grid_entry == null:
			continue
		var sockets := ItemSockets.of(
			instance_id,
			game_content.get_item(grid_entry.item_id),
			ItemQuality.get_tier(item_qualities, instance_id),
			relics,
			game_content,
			extra_sockets.get(instance_id, 0)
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
