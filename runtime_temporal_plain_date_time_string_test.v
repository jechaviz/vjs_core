module veloscript_core

fn test_runtime_temporal_plain_date_time_string_equals_and_valueof() {
	source := 'var dt = new Temporal.PlainDateTime(1976, 11, 18, 15, 23, 30, 123, 456, 789); var caught = []; for (var action of [function () { dt.valueOf(); }, function () { dt.toString(null); }, function () { Temporal.PlainDateTime.prototype.toJSON.call(Temporal.PlainTime.from("12:00")); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [dt.toString(), dt.toJSON(), dt.toLocaleString("en"), dt.equals("1976-11-18T15:23:30.123456789"), dt.equals("1976-11-18T15:23:30.123456788"), caught.join(","), Temporal.PlainDateTime.prototype.equals.length, Temporal.PlainDateTime.prototype.toString.length, Temporal.PlainDateTime.prototype.toJSON.length, Temporal.PlainDateTime.prototype.valueOf.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '1976-11-18T15:23:30.123456789|1976-11-18T15:23:30.123456789|1976-11-18T15:23:30.123456789|true|false|TypeError,TypeError,TypeError|1|0|0|0'
}
