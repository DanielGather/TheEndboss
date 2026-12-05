class_name UnleashedBonusDef
extends CorruptionBonusDef
## Entfesselt (PRD Barriere/Schwarzglut/Verderben 6.4): Die Rune hat keinen Preis mehr. Der
## `StaffLoadout` lässt ihren Schadens- und Abklingzeit-Preis weg und nimmt ihre Wirkung ohne die
## Abzüge an Schaden, Abklingzeit, Radius und Tempo (`AbilityUpgradeEffect.without_price`). Eigene
## Zahlen hat der Bonus nicht.


func removes_rune_price() -> bool:
	return true
