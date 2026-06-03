module veloscript_core

fn test_runtime_temporal_root_exposes_spec_surface_and_tag() {
	source := 'var names = Object.getOwnPropertyNames(Temporal); var d = Object.getOwnPropertyDescriptor(Temporal, Symbol.toStringTag); names.includes("Instant") + ":" + names.includes("PlainTime") + ":" + names.includes("Now") + ":" + d.value + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + String(Temporal);'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:true:true:Temporal:false:false:true:[object Temporal]'
}

fn test_runtime_temporal_instant_basic_constructor_and_getters() {
	source := 'var i = new Temporal.Instant(-217175010123456789n); (i instanceof Temporal.Instant) + ":" + i.epochMilliseconds + ":" + String(i.epochNanoseconds);'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:-217175010124:-217175010123456789'
}

fn test_runtime_temporal_instant_compare_accepts_instances_and_strings() {
	source := 'var epoch = new Temporal.Instant(0n); var before = new Temporal.Instant(-3600000000000n); var zdt = new Temporal.ZonedDateTime(2n, "UTC"); Temporal.Instant.compare("1970-01-01T00:00Z", epoch) + ":" + Temporal.Instant.compare("1970-01-01T00:00+01:00", before) + ":" + Temporal.Instant.compare(zdt, epoch) + ":" + Temporal.Instant.from("+0019700101T00:00Z").epochNanoseconds;'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '0:0:1:0'
}

fn test_runtime_temporal_instant_compare_uses_object_to_string() {
	source := 'var epoch = new Temporal.Instant(0n); var arg = { toString() { return "1970-01-01T00:00Z[Etc/Ignored][u-ca=hebrew]"; } }; var bad = 0; try { Temporal.Instant.compare({}, epoch); } catch (e) { bad = e instanceof RangeError ? 1 : 0; } try { Temporal.Instant.from("2021-08-19T17:30-07:00:00[-07:00:00]"); } catch (e) { bad += e instanceof RangeError ? 1 : 0; } Temporal.Instant.compare(arg, epoch) + ":" + bad;'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '0:2'
}

fn test_runtime_temporal_instant_epoch_factories() {
	source := 'var a = Temporal.Instant.fromEpochMilliseconds(10); var b = Temporal.Instant.fromEpochNanoseconds(10000000n); a.epochNanoseconds + ":" + b.epochNanoseconds + ":" + a.equals(b);'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '10000000:10000000:true'
}

fn test_runtime_temporal_instant_add_and_subtract_duration_time_units() {
	source := 'var i = new Temporal.Instant(50000n); var a = i.add(new Temporal.Duration(0, 0, 0, 0, 0, 5, 4, 3, 2, 1)); var b = a.subtract({ minutes: 5, seconds: 4, milliseconds: 3, microseconds: 2, nanoseconds: 1 }); var caught = ""; try { i.add({ days: 1 }); } catch (e) { caught = e.name; } a.epochNanoseconds + ":" + b.epochNanoseconds + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '304003052001:50000:RangeError'
}

fn test_runtime_temporal_instant_methods_accept_subclass_receiver_but_return_intrinsic() {
	source := 'class SubInstant extends Temporal.Instant {}; var sub = new SubInstant(10n); var result = sub.add({ nanoseconds: 5 }); (sub instanceof SubInstant) + ":" + result.epochNanoseconds + ":" + (result instanceof Temporal.Instant) + ":" + (result instanceof SubInstant);'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:15:true:false'
}

fn test_runtime_temporal_instant_round_modes_and_increments() {
	source := 'var p = new Temporal.Instant(217175010123987500n); var n = new Temporal.Instant(-65261246399500000000n); var a = p.round({ smallestUnit: "microseconds", roundingMode: "halfEven" }); var b = p.round({ smallestUnit: "minute", roundingIncrement: 15 }); var c = n.round({ smallestUnit: "second", roundingMode: "trunc" }); var caught = ""; try { p.round({ smallestUnit: "hour", roundingIncrement: 25, roundingMode: "expand" }); } catch (e) { caught = e.name; } a.epochNanoseconds + ":" + b.epochNanoseconds + ":" + c.epochNanoseconds + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '217175010123988000:217175400000000000:-65261246400000000000:RangeError'
}

