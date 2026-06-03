module veloscript_core

fn test_runtime_temporal_plain_date_time_with_merges_fields_and_overflow() {
	source := 'var dt = Temporal.PlainDateTime.from("2019-01-31T15:23:30.123456789"); var a = dt.with({ year: 2020, month: 2, day: 31, hour: 25, minute: -1 }); var b = dt.with({ monthCode: "M02", day: 29, nanosecond: 5 }); var caught = []; for (var action of [function () { dt.with({}); }, function () { dt.with(dt); }, function () { dt.with({ month: 2, monthCode: "M03" }); }, function () { dt.with({ month: 13 }, { overflow: "reject" }); }, function () { dt.with({ hour: 1 }, null); }, function () { dt.with({ calendar: "iso8601" }); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [a.toString(), b.toString(), dt.toString(), caught.join(","), Temporal.PlainDateTime.prototype.with.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '2020-02-29T23:00:30.123456789|2019-02-28T15:23:30.123456005|2019-01-31T15:23:30.123456789|TypeError,TypeError,RangeError,RangeError,TypeError,TypeError|1'
}
