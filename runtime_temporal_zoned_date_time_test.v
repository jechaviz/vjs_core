module veloscript_core

fn test_runtime_temporal_zoned_date_time_from_basic_and_extended_strings() {
	source := 'var values = ["1976-11-18T152330.1-08:00[-08:00]", "19761118T15:23:30.1-08:00[-08:00]", "+0019761118T152330.1-0800[-08:00]", "1976-11-18T15:23:30,12-08:00[-08:00]"]; values.map(function (value) { var z = Temporal.ZonedDateTime.from(value); return z.epochNanoseconds + ":" + z.timeZoneId + ":" + (z instanceof Temporal.ZonedDateTime); }).join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '217207410100000000:-08:00:true|217207410100000000:-08:00:true|217207410100000000:-08:00:true|217207410120000000:-08:00:true'
}

fn test_runtime_temporal_zoned_date_time_equals_date_only_annotation_case_insensitive() {
	source := 'var z = new Temporal.ZonedDateTime(0n, "UTC"); z.equals("1970-01-01[UtC]") + ":" + z.equals({ year: 1970, monthCode: "M01", day: 1, timeZone: "utC" });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_temporal_zoned_date_time_from_offset_limit_modes() {
	source := 'var valid = Temporal.ZonedDateTime.from("-271821-04-19T23:00-01:00[-01:00]", { offset: "use" }).epochNanoseconds; var ignored = Temporal.ZonedDateTime.from("1970-01-01T00:00-04:15[+01:00]", { offset: "ignore" }).epochNanoseconds; var constrained = Temporal.ZonedDateTime.from({ year: 2019, month: 1, day: 32, timeZone: "+01:00" }).day; var caught = []; for (var f of [function () { Temporal.ZonedDateTime.from("-271821-04-19T23:00-01:00[-01:00]", { offset: "reject" }); }, function () { Temporal.ZonedDateTime.from("2020-11-01T04:00[-08:00]", { disambiguation: "balance" }); }, function () { Temporal.ZonedDateTime.from({ year: 2019, month: 1, day: 32, timeZone: "+01:00" }, { overflow: "reject" }); }, function () { Temporal.ZonedDateTime.from({ year: 2000, month: -1, day: 1, timeZone: "UTC" }); }]) { try { f(); } catch (e) { caught.push(e.name); } } valid + ":" + ignored + ":" + constrained + ":" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-8640000000000000000000:-3600000000000:31:RangeError,RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_zoned_date_time_from_overflow_option_coercion() {
	source := 'var out = []; var actual = []; var overflow = { get valueOf() { actual.push("get overflow.valueOf"); return function () { actual.push("call overflow.valueOf"); return "constrain"; }; }, get toString() { actual.push("get overflow.toString"); return function () { actual.push("call overflow.toString"); return "constrain"; }; } }; [new Temporal.ZonedDateTime(1000000000987654321n, "UTC"), "2001-09-09T01:46:40.987654321+00:00[UTC]"].forEach((value) => { try { out.push(Temporal.ZonedDateTime.from(value, { overflow: overflow }).epochNanoseconds); } catch (e) { out.push(e.name + ":" + e.message); } }); var caught = []; for (var bad of [null, true, false, Symbol(), 2n, 2, {}]) { try { Temporal.ZonedDateTime.from("2001-09-09T01:46:40.987654321+00:00[UTC]", { overflow: bad }); } catch (e) { caught.push(e.name); } } try { Temporal.ZonedDateTime.from({ year: 2001, month: 9, day: 9, hour: 1, minute: 46, second: 40, timeZone: "UTC" }, { overflow: null }); } catch (e) { out.push(e.name); } out.join("|") + "::" + caught.join(",") + "::" + actual.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1000000000987654321|1000000000987654321|RangeError::RangeError,RangeError,RangeError,TypeError,RangeError,RangeError,RangeError::get overflow.toString,call overflow.toString,get overflow.toString,call overflow.toString'
}

