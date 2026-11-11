class_name InstanceIdSource
extends RefCounted
## Vergibt die IDs neuer Item-Instanzen, wenn ein Container Stapel anlegt (PRD Inventar 4.5):
## "<Präfix>-<n>" mit einem Zähler, der vom Aufrufer kommt und nach dem Vergeben wieder zu ihm
## zurückgeht (`next_counter`). Die Domain zählt so selbst nichts mit (Regel 5); gespeichert wird
## der Zähler vom `GameState`.

## Das Präfix, z. B. "stack".
var prefix: String
## Die Nummer der nächsten ID.
var next_counter: int


static func create(id_prefix: String, first_counter: int) -> InstanceIdSource:
	var source := InstanceIdSource.new()
	source.prefix = id_prefix
	source.next_counter = first_counter
	return source


## Die nächste ID; der Zähler rückt weiter.
func next_id() -> String:
	var new_id := "%s-%d" % [prefix, next_counter]
	next_counter += 1
	return new_id
