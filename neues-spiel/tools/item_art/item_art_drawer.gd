class_name ItemArtDrawer
extends RefCounted
## Ordnet jedem Motiv des Katalogs seine Zeichenfunktion zu.


static func draw(painter: ItemArtPainter, entry: ItemArtEntry) -> void:
	var palette := ItemArtPalette.create(entry.color, entry.accent)
	match entry.motif:
		ItemArtEntry.Motif.RING:
			ItemArtJewellery.ring(painter, palette, entry.style)
		ItemArtEntry.Motif.SIGNET_RING:
			ItemArtJewellery.signet_ring(painter, palette, entry.style)
		ItemArtEntry.Motif.AMULET:
			ItemArtJewellery.amulet(painter, palette, entry.style)
		ItemArtEntry.Motif.NECKLACE:
			ItemArtJewellery.necklace(painter, palette, entry.style)
		ItemArtEntry.Motif.BOOTS:
			ItemArtFootwear.boots(painter, palette, entry.style)
		ItemArtEntry.Motif.SHOES:
			ItemArtFootwear.shoes(painter, palette)
		ItemArtEntry.Motif.GLOVES:
			ItemArtHandwear.gloves(painter, palette, entry.style, false)
		ItemArtEntry.Motif.CLAWS:
			ItemArtHandwear.gloves(painter, palette, entry.style, true)
		ItemArtEntry.Motif.HELMET:
			ItemArtHeadwear.helmet(painter, palette, entry.style)
		ItemArtEntry.Motif.HOOD:
			ItemArtHeadwear.hood(painter, palette)
		ItemArtEntry.Motif.HAT:
			ItemArtHeadwear.hat(painter, palette)
		ItemArtEntry.Motif.ROBE:
			ItemArtBodywear.robe(painter, palette)
		ItemArtEntry.Motif.CUIRASS:
			ItemArtBodywear.cuirass(painter, palette)
		ItemArtEntry.Motif.TROUSERS:
			ItemArtLegwear.legs(painter, palette, entry.style, true)
		ItemArtEntry.Motif.GREAVES:
			ItemArtLegwear.legs(painter, palette, entry.style, false)
		ItemArtEntry.Motif.SHOULDERS:
			ItemArtLegwear.shoulders(painter, palette, entry.style)
		ItemArtEntry.Motif.SKILL_RUNE:
			ItemArtRunes.skill_rune(painter, entry.color, entry.glyph_id)
		ItemArtEntry.Motif.SUPPORT_RUNE:
			ItemArtRunes.support_rune(painter, entry.color, entry.glyph_id, entry.level)
		_:
			ItemArtStaffs.staff(painter, palette, entry.motif, entry.get_row_count())
