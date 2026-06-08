module veloscript_core

fn test_runtime_math_static_constants() {
	result := run('Math.PI > 3 && Math.E < 3 && Math.SQRT2 > 1.4 && Math.SQRT1_2 < 0.8 && Math.LN2 < 1;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_math_static_constant_and_tag_descriptors() {
	source := 'var c = Object.getOwnPropertyDescriptor(Math, "SQRT1_2"); var t = Object.getOwnPropertyDescriptor(Math, Symbol.toStringTag); Object.keys(Math).includes("SQRT1_2") + ":" + c.writable + ":" + c.enumerable + ":" + c.configurable + ":" + Math[Symbol.toStringTag] + ":" + t.writable + ":" + t.enumerable + ":" + t.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:false:false:false:Math:false:false:true'
}

fn test_runtime_number_static_constants() {
	result := run('Number.MAX_SAFE_INTEGER + ":" + Number.MIN_SAFE_INTEGER + ":" + (Number.EPSILON > 0) + ":" + (Number.MIN_VALUE > 0) + ":" + (Number.MAX_VALUE > 1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '9007199254740991:-9007199254740991:true:true:true'
}

fn test_runtime_global_nan_and_infinity_constants() {
	result := run('Number.isNaN(NaN) + ":" + String(Number.NaN) + ":" + String(Number.POSITIVE_INFINITY) + ":" + String(Number.NEGATIVE_INFINITY) + ":" + isFinite(Infinity);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:NaN:Infinity:-Infinity:false'
}