fn test_runtime_temporal_instant_since_until_return_balanced_duration() {
	source := 'var a = new Temporal.Instant(1234567890123456789n); var b = new Temporal.Instant(2345678901234567890n); var d = b.since(a, { largestUnit: "hours", smallestUnit: "microseconds", roundingIncrement: 10, roundingMode: "halfExpand" }); var u = a.until(b); var caught = ""; try { b.since(a, { largestUnit: "minutes", smallestUnit: "hours" }); } catch (e) { caught = e.name; } [d.hours, d.minutes, d.seconds, d.milliseconds, d.microseconds, d.nanoseconds, u.seconds, u.milliseconds, u.microseconds, u.nanoseconds, caught].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '308641:56:51:111:110:0:1111111011:111:111:101:RangeError'
}

fn test_runtime_temporal_instant_stringification_and_valueof() {
	source := 'var a = new Temporal.Instant(217175010123456789n).toString(); var b = new Temporal.Instant(-13849764999999999n).toJSON(); var c = new Temporal.Instant(0n).toString({ timeZone: "-05:00" }); var d = new Temporal.Instant(946684799999999999n).toString({ fractionalSecondDigits: 8, roundingMode: "ceil" }); var caught = ""; try { new Temporal.Instant(1n).valueOf(); } catch (e) { caught = e.name; } [a, b, c, d, caught].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '1976-11-18T14:23:30.123456789Z|1969-07-24T16:50:35.000000001Z|1969-12-31T19:00:00-05:00|2000-01-01T00:00:00.00000000Z|TypeError'
}

fn test_runtime_temporal_instant_to_zoned_date_time_iso() {
	source := 'var inst = new Temporal.Instant(1000000000000000000n); var a = inst.toZonedDateTimeISO("uTc"); var b = inst.toZonedDateTimeISO("2021-08-19T17:30-07:00[+01:46]"); var caught = ""; try { inst.toZonedDateTimeISO(); } catch (e) { caught = e.name; } [a.epochNanoseconds, a.timeZoneId, a.calendarId, b.timeZoneId, caught].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '1000000000000000000|UTC|iso8601|+01:46|TypeError'
}

fn test_runtime_temporal_zoned_date_time_constructor_converts_arguments() {
	source := 'var a = new Temporal.ZonedDateTime(false, "uTc", "iSo8601"); var b = new Temporal.ZonedDateTime(true, "+01"); var caught = []; try { new Temporal.ZonedDateTime(8640000000000000000001n, "+00"); } catch (e) { caught.push(e.name); } try { new Temporal.ZonedDateTime(0n, "1997-12-04T12:34[+01:00]"); } catch (e) { caught.push(e.name); } try { new Temporal.ZonedDateTime(0n, "UTC", "notacal"); } catch (e) { caught.push(e.name); } [a.epochNanoseconds, a.timeZoneId, a.calendarId, b.epochNanoseconds, b.timeZoneId, caught.join(",")].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '0|UTC|iso8601|1|+01:00|RangeError,RangeError,RangeError'
}

fn test_runtime_temporal_zoned_date_time_compare_exact_time() {
	source := 'var a = new Temporal.ZonedDateTime(217175010123456789n, "+01:00"); var b = new Temporal.ZonedDateTime(1572342398271986102n, "+01:00"); var c = new Temporal.ZonedDateTime(946711800000000000n, "-08:00"); var d = new Temporal.ZonedDateTime(946704600000000000n, "-04:00"); var bag = { year: 1976, monthCode: "M11", day: 18, hour: 15, minute: 23, second: 30, millisecond: 123, microsecond: 456, nanosecond: 789, offset: "+01:00", timeZone: "+01:00", calendar: "2016-12-31T23:59:60+00:00[UTC]" }; var caught = ""; try { Temporal.ZonedDateTime.compare({ year: 2021, month: 10, day: 28, offset: "-07:00", timeZone: "+01:00" }, a); } catch (e) { caught = e.name; } [Temporal.ZonedDateTime.compare(a, b), Temporal.ZonedDateTime.compare(bag, a), Temporal.ZonedDateTime.compare(a, "2019-10-29T10:46:38.271986102+01:00[+01:00]"), caught, Temporal.ZonedDateTime.compare(c, d), Temporal.PlainDateTime.compare(c.toPlainDateTime(), d.toPlainDateTime()), Temporal.ZonedDateTime.compare(a, a.withTimeZone("+05:30"))].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '-1|0|-1|RangeError|1|-1|0'
}

