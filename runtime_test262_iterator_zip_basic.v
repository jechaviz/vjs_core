module veloscript_core

struct Test262ZipSlotCheckpoint {
	iterator_slots         int
	iterator_factory_slots int
	generator_slots        int
}

struct Test262ZipPlainInputs {
	values []Value
	keys   []string
}

fn (runtime Runtime) test262_zip_slot_checkpoint() Test262ZipSlotCheckpoint {
	return Test262ZipSlotCheckpoint{
		iterator_slots:         runtime.iterator_slots.len
		iterator_factory_slots: runtime.iterator_factory_slots.len
		generator_slots:        runtime.generator_slots.len
	}
}

fn (mut runtime Runtime) restore_test262_zip_slots(checkpoint Test262ZipSlotCheckpoint) {
	if runtime.iterator_slots.len > checkpoint.iterator_slots {
		runtime.iterator_slots = runtime.iterator_slots[..checkpoint.iterator_slots].clone()
	}
	if runtime.iterator_factory_slots.len > checkpoint.iterator_factory_slots {
		runtime.iterator_factory_slots =
			runtime.iterator_factory_slots[..checkpoint.iterator_factory_slots].clone()
	}
	if runtime.generator_slots.len > checkpoint.generator_slots {
		runtime.generator_slots = runtime.generator_slots[..checkpoint.generator_slots].clone()
	}
}

fn (mut runtime Runtime) test262_zip_basic_sequence(arg_values []Value, mode string, keyed bool) !Value {
	inputs := arg_values[0]
	min_length := int(arg_values[2].number)
	max_length := int(arg_values[3].number)
	plain := test262_zip_plain_inputs(inputs, keyed) or {
		return runtime.test262_zip_basic_sequence_runtime(inputs, mode, keyed, min_length,
			max_length)
	}
	return runtime.test262_zip_basic_sequence_plain(inputs, plain, mode, keyed, min_length,
		max_length)
}

fn (mut runtime Runtime) test262_zip_basic_sequence_plain(inputs Value, plain Test262ZipPlainInputs, mode string, keyed bool, min_length int, max_length int) !Value {
	actual_min, actual_max := test262_zip_plain_min_max(plain.values)
	if actual_min != min_length || actual_max != max_length {
		return runtime.throw_js_error('Test262Error', 'zip basic sequence length mismatch')
	}
	match mode {
		'shortest' {
			for padding in [
				undefined_value(),
				runtime.test262_zip_empty_options(),
				runtime.test262_zip_options('shortest', undefined_value()),
			] {
				runtime.test262_validate_zip_basic_plain(plain, keyed, padding, min_length,
					min_length)!
				if runtime.throwing {
					return undefined_value()
				}
			}
		}
		'strict' {
			options := runtime.test262_zip_options('strict', undefined_value())
			runtime.test262_validate_zip_basic_plain(plain, keyed, options, min_length, min_length)!
			if runtime.throwing {
				return undefined_value()
			}
			if min_length != max_length {
				return undefined_value()
			}
		}
		'longest' {
			for padding in runtime.test262_zip_basic_paddings(inputs, keyed) {
				options := runtime.test262_zip_options('longest', padding)
				runtime.test262_validate_zip_basic_plain(plain, keyed, options, min_length,
					max_length)!
				if runtime.throwing {
					return undefined_value()
				}
			}
		}
		else {}
	}

	return undefined_value()
}

fn (mut runtime Runtime) test262_zip_basic_sequence_runtime(inputs Value, mode string, keyed bool, min_length int, max_length int) !Value {
	match mode {
		'shortest' {
			for options in [
				undefined_value(),
				runtime.test262_zip_empty_options(),
				runtime.test262_zip_options('shortest', undefined_value()),
			] {
				runtime.test262_validate_zip_basic(inputs, keyed, options, min_length, min_length,
					'shortest')!
				if runtime.throwing {
					return undefined_value()
				}
			}
		}
		'strict' {
			options := runtime.test262_zip_options('strict', undefined_value())
			runtime.test262_validate_zip_basic(inputs, keyed, options, min_length, min_length,
				'strict')!
			if runtime.throwing {
				return undefined_value()
			}
			if min_length != max_length {
				return undefined_value()
			}
		}
		'longest' {
			for padding in runtime.test262_zip_basic_paddings(inputs, keyed) {
				options := runtime.test262_zip_options('longest', padding)
				runtime.test262_validate_zip_basic(inputs, keyed, options, min_length, max_length,
					'longest')!
				if runtime.throwing {
					return undefined_value()
				}
			}
		}
		else {}
	}

	gc_collect()
	return undefined_value()
}

