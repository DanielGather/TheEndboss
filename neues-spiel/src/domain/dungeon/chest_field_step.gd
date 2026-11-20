class_name ChestFieldStep
extends RefCounted
## Was ein Schritt des `ChestField` gebracht hat: die Truhen, die die Figur jetzt erreicht hat, und
## die, die abgelaufen sind (nur mit einer Lebensdauer über 0).

var collected: Array[FieldChest] = []
var lost: Array[FieldChest] = []
