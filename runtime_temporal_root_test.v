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
	source := 'var i = Temporal.Now.instant(); var t = Temporal.Now.plainTimeISO(); var z = Temporal.Now.zonedDateTimeISO(); (i instanceof Temporal.Instant) + ":" + (t instanceof Temporal.PlainTime) + ":" + (z instanceof Temporal.ZonedDateTime) + ":" + Temporal.Now.timeZoneId();'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == 'true:true:true:UTC'
}
