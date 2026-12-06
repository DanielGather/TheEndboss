class_name DamageReportColumns
extends RefCounted
## Werte und Texte der Spalten im Auswertungsfenster (PRD Damage-Meter A6): wonach eine Spalte
## sortiert und wie sie eine Zeile zeigt. Schaden, DPS und Overkill kompakt
## (`DamageMeterTexts`), Anteil und Krit-Quote in ganzen Prozent, aktive Zeit als „m:ss“, Zahlen mit
## Tausenderpunkt. „Treffer“ zählt Treffer und Takte; Krit-Quote nur über Treffer (Takte sind nie
## kritisch): ohne Treffer und beim höchsten Krit ohne Krit steht `missing_value_text`.


## Der Wert, nach dem die Spalte sortiert (`total`: effektiver Schaden aller Zeilen); der Name
## sortiert nach seinem Text, nicht hier.
static func value_of(row: DamageMeterRow, column: StringName, total: float) -> float:
	match column:
		DamageReportUiConfig.COLUMN_DAMAGE:
			return row.total_effective
		DamageReportUiConfig.COLUMN_SHARE:
			return row.total_effective / total if total > 0.0 else 0.0
		DamageReportUiConfig.COLUMN_DPS:
			return row.dps_since_gain
		DamageReportUiConfig.COLUMN_DPS_RUN:
			return row.dps_over_run
		DamageReportUiConfig.COLUMN_ACTIVE:
			return row.active_ms
		DamageReportUiConfig.COLUMN_HITS:
			return row.hit_count + row.tick_count
		DamageReportUiConfig.COLUMN_CRIT_RATE:
			return row.get_crit_rate()
		DamageReportUiConfig.COLUMN_HIGHEST:
			return row.highest_hit
		DamageReportUiConfig.COLUMN_HIGHEST_CRIT:
			return row.highest_crit
		DamageReportUiConfig.COLUMN_AVERAGE:
			return row.get_average()
		DamageReportUiConfig.COLUMN_KILLS:
			return row.kill_count
		DamageReportUiConfig.COLUMN_OVERKILL:
			return row.overkill
	return 0.0


## Der Text einer Wertspalte (nicht des Namens).
static func text_of(
	row: DamageMeterRow,
	column: StringName,
	total: float,
	meter_config: DamageMeterConfig,
	ui_config: DamageReportUiConfig
) -> String:
	match column:
		DamageReportUiConfig.COLUMN_SHARE:
			return DamageMeterTexts.format_share(row.total_effective, total, meter_config)
		DamageReportUiConfig.COLUMN_DPS, DamageReportUiConfig.COLUMN_DPS_RUN:
			return DamageMeterTexts.format_rate(value_of(row, column, total), meter_config)
		DamageReportUiConfig.COLUMN_ACTIVE:
			return ElapsedTimeFormat.format_elapsed(row.active_ms / 1000.0)
		DamageReportUiConfig.COLUMN_HITS, DamageReportUiConfig.COLUMN_KILLS:
			return GermanNumberFormat.format_whole_number(value_of(row, column, total))
		DamageReportUiConfig.COLUMN_CRIT_RATE:
			if row.hit_count == 0:
				return ui_config.missing_value_text
			return DamageMeterTexts.format_share(row.crit_count, row.hit_count, meter_config)
		DamageReportUiConfig.COLUMN_HIGHEST_CRIT:
			if row.crit_count == 0:
				return ui_config.missing_value_text
	return DamageMeterTexts.format_amount(value_of(row, column, total), meter_config)
