module veloscript_core

fn test_runtime_temporal_plain_date_time_with_calendar() {
	source := 'var dt = Temporal.PlainDateTime.from("2015-12-07T03:24:30.000003500"); var same = dt.withCalendar("iso8601"); var caught = []; for (var action of [function () { dt.withCalendar(); }, function () { dt.withCalendar("notacal"); }, function () { Temporal.PlainDateTime.prototype.withCalendar.call(new Temporal.PlainMonthDay(5, 2), "iso8601"); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [same.toString(), same.calendarId, dt.calendarId, caught.join(","), Temporal.PlainDateTime.prototype.withCalendar.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '2015-12-07T03:24:30.0000035|iso8601|iso8601|TypeError,RangeError,TypeError|1'
}
