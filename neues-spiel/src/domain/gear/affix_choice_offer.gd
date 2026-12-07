class_name AffixChoiceOffer
extends Outcome
## Die Auswahl von „Auswählen“ (PRD Boss-Ressourcen und Unikate 4.1), wie sie
## `BossReforge.plan_choice_offer` würfelt: welches Stück, welcher Affix-Platz, die Optionen mit
## Tier und Wurf und der Besitz ohne die Verbotene Seite. Der `GameState` bucht den Besitz
## sofort (die Seite ist verbraucht, sobald die Optionen gezeigt werden) und hält die Auswahl
## nur im Speicher: Endet das Spiel vorher, bleibt der alte Affix. `piece_before` erkennt, ob
## sich das Stück seitdem geändert hat (dann verfällt die Auswahl). Nach `create` nie verändert.

## Die Instanz-ID des Stücks.
var instance_id: String = ""
## Der Affix-Platz (Index in `ItemAffixes.affixes`), den eine Option ersetzt.
var place_index: int = 0
## Die Werte des Stücks beim Zeigen der Optionen.
var piece_before: ItemAffixes
## Die Optionen, verschieden, mit Tier und Wurf; 1 bis `ReforgeConfig.choice_option_count`.
var options: Array[RolledAffix] = []
## Der Besitz nach dem Zeigen (die Verbotene Seite abgezogen).
var holdings_after: ItemHoldings


func _init() -> void:
	super(true, "", "")


static func create(
	piece_instance_id: String,
	place: int,
	piece: ItemAffixes,
	offered: Array[RolledAffix],
	holdings: ItemHoldings
) -> AffixChoiceOffer:
	var offer := AffixChoiceOffer.new()
	offer.instance_id = piece_instance_id
	offer.place_index = place
	offer.piece_before = piece
	offer.options = offered.duplicate()
	offer.holdings_after = holdings
	return offer
