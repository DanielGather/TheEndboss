class_name StaffItemDef
extends GridEquipmentItemDef
## Ein Stab (PRD Stäbe/Runen/Passivbaum 4): Ausrüstung der Art Waffe mit Runenplätzen und einer
## einzigartigen Eigenschaft. Er hat keine Zahlenwerte (`stats` bleibt leer). Den einen Platz für
## die Fertigkeits-Rune hat jeder Stab; wie viele Plätze für Unterstützungs-Runen er mit seiner
## Qualität trägt, rechnet `StaffRules.support_slot_count_for`.

@export_group("Runenplätze")
## Plätze für Unterstützungs-Runen ohne Qualitätsbonus (mindestens 0). Beispiel: 2.
@export var support_slot_count: int = 1
## Die einzigartige Eigenschaft des Stabs (PRD 4.4). Leer = keine (Lehrlingsstab).
@export var staff_trait: StaffTraitDef

@export_group("Akzent")
## Akzentfarbe des Stabs (Regel 14): für den Absatz seiner Eigenschaft und sein Runen-Fenster.
@export var accent_color: Color = Color.WHITE


func validate() -> Array[String]:
	var problems := super.validate()
	if equipment_slot != EquipmentSlot.WEAPON:
		problems.append("equipment_slot muss WEAPON sein.")
	if support_slot_count < 0:
		problems.append("support_slot_count darf nicht negativ sein (ist %d)." % support_slot_count)
	if staff_trait != null:
		for trait_problem in staff_trait.validate():
			problems.append("staff_trait: %s" % trait_problem)
	return problems
