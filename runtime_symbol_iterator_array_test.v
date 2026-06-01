module veloscript_core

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
