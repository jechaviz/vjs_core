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
	source := 'var log = []; var stringFirst = { get valueOf() { log.push("get valueOf"); }, toString: function() { log.push("toString"); return "s"; } }; var numberFirst = { valueOf: function() { log.push("valueOf"); return 7; }, get toString() { log.push("get toString"); } }; var fallback = { valueOf: null, toString: function() { log.push("fallback"); return "f"; } }; [Date.prototype[Symbol.toPrimitive].call(stringFirst, "default"), Date.prototype[Symbol.toPrimitive].call(numberFirst, "number"), Date.prototype[Symbol.toPrimitive].call(fallback, "number"), log.join(",")].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 's:7:f:toString,valueOf,fallback'
}
