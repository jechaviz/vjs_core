module veloscript_core

fn test_runtime_date_constructor_inherits_has_own_property_for_static_surface() {
	source := '[
		Date.hasOwnProperty("prototype"),
		Date.hasOwnProperty("parse"),
		Date.hasOwnProperty("UTC"),
		Date.hasOwnProperty("length"),
		Date.hasOwnProperty("name"),
		Object.getOwnPropertyDescriptor(Date, "prototype").writable,
		Object.getOwnPropertyDescriptor(Date, "length").value,
		typeof Date.hasOwnProperty,
	].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:true:false:7:function'
}

fn test_runtime_date_utc_uses_canonical_precision_for_large_finite_parts() {
	source := 'Date.UTC(1970, 0, 1, 80063993375, 29, 1, -288230376151711740) + ":" + Date.UTC(1970, 0, 213503982336, 0, 0, 0, -18446744073709552000);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '29312:34447360'
}

fn test_runtime_date_to_primitive_is_generic_ordinary_to_primitive() {
	source := 'var log = []; var stringFirst = { get valueOf() { log.push("get valueOf"); }, toString: function() { log.push("toString"); return "s"; } }; var numberFirst = { valueOf: function() { log.push("valueOf"); return 7; }, get toString() { log.push("get toString"); } }; var defaultObject = { valueOf: null, toString: function() { log.push("default"); return "f"; } }; [Date.prototype[Symbol.toPrimitive].call(stringFirst, "default"), Date.prototype[Symbol.toPrimitive].call(numberFirst, "number"), Date.prototype[Symbol.toPrimitive].call(defaultObject, "number"), log.join(",")].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 's:7:f:toString,valueOf,default'
}

fn test_runtime_date_to_temporal_instant_surface_and_receiver() {
	source := 'var fn = Date.prototype.toTemporalInstant; var names = [typeof fn, fn.name, fn.length, Object.prototype.hasOwnProperty.call(Date.prototype, "toTemporalInstant")]; var epoch = new Date(-123456789).toTemporalInstant(); var bad = []; try { fn.call({}); } catch (e) { bad.push(e.name); } try { new Date(NaN).toTemporalInstant(); } catch (e) { bad.push(e.name); } [names.join(":"), String(epoch.epochNanoseconds), epoch instanceof Temporal.Instant, bad.join(":")].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:toTemporalInstant:0:true|-123456789000000|true|TypeError:RangeError'
}

fn test_runtime_date_string_parse_keeps_full_year_0_to_99() {
	source := 'var d = new Date("0020-01-01T00:00:00Z"); [d.getUTCFullYear(), d.toUTCString(), d.toString(), Date.parse("0020"), Date.parse(d.toUTCString())].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '20|Wed, 01 Jan 0020 00:00:00 GMT|Wed Jan 01 0020 00:00:00 GMT+0000|-61536067200000|-61536067200000'
}
