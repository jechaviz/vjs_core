module veloscript_core

fn test_runtime_temporal_plain_date_time_rounds_clock_and_carries_date() {
	source := 'var dt = Temporal.PlainDateTime.from("1995-12-07T03:24:30.000003500"); var end = Temporal.PlainDateTime.from("1999-12-31T23:59:59.999999999"); var noon = Temporal.PlainDateTime.from("2020-01-01T12:00"); var caught = []; for (var action of [function () { dt.round(); }, function () { dt.round({}); }, function () { dt.round({ smallestUnit: "day", roundingIncrement: 2 }); }]) { try { action(); caught.push("none"); } catch (err) { caught.push(err.name); } } [dt.round({ smallestUnit: "hour" }).toString(), dt.round({ roundingIncrement: 30, smallestUnit: "minute" }).toString(), dt.round({ roundingIncrement: 30, smallestUnit: "minute", roundingMode: "floor" }).toString(), end.round({ smallestUnit: "second" }).toString(), noon.round("day").toString(), noon.round({ smallestUnit: "day", roundingMode: "halfEven" }).toString(), caught.join(","), Temporal.PlainDateTime.prototype.round.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '1995-12-07T03:00:00|1995-12-07T03:30:00|1995-12-07T03:00:00|2000-01-01T00:00:00|2020-01-02T00:00:00|2020-01-01T00:00:00|TypeError,RangeError,RangeError|1'
}
