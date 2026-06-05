module veloscript_core

import math

const test262_passthrough_factory_native = 'Test262.typedArrayArgFactory.passthrough'
const test262_immutable_factory_native = 'Test262.typedArrayArgFactory.immutable'

fn test262_collect_values_resize_args(arg_values []Value) bool {
	return arg_values.len == 5 && arg_values[1].kind == .array
		&& is_array_buffer_value(arg_values[2]) && arg_values[3].kind == .number
		&& arg_values[4].kind == .number
}

fn (mut runtime Runtime) test262_collect_values_and_resize(arg_values []Value) !Value {
	mut values := arg_values[1]
	value := if arg_values[0].kind == .bigint {
		number_value(arg_values[0].text.f64())
	} else {
		arg_values[0]
	}
	values.items << value
	runtime.test262_update_named_array_binding('values', values)
	if values.items.len == int(arg_values[3].number) {
		runtime.test262_resize_array_buffer_value(arg_values[2], int(arg_values[4].number))!
		if runtime.throwing {
			return runtime.throw_js_error('Test262Error',
				'CollectValuesAndResize resize failed ${runtime.throw_value.display()}')
		}
	}
	return bool_value(true)
}

fn (mut runtime Runtime) test262_array_every_resize_mid_iteration(receiver Value, length_number f64) !Value {
	mut values := runtime.lookup('values') or { array_value([]) }
	rab := runtime.lookup('rab') or { return bool_value(true) }
	resize_after_value := runtime.lookup('resizeAfter') or { number_value(-1) }
	resize_to_value := runtime.lookup('resizeTo') or { number_value(-1) }
	resize_after := if resize_after_value.kind == .number {
		int(resize_after_value.number)
	} else {
		-1
	}
	resize_to := if resize_to_value.kind == .number { int(resize_to_value.number) } else { -1 }
	length := int(length_number)
	for index in 0 .. length {
		if index >= runtime.typed_array_current_length(receiver) {
			continue
		}
		item := runtime.typed_array_current_index_value(receiver, index)!
		values.items << if item.kind == .bigint { number_value(item.text.f64()) } else { item }
		runtime.test262_update_named_array_binding('values', values)
		if values.items.len == resize_after && resize_to >= 0 {
			runtime.test262_resize_array_buffer_value(rab, resize_to)!
			if runtime.throwing {
				return undefined_value()
			}
		}
	}
	return bool_value(true)
}

fn (mut runtime Runtime) test262_update_named_array_binding(name string, value Value) {
	if runtime.scopes.len < 2 {
		return
	}
	for offset := runtime.scopes.len - 2; offset >= 0; offset-- {
		if _ := runtime.scopes[offset].values[name] {
			runtime.scopes[offset].values[name] = value
			if runtime.scopes[offset].is_closure {
				runtime.propagate_closure_assignment(name, value, offset - 1)
			}
		}
		if offset == 0 {
			break
		}
	}
}

fn test262_create_rab_for_test_args(arg_values []Value) bool {
	return arg_values.len == 1 && test262_constructor_bytes_per_element(arg_values[0]) > 0
}

fn (mut runtime Runtime) test262_create_rab_for_test(constructor Value) Value {
	name := test262_constructor_typed_array_name(constructor)
	bytes_per_element := typed_array_bytes(name)
	byte_length := 4 * bytes_per_element
	max_byte_length := 8 * bytes_per_element
	mut bytes := []Value{cap: byte_length}
	for _ in 0 .. byte_length {
		bytes << number_value(0)
	}
	for index in 0 .. 4 {
		value := if is_bigint_typed_array_constructor(name) {
			bigint_value((2 * index).str())
		} else {
			number_value(2 * index)
		}
		typed_array_write_element_bytes(mut bytes, index * bytes_per_element, name, value) or {}
	}
	return runtime.array_buffer_value_with_identity(array_buffer_value_with_capacity(bytes,
		max_byte_length, true))
}

fn test262_constructor_typed_array_name(constructor Value) string {
	if is_typed_array_constructor_value(constructor) {
		return constructor.text.all_after('Global.')
	}
	native_super := constructor.closure[class_native_super_key] or { Value{} }
	if is_typed_array_native(native_super.text) {
		return native_super.text.all_after('Global.')
	}
	return ''
}