fn test262_zip_plain_inputs(inputs Value, keyed bool) ?Test262ZipPlainInputs {
	if keyed {
		if inputs.kind != .object {
			return none
		}
		keys := own_property_names(inputs) or { return none }
		mut values := []Value{cap: keys.len}
		for key in keys {
			value := object_property_lookup(inputs, key)
			if value.kind != .array {
				return none
			}
			values << value
		}
		return Test262ZipPlainInputs{
			values: values
			keys:   keys
		}
	}
	if inputs.kind != .array {
		return none
	}
	mut values := []Value{cap: inputs.items.len}
	for value in inputs.items {
		if value.kind != .array {
			return none
		}
		values << value
	}
	return Test262ZipPlainInputs{
		values: values
	}
}

fn test262_zip_plain_min_max(values []Value) (int, int) {
	if values.len == 0 {
		return 0, 0
	}
	mut min_length := array_logical_length(values[0])
	mut max_length := min_length
	for value in values {
		length := array_logical_length(value)
		if length < min_length {
			min_length = length
		}
		if length > max_length {
			max_length = length
		}
	}
	return min_length, max_length
}

fn (mut runtime Runtime) test262_validate_zip_basic_plain(plain Test262ZipPlainInputs, keyed bool, options Value, count int, finish int) ! {
	for index in 0 .. count {
		runtime.test262_validate_zip_plain_item(plain, keyed, options, index)!
		if runtime.throwing {
			return
		}
	}
	for index in count .. finish {
		runtime.test262_validate_zip_plain_item(plain, keyed, options, index)!
		if runtime.throwing {
			return
		}
	}
}

fn (mut runtime Runtime) test262_validate_zip_plain_item(plain Test262ZipPlainInputs, keyed bool, options Value, index int) ! {
	for input_index, input in plain.values {
		if index < array_logical_length(input) {
			_ := test262_array_index_value(input, index)
			continue
		}
		if keyed {
			_ := runtime.test262_zip_keyed_padding(runtime.test262_zip_plain_padding(options),
				plain.keys[input_index])!
		} else {
			_ := test262_zip_array_padding(runtime.test262_zip_plain_padding(options), input_index)
		}
		if runtime.throwing {
			return
		}
	}
}

fn (mut runtime Runtime) test262_zip_plain_padding(options Value) Value {
	if options.kind == .undefined {
		return undefined_value()
	}
	return runtime.object_get_property_value(options, 'padding') or { undefined_value() }
}

fn (mut runtime Runtime) test262_zip_empty_options() Value {
	return runtime.object_value_with_identity(object_value({}))
}

fn (mut runtime Runtime) test262_zip_options(mode string, padding Value) Value {
	mut fields := {
		'mode': string_value(mode)
	}
	if padding.kind != .undefined {
		fields['padding'] = padding
	}
	return runtime.object_value_with_identity(object_value(fields))
}

fn (mut runtime Runtime) test262_zip_basic_paddings(inputs Value, keyed bool) []Value {
	mut values := [
		undefined_value(),
		runtime.object_value_with_identity(object_value({})),
	]
	if keyed {
		values << runtime.object_value_with_identity(object_value({
			'prop_0': string_value('pad')
		}))
		values << runtime.object_value_with_identity(object_value({
			'prop_1': string_value('pad')
		}))
		values << runtime.test262_zip_all_padding(inputs, keyed)
	} else {
		values << runtime.array_value([string_value('pad')])
		values << runtime.array_value([undefined_value(), string_value('pad')])
		values << runtime.test262_zip_all_padding(inputs, keyed)
	}
	return values
}

