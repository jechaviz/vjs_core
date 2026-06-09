module veloscript_core

fn test_runtime_modern_math_helpers() {
	result := run('Math.ceil(2.1) + ":" + Math.ceil(-2.9) + ":" + Math.floor(-2.1) + ":" + Math.trunc(-2.9) + ":" + Math.round(-2.5) + ":" + Math.sign(-7) + ":" + Math.sqrt(9) + ":" + Math.pow(2, 5);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:-2:-3:-2:-2:-1:3:32'
}

fn test_runtime_math_helpers_coerce_inputs_and_read_all_args() {
	result := run('Math.max(1, "5", 3) + ":" + Math.min("4", 2, 8) + ":" + String(Math.max()) + ":" + String(Math.min());',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:2:-Infinity:Infinity'
}

fn test_runtime_more_modern_math_helpers() {
	result := run('Math.cbrt(27) + ":" + Math.hypot(3, 4) + ":" + Math.clz32(1) + ":" + Math.clz32(0) + ":" + Math.imul(-1, 5);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:5:31:32:-5'
}

fn test_runtime_math_trig_log_and_exp_helpers() {
	result := run('Math.sin(0) + ":" + Math.cos(0) + ":" + Math.tan(0) + ":" + Math.log(1) + ":" + Math.log2(8) + ":" + Math.log10(100) + ":" + Math.exp(0) + ":" + Math.expm1(0) + ":" + Object.is(Math.expm1(-0), -0) + ":" + Math.expm1(-Infinity) + ":" + String(Math.expm1(Infinity)) + ":" + String(Math.expm1(NaN)) + ":" + Math.log1p(0) + ":" + Math.acos(1) + ":" + Math.asin(0) + ":" + Math.atan(0) + ":" + (Math.atan2(0, -1) > 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:1:0:0:3:2:1:0:true:-1:Infinity:NaN:0:0:0:0:true'
}

fn test_runtime_math_hyperbolic_and_fround_helpers() {
	result := run('var f = Math.fround(1.337); (f > 1.336 && f < 1.338) + ":" + Object.is(Math.fround(-0), -0) + ":" + Math.sinh(0) + ":" + Math.cosh(0) + ":" + Math.tanh(Infinity) + ":" + Math.asinh(0) + ":" + String(Math.acosh(0)) + ":" + String(Math.atanh(1));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:0:1:1:0:NaN:Infinity'
}

fn test_runtime_math_f16round_seed() {
	result := run('var h = Math.f16round(1.337); (h > 1.336 && h < 1.338) + ":" + Object.is(Math.f16round(-0), -0) + ":" + String(Math.f16round(Infinity)) + ":" + Number.isNaN(Math.f16round(NaN)) + ":" + typeof Math.f16round;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:Infinity:true:function'
}

fn test_runtime_math_f16round_uses_ties_to_even() {
	result := run('Math.f16round(2049) + ":" + Math.f16round(2051) + ":" + Math.f16round(4098);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2048:2052:4096'
}

fn test_runtime_math_edge_helpers_preserve_ecmascript_number_semantics() {
	result := run('Object.is(Math.abs(-0), 0) + ":" + Object.is(Math.trunc(-0.5), -0) + ":" + Object.is(Math.sign(-0), -0) + ":" + String(Math.sign(NaN)) + ":" + Math.clz32(-1) + ":" + Math.clz32(4294967296) + ":" + Math.imul(2147483647, 2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:NaN:0:32:-2'
}

fn test_runtime_math_round_uses_ecmascript_ties_to_positive_infinity() {
	source := 'var low = 0.5 - Number.EPSILON / 4; var neg = -(2 / Number.EPSILON - 1); var pos = 2 / Number.EPSILON - 1; Object.is(Math.round(-0.5), -0) + ":" + Object.is(Math.round(-0.25), -0) + ":" + Object.is(Math.round(-0), -0) + ":" + Object.is(Math.round(low), 0) + ":" + Object.is(Math.round(neg), neg) + ":" + Object.is(Math.round(pos), pos) + ":" + Math.round(-1.5) + ":" + Math.round(1.5);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:true:true:-1:2'
}

fn test_runtime_math_max_min_nan_and_signed_zero_edges() {
	result := run('var maxCalls = 0; var minCalls = 0; Math.max(NaN, { valueOf: function() { maxCalls++; } }); Math.min(NaN, { valueOf: function() { minCalls++; } }); Object.is(Math.max(-0, 0), 0) + ":" + Object.is(Math.max(0, -0), 0) + ":" + Object.is(Math.min(0, -0), -0) + ":" + Object.is(Math.min(-0, 0), -0) + ":" + String(Math.max(NaN, 1)) + ":" + String(Math.min(NaN, 1)) + ":" + maxCalls + ":" + minCalls;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:NaN:NaN:1:1'
}

fn test_runtime_math_hypot_scales_and_prefers_infinity_over_nan() {
	result := run('var huge = Number("1e200"); var h = Math.hypot(huge, huge); var count = 0; var caught = ""; try { Math.hypot(Infinity, { valueOf: function() { throw new TypeError("x"); } }, { valueOf: function() { count++; } }); } catch (e) { caught = e.name; } var coerced = 0; var infinite = Math.hypot(Infinity, { valueOf: function() { coerced++; return 1; } }); (h !== Infinity) + ":" + (h > huge) + ":" + String(Math.hypot(NaN, Infinity)) + ":" + String(Math.hypot(NaN, 3)) + ":" + caught + ":" + count + ":" + coerced + ":" + String(infinite);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:Infinity:NaN:TypeError:0:1:Infinity'
}

fn test_runtime_math_pow_uses_ecmascript_edge_semantics() {
	source := 'String(Math.pow(1, NaN)) + ":" + Math.pow(NaN, 0) + ":" + String(Math.pow(-2, 0.5)) + ":" + String(Math.pow(0.5, -Infinity)) + ":" + String(Math.pow(2, -Infinity)) + ":" + Object.is(Math.pow(-0, 3), -0) + ":" + String(Math.pow(-0, -3)) + ":" + String((-Infinity) ** -3);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'NaN:1:NaN:Infinity:0:true:-Infinity:0'
}

fn test_runtime_math_random_surface_and_range() {
	source := 'var value = Math.random(); var length = Object.getOwnPropertyDescriptor(Math.random, "length"); var property = Object.getOwnPropertyDescriptor(Math, "random"); (Object.getPrototypeOf(Math) === Object.prototype) + ":" + typeof value + ":" + (value >= 0 && value < 1) + ":" + length.value + ":" + length.writable + ":" + length.enumerable + ":" + length.configurable + ":" + property.writable + ":" + property.enumerable + ":" + property.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:number:true:0:false:false:true:true:false:true'
}

fn test_runtime_number_integer_static_helpers() {
	result := run('Number.isInteger(3) + ":" + Number.isInteger(3.2) + ":" + Number.isInteger("3") + ":" + Number.isSafeInteger(9007199254740991) + ":" + Number.isSafeInteger(9007199254740992);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:false:true:false'
}

fn test_runtime_parse_int_radix_and_prefixes() {
	result := run('parseInt("ff", 16) + ":" + parseInt("010", 8) + ":" + parseInt("0x10") + ":" + parseInt("0x10", 10) + ":" + Number.parseInt("z", 36) + ":" + String(parseInt("10", 1));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '255:8:16:0:35:NaN'
}

fn test_runtime_parse_int_radix_uses_to_int32() {
	result := run('parseInt("10", 4294967298) + ":" + parseInt("10", 4294967296) + ":" + Number.parseInt("10", -4294967294) + ":" + String(parseInt("10", 4294967297));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:10:2:NaN'
}

fn test_runtime_number_and_parse_float_infinity_text() {
	result := run('String(Number("Infinity")) + ":" + String(Number("-Infinity")) + ":" + String(parseFloat("Infinitypx")) + ":" + String(Number.parseFloat("-Infinityx"));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Infinity:-Infinity:Infinity:-Infinity'
}

fn test_runtime_number_parses_prefixed_integer_strings() {
	result := run('Number("0x10") + ":" + String(Number("-0x10")) + ":" + Number("0b101") + ":" + String(Number("+0o10")) + ":" + String(Number("0b102")) + ":" + parseFloat("0x10");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '16:NaN:5:NaN:NaN:0'
}
