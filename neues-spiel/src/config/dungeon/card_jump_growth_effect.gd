class_name CardJumpGrowthEffect
extends JumpGrowthEffect
## Mechanik-Karte Kettenwucht (PRD Karten, Builds und Entwicklungen 7): Jeder Sprung macht mehr
## Schaden als der davor, ohne den Preis der Rune Überspannung am ersten Treffer.


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_jump_growth(growth_percent)
