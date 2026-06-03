module veloscript_core

fn test_runtime_temporal_plain_date_time_iso_calendar_derived_accessors() {
	source := 'var dt = Temporal.PlainDateTime.from("2020-12-31T23:00"); var next = Temporal.PlainDateTime.from("2021-01-01T01:00"); var get = Object.getOwnPropertyDescriptor(Temporal.PlainDateTime.prototype, "dayOfWeek").get; var caught = ""; try { get.call(Temporal.PlainTime.from("12:00")); } catch (e) { caught = e.name; } [dt.dayOfWeek, dt.dayOfYear, dt.daysInWeek, dt.daysInMonth, dt.daysInYear, dt.monthsInYear, dt.inLeapYear, dt.weekOfYear, dt.yearOfWeek, next.weekOfYear, next.yearOfWeek, String(dt.era), String(dt.eraYear), get.length, caught].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '4|366|7|31|366|12|true|53|2020|53|2020|undefined|undefined|0|TypeError'
}
