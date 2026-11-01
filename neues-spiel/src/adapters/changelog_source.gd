@abstract class_name ChangelogSource
extends RefCounted
## Schnittstelle zum Text der Patchnotes (neu; Regel 3: Dateizugriff nur in `adapters/`). Der Text
## wird von `Changelog.parse` gelesen; hier steht nur, woher er kommt. Ein Test bekommt eine
## Fälschung mit festem Text.

## Der Text der Patchnotes. Leer, wenn es sie nicht gibt oder sie sich nicht lesen lassen: Das
## Spiel läuft dann ohne Patchnotes weiter.
@abstract func load_text() -> String
