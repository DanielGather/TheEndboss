class_name CardForkEffect
extends ForkStrikeEffect
## Mechanik-Karte Gabelung (PRD Karten, Builds und Entwicklungen 7): Der erste Sprung einer Kette
## teilt sich. Wirkt wie die Rune Gabelblitz; nur der Text ist der der Karte.


func describe_strength(texts: UpgradeStrengthTexts) -> String:
	return texts.card_texts.describe_fork(fork_count)