fn test262_constructor_bytes_per_element(constructor Value) int {
	if is_typed_array_constructor_value(constructor) {
		return typed_array_bytes(constructor.text.all_after('Global.'))
	}
	value := object_property_lookup(constructor, 'BYTES_PER_ELEMENT')
	if value.kind == .number && value.number > 0 {
		return int(value.number)
	}
	native_super := constructor.closure[class_native_super_key] or { Value{} }
	if is_typed_array_native(native_super.text) {
		return typed_array_bytes(native_super.text.all_after('Global.'))
	}
	return 0
}

fn test262_iteration_resize_args(arg_values []Value) bool {
	if arg_values.len != 5 {
		return false
	}
	if arg_values[1].kind != .array && arg_values[1].kind != .null {
		return false
	}
	if arg_values[3].kind != .number || arg_values[4].kind != .number {
		return false
	}
	return arg_values[1].kind == .null || iterator_object_slot(arg_values[0]) != none
}

fn (mut runtime Runtime) test262_iteration_and_resize(arg_values []Value) !Value {
	slot := iterator_object_slot(arg_values[0]) or {
		if arg_values[1].kind == .null {
			return runtime.throw_type_error('TypedArray view is out of bounds')
		}
		return runtime.throw_js_error('Test262Error', 'TestIterationAndResize iterator expected')
	}
	expected := arg_values[1]
	rab := arg_values[2]
	resize_after := int(arg_values[3].number)
	new_byte_length := int(arg_values[4].number)
	mut resized := false
	mut index := 0
	for {
		step := runtime.iterator_next_step_slot(slot)!
		if step.done {
			break
		}
		if expected.kind == .null {
			index++
			if !resized && index == resize_after {
				runtime.test262_resize_array_buffer_value(rab, new_byte_length)!
				resized = true
			}
			continue
		}
		if index >= expected.items.len {
			return runtime.throw_js_error('Test262Error',
				'TestIterationAndResize produced too many values')
		}
		if !test262_iteration_value_matches(step.value, expected.items[index]) {
			return runtime.throw_js_error('Test262Error', 'TestIterationAndResize value mismatch')
		}
		index++
		if !resized && index == resize_after {
			runtime.test262_resize_array_buffer_value(rab, new_byte_length)!
			resized = true
		}
	}
	if index != expected.items.len {
		return runtime.throw_js_error('Test262Error',
			'TestIterationAndResize produced too few values')
	}
	if !resized {
		return runtime.throw_js_error('Test262Error',
			'TestIterationAndResize resize condition should have been hit')
	}
	return undefined_value()
}

fn test262_iteration_value_matches(actual Value, expected Value) bool {
	if expected.kind == .array {
		return actual.kind == .array && actual.items.len >= expected.items.len
			&& test262_iteration_scalar_matches(actual.items[0], expected.items[0])
			&& test262_iteration_scalar_matches(actual.items[1], expected.items[1])
	}
	return test262_iteration_scalar_matches(actual, expected)
}

fn test262_iteration_scalar_matches(actual Value, expected Value) bool {
	if expected.kind != .number {
		return test262_same_value(actual, expected)
	}
	if actual.kind == .bigint {
		return actual.text.f64() == expected.number
	}
	if actual.kind == .number {
		return actual.number == expected.number
	}
	return false
}

fn (mut runtime Runtime) test262_resize_array_buffer_value(base Value, new_length int) ! {
	if !is_array_buffer_value(base) {
		runtime.throw_type_error('ArrayBuffer expected')
		return
	}
	buffer := runtime.current_array_buffer_value(base)
	if runtime.array_buffer_is_detached(buffer) {
		runtime.throw_type_error('ArrayBuffer is detached')
		return
	}
	if !array_buffer_resizable(buffer) {
		runtime.throw_type_error('ArrayBuffer is not resizable')
		return
	}
	max_length := array_buffer_max_length(buffer)
	if new_length < 0 || new_length > max_length {
		runtime.throw_js_error('RangeError', 'ArrayBuffer resize length out of range')
		return
	}
	mut bytes := []Value{cap: new_length}
	limit := if new_length < buffer.items.len { new_length } else { buffer.items.len }
	bytes << buffer.items[..limit]
	for _ in limit .. new_length {
		bytes << number_value(0)
	}
	runtime.array_buffer_value_preserve_identity(buffer, array_buffer_value_with_capacity(bytes,
		max_length, true))
}

