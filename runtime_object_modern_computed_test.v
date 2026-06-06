module veloscript_core

fn test_runtime_object_computed_string_property_name() {
	result := run('var key = "name"; var o = {[key]: "velo"}; o.name;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'velo'
}

fn test_runtime_object_computed_number_property_name() {
	result := run('var o = {[1 + 1]: "two"}; o[2];', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'two'
}

fn test_runtime_object_computed_symbol_property_name() {
	result := run('var key = Symbol("k"); var o = {[key]: 5}; o[key] + ":" + Object.keys(o).length + ":" + Object.getOwnPropertySymbols(o).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:0:1'
}

fn test_runtime_object_async_computed_method_name() {
	result := run('var key = "run"; var o = { async [key](x) { return x + 1; } }; typeof o.run;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function'
}

fn test_runtime_object_computed_function_key_uses_to_property_key() {
	source := 'let g = { [ { a(){} }.a ](){ } }["a(){}"]; typeof g + ":" + Function.prototype.toString.call(g);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:[ { a(){} }.a ](){ }'
}
