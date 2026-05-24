module veloscript_core

fn test_runtime_json_parse_invalid_input_fails_clearly() {
	result := run('JSON.parse("{bad}");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('JSON')
}

fn test_runtime_json_parse_rejects_invalid_number_grammar() {
	for source in ['01', '1.', '1e', '-'] {
		result := run('JSON.parse("${source}");', empty_dom(), strict_policy())
		assert !result.ok
		assert result.error.contains('JSON')
	}
}

fn test_runtime_json_parse_accepts_fraction_and_exponent_numbers() {
	result := run('var data = JSON.parse("[0,-0.5,1.25e2,3E-1]"); data[0] + ":" + data[1] + ":" + data[2] + ":" + data[3];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:-0.5:125:0.3'
}

fn test_runtime_global_primitive_conversions() {
	result := run('Number("42") + ":" + String(true) + ":" + Boolean(0) + ":" + Boolean("x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '42:true:false:true'
}

fn test_runtime_global_number_parsers_and_checks() {
	result := run('parseInt("42px") + ":" + parseFloat("3.5x") + ":" + isNaN(Number("x")) + ":" + isFinite(5);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '42:3.5:true:true'
}

fn test_runtime_number_and_string_static_helpers() {
	result := run('Number.isNaN(Number("x")) + ":" + Number.isFinite(3) + ":" + String.fromCharCode(86, 83);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:VS'
}