fn (mut runtime Runtime) test262_zip_all_padding(inputs Value, keyed bool) Value {
	if keyed {
		keys := own_property_names(inputs) or {
			return runtime.object_value_with_identity(object_value({}))
		}
		mut fields := map[string]Value{}
		for key in keys {
			fields[key] = string_value('pad')
		}
		return runtime.object_value_with_identity(object_value(fields))
	}
	length := if inputs.kind == .array { array_logical_length(inputs) } else { 0 }
	mut items := []Value{cap: length}
	for _ in 0 .. length {
		items << string_value('pad')
	}
	return runtime.array_value(items)
}

fn (mut runtime Runtime) test262_validate_zip_basic(inputs Value, keyed bool, options Value, count int, finish int, mode string) ! {
	checkpoint := runtime.test262_zip_slot_checkpoint()
	defer {
		runtime.restore_test262_zip_slots(checkpoint)
	}
	args := if options.kind == .undefined { [inputs] } else { [inputs, options] }
	iterator := runtime.iterator_zip_values(args, keyed)!
	if runtime.throwing {
		return
	}
	runtime.test262_assert_zipped([iterator, inputs, number_value(count),
		string_value('native')], keyed)!
	if runtime.throwing {
		return
	}
	for index in count .. finish {
		result := runtime.test262_iterator_next_result(iterator)!
		if runtime.throwing {
			return
		}
		done := runtime.object_get_property_value(result, 'done')!
		if runtime.throwing || done.truthy() {
			runtime.throw_js_error('Test262Error', 'zip basic ended early')
			return
		}
		value := runtime.object_get_property_value(result, 'value')!
		if keyed {
			runtime.test262_assert_zip_longest_keyed(value, inputs, options, index)!
		} else {
			runtime.test262_assert_zip_longest_array(value, inputs, options, index)!
		}
		if runtime.throwing {
			return
		}
	}
	result := runtime.test262_iterator_next_result(iterator)!
	if runtime.throwing {
		if mode == 'strict' && count != finish {
			runtime.throwing = false
			runtime.throw_value = undefined_value()
			return
		}
		return
	}
	done := runtime.object_get_property_value(result, 'done')!
	if !done.truthy() {
		runtime.throw_js_error('Test262Error', 'zip basic expected completion')
		return
	}
}

fn (mut runtime Runtime) test262_assert_zip_longest_keyed(value Value, inputs Value, options Value, index int) ! {
	keys := own_property_names(inputs) or {
		runtime.throw_js_error('Test262Error', 'zip keyed inputs invalid')
		return
	}
	padding := runtime.object_get_property_value(options, 'padding') or { undefined_value() }
	for key in keys {
		input := runtime.object_get_property_value(inputs, key)!
		actual := runtime.object_get_property_value(value, key)!
		expected := if index < array_logical_length(input) {
			test262_array_index_value(input, index)
		} else {
			runtime.test262_zip_keyed_padding(padding, key)!
		}
		if runtime.throwing {
			return
		}
		if !test262_same_value(actual, expected) {
			runtime.throw_js_error('Test262Error', 'zip keyed longest value mismatch')
			return
		}
	}
}

fn (mut runtime Runtime) test262_zip_keyed_padding(padding Value, key string) !Value {
	if padding.kind == .undefined {
		return undefined_value()
	}
	if !has_property(padding, key) {
		return undefined_value()
	}
	return runtime.object_get_property_value(padding, key)
}

fn (mut runtime Runtime) test262_assert_zip_longest_array(value Value, inputs Value, options Value, index int) ! {
	if value.kind != .array || inputs.kind != .array {
		runtime.throw_js_error('Test262Error', 'zip longest arrays invalid')
		return
	}
	padding := runtime.object_get_property_value(options, 'padding') or { undefined_value() }
	for input_index, input in inputs.items {
		actual := test262_array_index_value(value, input_index)
		expected := if index < array_logical_length(input) {
			test262_array_index_value(input, index)
		} else {
			test262_zip_array_padding(padding, input_index)
		}
		if !test262_same_value(actual, expected) {
			runtime.throw_js_error('Test262Error', 'zip longest value mismatch')
			return
		}
	}
}

fn test262_zip_array_padding(padding Value, index int) Value {
	if padding.kind != .array || index >= array_logical_length(padding) {
		return undefined_value()
	}
	return test262_array_index_value(padding, index)
}
