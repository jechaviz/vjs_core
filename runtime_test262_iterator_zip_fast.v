module veloscript_core

fn (mut runtime Runtime) test262_for_each_sequence_combination(callback Value, keyed bool) !Value {
	runtime.test262_call_sequence_combination(callback, []Value{}, keyed)!
	if runtime.throwing {
		return undefined_value()
	}
	first_prefixes := runtime.test262_prefix_arrays('abcd')
	second_prefixes := runtime.test262_prefix_arrays('efgh')
	third_prefixes := runtime.test262_prefix_arrays('ijkl')
	for first in first_prefixes {
		runtime.test262_call_sequence_combination(callback, [first], keyed)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	for first in first_prefixes {
		for second in second_prefixes {
			runtime.test262_call_sequence_combination(callback, [first, second], keyed)!
			if runtime.throwing {
				return undefined_value()
			}
		}
	}
	for first in first_prefixes {
		for second in second_prefixes {
			for third in third_prefixes {
				runtime.test262_call_sequence_combination(callback, [first, second, third], keyed)!
				if runtime.throwing {
					return undefined_value()
				}
			}
		}
	}
	return undefined_value()
}

fn (mut runtime Runtime) test262_prefix_arrays(text string) []Value {
	mut values := []Value{}
	for length in 0 .. text.len + 1 {
		values << runtime.test262_char_array(text[..length])
	}
	return values
}

fn (mut runtime Runtime) test262_char_array(text string) Value {
	mut chars := []Value{cap: text.len}
	for index in 0 .. text.len {
		chars << string_value(text[index].ascii_str())
	}
	return runtime.array_value(chars)
}

fn (mut runtime Runtime) test262_call_sequence_combination(callback Value, inputs []Value, keyed bool) ! {
	min_length, max_length := test262_sequence_lengths(inputs)
	input_value := if keyed {
		runtime.test262_keyed_sequence_object(inputs)
	} else {
		runtime.array_value(inputs)
	}
	if callback.text == 'testSequence' {
		mut mode, mut callback_keyed := test262_zip_basic_sequence_kind(callback)
		if mode == '' {
			mode = 'shortest'
			callback_keyed = keyed
		}
		if mode != '' {
			runtime.test262_zip_basic_sequence([
				input_value,
				string_value('native'),
				number_value(min_length),
				number_value(max_length),
			], mode, callback_keyed)!
			return
		}
	}
	label := if keyed {
		'inputs = keyed(${inputs.len})'
	} else {
		'inputs = sequence(${inputs.len})'
	}
	runtime.call_callable_value_preserving_this_update(callback, [
		input_value,
		string_value(label),
		number_value(min_length),
		number_value(max_length),
	], undefined_value())!
}

fn test262_sequence_lengths(inputs []Value) (int, int) {
	if inputs.len == 0 {
		return 0, 0
	}
	mut min_length := array_logical_length(inputs[0])
	mut max_length := min_length
	for input in inputs {
		length := array_logical_length(input)
		if length < min_length {
			min_length = length
		}
		if length > max_length {
			max_length = length
		}
	}
	return min_length, max_length
}

fn (mut runtime Runtime) test262_keyed_sequence_object(inputs []Value) Value {
	mut fields := map[string]Value{}
	mut keys := []string{cap: inputs.len}
	for index, input in inputs {
		key := 'prop_${index}'
		keys << key
		fields[key] = input
	}
	mut hidden := map[string]Value{}
	if keys.len > 0 {
		hidden[property_order_storage_key] = string_value(keys.join('|'))
	}
	return runtime.object_value_with_identity(object_value_with_hidden(fields, hidden, ''))
}

fn (mut runtime Runtime) test262_assert_zipped(arg_values []Value, keyed bool) !Value {
	iterator := arg_values[0]
	inputs := arg_values[1]
	count := int(arg_values[2].number)
	for index in 0 .. count {
		result := runtime.test262_iterator_next_result(iterator)!
		if runtime.throwing {
			return undefined_value()
		}
		done := runtime.object_get_property_value(result, 'done')!
		if runtime.throwing || done.truthy() {
			return runtime.throw_js_error('Test262Error', 'assertZipped expected item ${index}')
		}
		value := runtime.object_get_property_value(result, 'value')!
		if runtime.throwing {
			return undefined_value()
		}
		if keyed {
			runtime.test262_assert_zipped_keyed_value(value, inputs, index)!
		} else {
			runtime.test262_assert_zipped_array_value(value, inputs, index)!
		}
		if runtime.throwing {
			return undefined_value()
		}
	}
	return undefined_value()
}

fn (mut runtime Runtime) test262_iterator_next_result(iterator Value) !Value {
	next := runtime.object_get_property_value(iterator, 'next')!
	if runtime.throwing {
		return undefined_value()
	}
	if !is_callable(next) {
		return runtime.throw_js_error('Test262Error', 'iterator next is not callable')
	}
	return runtime.call_callable_value_preserving_this_update(next, [], iterator)
}

fn (mut runtime Runtime) test262_assert_zipped_keyed_value(value Value, inputs Value, index int) ! {
	keys := own_property_names(inputs) or {
		runtime.throw_js_error('Test262Error', 'assertZippedKeyed inputs not object')
		return
	}
	actual_keys := own_property_names(value) or {
		runtime.throw_js_error('Test262Error', 'assertZippedKeyed value not object')
		return
	}
	if actual_keys.len != keys.len {
		runtime.throw_js_error('Test262Error', 'assertZippedKeyed key count mismatch')
		return
	}
	for key_index, key in keys {
		if key_index >= actual_keys.len || actual_keys[key_index] != key {
			runtime.throw_js_error('Test262Error', 'assertZippedKeyed key mismatch')
			return
		}
		expected_array := runtime.object_get_property_value(inputs, key)!
		actual := runtime.object_get_property_value(value, key)!
		expected := test262_array_index_value(expected_array, index)
		if !test262_same_value(actual, expected) {
			runtime.throw_js_error('Test262Error', 'assertZippedKeyed value mismatch')
			return
		}
	}
}

fn (mut runtime Runtime) test262_assert_zipped_array_value(value Value, inputs Value, index int) ! {
	if value.kind != .array || inputs.kind != .array {
		runtime.throw_js_error('Test262Error', 'assertZipped expected arrays')
		return
	}
	if array_logical_length(value) != array_logical_length(inputs) {
		runtime.throw_js_error('Test262Error', 'assertZipped length mismatch')
		return
	}
	for input_index, input in inputs.items {
		actual := test262_array_index_value(value, input_index)
		expected := test262_array_index_value(input, index)
		if !test262_same_value(actual, expected) {
			runtime.throw_js_error('Test262Error', 'assertZipped value mismatch')
			return
		}
	}
}

fn (mut runtime Runtime) test262_assert_iterator_result_fast(arg_values []Value) !Value {
	result := arg_values[0]
	expected_value := arg_values[1]
	expected_done := arg_values[2]
	if !iterator_concat_is_object(result) {
		return runtime.throw_js_error('Test262Error', 'iterator result is not object')
	}
	actual_done := runtime.object_get_property_value(result, 'done')!
	if runtime.throwing {
		return undefined_value()
	}
	actual_value := runtime.object_get_property_value(result, 'value')!
	if runtime.throwing {
		return undefined_value()
	}
	if !test262_same_value(actual_done, expected_done) {
		return runtime.throw_js_error('Test262Error', 'iterator result done mismatch')
	}
	if !test262_same_value(actual_value, expected_value) {
		return runtime.throw_js_error('Test262Error', 'iterator result value mismatch')
	}
	return undefined_value()
}
