class_name MetaProgressionReset
extends RefCounted
## Was die Reset-Knöpfe im Profil mit Charakter-Level und Passivbaum machen (früher die
## Meilensteine): Die Config entscheidet, ob sie bleiben oder leer werden. Der Bestand an
## Verbrauchsgütern, die Relikte, die Typen der Rahmen, die Veredelung, Gold und Ausbauten gehen
## immer mit dem Inventar (PRD_Verbrauchsgueter_Verbannen 4.3, PRD_Sockel_Praegen 10,
## PRD_Rahmen_Umrandung 5, PRD Essenzen 5, PRD Gold 3.1),
## ebenso die Runen in den Stäben, die verderbten Runen und was je gefunden wurde (Enzyklopädie,
## dazu die bekannten Runenwörter).
## Die Berufung geht immer mit den Boss-Stufen, die bei beiden Resets wieder bei 0 beginnen (PRD
## Berufungen und Passivbaum 4.1): Danach ist sie wieder gesperrt und die erste Wahl kostenlos.
## Die einzige Stelle mit dieser Regel; die Reset-Aktionen rufen nur diese beiden Funktionen.


## „Neustart (Statistiken behalten)“.
static func on_soft_reset(
	state: MetaProgressionState, config: MetaProgressionResetConfig
) -> MetaProgressionState:
	var kept := state if config.level_survives_soft_reset else MetaProgressionState.create_empty()
	return _without_finds(_without_inventory_data(kept))


## „Fortschritt zurücksetzen“.
static func on_hard_reset(
	state: MetaProgressionState, config: MetaProgressionResetConfig
) -> MetaProgressionState:
	var kept := state if config.level_survives_hard_reset else MetaProgressionState.create_empty()
	return _without_finds(_without_inventory_data(kept))


static func _without_finds(kept: MetaProgressionState) -> MetaProgressionState:
	return kept.with_found_items(PackedStringArray()).with_known_rune_words(PackedStringArray())


static func _without_inventory_data(kept: MetaProgressionState) -> MetaProgressionState:
	return (
		kept
		. with_consumables({})
		. with_relics(RelicHoldings.create_empty())
		. with_frame_types({})
		. with_item_refinements({})
		. with_economy(EconomyState.create_empty())
		. with_staff_runes(StaffRunes.create_empty())
		. with_corrupted_runes(CorruptedRunes.create_empty())
		. with_vocation(VocationState.create_empty())
		. with_gear(GearAffixStore.create_empty())
	)
