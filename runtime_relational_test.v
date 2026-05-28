module veloscript_core

fn test_runtime_relational_uses_utf16_string_order() {
	source := '"z" > "y" && "A" < "n" && "\\u0430" > "z";'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_relational_uses_object_to_primitive() {
	source := 'var x = { toString: function() { return "b"; } }; var y = { toString: function() { return "a"; } }; x > y;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_global_string_uses_to_string_coercion() {
	source := 'var obj = { valueOf: function() { return 1; }, toString: function() { return -2; } }; String(obj) + ":" + String(Symbol("x"));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-2:Symbol(x)'
}

fn test_runtime_relational_nan_outcome_is_false_for_all_operators() {
	source := '("x" < 1) + ":" + ("x" <= 1) + ":" + ("x" > 1) + ":" + ("x" >= 1);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:false:false'
}
