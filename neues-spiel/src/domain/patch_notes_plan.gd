class_name PatchNotesPlan
extends RefCounted
## Die Entscheidung, ob nach dem Start Patchnotes erscheinen (neu): `plan_patch_notes` entscheidet,
## die Hauptszene führt aus (Dialog zeigen, Version merken). Reine Logik (Regel 5).
##
## Fälle (`last_seen_version` ist die zuletzt gesehene Version aus den Einstellungen):
##   - Erster Start (keine oder ungültige zuletzt gesehene Version): nichts zeigen, die aktuelle
##     Version sofort merken.
##   - Gleiche Version: nichts tun.
##   - Neuere Version: alle Abschnitte zwischen gemerkter (ausgeschlossen) und aktueller Version
##     (eingeschlossen), neueste oben. Das Merken folgt erst nach "OK". Gibt es keinen Abschnitt,
##     erscheint kein Dialog, und die Version wird trotzdem sofort gemerkt.
##   - Ältere Version (Downgrade): nichts zeigen, die gemerkte Version bleibt.
##   - Aktuelle Version unbekannt oder ungültig: nichts tun.

## Soll der Dialog erscheinen?
var should_show: bool = false
## Die Abschnitte für den Dialog, neueste zuerst (leer, wenn nichts erscheint).
var entries: Array[ChangelogEntry] = []
## Die Version, die zu merken ist (leer = nichts merken). Mit `should_show` erst nach "OK", sonst
## sofort.
var version_to_remember: String = ""


static func plan_patch_notes(
	changelog: Changelog, last_seen_version: String, current_version: String
) -> PatchNotesPlan:
	var plan := PatchNotesPlan.new()
	var current := GameVersion.parse(current_version) as GameVersion
	if current == null:
		return plan

	var last_seen := GameVersion.parse(last_seen_version) as GameVersion
	if last_seen == null:
		plan.version_to_remember = current_version
		return plan

	if GameVersion.compare(current, last_seen) <= 0:
		return plan

	plan.version_to_remember = current_version
	plan.entries = changelog.get_entries_newer_than(last_seen_version, current_version)
	plan.should_show = not plan.entries.is_empty()
	return plan
