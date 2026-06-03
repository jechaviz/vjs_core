module veloscript_core

fn test_runtime_temporal_plain_date_time_add_and_subtract() {
	source := 'var dt = Temporal.PlainDateTime.from("2019-01-31T23:30:00.000000001"); var a = dt.add({ months: 1, hours: 2, nanoseconds: 4 }); var b = dt.subtract({ days: 1, minutes: 45, nanoseconds: 1 }); var c = Temporal.PlainDateTime.from("2020-02-29T00:00").subtract({ years: 1, nanoseconds: 1 }); var caught = []; for (var action of [function () { dt.add({}); }, function () { Temporal.PlainDateTime.prototype.add.call(Temporal.PlainTime.from("12:00"), { hours: 1 }); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [a.toString(), b.toString(), c.toString(), dt.toString(), caught.join(","), Temporal.PlainDateTime.prototype.add.length, Temporal.PlainDateTime.prototype.subtract.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '2019-03-01T01:30:00.000000005|2019-01-30T22:45:00|2019-02-27T23:59:59.999999999|2019-01-31T23:30:00.000000001|TypeError,TypeError|1|1'
}
