module veloscript_core

fn test_runtime_symbol_iterator_is_hidden_static_symbol() {
	result := run('typeof Symbol + ":" + typeof Symbol.iterator + ":" + Object.keys(Symbol).length + ":" + Object.getOwnPropertyNames(Symbol).includes("iterator");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:symbol:0:true'
}

fn test_runtime_array_symbol_iterator_next_results() {
	result := run('var it = [1, 2][Symbol.iterator](); var a = it.next(); var b = it.next(); var c = it.next(); a.value + ":" + a.done + ":" + b.value + ":" + b.done + ":" + c.value + ":" + c.done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:false:2:false:undefined:true'
}

fn test_runtime_array_symbol_iterator_is_values_method() {
	source := 'Array.prototype[Symbol.iterator] === Array.prototype.values && [][Symbol.iterator] === Array.prototype.values;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_symbol_iterator_is_own_data_property() {
	source := 'var d = Object.getOwnPropertyDescriptor(Array.prototype, Symbol.iterator); var symbols = Object.getOwnPropertySymbols(Array.prototype); Object.hasOwn(Array.prototype, Symbol.iterator) + ":" + (d.value === Array.prototype.values) + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + symbols.includes(Symbol.iterator);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:false:true:true'
}

fn test_runtime_array_symbol_iterator_observes_growth_until_done() {
	source := 'var array = []; var iterator = array[Symbol.iterator](); array.push("a"); var first = iterator.next(); var exhausted = iterator.next(); array.push("b"); var after = iterator.next(); first.value + ":" + first.done + ":" + exhausted.value + ":" + exhausted.done + ":" + after.value + ":" + after.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:false:undefined:true:undefined:true'
}

fn test_runtime_array_entries_next_observes_growth_until_done() {
	source := 'var array = []; var iterator = array.entries(); array.push("a"); var first = iterator.next(); var exhausted = iterator.next(); array.push("b"); var after = iterator.next(); first.value[0] + ":" + first.value[1] + ":" + first.done + ":" + exhausted.done + ":" + after.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:a:false:true:true'
}
