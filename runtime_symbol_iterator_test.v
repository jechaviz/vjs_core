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

fn test_runtime_array_keys_values_return_iterators() {
	source := 'var array = ["x"]; var key = array.keys().next(); var value = array.values().next(); key.value + ":" + key.done + ":" + value.value + ":" + value.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:false:x:false'
}

fn test_runtime_array_entries_nullish_receiver_throws_type_error() {
	source := 'var caught = ""; try { Array.prototype.entries.call(null); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_iterator_prototype_to_string_tag_descriptor() {
	source := 'var proto = Object.getPrototypeOf([][Symbol.iterator]()); var desc = Object.getOwnPropertyDescriptor(proto, Symbol.toStringTag); proto[Symbol.toStringTag] + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable + ":" + typeof proto.next;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Array Iterator:false:false:true:function'
}

fn test_runtime_array_iterator_next_length_descriptor() {
	source := 'var proto = Object.getPrototypeOf([][Symbol.iterator]()); var desc = Object.getOwnPropertyDescriptor(proto.next, "length"); desc.value + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:false:false:true'
}

fn test_runtime_array_iterator_next_rejects_inherited_receiver_without_slots() {
	source := 'var iterator = [0][Symbol.iterator](); var object = Object.create(iterator); var caught = ""; try { object.next(); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_collection_symbol_iterators() {
	result := run('var sit = new Set(["a", "b"])[Symbol.iterator](); var mit = new Map([["x", 1]])[Symbol.iterator](); var pair = mit.next().value; sit.next().value + ":" + pair[0] + pair[1] + ":" + mit.next().done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:x1:true'
}

fn test_runtime_string_symbol_iterator_snapshot() {
	result := run('var make = "ab"[Symbol.iterator]; var it = make(); it.next().value + it.next().value + ":" + it.next().done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab:true'
}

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
