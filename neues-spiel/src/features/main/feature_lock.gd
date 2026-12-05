class_name FeatureLock
extends RefCounted
## Ob ein Eintrag der Navigation gesperrt ist und warum (PRD Berufungen und Passivbaum 4.1: „Vorher
## zeigt die Navigation den Eintrag gesperrt mit dem Grund“), und ob er gerade Aufmerksamkeit
## verdient (freigeschaltet, aber noch nichts gewählt). Heute nur die Berufung; liest den
## `GameState`.


## Der Grund der Sperre, oder "" (offen, oder kein Spiel geladen).
static func get_reason(feature: FeatureFlags.Feature) -> String:
	if feature != FeatureFlags.Feature.VOCATIONS or not GameState.has_game():
		return ""
	return "" if GameState.is_vocation_unlocked() else describe_vocation_lock()


## Will der Eintrag den Blick des Spielers (Berufung freigeschaltet, aber noch keine gewählt)?
static func needs_attention(feature: FeatureFlags.Feature) -> bool:
	return (
		feature == FeatureFlags.Feature.VOCATIONS
		and GameState.has_game()
		and GameState.is_vocation_unlocked()
		and GameState.get_vocation() == null
	)


## Warum die Berufung gesperrt ist, mit dem Namen des Bosses aus seiner Config.
static func describe_vocation_lock() -> String:
	var content := GameState.game_content
	var catalog := content.meta_progression.vocations
	var encounter := content.get_boss_encounter(catalog.unlock_boss_id)
	var boss_name := encounter.display_name if encounter != null else catalog.unlock_boss_id
	return catalog.locked_format.format({"boss": boss_name})