fn test_runtime_temporal_zoned_date_time_from_overflow_helper_shape() {
	source := 'var out = []; function throws(expected, callback, label) { try { callback(); out.push("missing:" + label); } catch (e) { out.push(e.name === expected ? expected : e.name + ":" + label); } } function checkStringOptionWrongType(checkFunc, assertFunc) { throws("RangeError", () => checkFunc(null), "null"); throws("RangeError", () => checkFunc(true), "true"); throws("RangeError", () => checkFunc(false), "false"); throws("TypeError", () => checkFunc(Symbol()), "symbol"); throws("RangeError", () => checkFunc(2), "number"); throws("RangeError", () => checkFunc(2n), "bigint"); throws("RangeError", () => checkFunc({}), "plain object"); var actual = []; var observer = { get valueOf() { actual.push("get overflow.valueOf"); return function () { actual.push("call overflow.valueOf"); return "constrain"; }; }, get toString() { actual.push("get overflow.toString"); return function () { actual.push("call overflow.toString"); return "constrain"; }; } }; var result = checkFunc(observer); assertFunc(result); out.push(actual.join(",")); } [new Temporal.ZonedDateTime(1000000000987654321n, "UTC"), "2001-09-09T01:46:40.987654321+00:00[UTC]"].forEach((value) => checkStringOptionWrongType((overflow) => Temporal.ZonedDateTime.from(value, { overflow }), (result) => out.push(result.epochNanoseconds))); out.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError|RangeError|RangeError|TypeError|RangeError|RangeError|RangeError|1000000000987654321|get overflow.toString,call overflow.toString|RangeError|RangeError|RangeError|TypeError|RangeError|RangeError|RangeError|1000000000987654321|get overflow.toString,call overflow.toString'
}

fn test_runtime_temporal_zoned_date_time_from_overflow_test262_assert_shape() {
	source := 'var out = []; function assert(value) { if (!value) throw new Test262Error("assert"); } assert.throws = function () { throw new Test262Error("slow throws"); }; assert.sameValue = function () { throw new Test262Error("slow sameValue"); }; function toPrimitiveObserver(calls, primitiveValue, propertyName) { return { get valueOf() { calls.push("get " + propertyName + ".valueOf"); return function () { calls.push("call " + propertyName + ".valueOf"); return primitiveValue; }; }, get toString() { calls.push("get " + propertyName + ".toString"); return function () { calls.push("call " + propertyName + ".toString"); if (primitiveValue === undefined) return undefined; return primitiveValue.toString(); }; } }; } function checkStringOptionWrongType(propertyName, value, checkFunc, assertFunc) { assert.throws(RangeError, () => checkFunc(null), "null"); assert.throws(RangeError, () => checkFunc(true), "true"); assert.throws(RangeError, () => checkFunc(false), "false"); assert.throws(TypeError, () => checkFunc(Symbol()), "symbol"); assert.throws(RangeError, () => checkFunc(2), "number"); assert.throws(RangeError, () => checkFunc(2n), "bigint"); assert.throws(RangeError, () => checkFunc({}), "plain object"); var actual = []; var observer = toPrimitiveObserver(actual, value, propertyName); var result = checkFunc(observer); assertFunc(result, "object with toString"); out.push(actual.join(",")); } var validValues = [new Temporal.ZonedDateTime(1_000_000_000_987_654_321n, "UTC"), "2001-09-09T01:46:40.987654321+00:00[UTC]"]; validValues.forEach((value) => checkStringOptionWrongType("overflow", "constrain", (overflow) => Temporal.ZonedDateTime.from(value, { overflow }), (result, descr) => { assert.sameValue(result.epochNanoseconds, 1_000_000_000_987_654_321n, descr); out.push(descr); })); out.join("|");'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'object with toString|get overflow.toString,call overflow.toString|object with toString|get overflow.toString,call overflow.toString'
}