fn test_runtime_temporal_plain_time_basic_constructor_and_getters() {
	source := 'var t = new Temporal.PlainTime(15, 23, 30, 123, 456, 789); (t instanceof Temporal.PlainTime) + ":" + t.hour + ":" + t.minute + ":" + t.second + ":" + t.millisecond + ":" + t.microsecond + ":" + t.nanosecond;'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:15:23:30:123:456:789'
}

fn test_runtime_temporal_plain_time_from_and_compare_static_values() {
	source := 'var a = Temporal.PlainTime.from("15:23:30.123456789"); var b = Temporal.PlainTime.from("152330.123456789+00:00"); var c = Temporal.PlainTime.from({ hour: 25, minute: 70, second: -1 }, { overflow: "constrain" }); var d = Temporal.PlainTime.from("1976-11-18T15:23:30.123456789+01:00[u-ca=iso8601]"); [a.hour, a.minute, a.second, a.millisecond, a.microsecond, a.nanosecond, Temporal.PlainTime.compare(a, "15:23:31"), Temporal.PlainTime.compare(a, b), c.hour, c.minute, c.second, Temporal.PlainTime.compare(d, a)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '15:23:30:123:456:789:-1:0:23:59:0:0'
}

fn test_runtime_temporal_plain_time_static_metadata_and_rejections() {
	source := 'var names = Object.getOwnPropertyNames(Temporal.PlainTime); var caught = []; for (var f of [function () { Temporal.PlainTime.from({ hour: 25 }, { overflow: "reject" }); }, function () { Temporal.PlainTime.from("15:99"); }, function () { Temporal.PlainTime.from("15:23Z"); }, function () { Temporal.PlainTime.from({ calendar: "notacal" }); }, function () { Temporal.PlainTime.from("15:23", null); }]) { try { f(); caught.push("none"); } catch (e) { caught.push(e.name); } } names.includes("from") + ":" + names.includes("compare") + ":" + Temporal.PlainTime.from.length + ":" + Temporal.PlainTime.compare.length + ":" + caught.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:true:1:2:RangeError,RangeError,RangeError,RangeError,TypeError'
}

fn test_runtime_temporal_plain_time_prototype_string_equals_and_valueof() {
	source := 'var t = new Temporal.PlainTime(13, 37); var f = new Temporal.PlainTime(15, 23, 30, 123, 456, 789); var caught = []; for (var action of [function () { t.valueOf(); }, function () { t.toString(null); }, function () { Temporal.PlainTime.prototype.toJSON.call({}); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [t.toString(), f.toJSON(), f.toLocaleString("en"), t.equals("13:37:00"), f.equals({ hour: 15, minute: 23, second: 30, millisecond: 123, microsecond: 456, nanosecond: 789 }), caught.join(","), Temporal.PlainTime.prototype.equals.length, Temporal.PlainTime.prototype.toString.length, Temporal.PlainTime.prototype.toJSON.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '13:37:00|15:23:30.123456789|15:23:30.123456789|true|true|TypeError,TypeError,TypeError|1|0|0'
}

fn test_runtime_temporal_plain_time_with_merges_fields_and_overflow() {
	source := 'var t = new Temporal.PlainTime(15, 23, 30, 123, 456, 789); var a = t.with({ minute: 10, nanosecond: 999 }); var b = t.with({ hour: 25, minute: -1 }, { overflow: "constrain" }); var caught = []; for (var action of [function () { t.with({}); }, function () { t.with(t); }, function () { t.with({ hour: 25 }, { overflow: "reject" }); }, function () { t.with({ hour: 1 }, null); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [a.toString(), b.toString(), t.toString(), caught.join(","), Temporal.PlainTime.prototype.with.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '15:10:30.123456999|23:00:30.123456789|15:23:30.123456789|TypeError,TypeError,RangeError,TypeError|1'
}

fn test_runtime_temporal_plain_time_add_and_subtract_wrap_clock_time() {
	source := 'var t = Temporal.PlainTime.from("23:50:00.999999999"); var a = t.add({ minutes: 15, nanoseconds: 2 }); var b = a.subtract("PT1H30M0.000000002S"); var c = t.add(new Temporal.Duration(0, 0, 0, 5)); var caught = []; for (var action of [function () { t.add({}); }, function () { t.subtract(Symbol()); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [a.toString(), b.toString(), c.toString(), t.toString(), caught.join(","), Temporal.PlainTime.prototype.add.length, Temporal.PlainTime.prototype.subtract.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '00:05:01.000000001|22:35:00.999999999|23:50:00.999999999|23:50:00.999999999|TypeError,TypeError|1|1'
}

