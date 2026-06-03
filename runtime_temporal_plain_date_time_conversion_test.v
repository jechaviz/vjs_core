module veloscript_core

fn test_runtime_temporal_plain_date_time_to_plain_date_and_time() {
	source := 'var dt = new Temporal.PlainDateTime(1976, 11, 18, 15, 23, 30, 123, 456, 789); var d = dt.toPlainDate(); var t = dt.toPlainTime(); var caught = []; for (var action of [function () { Temporal.PlainDateTime.prototype.toPlainDate.call(Temporal.PlainTime.from("12:00")); }, function () { Temporal.PlainDateTime.prototype.toPlainTime.call(new Temporal.PlainMonthDay(5, 2)); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [(d instanceof Temporal.PlainDate) + ":" + d.year + ":" + d.month + ":" + d.monthCode + ":" + d.day + ":" + d.calendarId, (t instanceof Temporal.PlainTime) + ":" + t.hour + ":" + t.minute + ":" + t.second + ":" + t.millisecond + ":" + t.microsecond + ":" + t.nanosecond + ":" + t.toString(), Temporal.PlainDateTime.prototype.toPlainDate.length + ":" + Temporal.PlainDateTime.prototype.toPlainTime.length, caught.join(",")].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:1976:11:M11:18:iso8601|true:15:23:30:123:456:789:15:23:30.123456789|0:0|TypeError,TypeError'
}

fn test_runtime_temporal_plain_date_time_to_plain_year_month_and_month_day() {
	source := 'var dt = new Temporal.PlainDateTime(1976, 11, 18, 15, 23, 30, 123, 456, 789); var ym = dt.toPlainYearMonth(); var md = dt.toPlainMonthDay(); var caught = []; for (var action of [function () { Temporal.PlainDateTime.prototype.toPlainYearMonth.call(Temporal.PlainTime.from("12:00")); }, function () { Temporal.PlainDateTime.prototype.toPlainMonthDay.call(new Temporal.PlainYearMonth(1976, 11)); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [Object.prototype.toString.call(ym), ym.calendarId, Object.prototype.toString.call(md), md.calendarId, Temporal.PlainDateTime.prototype.toPlainYearMonth.length + ":" + Temporal.PlainDateTime.prototype.toPlainMonthDay.length, caught.join(",")].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '[object Temporal.PlainYearMonth]|iso8601|[object Temporal.PlainMonthDay]|iso8601|0:0|TypeError,TypeError'
}
