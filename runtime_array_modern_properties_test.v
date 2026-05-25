module veloscript_core

fn test_runtime_array_nonnumeric_index_keys_are_object_properties() {
	result := run('var x = []; x[null] = 0; var y = []; y[undefined] = 1; x[0] + ":" + x["null"] + ":" + y[0] + ":" + y["undefined"];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:0:undefined:1'
}

fn test_runtime_array_boolean_object_keys_are_not_indices() {
	result := run('var x = []; x[new Boolean(true)] = 1; x[new Boolean(false)] = 0; x[1] + ":" + x["true"] + ":" + x[0] + ":" + x["false"];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:1:undefined:0'
}

fn test_runtime_array_number_object_keys_use_array_indices() {
	result := run('var x = []; x[new Number(0)] = 0; x[new Number(1)] = 1; x[new Number(1.1)] = 2; x[0] + ":" + x[1] + ":" + x["1.1"] + ":" + x.length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:1:2:2'
}

fn test_runtime_array_at_coerces_function_index_to_zero() {
	result := run('var a = [0, 1, 2, 3]; a.at(function() {});', empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0'
}

fn test_runtime_array_string_object_keys_use_array_indices() {
	result := run('var x = []; x[new String("0")] = 0; x[new String("1")] = 1; x[new String("1.1")] = 2; x[0] + ":" + x[1] + ":" + x["1.1"] + ":" + x.length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:1:2:2'
}

fn test_runtime_array_length_assignment_validates_and_truncates() {
	source := 'var name = ""; try { [].length = 4294967296; } catch (e) { name = e.name; } var a = [1, 2, 3]; a.length = 1; name + ":" + a.length + ":" + a[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'RangeError:1:undefined'
}

fn test_runtime_array_prototype_index_and_sparse_length_growth() {
	source := 'Array.prototype[2] = 2; var x = [0, 1]; x.length = 3; var own = x.hasOwnProperty("2"); x.length = 2; own + ":" + x[2] + ":" + x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:2:2'
}
