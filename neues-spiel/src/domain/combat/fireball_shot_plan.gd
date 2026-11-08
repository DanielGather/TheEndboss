class_name FireballShotPlan
extends RefCounted
## Was die Kunstwerk-Effekte aus einem Schuss machen (PRD Crafting-Qualität 5.2): ob er einen
## zweiten Feuerball nach sich zieht (Zwillingsfeuer) und ob er ein Glutkern ist. Nach `create`
## nie verändert.

## Feuert dieser Schuss einen zweiten Feuerball (Zwillingsfeuer)?
var fires_twin: bool
## Ist dieser Schuss ein Glutkern-Feuerball?
var is_ember_core: bool


static func create(twin: bool, ember_core: bool) -> FireballShotPlan:
	var plan := FireballShotPlan.new()
	plan.fires_twin = twin
	plan.is_ember_core = ember_core
	return plan
