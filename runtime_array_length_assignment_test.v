module veloscript_core

fn test_runtime_array_length_assignment_coerces_true() {
	source := 'var x = []; x.length = true; x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1'
}

fn test_runtime_array_length_assignment_coerces_null() {
	source := 'var x = [0]; x.length = null; x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0'
}

fn test_runtime_array_length_assignment_coerces_boolean_object() {
	source := 'var x = [0]; x.length = new Boolean(false); x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0'
}

fn test_runtime_array_length_assignment_coerces_number_object() {
	source := 'var x = []; x.length = new Number(1); x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1'
}

fn test_runtime_array_length_assignment_coerces_string() {
	source := 'var x = []; x.length = "1"; x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1'
}

fn test_runtime_array_length_assignment_coerces_string_object() {
	source := 'var x = []; x.length = new String("1"); x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1'
}
