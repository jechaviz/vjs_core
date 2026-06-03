module veloscript_core

fn test_runtime_temporal_plain_date_time_until_and_since_iso_day_time_units() {
	source := 'var start = Temporal.PlainDateTime.from("2019-01-31T23:30:00.000000001"); var later = Temporal.PlainDateTime.from("2019-02-02T01:00:00.000000006"); var u = start.until(later); var s = later.since(start); var h = start.until(later, { largestUnit: "hour", smallestUnit: "microsecond", roundingIncrement: 10, roundingMode: "halfExpand" }); var e = later.until(start, { largestUnit: "day" }); var caught = []; for (var action of [function () { start.until(later, null); }, function () { start.since(later, { largestUnit: "year" }); }, function () { start.until(later, { largestUnit: "hour", smallestUnit: "day" }); }]) { try { action(); caught.push("none"); } catch (err) { caught.push(err.name); } } [u.toString(), s.toString(), [h.hours, h.minutes, h.seconds, h.milliseconds, h.microseconds, h.nanoseconds].join(":"), e.toString(), caught.join(","), Temporal.PlainDateTime.prototype.until.length, Temporal.PlainDateTime.prototype.since.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'P1DT1H30M0.000000005S|P1DT1H30M0.000000005S|25:30:0:0:0:0|-P1DT1H30M0.000000005S|TypeError,RangeError,RangeError|1|1'
}
