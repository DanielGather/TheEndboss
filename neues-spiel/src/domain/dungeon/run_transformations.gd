class_name RunTransformations
extends RefCounted
## Die Wandlungen eines Laufs (PRD Fähigkeiten-Wandlung 3): welche Fähigkeit (ihre Basis-Option,
## z. B. "unlock_meteor_shower") mit welcher Wandlung umgebaut oder deren Wandlung abgelehnt wurde.
## Beides ist endgültig: Je Fähigkeit gibt es höchstens eine Entscheidung je Lauf. Gehört zum
## `RunUpgradeState`; Zustand eines Laufs, nie im Spielstand.

var _chosen_by_base: Dictionary[String, String] = {}
var _declined: Dictionary[String, bool] = {}


## Merkt die gewählte Wandlung für ihre Fähigkeit.
func record_choice(transformation: AbilityUpgradeOption) -> void:
	_chosen_by_base[transformation.transforms_option_id] = transformation.id


## Merkt, dass die Wandlung dieser Fähigkeit abgelehnt wurde.
func decline(base_option_id: String) -> void:
	_declined[base_option_id] = true


## Wurde diese Fähigkeit gewandelt? Dann ist keine Verschmelzung mit ihr mehr möglich.
func is_transformed(base_option_id: String) -> bool:
	return _chosen_by_base.has(base_option_id)


## Die ID der gewählten Wandlung, leer ohne Wandlung.
func get_chosen(base_option_id: String) -> String:
	return _chosen_by_base.get(base_option_id, "")


## Ist über die Wandlung dieser Fähigkeit schon entschieden (gewählt oder abgelehnt)?
func is_decided(base_option_id: String) -> bool:
	return _chosen_by_base.has(base_option_id) or _declined.has(base_option_id)
