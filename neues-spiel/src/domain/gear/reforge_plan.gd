class_name ReforgePlan
extends Outcome
## Erfolg eines Schritts der Werkbank (`ItemReforge.plan_*`): das Stück vorher und nachher und der
## Besitz danach (Essenz und Barren, Geisteressenz oder Knochenstaub abgezogen). `ItemReforge.apply`
## übernimmt ihn in den Spielstand. Die Werkbank zeigt mit `affixes_before` die alten Affixe blass
## neben den neuen (PRD Item-Umschmieden 4.1).

## Die Instanz-ID des Stücks.
var instance_id: String = ""
## Der Besitz danach.
var holdings_after: ItemHoldings
## Was das Stück vorher trug.
var affixes_before: ItemAffixes
## Was das Stück danach trägt (beim Qualitäts-Wurf dasselbe wie vorher).
var affixes_after: ItemAffixes
## Das Stück, das bei diesem Schritt zerfällt (die Quelle beim Übertragen, PRD Boss-Ressourcen und
## Unikate 4.1), oder "". `holdings_after` enthält es schon nicht mehr.
var removed_instance_id: String = ""
## Ändert der Schritt die Qualität (nur der Qualitäts-Wurf)? Sonst gelten die vier Felder darunter
## nicht, und Qualität und Effekt des Stücks bleiben, wie sie sind.
var changes_quality: bool = false
## Die Qualität vorher.
var quality_before: ItemQuality.Tier = ItemQuality.Tier.NORMAL
## Die Qualität danach.
var quality_after: ItemQuality.Tier = ItemQuality.Tier.NORMAL
## Der Kunstwerk-Effekt vorher, "" ohne.
var artwork_effect_before: String = ""
## Der Kunstwerk-Effekt danach, "" ohne.
var artwork_effect_after: String = ""


func _init() -> void:
	super(true, "", "")


static func create(
	piece_instance_id: String, holdings: ItemHoldings, before: ItemAffixes, after: ItemAffixes
) -> ReforgePlan:
	var plan := ReforgePlan.new()
	plan.instance_id = piece_instance_id
	plan.holdings_after = holdings
	plan.affixes_before = before
	plan.affixes_after = after
	return plan


## Ein Plan, der nur Qualität und Kunstwerk-Effekt ändert (Qualitäts-Wurf).
static func create_quality(
	piece_instance_id: String,
	holdings: ItemHoldings,
	piece: ItemAffixes,
	old_quality: ItemQuality.Tier,
	new_quality: ItemQuality.Tier,
	old_effect: String,
	new_effect: String
) -> ReforgePlan:
	var plan := create(piece_instance_id, holdings, piece, piece)
	plan.changes_quality = true
	plan.quality_before = old_quality
	plan.quality_after = new_quality
	plan.artwork_effect_before = old_effect
	plan.artwork_effect_after = new_effect
	return plan
