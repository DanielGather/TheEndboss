class_name TagDamageGearAffixDef
extends GearAffixDef
## Ein Affix, der den Schaden bestimmter Zauber erhöht (Frostschaden, Schaden mit Geschossen). Er
## wird zu einem `DamageBonusEffect` mit diesen Tags und wirkt nur auf Zauber, die mindestens eines
## davon tragen. Die Bereiche stehen in Prozent (2 = 2 %).

@export_group("Schaden")
## Welche Zauber betroffen sind: mindestens ein Tag muss passen. Pflicht.
@export_flags(
	"Projektil:1",
	"AOE:2",
	"Feuer:4",
	"Aura:8",
	"Bewegung:16",
	"Frost:32",
	"Blitz:64",
	"Kette:128",
	"Kanal:256",
	"Begleiter:512",
	"Falle:1024"
)
var affected_tags: int = 0


func get_value_limit() -> float:
	return DamageBonusEffect.MAX_PERCENT


func validate() -> Array[String]:
	var problems := super.validate()
	if affected_tags == 0:
		problems.append("affected_tags darf nicht leer sein.")
	return problems
