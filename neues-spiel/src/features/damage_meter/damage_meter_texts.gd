class_name DamageMeterTexts
extends RefCounted
## Zahlen und Texte des Damage-Meters (PRD Damage-Meter A5, A8): kompakte Schadenszahlen im
## deutschen Format („9.876“, „12,3 Tsd.“, „1,2 Mio.“), DPS und HPS der Auswertung unter 100 mit
## einer Nachkommastelle („3,4“), Anteile in ganzen Prozent, „+ N weitere“ passend zur Zahl. Die
## Vorlagen stehen in der `DamageMeterConfig`.

const _THOUSAND: float = 1000.0
const _MILLION: float = 1000000.0
## Ab hier steht eine Zahl in Tausend, darunter ganz mit Tausenderpunkt (Darstellungsdetail).
const _COMPACT_FROM: float = 10000.0
## Unter diesem Wert hat eine kompakte Zahl eine Nachkommastelle („12,3“), darüber keine („123“).
const _DECIMAL_BELOW: float = 100.0


## Schaden oder DPS kompakt. Rundet eine Zahl über die Grenze einer Einheit, steht sie in der
## nächsten („1 Mio.“ statt „1.000 Tsd.“).
static func format_amount(value: float, config: DamageMeterConfig) -> String:
	if roundf(value) < _COMPACT_FROM:
		return GermanNumberFormat.format_whole_number(value)
	var thousands := _round_compact(value / _THOUSAND)
	if thousands < _THOUSAND:
		return config.thousands_format.format({"number": _format_compact(thousands)})
	var millions := _round_compact(value / _MILLION)
	return config.millions_format.format({"number": _format_compact(millions)})


## Eine Rate (DPS, HPS) für die Auswertung: unter 100 mit einer Nachkommastelle („3,4“, „12“),
## sonst wie `format_amount`.
static func format_rate(value: float, config: DamageMeterConfig) -> String:
	var rounded := snappedf(value, 0.1)
	if rounded >= _DECIMAL_BELOW:
		return format_amount(value, config)
	return _format_compact(rounded)


## Der Anteil `part` an `total` in ganzen Prozent; ohne Gesamtschaden 0 %.
static func format_share(part: float, total: float, config: DamageMeterConfig) -> String:
	var percent := roundi(part / total * 100.0) if total > 0.0 else 0
	return config.share_format.format({"percent": str(percent)})


## „+ 1 weitere Quelle“, „+ 3 weitere Quellen“.
static func format_more(count: int, config: DamageMeterConfig) -> String:
	var template := CountText.pick(count, config.more_rows_one_format, config.more_rows_format)
	return template.format({"count": str(count)})


## Die Gesamt-DPS der Kopfzeile („12,3 Tsd. DPS“).
static func format_total_dps(dps: float, config: DamageMeterConfig) -> String:
	return config.total_dps_format.format({"dps": format_amount(dps, config)})


static func _round_compact(number: float) -> float:
	return snappedf(number, 0.1 if number < _DECIMAL_BELOW else 1.0)


static func _format_compact(number: float) -> String:
	if is_equal_approx(number, roundf(number)):
		return GermanNumberFormat.format_whole_number(number)
	return ("%.1f" % number).replace(".", ",")