fn test_runtime_temporal_zoned_date_time_with_partial_fields_and_overflow() {
	source := 'function stamp(z) { var p = z.toPlainDateTime(); return [p.year, p.month, p.day, p.hour, p.minute, p.second, p.millisecond, p.microsecond, p.nanosecond].join("."); } var z = new Temporal.PlainDateTime(1976, 11, 18, 15, 23, 30, 123, 456, 789).toZonedDateTime("UTC"); var a = z.with({ month: 5, second: 15 }); var b = z.with({ monthCode: "M05" }); var c = z.with({ hour: 29, nanosecond: 9000 }, { overflow: "constrain" }); [stamp(a), stamp(b), stamp(c), Temporal.ZonedDateTime.prototype.with.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1976.5.18.15.23.15.123.456.789|1976.5.18.15.23.30.123.456.789|1976.11.18.23.23.30.123.456.999|1'
}

fn test_runtime_temporal_zoned_date_time_with_validation_and_offset_modes() {
	source := 'var z = new Temporal.ZonedDateTime(0n, "UTC"); var names = []; for (var f of [function () { z.with({}); }, function () { z.with({ month: 5, monthCode: "M06" }); }, function () { z.with({ timeZone: "UTC", day: 1 }); }, function () { z.with(z); }, function () { z.with({ day: -1 }, null); }, function () { z.with({ hour: 29 }, { overflow: "reject" }); }, function () { z.with({ offset: 0 }); }]) { try { f(); names.push("none"); } catch (e) { names.push(e.name); } } var shifted = z.with({ hour: 1, offset: "+01" }, { offset: "use" }).epochNanoseconds; names.join(",") + ":" + shifted;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,RangeError,TypeError,TypeError,RangeError,RangeError,TypeError:0'
}

fn test_runtime_temporal_zoned_date_time_plain_and_instant_conversions() {
	source := 'var z = Temporal.ZonedDateTime.from("2019-10-29T09:46:38.271986102Z[-07:00]"); var d = z.toPlainDate(); var t = z.toPlainTime(); var i = z.toInstant(); var n = new Temporal.ZonedDateTime(1001n, "-00:02").toPlainTime(); [i.epochNanoseconds, d.year, d.month, d.monthCode, d.day, t.hour, t.minute, t.second, t.millisecond, t.microsecond, t.nanosecond, n.hour, n.minute, n.second, n.millisecond, n.microsecond, n.nanosecond, Temporal.ZonedDateTime.prototype.toInstant.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1572342398271986102|2019|10|M10|29|2|46|38|271|986|102|23|58|0|0|1|1|0'
}

fn test_runtime_temporal_zoned_date_time_string_identity_methods() {
	source := 'var z = new Temporal.ZonedDateTime(30123400000n, "UTC"); var dateCal = z.withCalendar("1976-11-18T15:23:30.123456789").calendarId; var timeCal = z.withCalendar("15:23").calendarId; var locale = new Temporal.ZonedDateTime(0n, "-05:00").toLocaleString("en"); var s = z.toString({ fractionalSecondDigits: 2, timeZoneName: "critical", calendarName: "always" }); var n = z.toString({ offset: "never", timeZoneName: "never", smallestUnit: "minute" }); var caught = []; try { z.valueOf(); } catch (e) { caught.push(e.name); } try { z.withCalendar({}); } catch (e) { caught.push(e.name); } [z.toJSON(), dateCal, timeCal, locale, s, n, caught.join(","), Temporal.ZonedDateTime.prototype.withCalendar.length, Temporal.ZonedDateTime.prototype.toJSON.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1970-01-01T00:00:30.1234+00:00[UTC]|iso8601|iso8601|1969-12-31T19:00:00-05:00[-05:00]|1970-01-01T00:00:30.12+00:00[!UTC][u-ca=iso8601]|1970-01-01T00:00|TypeError,TypeError|1|0'
}

fn test_runtime_temporal_zoned_date_time_iso_calendar_accessors() {
	source := 'var z = Temporal.ZonedDateTime.from("2020-12-31T23:00+00:00[UTC]"); var from = Temporal.PlainDateTime.from("1997-02-23T05:30:13").toZonedDateTime("UTC").dayOfYear; [z.dayOfWeek, z.dayOfYear, z.daysInWeek, z.daysInMonth, z.daysInYear, z.monthsInYear, z.inLeapYear, z.weekOfYear, z.yearOfWeek, z.hoursInDay, from, String(z.era), String(z.eraYear)].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4|366|7|31|366|12|true|53|2020|24|54|undefined|undefined'
}
