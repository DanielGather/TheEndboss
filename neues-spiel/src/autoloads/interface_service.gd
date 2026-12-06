extends Node
## Die Darstellung (PRD UI-Überarbeitung 3; neu, ohne Vorbild in TheIdle): hält die
## `InterfaceConfig` und die Einstellungen des Spielers (`UiSettings`: UI-Größe, „Animationen
## reduzieren“) und meldet jede Änderung mit `settings_changed`. Dazu Sichtbarkeit und Lage des
## Damage-Meters (`DamageMeterSettings`, PRD Damage-Meter A5; Meldung
## `damage_meter_settings_changed`, gespeichert sofort). `UiMotion` fragt hier, wie sich
## die Oberfläche bewegt. Wie die Lautstärken gehören sie dem Gerät: Das `SettingsRepository` kommt
## von der Hauptszene (`use_settings_repository`). Den Maßstab setzt die Hauptszene über den
## `DisplayAdapter` (Regel 3); dieser Autoload kennt kein Fenster, so ändert kein Test den Maßstab
## des Testlaufs.
##
## Kein `class_name` (er verdeckte den Autoload-Namen); Tests nehmen eine eigene Instanz und rufen
## `setup` mit einer eigenen Config.

## Die UI-Größe hat sich geändert (Regler, „Standard“, gespeicherter Wert beim Start).
signal settings_changed(settings: UiSettings)
## Sichtbarkeit oder Lage des Damage-Meters haben sich geändert (Taste, Schließen, Ziehen,
## „Position zurücksetzen“).
signal damage_meter_settings_changed(settings: DamageMeterSettings)

const INTERFACE_CONFIG_PATH: String = "res://src/config/interface_config.tres"

## Grenzen, Schrittweite, Standard und Maßstab der UI-Größe.
var interface_config: InterfaceConfig = null

var _settings: UiSettings = null
var _settings_repository: SettingsRepository = null
## Sichtbarkeit und Lage des Damage-Meters; null = noch nicht gelesen.
var _damage_meter_settings: DamageMeterSettings = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	setup(load(INTERFACE_CONFIG_PATH) as InterfaceConfig)


## Setzt die Config (Produktion: `_ready`; Tests geben eine eigene), vergisst das Repository und
## beginnt mit dem Standard.
func setup(config: InterfaceConfig) -> void:
	interface_config = config
	_settings_repository = null
	_settings = config.create_default_settings()
	_damage_meter_settings = null


## Verdrahtet das Repository (Aufruf der Hauptszene) und übernimmt die gespeicherte UI-Größe; ohne
## gespeicherte bleibt die aktuelle.
func use_settings_repository(repository: SettingsRepository) -> void:
	_settings_repository = repository
	_damage_meter_settings = null
	var stored_settings := repository.load_ui_settings(interface_config)
	if stored_settings != null:
		apply_settings(stored_settings)


## Die UI-Größe gilt ab sofort (die Hauptszene setzt den Maßstab). Gespeichert wird mit
## `save_settings`.
func apply_settings(settings: UiSettings) -> void:
	_settings = settings
	settings_changed.emit(settings)


func get_settings() -> UiSettings:
	return _settings


## Die UI-Größe des ersten Starts (Knopf „Standard“).
func get_default_settings() -> UiSettings:
	return interface_config.create_default_settings()


## Der Maßstab des Fensters für die eingestellte UI-Größe.
func get_content_scale() -> float:
	return interface_config.compute_content_scale(_settings.scale_percent)


## Zeiten und Wege der Animationen.
func get_motion() -> UiMotionConfig:
	return interface_config.motion


## Springen Animationen sofort in ihren Endzustand („Animationen reduzieren“)?
func is_motion_reduced() -> bool:
	return _settings.reduce_motion


## Sind Lichtblitze und Lichter im Kampf gedämpft („Blitzen verringern“)?
func is_flashing_reduced() -> bool:
	return _settings.reduce_flashing


## Schreibt die UI-Größe über das `SettingsRepository`. Fehlschlag: SETTINGS_WRITE_FAILED (sie gilt
## trotzdem bis zum Beenden). Ohne Repository gibt es nichts zu schreiben.
func save_settings() -> Outcome:
	if _settings_repository == null:
		return Outcome.success()
	return _settings_repository.save_ui_settings(_settings)


## Sichtbarkeit und Lage des Damage-Meters (PRD Damage-Meter A5): beim ersten Aufruf aus dem
## Repository, ohne gespeicherte der Standard der `config` (E11).
func get_damage_meter_settings(config: DamageMeterConfig) -> DamageMeterSettings:
	if _damage_meter_settings != null:
		return _damage_meter_settings
	if _settings_repository != null:
		_damage_meter_settings = _settings_repository.load_damage_meter_settings(config)
	if _damage_meter_settings == null:
		_damage_meter_settings = DamageMeterSettings.create_default(config)
	return _damage_meter_settings


## Gilt sofort, meldet es mit `damage_meter_settings_changed` und speichert. Fehlschlag:
## SETTINGS_WRITE_FAILED (gilt trotzdem bis zum Beenden). Ohne Repository wird nichts geschrieben.
func apply_damage_meter_settings(settings: DamageMeterSettings) -> Outcome:
	_damage_meter_settings = settings
	damage_meter_settings_changed.emit(settings)
	if _settings_repository == null:
		return Outcome.success()
	return _settings_repository.save_damage_meter_settings(settings)
