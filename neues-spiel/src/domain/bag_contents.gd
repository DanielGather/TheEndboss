class_name BagContents
extends RefCounted
## Der Inhalt einer Tasche (PRD Inventar 4.2): die Einträge ihres Innenrasters. Der Inhalt gehört
## zur Tasche (Instanz-ID) und wandert mit ihr, wenn sie im Lager verschoben wird. Ein Wertobjekt
## wie `GridItemEntry`: Es wird nie verändert, `ItemHoldings` ersetzt es durch ein neues.

## Instanz-ID der Tasche, zu der der Inhalt gehört.
var bag_instance_id: String
## Die Einträge im Innenraster (Material als Stapel, bei Bedarf Ausrüstung, Schmuck, Rahmen).
var entries: Array[GridItemEntry] = []


static func create(bag_id: String, bag_entries: Array[GridItemEntry]) -> BagContents:
	assert(not bag_id.is_empty(), "Der Inhalt einer Tasche braucht die Instanz-ID der Tasche.")
	var contents := BagContents.new()
	contents.bag_instance_id = bag_id
	contents.entries = bag_entries
	return contents