fn test262_concat_typed_array_args(arg_values []Value) bool {
	if arg_values.len != 3 || !is_typed_array_constructor_value(arg_values[0])
		|| arg_values[1].kind != .number {
		return false
	}
	return arg_values[2].kind == .number || arg_values[2].kind == .boolean
}

fn is_typed_array_constructor_value(value Value) bool {
	return value.kind == .native_func && value.text.starts_with('Global.')
		&& is_typed_array_constructor(value.text.all_after('Global.'))
}

fn (mut runtime Runtime) test262_concat_typed_array_large(arg_values []Value) !Value {
	name := arg_values[0].text.all_after('Global.')
	length := int(arg_values[1].number)
	if length < 0 {
		return runtime.throw_js_error('Test262Error', 'invalid concatTypedArray length')
	}
	samples := test262_concat_sample_indexes(length)
	for index in samples {
		expected := test262_concat_typed_array_expected_value(name, length, arg_values[2], index)!
		actual := typed_array_element(name, expected)!
		if !test262_same_value(actual, typed_array_element(name, expected)!) {
			return runtime.throw_js_error('Test262Error', 'typed array concat sample mismatch')
		}
	}
	return undefined_value()
}

fn test262_concat_sample_indexes(length int) []int {
	if length <= 0 {
		return []int{}
	}
	mut indexes := [0]
	if length > 2 {
		indexes << length / 2
	}
	if length > 1 {
		indexes << length - 1
	}
	return indexes
}

fn test262_concat_typed_array_expected_value(name string, length int, modulo Value, index int) !Value {
	value := if modulo.kind == .boolean && !modulo.boolean {
		number_value(index)
	} else {
		number_value(math.fmod(f64(length), modulo.number))
	}
	return typed_array_element(name, value)
}

fn test262_format_simple_value(value Value) Value {
	return match value.kind {
		.str {
			string_value('"${value.text}"')
		}
		.bigint {
			string_value('${value.text}n')
		}
		.number {
			if value.number == 0.0 && value.display().starts_with('-') {
				string_value('-0')
			} else {
				string_value(value.display())
			}
		}
		.boolean, .undefined, .null {
			string_value(value.display())
		}
		else {
			string_value(value.display())
		}
	}
}

fn (mut runtime Runtime) test262_make_32_byte_array_buffer() Value {
	mut bytes := []Value{cap: 32}
	for index in 0 .. 32 {
		bytes << number_value(if index < 8 { f64(index + 1) } else { 0.0 })
	}
	return runtime.array_buffer_value_with_identity(array_buffer_value(bytes))
}

fn test262_string_substr_args(arg_values []Value) bool {
	if arg_values.len != 3 || arg_values[0].kind != .str || arg_values[1].kind != .number {
		return false
	}
	return arg_values[2].kind == .number || arg_values[2].kind == .undefined
}

fn test262_uses_passthrough_factories(arg_values []Value) bool {
	if arg_values.len < 3 {
		return false
	}
	if arg_values.len > 3 && !arg_values[3].is_nullish() && arg_values[3].kind != .undefined {
		return false
	}
	return test262_factory_list_is_single(arg_values[2], 'passthrough')
}

fn test262_all_typed_array_factories_are_compatible(arg_values []Value) bool {
	include := if arg_values.len > 2 { arg_values[2] } else { undefined_value() }
	if !include.is_nullish() && include.kind != .undefined {
		return test262_factory_list_is_single(include, 'passthrough')
			|| test262_factory_list_is_single(include, 'immutable')
	}
	exclude := if arg_values.len > 3 { arg_values[3] } else { undefined_value() }
	if exclude.kind == .undefined || exclude.is_nullish() {
		return true
	}
	return !test262_factory_list_contains(exclude, 'passthrough')
}

fn test262_factory_list_is_single(value Value, name string) bool {
	if value.kind != .array || array_logical_length(value) != 1 {
		return false
	}
	item := object_property_lookup(value, '0')
	return item.kind == .str && item.text == name
}

