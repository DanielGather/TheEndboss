class_name AudioBus
extends RefCounted
## Die vier Kanäle (Audio-Busse) des Spiels. Der Name im Bus-Layout (`default_bus_layout.tres`)
## steht nur hier, nie als String im Spielcode.

enum Id {
	MASTER,
	AMBIENCE,
	SFX,
	UI,
}

const _BUS_NAMES: Dictionary[Id, StringName] = {
	Id.MASTER: &"Master",
	Id.AMBIENCE: &"Ambience",
	Id.SFX: &"Sfx",
	Id.UI: &"Ui",
}


## Der Name des Busses im Bus-Layout.
static func bus_name(bus_id: Id) -> StringName:
	return _BUS_NAMES[bus_id]
