module veloscript_core

fn test_runtime_temporal_plain_date_time_with_plain_time() {
	source := 'var dt = Temporal.PlainDateTime.from("2015-12-07T03:24:30.000003500"); var time = Temporal.PlainTime.from("11:22"); var caught = []; for (var action of [function () { dt.withPlainTime(null); }, function () { Temporal.PlainDateTime.prototype.withPlainTime.call(new Temporal.PlainMonthDay(5, 2), "12:00"); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [dt.withPlainTime().toString(), dt.withPlainTime({ hour: 10 }).toString(), dt.withPlainTime(time).toString(), dt.withPlainTime("12:34").toString(), dt.toString(), caught.join(","), Temporal.PlainDateTime.prototype.withPlainTime.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '2015-12-07T00:00:00|2015-12-07T10:00:00|2015-12-07T11:22:00|2015-12-07T12:34:00|2015-12-07T03:24:30.0000035|TypeError,TypeError|0'
}
