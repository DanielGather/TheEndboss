class_name FakeChangelogSource
extends ChangelogSource
## Test-Fälschung einer `ChangelogSource` mit festem Text. Für die Tests der Hauptszene.

## Der Text der Patchnotes.
var text: String = ""


func load_text() -> String:
	return text
