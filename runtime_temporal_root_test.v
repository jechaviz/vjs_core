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

fn test_runtime_temporal_plain_time_basic_constructor_and_getters() {
	source := 'var t = new Temporal.PlainTime(15, 23, 30, 123, 456, 789); (t instanceof Temporal.PlainTime) + ":" + t.hour + ":" + t.minute + ":" + t.second + ":" + t.millisecond + ":" + t.microsecond + ":" + t.nanosecond;'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:15:23:30:123:456:789'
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