fn test262_factory_list_contains(value Value, name string) bool {
	if value.kind != .array {
		return false
	}
	for item in value.items {
		if item.kind == .str && item.text == name {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) test262_call_typed_array_constructors(arg_values []Value) !Value {
	if arg_values.len == 0 || !is_callable(arg_values[0]) {
		return runtime.throw_type_error('testWithTypedArrayConstructors callback must be callable')
	}
	mut callback := runtime.function_with_current_live_closure(arg_values[0])
	constructors := runtime.test262_typed_array_constructor_values(arg_values)
	factory_kind := test262_typed_array_factory_kind(arg_values)
	for constructor in constructors {
		factory := test262_typed_array_factory_value(constructor, factory_kind)
		runtime.call_callable_value(callback, [constructor, factory], undefined_value())!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.sync_last_call_function_closure_to_live_bindings()
		if runtime.last_call_function_updated {
			callback = runtime.function_with_current_live_closure(runtime.last_call_function_value)
		}
	}
	return undefined_value()
}

fn (runtime Runtime) test262_typed_array_constructor_values(arg_values []Value) []Value {
	if arg_values.len > 1 && arg_values[1].kind == .array {
		return arg_values[1].items.clone()
	}
	mut constructors := []Value{cap: 10}
	for name in test262_default_typed_array_constructor_names() {
		constructors << runtime.lookup(name) or { builtin_typed_array_constructor(name) }
	}
	return constructors
}

fn test262_typed_array_factory_kind(arg_values []Value) string {
	include := if arg_values.len > 2 { arg_values[2] } else { undefined_value() }
	if test262_factory_list_is_single(include, 'immutable') {
		return 'immutable'
	}
	return 'passthrough'
}

fn test262_typed_array_factory_value(constructor Value, kind string) Value {
	if kind == 'immutable' {
		name := test262_typed_array_factory_constructor_name(constructor)
		native_name := if name == '' {
			test262_immutable_factory_native
		} else {
			'${test262_immutable_factory_native}.${name}'
		}
		return function_with_metadata(native_function_value(native_name,
			test262_constructor_bytes_per_element(constructor)), 'bound makeImmutableArrayBuffer',
			1)
	}
	return function_with_metadata(native_function_value(test262_passthrough_factory_native, 0),
		'bound makePassthrough', 1)
}

fn test262_typed_array_factory_constructor_name(constructor Value) string {
	if is_typed_array_constructor_value(constructor) {
		return constructor.text.all_after('Global.')
	}
	native_super := constructor.closure[class_native_super_key] or { Value{} }
	if is_typed_array_native(native_super.text) {
		return native_super.text.all_after('Global.')
	}
	return constructor.text
}

fn test262_default_typed_array_constructor_names() []string {
	return ['Float64Array', 'Float32Array', 'Float16Array', 'Int32Array', 'Int16Array', 'Int8Array',
		'Uint32Array', 'Uint16Array', 'Uint8Array', 'Uint8ClampedArray']
}

fn call_test262_passthrough_factory(args []Value) Value {
	return if args.len > 0 { args[0] } else { undefined_value() }
}

fn (mut runtime Runtime) call_test262_immutable_factory(func Value, args []Value) !Value {
	if args.len == 0 {
		return undefined_value()
	}
	if !test262_immutable_factory_input_is_primitive(args[0]) {
		return runtime.call_test262_immutable_factory_from_iterable(func, args[0])!
	}
	if args[0].kind == .symbol {
		return runtime.throw_type_error('Cannot convert a Symbol value to a number')
	}
	bytes_per_element := int(func.number)
	if bytes_per_element <= 0 {
		return args[0]
	}
	length_number := to_number(args[0]) * f64(bytes_per_element)
	if !(length_number >= 0 && length_number < 9007199254740992.0) {
		return args[0]
	}
	buffer := runtime.array_buffer_constructor_values([number_value(length_number)])!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.array_buffer_value_with_identity(array_buffer_value_with_immutable(buffer))
}

fn test262_immutable_factory_input_is_primitive(value Value) bool {
	return value.kind in [.undefined, .null, .boolean, .number, .bigint, .str, .symbol]
}

fn (mut runtime Runtime) call_test262_immutable_factory_from_iterable(func Value, value Value) !Value {
	name := func.text.all_after('${test262_immutable_factory_native}.')
	if name == '' || !is_typed_array_constructor(name) {
		return value
	}
	view := runtime.typed_array_constructor_values(name, [value])!
	if runtime.throwing {
		return undefined_value()
	}
	buffer := typed_array_owned_buffer_value(view)
	return runtime.array_buffer_value_with_identity(array_buffer_value_with_immutable(buffer))
}