fn test_runtime_temporal_plain_time_until_and_since_return_duration() {
	source := 'var t = Temporal.PlainTime.from("20:13:20.971398099"); var later = Temporal.PlainTime.from("22:39:09.068346205"); var earlier = Temporal.PlainTime.from("19:39:09.068346205"); var u = t.until(later); var s = t.since(later); var e = t.until(earlier); var r = t.until(later, { smallestUnit: "second" }); var m = t.until(later, { largestUnit: "minute", smallestUnit: "microsecond", roundingIncrement: 10, roundingMode: "halfExpand" }); var caught = []; for (var action of [function () { t.until(later, null); }, function () { t.since(later, { largestUnit: "minute", smallestUnit: "hour" }); }, function () { t.until(later, { largestUnit: "day" }); }]) { try { action(); caught.push("none"); } catch (err) { caught.push(err.name); } } [u.toString(), s.toString(), e.toString(), r.toString(), [m.minutes, m.seconds, m.milliseconds, m.microseconds, m.nanoseconds].join(":"), caught.join(","), Temporal.PlainTime.prototype.until.length, Temporal.PlainTime.prototype.since.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'PT2H25M48.096948106S|-PT2H25M48.096948106S|-PT34M11.903051894S|PT2H25M48S|145:48:96:950:0|TypeError,RangeError,RangeError|1|1'
}

fn test_runtime_temporal_plain_time_round_units_and_increments() {
	source := 'var t = Temporal.PlainTime.from("19:39:09.068346205"); var wrap = Temporal.PlainTime.from("23:30"); var caught = []; for (var action of [function () { t.round(); }, function () { t.round({}); }, function () { t.round({ smallestUnit: "day" }); }, function () { t.round({ smallestUnit: "minute", roundingIncrement: 60 }); }, function () { t.round(null); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [t.round({ smallestUnit: "hour" }).toString(), t.round({ smallestUnit: "minute", roundingIncrement: 30 }).toString(), t.round({ smallestUnit: "minute", roundingIncrement: 30, roundingMode: "ceil" }).toString(), t.round("second").toString(), t.round({ smallestUnit: "microsecond" }).toString(), wrap.round({ smallestUnit: "hour" }).toString(), caught.join(","), Temporal.PlainTime.prototype.round.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '20:00:00|19:30:00|20:00:00|19:39:09|19:39:09.068346|00:00:00|TypeError,RangeError,RangeError,RangeError,TypeError|1'
}

fn test_runtime_temporal_now_returns_temporal_objects() {
	source := 'var i = Temporal.Now.instant(); var d = Temporal.Now.plainDateISO(); var dt = Temporal.Now.plainDateTimeISO(); var t = Temporal.Now.plainTimeISO(); var z = Temporal.Now.zonedDateTimeISO(); (i instanceof Temporal.Instant) + ":" + d.calendarId + ":" + dt.calendarId + ":" + (t instanceof Temporal.PlainTime) + ":" + (z instanceof Temporal.ZonedDateTime) + ":" + z.calendarId + ":" + z.timeZoneId + ":" + Temporal.Now.timeZoneId();'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:iso8601:iso8601:true:true:iso8601:UTC:UTC'
}

fn test_runtime_temporal_now_validates_time_zone_strings() {
	source := 'var ok = 0; Temporal.Now.plainDateISO("UTC"); Temporal.Now.zonedDateTimeISO("UtC"); Temporal.Now.plainDateISO("2021-08-19T17:30Z[UTC]"); try { Temporal.Now.plainDateISO("2021-08-19T17:30"); } catch (e) { ok += e instanceof RangeError ? 1 : 0; } try { Temporal.Now.plainDateISO(1); } catch (e) { ok += e instanceof TypeError ? 1 : 0; } ok;'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '2'
}

fn test_runtime_temporal_now_canonicalizes_zoned_time_zone_id() {
	source := 'var z1 = Temporal.Now.zonedDateTimeISO("2021-08-19T17:30-07:00"); var z2 = Temporal.Now.zonedDateTimeISO("2021-08-19T17:30-0700"); var z3 = Temporal.Now.zonedDateTimeISO("2021-08-19T17:30Z[UTC]"); z1.timeZoneId + ":" + z2.timeZoneId + ":" + z3.timeZoneId;'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '-07:00:-07:00:UTC'
}
