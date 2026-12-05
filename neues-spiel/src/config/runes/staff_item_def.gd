class_name StaffItemDef
extends GridEquipmentItemDef
## Ein Stab (PRD Stäbe/Runen/Passivbaum 4): Ausrüstung der Art Waffe mit Runenplätzen und einer
## einzigartigen Eigenschaft. Er gibt den Grundwert des Angriffsschadens (`attack_damage`, Daniel
## 30.11.2026); weitere Zahlenwerte hat er nicht (`stats` bleibt leer). Den einen Platz für
## die Fertigkeits-Rune hat jeder Stab; wie viele Plätze für Unterstützungs-Runen er mit seiner
## Qualität trägt, rechnet `StaffRules.support_slot_count_for`.

@export_group("Schaden")
## Der Angriffsschaden des Stabs: der Grundwert, auf den Ausrüstung und Passivbaum aufschlagen
## (größer als 0). Qualität, Upgrades und Rahmen ändern ihn nicht. Beispiel: 1.2.
@export var attack_damage: float = 1.0

@export_group("Runenplätze")
## Plätze für Unterstützungs-Runen ohne Qualitätsbonus (mindestens 0). Beispiel: 2.
@export var support_slot_count: int = 1
## Höchste Zahl an Plätzen, wenn jeder gefundene Stab seine Plätze würfelt (zwischen
## `support_slot_count` und diesem Wert, fest je Instanz; `StaffRules.get_base_slot_count`).
## 0 = jeder Stab dieser Art hat `support_slot_count`. Beispiel: 4.
@export var support_slot_count_max: int = 0
## Hat der Stab einen Bindungsplatz (zweite Fertigkeits-Rune, nie von selbst gewirkt) und einen
## Auslöser-Platz (eine Auslöser-Rune)? Beide zählen nicht als Plätze für Unterstützungs-Runen (PRD
## Zauber, Auslöser, Runenwörter 5.1; Startwert: nur die vier Boss-Stäbe).
@export var has_bound_spell_slots: bool = false
## Die einzigartige Eigenschaft des Stabs (PRD 4.4). Leer = keine (Lehrlingsstab).
@export var staff_trait: StaffTraitDef

@export_group("Akzent")
## Akzentfarbe des Stabs (Regel 14): für den Absatz seiner Eigenschaft und sein Runen-Fenster.
@export var accent_color: Color = Color.WHITE


func validate() -> Array[String]:
	var problems := super.validate()
	if equipment_slot != EquipmentSlot.WEAPON:
		problems.append("equipment_slot muss WEAPON sein.")
	if attack_damage <= 0.0:
		problems.append("attack_damage muss größer als 0 sein (ist %s)." % attack_damage)
	if support_slot_count < 0:
		problems.append("support_slot_count darf nicht negativ sein (ist %d)." % support_slot_count)
	if support_slot_count_max != 0 and support_slot_count_max <= support_slot_count:
		problems.append(
			(
				"support_slot_count_max muss 0 oder größer als support_slot_count sein (ist %d)."
				% support_slot_count_max
			)
		)
	if staff_trait != null:
		for trait_problem in staff_trait.validate():
			problems.append("staff_trait: %s" % trait_problem)
	return problems
