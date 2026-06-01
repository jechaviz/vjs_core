module veloscript_core

fn test_runtime_number_to_string_and_value_of() {
	result := run('var n = 255; n.toString() + ":" + n.toString(16) + ":" + n.valueOf();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '255:ff:255'
}

fn test_runtime_number_to_string_radix_coercion_and_range() {
	result := run('(35).toString("36") + ":" + (10).toString(undefined) + ":" + (-10).toString(2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'z:10:-1010'

	for source in ['(10).toString(1);', '(10).toString(37);'] {
		error_result := run(source, empty_dom(), strict_policy())
		assert !error_result.ok
		assert error_result.error.contains('radix')
	}
}

fn test_runtime_boolean_to_string_and_value_of() {
	result := run('var t = true; var f = false; t.toString() + ":" + f.toString() + ":" + t.valueOf();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true'
}

fn test_runtime_number_formatting_methods() {
	result := run('var n = 12.345; var z = 0; n.toFixed(2) + ":" + n.toExponential(1) + ":" + n.toPrecision(4) + ":" + (12345).toPrecision(3) + ":" + (0.001234).toPrecision(2) + ":" + z.toExponential(2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12.35:1.2e+1:12.35:1.23e+4:0.0012:0.00e+0'
}

fn test_runtime_number_fixed_precision_uses_binary_exact_rounding() {
	result := run('var x = 1 + 11 / 31; x.toFixed(15) + ":" + x.toPrecision(16) + ":" + (1.005).toFixed(2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1.354838709677419:1.354838709677419:1.00'
}
