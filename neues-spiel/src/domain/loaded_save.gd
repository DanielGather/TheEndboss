class_name LoadedSave
extends Outcome
## Erfolg beim Lesen eines Spielstands (`SaveData.from_dict`, `SaveRepository.load_save`): der
## Spielstand selbst. Ein Fehlschlag ist ein einfaches `Outcome.failure()` mit einem `SAVE_*`-Code.

## Der gelesene (oder neu angelegte) Spielstand.
var save_data: SaveData
## Es gab noch keine Spielstand-Datei, `save_data` ist ein neuer Charakter (`SaveData.create_new`).
## Immer `false` bei `SaveData.from_dict`.
var is_new_character: bool
## Das Dokument kam von Schema-Version 6: Sein Mengen-Inventar steht in `legacy_inventory` und
## muss noch in Taschen und Lager gelegt werden (`SaveInventoryMigration`). Sonst immer `false`.
var is_migrated_from_inventory: bool = false
## Das alte Mengen-Inventar (Item-ID -> Menge) eines Dokuments von Version 6.
var legacy_inventory: Dictionary[String, int] = {}
## Das Dokument kam von Schema-Version 7 oder älter: Die Starter-Stationen müssen noch ins Lager
## (`InventoryGrid.add_starter_stations`). Sonst immer `false`.
var needs_starter_stations: bool = false


func _init() -> void:
	super(true, "", "")


static func create(loaded_save_data: SaveData, new_character: bool = false) -> LoadedSave:
	assert(loaded_save_data != null, "Ein gelesener Spielstand braucht Daten.")
	var loaded_save := LoadedSave.new()
	loaded_save.save_data = loaded_save_data
	loaded_save.is_new_character = new_character
	return loaded_save
