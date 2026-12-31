module vjs_core

fn test_runtime_temporal_duration_constructor_basic_fields() {
	result := run('var d = new Temporal.Duration(5, 4, 3, 2, 1, 1, 2, 3, 4, -0); d.years + ":" + d.months + ":" + d.weeks + ":" + d.days + ":" + d.hours + ":" + d.minutes + ":" + d.seconds + ":" + d.milliseconds + ":" + d.microseconds + ":" + Object.is(d.nanoseconds, 0) + ":" + (d instanceof Temporal.Duration);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5:4:3:2:1:1:2:3:4:true:true'
}

fn test_runtime_temporal_duration_constructor_defaults_and_errors() {
	result := run('var a = new Temporal.Duration(1, undefined); var caught = []; try { new Temporal.Duration(1.1); } catch (e) { caught.push(e.name); } try { new Temporal.Duration(Symbol("x")); } catch (e) { caught.push(e.name); } a.years + ":" + a.months + ":" + a.nanoseconds + ":" + caught.join(",");',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:0:0:RangeError,TypeError'
}

fn test_runtime_temporal_duration_constructor_metadata() {
	result := run('var ld = Object.getOwnPropertyDescriptor(Temporal.Duration, "length"); var nd = Object.getOwnPropertyDescriptor(Temporal.Duration, "name"); var pd = Object.getOwnPropertyDescriptor(Temporal.Duration, "prototype"); var td = Object.getOwnPropertyDescriptor(Temporal, "Duration"); typeof Temporal.Duration + ":" + Temporal.Duration.name + ":" + Temporal.Duration.length + ":" + ld.writable + ":" + nd.writable + ":" + pd.writable + ":" + pd.configurable + ":" + td.enumerable + ":" + Object.prototype.toString.call(Temporal.Duration) + ":" + (Object.getPrototypeOf(Temporal.Duration) === Function.prototype);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:Duration:0:false:false:false:false:false:[object Function]:true'
}

fn test_runtime_temporal_duration_prototype_field_getters() {
	source := 'var d = new Temporal.Duration(1, 2, 3, 4, 5, 6, 7, 8, 9, 10); var getYears = Object.getOwnPropertyDescriptor(Temporal.Duration.prototype, "years").get; var getNs = Object.getOwnPropertyDescriptor(Temporal.Duration.prototype, "nanoseconds").get; var caught = ""; try { getYears.call({}); } catch (e) { caught = e.name; } [d.years, d.months, d.weeks, d.days, d.hours, d.minutes, d.seconds, d.milliseconds, d.microseconds, getNs.call(d), typeof getYears, caught].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:2:3:4:5:6:7:8:9:10:function:TypeError'
}

fn test_runtime_temporal_duration_blank_getter() {
	source := 'var getBlank = Object.getOwnPropertyDescriptor(Temporal.Duration.prototype, "blank").get; var nonzero = Temporal.Duration.from("P3DT1H"); var negative = Temporal.Duration.from("-PT2H20M30S"); var zero = Temporal.Duration.from("PT0S"); var bagZero = Temporal.Duration.from({ years: 0, months: 0, weeks: 0, days: 0, hours: 0, minutes: 0, seconds: 0, milliseconds: 0, microseconds: 0, nanoseconds: 0 }); var caught = ""; try { getBlank.call({}); } catch (e) { caught = e.name; } [nonzero.blank, negative.blank, zero.blank, bagZero.blank, new Temporal.Duration().blank, typeof getBlank, caught].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:true:true:true:function:TypeError'
}

fn test_runtime_temporal_duration_string_surface_methods() {
	source := 'var d = new Temporal.Duration(0, 0, 0, 1, 2, 3, 4, 5, 6, 7); var caught = []; for (var f of [() => d.valueOf(), () => d < d, () => Temporal.Duration.prototype.toJSON.call({})]) { try { f(); } catch (e) { caught.push(e.name); } } d.toJSON({ get smallestUnit() { throw new Error("options read"); } }) + ":" + d.toLocaleString("en") + ":" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'P1DT2H3M4.005006007S:P1DT2H3M4.005006007S:TypeError,TypeError,TypeError'
}

fn test_runtime_temporal_duration_direct_call_requires_new() {
	result := run('var caught = ""; try { Temporal.Duration(); } catch (e) { caught = e.name; } caught;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_temporal_duration_subclass_uses_new_target_prototype() {
	result := run('class CustomDuration extends Temporal.Duration {} var d = new CustomDuration(1, 1, 0, 1); d.years + ":" + d.months + ":" + d.days + ":" + (Object.getPrototypeOf(d) === CustomDuration.prototype) + ":" + (d instanceof CustomDuration) + ":" + (d instanceof Temporal.Duration);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1:1:true:true:true'
}

fn test_runtime_temporal_duration_subclass_super_constructor_delegates_to_temporal() {
	source := 'class CustomDuration extends Temporal.Duration { constructor(...args) { super(...args); } } var d = new CustomDuration(0, 0, 0, 4, 5, 6, 7, 987, 654, 321); var r = d.with({ nanoseconds: 1 }); (d instanceof CustomDuration) + ":" + (Object.getPrototypeOf(d) === CustomDuration.prototype) + ":" + (r instanceof CustomDuration) + ":" + r.days + ":" + r.nanoseconds;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:4:1'
}

fn test_runtime_temporal_duration_compare_and_from_static() {
	source := 'var zero = new Temporal.Duration(); var a = Temporal.Duration.from("PT12H"); var b = Temporal.Duration.from({hours: 12}); var bad = ""; try { Temporal.Duration.compare({hour: 12}, zero); } catch (e) { bad = e.name; } a.hours + ":" + b.hours + ":" + Temporal.Duration.compare(a, zero) + ":" + Temporal.Duration.compare(zero, b) + ":" + Temporal.Duration.compare({hours: 12, minute: 5}, {hours: 12, day: 5}) + ":" + bad;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '12:12:1:-1:0:TypeError'
}

fn test_runtime_temporal_duration_fractional_time_units() {
	source := 'var a = Temporal.Duration.from("PT1.03125H"); var b = Temporal.Duration.from("-PT24.567890123H"); var c = Temporal.Duration.from("PT0.000000011M"); var expected = new Temporal.Duration(0, 0, 0, 0, -24, -34, -4, -404, -442, -800); a.hours + ":" + a.minutes + ":" + a.seconds + ":" + a.milliseconds + ":" + b.hours + ":" + b.minutes + ":" + b.seconds + ":" + b.milliseconds + ":" + b.microseconds + ":" + b.nanoseconds + ":" + c.nanoseconds + ":" + Temporal.Duration.compare(b, expected);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1:52:500:-24:-34:-4:-404:-442:-800:660:0'
}

fn test_runtime_temporal_duration_fractional_time_units_do_not_emit_negative_zero() {
	source := 'var d = Temporal.Duration.from("-PT1.03125H"); d.hours + ":" + d.minutes + ":" + d.seconds + ":" + d.milliseconds + ":" + Object.is(d.microseconds, 0) + ":" + Object.is(d.nanoseconds, 0);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-1:-1:-52:-500:true:true'
}

fn test_runtime_temporal_duration_fractional_time_units_validate_decimal_position() {
	source := 'var ok = Temporal.Duration.from("-PT3,025M"); var caught = []; for (var text of ["P1Y1M1W1DT0.5H5S", "P1Y1M1W1DT1H0.5M0.5S", "PT2,H3M", "P2H", "P2S", "PT1Y"]) { try { Temporal.Duration.from(text); } catch (e) { caught.push(e.name); } } ok.minutes + ":" + ok.seconds + ":" + ok.milliseconds + ":" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-3:-1:-500:RangeError,RangeError,RangeError,RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_plain_date_from_and_relative_to() {
	source := 'var a = Temporal.PlainDate.from("2017-01-01"); var b = new Temporal.PlainDate(2016, 2, 29); var c = Temporal.PlainDate.from({ year: 2025, month: 8, day: 22 }); var caught = []; try { Temporal.PlainDate(); } catch (e) { caught.push(e.name); } try { new Temporal.PlainDate(2017, 2, 29); } catch (e) { caught.push(e.name); } var d1 = new Temporal.Duration(5, 5, 5, 5, 5, 5, 5, 5, 5, 5); var d2 = new Temporal.Duration(5, 5, 5, 5, 5, 4, 5, 5, 5, 5); a.year + ":" + a.month + ":" + a.day + ":" + b.day + ":" + c.month + ":" + typeof Temporal.PlainDate + ":" + Temporal.PlainDate.length + ":" + Object.prototype.toString.call(a) + ":" + (a instanceof Temporal.PlainDate) + ":" + Temporal.Duration.compare(d2, d1, { relativeTo: a }) + ":" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2017:1:1:29:8:function:3:[object Temporal.PlainDate]:true:-1:TypeError,RangeError'
}

fn test_runtime_object_destructuring_reads_temporal_native_static() {
	source := 'const { compare } = Temporal.Duration; compare(new Temporal.Duration(), new Temporal.Duration());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0'
}

fn test_runtime_temporal_zoned_date_time_constructor_for_relative_to() {
	source := 'var z = new Temporal.ZonedDateTime(1n, "UTC"); Object.prototype.toString.call(z) + ":" + (z instanceof Temporal.ZonedDateTime) + ":" + Temporal.Duration.compare(new Temporal.Duration(), new Temporal.Duration(), { relativeTo: z });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Temporal.ZonedDateTime]:true:0'
}

fn test_runtime_temporal_zoned_date_time_from_string() {
	source := 'var z = Temporal.ZonedDateTime.from("2012-01-01T12:00:00+00:00[UTC]"); Object.prototype.toString.call(z) + ":" + (z instanceof Temporal.ZonedDateTime) + ":" + Temporal.Duration.compare(new Temporal.Duration(0, 0, 0, 31), new Temporal.Duration(0, 1), { relativeTo: z });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Temporal.ZonedDateTime]:true:0'
}

fn test_runtime_temporal_duration_compare_calendar_relative_to() {
	source := 'var oneYear = new Temporal.Duration(1); var days365 = new Temporal.Duration(0, 0, 0, 365); var oneYearAndNs = new Temporal.Duration(1, 0, 0, 0, 0, 0, 0, 0, 0, 1); var oneMonth = new Temporal.Duration(0, 1); var days30 = new Temporal.Duration(0, 0, 0, 30); Temporal.Duration.compare(oneYear, oneYearAndNs, { relativeTo: new Temporal.PlainDate(2021, 12, 15) }) + ":" + Temporal.Duration.compare(oneYear, days365, { relativeTo: Temporal.PlainDate.from("2017-01-01") }) + ":" + Temporal.Duration.compare(oneYear, days365, { relativeTo: Temporal.PlainDate.from("2016-01-01") }) + ":" + Temporal.Duration.compare(oneMonth, days30, { relativeTo: Temporal.PlainDate.from("2018-02-01") }) + ":" + Temporal.Duration.compare(new Temporal.Duration(0, 0, 0, 1), new Temporal.Duration(0, 0, 0, 0, 24));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-1:0:1:-1:0'
}

fn test_runtime_temporal_calendar_carriers_do_not_require_calendar_getter() {
	source := 'var carriers = [new Temporal.PlainDateTime(2000, 5, 2, 12, 34, 56, 987, 654, 321, "iso8601"), new Temporal.PlainMonthDay(5, 2, "iso8601"), new Temporal.PlainYearMonth(2000, 5, "iso8601"), new Temporal.ZonedDateTime(1000000000000000000n, "UTC", "iso8601")]; var tags = []; for (var carrier of carriers) { Object.defineProperty(carrier, "calendar", { get() { throw new Error("calendar getter called"); } }); tags.push(Object.prototype.toString.call(carrier)); Temporal.Duration.compare(new Temporal.Duration(1), new Temporal.Duration(0, 12), { relativeTo: { year: 2000, month: 1, day: 1, calendar: carrier } }); } tags.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Temporal.PlainDateTime]|[object Temporal.PlainMonthDay]|[object Temporal.PlainYearMonth]|[object Temporal.ZonedDateTime]'
}

fn test_runtime_temporal_duration_compare_rejects_normalized_out_of_range() {
	source := 'var relativeTo = new Temporal.PlainDate(2000, 1, 1); var maxDays = Math.trunc((2 ** 53) / 86400); var instance = new Temporal.Duration(0, 0, 1, maxDays); var caught = []; for (var args of [[instance, new Temporal.Duration()], [new Temporal.Duration(), instance]]) { try { Temporal.Duration.compare(args[0], args[1], { relativeTo }); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError'
}

fn test_runtime_temporal_duration_compare_identical_calendar_units_need_no_relative_to() {
	source := 'var a = new Temporal.Duration(5, 5, 5, 5, 5, 5, 5, 5, 5, 5); var b = new Temporal.Duration(5, 5, 5, 5, 5, 5, 5, 5, 5, 5); var sameLengthDifferentSlots = new Temporal.Duration(5, 5, 5, 5, 4, 65, 5, 5, 5, 5); var caught = ""; try { Temporal.Duration.compare(a, sameLengthDifferentSlots); } catch (e) { caught = e.name; } Temporal.Duration.compare(a, b) + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:RangeError'
}

fn test_runtime_temporal_duration_compare_reads_proxy_options_relative_to_before_throw() {
	source := 'var actual = []; var options = new Proxy({ relativeTo: undefined }, { get(target, key, receiver) { actual.push("get " + String(key)); return Reflect.get(target, key, receiver); } }); var caught = ""; try { Temporal.Duration.compare(new Temporal.Duration(0, 0, 0, 1), new Temporal.Duration(1), options); } catch (e) { caught = e.name; } actual.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'get relativeTo:RangeError'
}

fn test_runtime_temporal_duration_compare_rejects_primitive_options_before_early_return() {
	source := 'var caught = []; for (var value of [null, true, "x", 1, 2n]) { try { Temporal.Duration.compare({ hours: 1 }, { hours: 1 }, value); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,TypeError,TypeError,TypeError,TypeError'
}

fn test_runtime_temporal_duration_compare_accepts_object_options_before_early_return() {
	source := 'Temporal.Duration.compare({ hours: 1 }, { minutes: 60 }, function () {}) + "," + Temporal.Duration.compare({ hours: 1 }, { minutes: 60 }, []);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0,0'
}

fn test_runtime_temporal_duration_compare_reads_relative_to_for_time_options() {
	source := 'var actual = []; var options = new Proxy({ relativeTo: undefined }, { get(target, key, receiver) { actual.push("get " + String(key)); return Reflect.get(target, key, receiver); } }); Temporal.Duration.compare({ days: 7 }, { days: 6 }, options) + ":" + actual.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:get relativeTo'
}

fn test_runtime_temporal_duration_compare_uses_plain_date_internal_slots() {
	source := 'var date = new Temporal.PlainDate(2026, 3, 6); for (var key of ["year", "month", "day"]) { Object.defineProperty(date, key, { get() { throw new Error("visible getter called"); } }); } Temporal.Duration.compare({ days: 7 }, { days: 6 }, { relativeTo: date });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1'
}

fn test_runtime_temporal_duration_compare_accepts_proxy_relative_to_bag() {
	source := 'var actual = []; var relativeTo = new Proxy({ year: 2026, month: 3, day: 6 }, { get(target, key, receiver) { actual.push("get " + String(key)); return Reflect.get(target, key, receiver); } }); Temporal.Duration.compare({ days: 7 }, { days: 6 }, { relativeTo }) + ":" + actual.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:get calendar,get day,get hour,get microsecond,get millisecond,get minute,get month,get monthCode,get nanosecond,get offset,get second,get timeZone,get year'
}

fn test_runtime_temporal_duration_compare_rejects_infinite_relative_to_fields() {
	source := 'var caught = []; var calls = []; function bagWith(prop, value) { var bag = { year: 2000, month: 5, day: 2, hour: 15, minute: 30, second: 45, millisecond: 987, microsecond: 654, nanosecond: 321 }; bag[prop] = value; return bag; } function observed(value, name) { return { get valueOf() { calls.push("get " + name + ".valueOf"); return function () { calls.push("call " + name + ".valueOf"); return value; }; } }; } for (var prop of ["year", "hour"]) { try { Temporal.Duration.compare(new Temporal.Duration(0, 0, 0, 1), new Temporal.Duration(0, 0, 0, 0, 24), { relativeTo: bagWith(prop, Infinity) }); } catch (e) { caught.push(prop + ":" + e.name); } } try { Temporal.Duration.compare(new Temporal.Duration(0, 0, 0, 1), new Temporal.Duration(0, 0, 0, 0, 24), { relativeTo: bagWith("hour", observed(-Infinity, "hour")) }); } catch (e) { caught.push("observed:" + e.name); } caught.join(",") + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'year:RangeError,hour:RangeError,observed:RangeError:get hour.valueOf,call hour.valueOf'
}

fn test_runtime_temporal_duration_compare_validates_relative_to_offset_string() {
	source := 'var caught = []; var d1 = new Temporal.Duration(0, 1, 0, 280); var d2 = new Temporal.Duration(0, 1, 0, 281); for (var offset of ["00:00", "+0", "-000:00", 1000, null, true, 1000n, "+00:0000"]) { try { Temporal.Duration.compare(d1, d2, { relativeTo: { year: 2021, month: 10, day: 28, offset: offset, timeZone: "UTC" } }); } catch (e) { caught.push(e.name); } } Temporal.Duration.compare(d1, d2, { relativeTo: { year: 2021, month: 10, day: 28, offset: "+00:00", timeZone: "UTC" } }); caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError,TypeError,TypeError,TypeError,TypeError,RangeError'
}

fn test_runtime_temporal_duration_compare_accepts_zero_subminute_relative_to_offsets() {
	source := 'var d1 = new Temporal.Duration(0, 0, 0, 31); var d2 = new Temporal.Duration(0, 1); var a = Temporal.Duration.compare(d1, d2, { relativeTo: "1970-01-01T00:00-00:45:00[-00:45]" }); var b = Temporal.Duration.compare(d1, d2, { relativeTo: { year: 1970, month: 1, day: 1, offset: "+00:45:00.000000000", timeZone: "+00:45" } }); var caught = []; for (var relativeTo of ["1970-01-01T00:00+00:44:30.123456789[+00:45]", "1970-01-01T00:00-00:44:59[-00:44:59]"]) { try { Temporal.Duration.compare(d1, d2, { relativeTo }); } catch (e) { caught.push(e.name); } } a + ":" + b + ":" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:0:RangeError,RangeError'
}

fn test_runtime_temporal_duration_compare_validates_relative_to_time_zone_strings() {
	source := 'var caught = []; function check(timeZone) { Temporal.Duration.compare(new Temporal.Duration(1), new Temporal.Duration(), { relativeTo: { year: 2000, month: 5, day: 2, timeZone: timeZone } }); } for (var timeZone of ["2021-08-19T17:30", "2021-08-19T17:30-07:00:01", "2021-08-19T17:30-07:00:00.0", "-000000-10-31T17:45Z", "2021-08-19T17:30:45.123456789+23:59[+23:59:60]"]) { try { check(timeZone); } catch (e) { caught.push(e.name); } } for (var valid of ["UTC", "+01:00", "2021-08-19T17:30Z", "2021-08-19T1730-0700", "2021-08-19T17:30[UTC]", "2016-12-31T23:59:60+00:00[UTC]"]) { check(valid); } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_compare_rejects_wrong_type_time_zone() {
	source := 'var caught = []; for (var timeZone of [null, true, "", 1, 19761118, 1n, Symbol(), {}, new Temporal.Duration()]) { try { Temporal.Duration.compare(new Temporal.Duration(1), new Temporal.Duration(), { relativeTo: { year: 2000, month: 5, day: 2, timeZone: timeZone } }); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,TypeError,RangeError,TypeError,TypeError,TypeError,TypeError,TypeError,TypeError'
}

fn test_runtime_temporal_duration_compare_accepts_string_relative_to() {
	source := 'Temporal.Duration.compare(new Temporal.Duration(0, 0, 0, 1), new Temporal.Duration(0, 0, 0, 0, 24), { relativeTo: "2019-11-03" });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0'
}

fn test_runtime_temporal_duration_compare_validates_relative_to_strings() {
	source := 'var caught = []; var duration = new Temporal.Duration(0, 0, 0, 31); for (var relativeTo of ["bad string", "15:30:45.123456", "iso8601", "UTC", "P1YT1H", "2019-11-01T00:00Z", "2025-01-01T00:00:00+00:0000"]) { try { Temporal.Duration.compare(duration, duration, { relativeTo: relativeTo }); } catch (e) { caught.push(e.name); } } var result = Temporal.Duration.compare(duration, new Temporal.Duration(0, 1), { relativeTo: "20200101" }); caught.join(",") + ":" + result;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError,RangeError,RangeError,RangeError,RangeError:0'
}

fn test_runtime_temporal_duration_compare_rejects_invalid_string_relative_to_before_equal_shortcut() {
	source := 'var caught = []; for (var relativeTo of ["2025-04-03T05:07.123", "2025-04-03T12.5"]) { try { Temporal.Duration.compare(new Temporal.Duration(1, 0, 0, 0, 24), new Temporal.Duration(1, 0, 0, 0, 24), { relativeTo }); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError'
}

fn test_runtime_temporal_duration_compare_validates_relative_to_string_limits() {
	source := 'var instance = new Temporal.Duration(0, 0, 0, 0, 0, 5); var blank = new Temporal.Duration(); var valid = ["-271821-04-20T00:00Z[UTC]", "+275760-09-13T00:00Z[UTC]", "+275760-09-13T01:00+01:00[+01:00]", "+275760-09-13T23:59+23:59[+23:59]", "-271821-04-19", "-271821-04-19T01:00", "+275760-09-13", "+275760-09-13T23:00"]; var invalid = ["-271821-04-19T23:00-01:00[-01:00]", "-271821-04-19T00:01-23:59[-23:59]", "-271821-04-19T23:59:59.999999999Z[UTC]", "-271821-04-19T23:00-00:59[-00:59]", "-271821-04-19T00:00:00-23:59[-23:59]", "+275760-09-13T00:00:00.000000001Z[UTC]", "+275760-09-13T01:00+00:59[+00:59]", "+275760-09-14T00:00+23:59[+23:59]", "-271821-04-18", "-271821-04-18T23:00", "+275760-09-14", "+275760-09-14T01:00"]; var ok = 0; for (var relativeTo of valid) { Temporal.Duration.compare(instance, blank, { relativeTo }); ok++; } var caught = []; for (var relativeTo of invalid) { try { Temporal.Duration.compare(instance, blank, { relativeTo }); } catch (e) { caught.push(e.name); } } ok + ":" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '8:RangeError,RangeError,RangeError,RangeError,RangeError,RangeError,RangeError,RangeError,RangeError,RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_compare_rejects_relative_to_added_time_overflow() {
	source := 'var relativeTo = new Temporal.PlainDate(2000, 1, 1); var duration1 = Temporal.Duration.from({ years: 1, seconds: 9007199254740991 }); var duration2 = Temporal.Duration.from({ years: 2 }); var caught = []; try { Temporal.Duration.compare(duration1, duration2, { relativeTo }); } catch (e) { caught.push(e.name); } try { Temporal.Duration.compare(duration2, duration1, { relativeTo }); } catch (e) { caught.push(e.name); } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError'
}

fn test_runtime_temporal_duration_compare_rejects_target_zoned_date_time_outside_limits() {
	source := 'var blank = new Temporal.Duration(); var oneDay = new Temporal.Duration(0, 0, 0, 1); var relativeTo = new Temporal.ZonedDateTime(864n * 10n**19n, "UTC"); var caught = []; try { Temporal.Duration.compare(oneDay, blank, { relativeTo }); } catch (e) { caught.push(e.name); } try { Temporal.Duration.compare(blank, oneDay, { relativeTo }); } catch (e) { caught.push(e.name); } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError'
}

fn test_runtime_temporal_duration_reads_proxy_property_bag_in_spec_order() {
	source := 'var actual = []; function observed(value, name) { return { get valueOf() { actual.push("get " + name + ".valueOf"); return function () { actual.push("call " + name + ".valueOf"); return value; }; } }; } var bag = new Proxy({ days: observed(7, "days"), hours: observed(1, "hours") }, { get(target, key, receiver) { actual.push("get " + String(key)); return Reflect.get(target, key, receiver); } }); var d = Temporal.Duration.from(bag); d.days + ":" + d.hours + ":" + actual.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '7:1:get days|get days.valueOf|call days.valueOf|get hours|get hours.valueOf|call hours.valueOf|get microseconds|get milliseconds|get minutes|get months|get nanoseconds|get seconds|get weeks|get years'
}

fn test_runtime_temporal_duration_range_and_total_seconds() {
	source := 'var caught = []; for (var f of [() => new Temporal.Duration(4294967296), () => new Temporal.Duration(1, -1), () => new Temporal.Duration(0, 0, 0, 0, 0, 0, 9007199254740992), () => Temporal.Duration.from({seconds: 9007199254740991, milliseconds: 1000})]) { try { f(); } catch (e) { caught.push(e.name); } } var max = new Temporal.Duration(0, 0, 0, 104249991374, 7, 36, 31, 999, 999, 999); caught.join(",") + ":" + max.total("seconds");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	// JavaScript writes numbers below 1e21 in full, never in exponent form
	assert result.value.display().starts_with('RangeError,RangeError,RangeError,RangeError:9007199254740992'), result.value.display()
}

fn test_runtime_temporal_duration_rejects_balanced_time_out_of_range() {
	source := 'var failures = []; function expectRange(label, fn) { try { fn(); failures.push(label + ":none"); } catch (e) { if (e.name !== "RangeError") failures.push(label + ":" + e.name); } } expectRange("days+", () => new Temporal.Duration(0, 0, 0, 104249991375)); expectRange("days-", () => new Temporal.Duration(0, 0, 0, -104249991375)); expectRange("hours+", () => new Temporal.Duration(0, 0, 0, 104249991374, 24)); expectRange("minutes+", () => new Temporal.Duration(0, 0, 0, 0, 2501999792983, 60)); expectRange("seconds-ms", () => new Temporal.Duration(0, 0, 0, 0, 0, 0, 9007199254740991, 1000)); expectRange("seconds-us", () => new Temporal.Duration(0, 0, 0, 0, 0, 0, 9007199254740991, 999, 1000)); expectRange("seconds-ns", () => new Temporal.Duration(0, 0, 0, 0, 0, 0, 9007199254740991, 999, 999, 1000)); failures.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == ''
}

fn test_runtime_temporal_duration_total_fixed_calendar_and_zoned_units() {
	source := 'var fixed = new Temporal.Duration(0, 0, 0, 5, 5, 5, 5, 5, 5, 5); var tiny = new Temporal.Duration(0, 0, 0, 0, 0, 0, 0, 2, 31); var plain = new Temporal.PlainDate(2020, 2, 1); var months = new Temporal.Duration(0, 0, 0, 40).total({ unit: "months", relativeTo: plain }).toPrecision(16); var zdt = new Temporal.ZonedDateTime(63072000000000000n, "UTC"); var zweeks = new Temporal.Duration(5, 5, 5, 5, 5, 5, 5, 5, 5, 5).total({ unit: "weeks", relativeTo: zdt }).toPrecision(16); [fixed.total("hours"), tiny.total({ unit: "seconds" }), months, zweeks].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '125.08472361250139:0.002031:1.354838709677419:288.3159804976935'
}

fn test_runtime_temporal_duration_total_calendar_fraction_uses_exact_decimal_ratio() {
	source := 'new Temporal.Duration(0, 0, 5, 5).total({ unit: "months", relativeTo: "1972-01-31" });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1.3548387096774193'
}

fn test_runtime_temporal_duration_total_validates_relative_to_datetime_edges() {
	source := 'var blank = new Temporal.Duration(); var five = new Temporal.Duration(0, 0, 0, 0, 0, 5); var caught = []; var early = blank.total({ unit: "minutes", relativeTo: "+275760-09-13T00:00Z[UTC]" }); blank.total({ unit: "days", relativeTo: "+275760-09-12T00:00:00+00:00[UTC]" }); try { blank.total({ unit: "days", relativeTo: "+275760-09-12T00:00:01+00:00[UTC]" }); } catch (e) { caught.push(e.name); } try { five.total({ unit: "minutes", relativeTo: "+275760-09-13T00:00Z[UTC]" }); } catch (e) { caught.push(e.name); } blank.total({ unit: "minutes", relativeTo: "-271821-04-19" }); try { five.total({ unit: "minutes", relativeTo: "-271821-04-19" }); } catch (e) { caught.push(e.name); } caught.join(",") + ":" + early;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError:0'
}

fn test_runtime_temporal_duration_total_rejects_relative_date_target_out_of_range() {
	source := 'var relativeTo = new Temporal.PlainDate(2000, 1, 1); var caught = []; function record(f) { try { f(); } catch (e) { caught.push(e.name); } } record(() => new Temporal.Duration(0, 0, 0, 500000000).total({ relativeTo, unit: "years" })); record(() => new Temporal.Duration(0, 0, 0, 500000000).total({ relativeTo, unit: "months" })); record(() => new Temporal.Duration(0, 0, 0, 500000000).total({ relativeTo, unit: "weeks" })); record(() => new Temporal.Duration(0, 0, 1, 104249991374).total({ relativeTo, unit: "days" })); caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_total_constrains_relative_to_leap_second() {
	source := 'var instance = new Temporal.Duration(1, 0, 0, 0, 24); var a = instance.total({ unit: "days", relativeTo: "2016-12-31T23:59:60" }); var b = instance.total({ unit: "days", relativeTo: "2016-12-31T23:59:60+00:00[UTC]" }); var c = instance.total({ unit: "days", relativeTo: { year: 2016, month: 12, day: 31, hour: 23, minute: 59, second: 60 } }); var d = instance.total({ unit: "days", relativeTo: { year: 2016, month: 12, day: 31, hour: 23, minute: 59, second: 60, timeZone: "UTC" } }); [a, b, c, d].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '366:366:366:366'
}

fn test_runtime_temporal_duration_total_rejects_normalized_time_target_out_of_range() {
	source := 'var relativeTo = new Temporal.PlainDate(2000, 1, 1); var duration = Temporal.Duration.from({ years: 1, seconds: 9007199254740991 }); var caught = ""; try { duration.total({ relativeTo, unit: "days" }); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError'
}

fn test_runtime_temporal_duration_total_rejects_calendar_unit_time_remainder_after_max_date() {
	source := 'var duration = new Temporal.Duration(0, 0, 0, 0, 0, 0, 0, 0, 0, 1); var relativeTo = new Temporal.PlainDate(275760, 9, 13); var caught = ""; try { duration.total({ relativeTo, unit: "years" }); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError'
}

fn test_runtime_temporal_duration_total_rejects_exact_zoned_time_target_out_of_range() {
	source := 'var duration = new Temporal.Duration(0, 0, 0, 0, 0, 0, 0, 0, 0, 1); var relativeTo = new Temporal.ZonedDateTime(864n * 10n**19n, "UTC"); var caught = ""; try { duration.total({ relativeTo, unit: "nanoseconds" }); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError'
}

fn test_runtime_temporal_duration_round_balances_time_units() {
	source := 'var negative = new Temporal.Duration(0, 0, 0, 0, -60).round({ largestUnit: "days" }); var sub = new Temporal.Duration(0, 0, 0, 0, 0, 0, 0, 999, 999999, 999999999).round({ largestUnit: "seconds" }); [negative.days, negative.hours, sub.seconds, sub.milliseconds, sub.microseconds, sub.nanoseconds].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-2:-12:2:998:998:999'
}

fn test_runtime_temporal_duration_round_smallest_unit_and_increment() {
	source := 'var d = Temporal.Duration.from({ days: 1, hours: 2, minutes: 3, seconds: 44, milliseconds: 500 }); var byMinute = d.round({ smallestUnit: "minutes" }); var byHours = d.round({ smallestUnit: "hours", roundingIncrement: 3, roundingMode: "ceil" }); var shorthand = d.round("seconds"); [byMinute.days, byMinute.hours, byMinute.minutes, byMinute.seconds, byHours.days, byHours.hours, shorthand.seconds, shorthand.milliseconds].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:2:4:0:1:3:45:0'
}

fn test_runtime_temporal_duration_round_calendar_relative_to() {
	source := 'var relativeTo = new Temporal.PlainDate(2017, 1, 1); var years = new Temporal.Duration(0, 11, 0, 396).round({ largestUnit: "years", relativeTo }); var week = new Temporal.Duration(0, 0, 0, 6, 20).round({ largestUnit: "weeks", smallestUnit: "days", relativeTo }); var neg = new Temporal.Duration(-5, -6, -7, -8, -40, -30, -20, -123, -987, -500).round({ smallestUnit: "hours", roundingMode: "ceil", relativeTo: new Temporal.PlainDate(2020, 12, 1) }); [years.years, years.months, years.days, week.weeks, week.days, week.hours, neg.years, neg.months, neg.days, neg.hours].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:0:0:1:0:0:-5:-7:-27:-16'
}

fn test_runtime_temporal_duration_round_rejects_calendar_week_increment_without_largest_unit() {
	source := 'var relativeTo = new Temporal.PlainDate(2024, 1, 1); var caught = ""; try { new Temporal.Duration(0, 1, 0, 1).round({ relativeTo, smallestUnit: "weeks", roundingIncrement: 99, roundingMode: "ceil" }); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError'
}

fn test_runtime_temporal_duration_round_zoned_remainder_half_even() {
	source := 'var duration = new Temporal.Duration(0, 0, 0, 3, 12); var common = { smallestUnit: "hours", roundingIncrement: 8, roundingMode: "halfEven" }; var plain = duration.round({ ...common, relativeTo: new Temporal.PlainDate(1970, 1, 1) }); var zoned = duration.round({ ...common, relativeTo: new Temporal.ZonedDateTime(0n, "UTC") }); [plain.days, plain.hours, zoned.days, zoned.hours].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:8:3:16'
}

fn test_runtime_temporal_duration_round_exact_calendar_larger_unit() {
	source := 'var relativeTo = new Temporal.PlainDate(2012, 1, 1); var month = new Temporal.Duration(0, 0, 0, 31).round({ smallestUnit: "weeks", largestUnit: "months", roundingMode: "ceil", relativeTo }); var negMonth = new Temporal.Duration(0, 0, 0, -31).round({ smallestUnit: "weeks", largestUnit: "months", roundingMode: "ceil", relativeTo }); var year = new Temporal.Duration(1).round({ smallestUnit: "months", largestUnit: "years", roundingMode: "floor", relativeTo }); [month.months, month.days, negMonth.months, negMonth.days, year.years, year.months].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:0:-1:0:1:0'
}

fn test_runtime_temporal_duration_round_rejects_increment_while_balancing_calendar_units() {
	source := 'var relativeTo = new Temporal.PlainDate(2024, 1, 1); var okMonths = Temporal.Duration.from({ months: 9 }).round({ relativeTo, smallestUnit: "months", roundingIncrement: 8, roundingMode: "ceil" }); var okWeeks = Temporal.Duration.from({ weeks: 7 }).round({ relativeTo, smallestUnit: "weeks", roundingIncrement: 6, roundingMode: "ceil" }); var okDays = Temporal.Duration.from({ days: 31 }).round({ relativeTo, smallestUnit: "days", roundingIncrement: 30, roundingMode: "ceil" }); var caught = []; for (var options of [{ largestUnit: "years", smallestUnit: "months", roundingIncrement: 8, relativeTo }, { largestUnit: "months", smallestUnit: "weeks", roundingIncrement: 6, relativeTo }, { largestUnit: "weeks", smallestUnit: "days", roundingIncrement: 30, relativeTo }]) { try { new Temporal.Duration(0, 9, 7, 31).round(options); } catch (e) { caught.push(e.name); } } [okMonths.months, okWeeks instanceof Temporal.Duration, okWeeks.weeks, okDays.days].join(":") + "|" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '16:true:12:60|RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_round_calendar_half_expand_default() {
	source := 'var d = new Temporal.Duration(5, 5, 5, 5, 5, 5, 5, 5, 5, 5); var relativeTo = new Temporal.PlainDate(2020, 1, 1); var pos = d.round({ smallestUnit: "years", relativeTo }); var neg = d.negated().round({ smallestUnit: "years", relativeTo }); [pos.years, pos.months, neg.years, neg.months].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '6:0:-6:0'
}

fn test_runtime_temporal_duration_round_calendar_week_smallest_with_relative_to() {
	source := 'var d = new Temporal.Duration(5, 5, 5, 5, 5, 5, 5, 5, 5, 5); var relativeTo = new Temporal.PlainDate(2000, 1, 1); var years = d.round({ largestUnit: "years", smallestUnit: "weeks", relativeTo }); var months = d.round({ largestUnit: "months", smallestUnit: "weeks", relativeTo }); var auto = new Temporal.Duration(5, 6, 7, 8, 40, 30, 20, 123, 987, 500).round({ smallestUnit: "weeks", roundingMode: "ceil", relativeTo: new Temporal.PlainDate(2020, 4, 1) }); [years.years, years.months, years.weeks, years.days, months.years, months.months, months.weeks, months.days, auto.years, auto.months, auto.weeks].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5:6:1:0:0:66:1:0:5:7:4'
}

fn test_runtime_temporal_duration_round_zoned_time_remainder_balances_date() {
	source := 'var d = new Temporal.Duration(5, 5, 5, 5, 5, 5, 5, 5, 5, 5); var relativeTo = new Temporal.ZonedDateTime(63072000_000_000_000n, "UTC"); var years = d.round({ largestUnit: "years", smallestUnit: "hours", relativeTo }); var hours = d.round({ largestUnit: "hours", smallestUnit: "hours", relativeTo }); var halfEven = new Temporal.Duration(0, 0, 0, 3, 12).round({ smallestUnit: "hours", roundingIncrement: 8, roundingMode: "halfEven", relativeTo: new Temporal.ZonedDateTime(0n, "UTC") }); [years.years, years.months, years.days, years.hours, hours.hours, halfEven.days, halfEven.hours].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5:6:10:5:48437:3:16'
}

fn test_runtime_temporal_duration_round_calendar_units_require_relative_to() {
	source := 'var d = new Temporal.Duration(0, 0, 0, 5, 5, 5, 5, 5, 5, 5); var caught = []; for (var options of ["years", "months", "weeks", { smallestUnit: "years" }, { smallestUnit: "months" }, { smallestUnit: "weeks" }]) { try { d.round(options); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError,RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_round_relative_to_string_limits() {
	source := 'var instance = new Temporal.Duration(0, 0, 0, 0, 0, 5); var blank = new Temporal.Duration(); var valid = blank.round({ largestUnit: "years", relativeTo: "+275760-09-12T23:59:60+00:00[UTC]" }).years; var caught = []; for (var relativeTo of ["+275760-09-13T00:00Z[UTC]", "-271821-04-19"]) { try { instance.round({ smallestUnit: "minutes", relativeTo }); } catch (e) { caught.push(e.name); } } for (var relativeTo of ["+275760-09-13T00:00:00.000000001Z[UTC]", "+275760-09-14"]) { try { blank.round({ smallestUnit: "minutes", relativeTo }); } catch (e) { caught.push(e.name); } } valid + "|" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0|RangeError,RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_round_rejects_next_zoned_day_out_of_range() {
	source := 'var instance = new Temporal.Duration(); var relativeTo = new Temporal.ZonedDateTime(86400_0000_0000_000_000_000n, "UTC"); var caught = ""; try { instance.round({ largestUnit: "days", smallestUnit: "minutes", relativeTo }); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError'
}

fn test_runtime_temporal_duration_round_reads_options_before_validation() {
	source := 'var actual = []; function observedString(value, name) { return { get toString() { actual.push("get " + name + ".toString"); return function () { actual.push("call " + name + ".toString"); return value; }; } }; } function observedNumber(value, name) { return { get valueOf() { actual.push("get " + name + ".valueOf"); return function () { actual.push("call " + name + ".valueOf"); return value; }; } }; } var options = {}; Object.defineProperties(options, { largestUnit: { get() { actual.push("get options.largestUnit"); return observedString("nanoseconds", "options.largestUnit"); } }, relativeTo: { get() { actual.push("get options.relativeTo"); return undefined; } }, roundingIncrement: { get() { actual.push("get options.roundingIncrement"); return observedNumber(1, "options.roundingIncrement"); } }, roundingMode: { get() { actual.push("get options.roundingMode"); return observedString("halfCeil", "options.roundingMode"); } }, smallestUnit: { get() { actual.push("get options.smallestUnit"); return observedString("years", "options.smallestUnit"); } } }); var caught = ""; try { new Temporal.Duration(1).round(options); } catch (e) { caught = e.name; } caught + ":" + actual.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:get options.largestUnit|get options.largestUnit.toString|call options.largestUnit.toString|get options.relativeTo|get options.roundingIncrement|get options.roundingIncrement.valueOf|call options.roundingIncrement.valueOf|get options.roundingMode|get options.roundingMode.toString|call options.roundingMode.toString|get options.smallestUnit|get options.smallestUnit.toString|call options.smallestUnit.toString'
}

fn test_runtime_temporal_duration_round_rejects_unrepresentable_normalized_component() {
	source := 'var caught = []; for (var d of [new Temporal.Duration(0, 0, 0, 0, 0, 0, Number.MAX_SAFE_INTEGER, 488), new Temporal.Duration(0, 0, 0, 0, 0, 0, Number.MAX_SAFE_INTEGER, 0, 475712), new Temporal.Duration(0, 0, 0, 0, 0, 0, Number.MAX_SAFE_INTEGER, 0, 0, 463129088)]) { try { d.round({ largestUnit: "nanoseconds", roundingIncrement: 1 }); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_round_allows_float64_precision_loss() {
	source := 'var d = new Temporal.Duration(0, 0, 0, 0, 0, 0, 0, 18014398509481, 981); var r = d.round({ largestUnit: "microseconds" }); var rr = r.round({ largestUnit: "seconds", smallestUnit: "microseconds", roundingMode: "halfTrunc", roundingIncrement: 8 }); [Object.is(r.microseconds, 18014398509481980), r.toString(), rr.seconds, rr.milliseconds, rr.microseconds].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true|PT18014398509.48198S|18014398509|481|976'
}

fn test_runtime_temporal_duration_round_rejects_relative_date_target_out_of_range() {
	source := 'var relativeTo = new Temporal.PlainDate(2000, 1, 1); var caught = []; for (var options of [{ relativeTo, smallestUnit: "years" }, { relativeTo, smallestUnit: "months" }, { relativeTo, smallestUnit: "weeks" }, { relativeTo, largestUnit: "days" }]) { var duration = options.largestUnit ? new Temporal.Duration(0, 0, 1, Math.trunc((2 ** 53) / 86400)) : new Temporal.Duration(0, 0, 0, 500000000); try { duration.round(options); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_with_merges_defined_fields() {
	source := 'var d = new Temporal.Duration(9, 8, 7, 6, 5, 4, 3, 2, 1, 0); var r = d.with({ minutes: 11, hours: 6, months: undefined }); r.years + ":" + r.months + ":" + r.weeks + ":" + r.days + ":" + r.hours + ":" + r.minutes + ":" + r.seconds + ":" + r.milliseconds + ":" + r.microseconds + ":" + r.nanoseconds;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9:8:7:6:6:11:3:2:1:0'
}

fn test_runtime_temporal_duration_with_requires_brand_and_updates_sign() {
	source := 'var with_ = Temporal.Duration.prototype.with; var caught = []; try { with_.call({}, { years: 1 }); } catch (e) { caught.push(e.name); } try { new Temporal.Duration(1).with({ months: -1 }); } catch (e) { caught.push(e.name); } var d = Temporal.Duration.from({ years: 5, days: 1 }); var d2 = d.with({ years: -1, days: 0, minutes: -1 }); caught.join(",") + ":" + d.sign + ":" + d2.sign + ":" + d2.years + ":" + d2.days + ":" + d2.minutes;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,RangeError:1:-1:-1:0:-1'
}

fn test_runtime_temporal_duration_abs_and_negated_create_base_duration() {
	source := 'class CustomDuration extends Temporal.Duration {} var d = new CustomDuration(0, 0, 0, -4, -5, -6, -7, -987, -654, -321); var a = d.abs(); var n = a.negated(); [a.days, a.hours, a.minutes, a.seconds, a.milliseconds, a.microseconds, a.nanoseconds, a instanceof CustomDuration, n.days, n.hours, n.minutes, n.seconds, n.milliseconds, n.microseconds, n.nanoseconds, n instanceof CustomDuration].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4:5:6:7:987:654:321:false:-4:-5:-6:-7:-987:-654:-321:false'
}

fn test_runtime_temporal_duration_abs_and_negated_require_brand() {
	source := 'var caught = []; for (var method of [Temporal.Duration.prototype.abs, Temporal.Duration.prototype.negated]) { try { method.call({}); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,TypeError'
}

fn test_runtime_temporal_duration_add_and_subtract_time_units() {
	source := 'var a = Temporal.Duration.from({ days: 1, minutes: 5 }).add({ days: 2, minutes: 5 }); var b = Temporal.Duration.from("P1DT12H5M30S").add({ hours: -12, seconds: -30 }); var c = Temporal.Duration.from({ days: 3, hours: 1, minutes: 10 }).subtract({ minutes: 15 }); [a.days, a.minutes, b.days, b.minutes, c.days, c.hours, c.minutes].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:10:1:5:3:0:55'
}

fn test_runtime_temporal_duration_add_and_subtract_reject_calendar_units() {
	source := 'var d = new Temporal.Duration(0, 0, 0, 1); var caught = []; for (var f of [() => new Temporal.Duration(1).add(d), () => d.add({ years: 1 }), () => d.subtract("P1W")]) { try { f(); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_duration_to_string_balances_subseconds() {
	source := 'var a = Temporal.Duration.from({ milliseconds: 3500 }).toString(); var b = new Temporal.Duration(0, 0, 0, 0, 0, 0, 0, 999, 999999, 999999999).toString(); var c = new Temporal.Duration(-1, -1, -1, -1, -1, -1, -1, -1, -1, -1).toString(); [a, b, c].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'PT3.5S|PT2.998998999S|-P1Y1M1W1DT1H1M1.001001001S'
}

fn test_runtime_temporal_duration_to_string_preserves_large_integer_precision() {
	source := 'var d = Temporal.Duration.from({ milliseconds: 4503599627370497_000, microseconds: 4503599627370495_000000 }); d.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'PT9007199254740991.975424S'
}

fn test_runtime_temporal_duration_to_string_precision_options() {
	source := 'var zero = new Temporal.Duration(); var years = new Temporal.Duration(3); var sub = new Temporal.Duration(1, 2, 3, 4, 5, 6, 7, 987, 650); [zero.toString({ fractionalSecondDigits: 2 }), zero.toString({ smallestUnit: "microseconds" }), years.toString({ fractionalSecondDigits: 0 }), sub.toString({ fractionalSecondDigits: 6 }), sub.toString({ smallestUnit: "millisecond", fractionalSecondDigits: 9 })].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'PT0.00S|PT0.000000S|P3YT0S|P1Y2M3W4DT5H6M7.987650S|P1Y2M3W4DT5H6M7.987S'
}

fn test_runtime_temporal_duration_to_string_rounds_and_balances_time() {
	source := 'var d = new Temporal.Duration(1, 11, 0, 30, 23, 59, 59, 999, 999, 999); var h = new Temporal.Duration(0, 0, 0, 0, 1, 59, 59, 900); var s = new Temporal.Duration(0, 0, 0, 0, 0, 0, 59, 900); [d.toString({ fractionalSecondDigits: 8, roundingMode: "expand" }), h.toString({ fractionalSecondDigits: 0, roundingMode: "expand" }), s.toString({ fractionalSecondDigits: 0, roundingMode: "expand" })].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'P1Y11M31DT0.00000000S|PT2H0S|PT60S'
}

fn test_runtime_temporal_duration_to_string_rejects_bad_options() {
	source := 'var d = new Temporal.Duration(0, 0, 0, 0, 1); var caught = []; for (var f of [() => d.toString(null), () => d.toString({ fractionalSecondDigits: 10 }), () => d.toString({ fractionalSecondDigits: Symbol() }), () => d.toString({ roundingMode: "halfexpand" }), () => d.toString({ smallestUnit: "hour" })]) { try { f(); } catch (e) { caught.push(e.name); } } caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,RangeError,TypeError,RangeError,RangeError'
}
