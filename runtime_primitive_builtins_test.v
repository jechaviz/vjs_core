module veloscript_core

fn test_runtime_number_to_string_and_value_of() {
	result := run('var n = 255; n.toString() + ":" + n.toString(16) + ":" + n.valueOf();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '255:ff:255'
}

fn test_runtime_boolean_to_string_and_value_of() {
	result := run('var t = true; var f = false; t.toString() + ":" + f.toString() + ":" + t.valueOf();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true'
}
