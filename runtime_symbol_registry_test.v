module veloscript_core

fn test_runtime_symbol_for_and_key_for_seed() {
	result := run('var a = Symbol.for("shared"); var b = Symbol.for("shared"); (a === b) + ":" + Symbol.keyFor(a) + ":" + typeof Symbol("local");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:shared:symbol'
}

fn test_runtime_symbol_description_to_string_and_value_of() {
	result := run('var local = Symbol("local"); var shared = Symbol.for("shared"); local.description + ":" + local.toString() + ":" + String(shared) + ":" + shared.description + ":" + (local.valueOf() === local) + ":" + Symbol.iterator.description;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'local:Symbol(local):Symbol(shared):shared:true:Symbol.iterator'
}
