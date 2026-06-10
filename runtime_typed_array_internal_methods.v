module veloscript_core

import math

struct TypedArrayNumericIndex {
	value      f64
	minus_zero bool
}

struct TypedArrayDefinePropertyOutcome {
	handled bool
	result  DefinePropertyRuntimeResult
}

fn typed_array_canonical_numeric_index_string(key string) ?TypedArrayNumericIndex {
	if key == '-0' {
		return TypedArrayNumericIndex{
			minus_zero: true
		}
	}
	if key == 'Infinity' {
		return TypedArrayNumericIndex{
			value: math.inf(1)
		}
	}
	if key == '-Infinity' {
		return TypedArrayNumericIndex{
			value: math.inf(-1)
		}
	}
	if key == 'NaN' {
		return TypedArrayNumericIndex{
			value: math.nan()
		}
	}
	if key == '' || key.starts_with('+') {
		return none
	}
	number := key.f64()
	if trim_number(number) != key {
		if !typed_array_decimal_key_is_canonical(key, number) {
			return none
		}
	}
	return TypedArrayNumericIndex{
		value: number
	}
}

fn typed_array_decimal_key_is_canonical(key string, number f64) bool {
	if !key.contains('.') || key.contains('e') || key.contains('E') {
		return false
	}
	if is_nan_number(number) || !is_finite_number(number) || number == math.trunc(number) {
		return false
	}
	abs_value := math.abs(number)
	if abs_value < 0.000001 || abs_value >= 1.0e21 {
		return false
	}
	if key.ends_with('.') || key.ends_with('0') || key.starts_with('.') || key.starts_with('-.') {
		return false
	}
	unsigned := if key.starts_with('-') { key[1..] } else { key }
	integer := unsigned.all_before('.')
	fraction := unsigned.all_after('.')
	if integer == '' || fraction == '' {
		return false
	}
	if integer.len > 1 && integer.starts_with('0') {
		return false
	}
	for ch in integer + fraction {
		if ch < `0` || ch > `9` {
			return false
		}
	}
	return true
}

fn (runtime Runtime) typed_array_is_valid_integer_index(view Value, index TypedArrayNumericIndex) bool {
	if index.minus_zero || is_nan_number(index.value) || !is_finite_number(index.value) {
		return false
	}
	if index.value != math.trunc(index.value) || index.value < 0 {
		return false
	}
	if buffer := runtime.typed_array_backing_buffer(view) {
		if runtime.array_buffer_is_detached(buffer) {
			return false
		}
	}
	if runtime.typed_array_view_out_of_bounds(view) {
		return false
	}
	length := runtime.typed_array_current_length(view)
	return index.value < f64(length)
}

fn (mut runtime Runtime) typed_array_property_index_value(view Value, index int) !Value {
	if index < 0 {
		return undefined_value()
	}
	if buffer := runtime.typed_array_backing_buffer(view) {
		if runtime.array_buffer_is_detached(buffer) {
			return undefined_value()
		}
	}
	if runtime.typed_array_view_out_of_bounds(view)
		|| index >= runtime.typed_array_current_length(view) {
		return undefined_value()
	}
	return runtime.typed_array_current_index_value(view, index)
}

fn (mut runtime Runtime) typed_array_own_property(view Value, key string) !OwnProperty {
	numeric_index := typed_array_canonical_numeric_index_string(key) or {
		return own_property(view, key)
	}
	if !runtime.typed_array_is_valid_integer_index(view, numeric_index) {
		return OwnProperty{}
	}
	value := runtime.typed_array_property_index_value(view, int(numeric_index.value))!
	if value.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        value
		writable:     true
		enumerable:   true
		configurable: true
	}
}

fn (mut runtime Runtime) typed_array_has_property(view Value, key string) !bool {
	if numeric_index := typed_array_canonical_numeric_index_string(key) {
		return runtime.typed_array_is_valid_integer_index(view, numeric_index)
	}
	if has_own_property(view, key) {
		return true
	}
	if prototype := runtime.live_stored_prototype(view) {
		return runtime.has_property_runtime(prototype, key)!
	}
	return runtime.typed_array_default_prototype_has_property(view.text, key)!
}

fn (mut runtime Runtime) typed_array_default_prototype_has_property(name string, key string) !bool {
	if prototype := runtime.live_typed_array_constructor_prototype(name) {
		if runtime.has_property_runtime(prototype, key)! {
			return true
		}
	}
	intrinsic_reference :=
		runtime.live_identity_value(builtin_typed_array_intrinsic_prototype_reference())
	if runtime.has_property_runtime(intrinsic_reference, key)! {
		return true
	}
	intrinsic := runtime.current_constructor_prototype('TypedArray',
		builtin_typed_array_intrinsic_prototype_object())
	if runtime.has_property_runtime(intrinsic, key)! {
		return true
	}
	if typed_array_instance_has_prototype_property(name, key) {
		return true
	}
	prototype := runtime.current_constructor_prototype(name,
		builtin_typed_array_prototype_object(name))
	return runtime.has_property_runtime(prototype, key)!
}

fn (runtime Runtime) live_typed_array_constructor_prototype(name string) ?Value {
	native_name := 'Global.${name}'
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		for _, candidate in runtime.scopes[offset].values {
			if candidate.kind != .native_func || candidate.text != native_name {
				continue
			}
			prototype := runtime.live_identity_value(object_property_lookup(candidate, 'prototype'))
			if is_object_like_prototype(prototype) {
				return prototype
			}
		}
	}
	return none
}

fn (runtime Runtime) typed_array_key_names(view Value) []string {
	length := runtime.typed_array_current_length(view)
	mut keys := []string{cap: length + view.fields.len}
	for index in 0 .. length {
		keys << index.str()
	}
	mut key_index := property_key_index_for(keys)
	for key in sorted_property_keys(string_property_keys(view.fields)) {
		append_unique_property_key(mut keys, key, mut key_index)
	}
	for key in sorted_property_keys(hidden_enumerable_property_keys(view)) {
		append_unique_property_key(mut keys, key, mut key_index)
	}
	return keys
}

fn (runtime Runtime) typed_array_own_keys(view Value) []Value {
	return string_values_with_symbols_owned(runtime.typed_array_own_property_names(view),
		typed_array_own_property_symbols(view))
}

fn (runtime Runtime) typed_array_own_property_names(view Value) []string {
	length := runtime.typed_array_current_length(view)
	mut keys := []string{cap: length + view.fields.len + view.hidden.len}
	for index in 0 .. length {
		keys << index.str()
	}
	mut index := property_key_index_for(keys)
	for key in typed_array_ordered_string_keys(view) {
		append_unique_property_key(mut keys, key, mut index)
	}
	return keys
}

fn typed_array_ordered_string_keys(view Value) []string {
	return typed_array_ordered_property_keys(view, typed_array_own_string_property_keys(view),
		false)
}

fn typed_array_own_property_symbols(view Value) []Value {
	return typed_array_ordered_property_keys(view, typed_array_own_symbol_property_keys(view), true).map(symbol_from_property_key(it))
}

fn typed_array_ordered_property_keys(view Value, default_value []string, symbols bool) []string {
	mut ordered := []string{cap: default_value.len}
	default_value_index := property_key_index_for(default_value)
	mut ordered_index := property_key_index_for(ordered)
	for key in property_order_keys(view.hidden) {
		if property_key_seen(default_value, default_value_index, key)
			&& is_symbol_property_key(key) == symbols {
			append_unique_property_key(mut ordered, key, mut ordered_index)
		}
	}
	for key in sorted_property_keys(default_value) {
		append_unique_property_key(mut ordered, key, mut ordered_index)
	}
	return ordered
}

fn typed_array_own_string_property_keys(view Value) []string {
	mut keys := []string{cap: view.fields.len + view.hidden.len}
	mut index := property_key_index_for(keys)
	for key, _ in view.fields {
		if typed_array_own_key_is_ordinary_string(key) {
			append_unique_property_key(mut keys, key, mut index)
		}
	}
	for key, _ in view.hidden {
		if is_internal_storage_key(key) {
			continue
		}
		if is_accessor_storage_key(key) {
			visible := accessor_visible_key(key)
			if typed_array_own_key_is_ordinary_string(visible) {
				append_unique_property_key(mut keys, visible, mut index)
			}
			continue
		}
		if typed_array_own_key_is_ordinary_string(key) {
			append_unique_property_key(mut keys, key, mut index)
		}
	}
	return keys
}

fn typed_array_own_symbol_property_keys(view Value) []string {
	mut keys := []string{cap: view.fields.len + view.hidden.len}
	mut index := property_key_index_for(keys)
	for key, _ in view.fields {
		if is_symbol_property_key(key) {
			append_unique_property_key(mut keys, key, mut index)
		}
	}
	for key, _ in view.hidden {
		if is_internal_storage_key(key) {
			continue
		}
		if is_symbol_property_key(key) {
			append_unique_property_key(mut keys, key, mut index)
		}
	}
	return keys
}

fn typed_array_own_key_is_ordinary_string(key string) bool {
	if is_symbol_property_key(key) || is_internal_storage_key(key) {
		return false
	}
	if _ := typed_array_canonical_numeric_index_string(key) {
		return false
	}
	return true
}

fn (mut runtime Runtime) typed_array_define_own_property_values(args []Expr, target Value, key string, descriptor Value, throw_on_failure bool) !TypedArrayDefinePropertyOutcome {
	index := typed_array_canonical_numeric_index_string(key) or {
		return TypedArrayDefinePropertyOutcome{}
	}
	if !runtime.typed_array_is_valid_integer_index(target, index) {
		return runtime.typed_array_reject_define_property(target, throw_on_failure,
			'Cannot define TypedArray numeric index')
	}
	if stored_own_property_exists(descriptor, 'get')
		|| stored_own_property_exists(descriptor, 'set') {
		return runtime.typed_array_reject_define_property(target, throw_on_failure,
			'Cannot define TypedArray accessor index')
	}
	if typed_array_descriptor_boolean_is(descriptor, 'configurable', false) {
		return runtime.typed_array_reject_define_property(target, throw_on_failure,
			'Cannot define non-configurable TypedArray index')
	}
	if typed_array_descriptor_boolean_is(descriptor, 'enumerable', false) {
		return runtime.typed_array_reject_define_property(target, throw_on_failure,
			'Cannot define non-enumerable TypedArray index')
	}
	if typed_array_descriptor_boolean_is(descriptor, 'writable', false) {
		return runtime.typed_array_reject_define_property(target, throw_on_failure,
			'Cannot define non-writable TypedArray index')
	}
	if !stored_own_property_exists(descriptor, 'value') {
		return TypedArrayDefinePropertyOutcome{
			handled: true
			result:  DefinePropertyRuntimeResult{
				ok:    true
				value: target
			}
		}
	}
	stored :=
		runtime.typed_array_coerce_element(target.text, descriptor_value(descriptor, 'value'))!
	if runtime.throwing {
		return TypedArrayDefinePropertyOutcome{
			handled: true
			result:  DefinePropertyRuntimeResult{
				value: target
			}
		}
	}
	live_target := runtime.current_first_argument_value(args, target)
	updated := runtime.typed_array_store_current_index(live_target, int(index.value), stored)!
	if runtime.throwing {
		return TypedArrayDefinePropertyOutcome{
			handled: true
			result:  DefinePropertyRuntimeResult{
				value: live_target
			}
		}
	}
	return TypedArrayDefinePropertyOutcome{
		handled: true
		result:  DefinePropertyRuntimeResult{
			ok:    true
			value: updated
		}
	}
}

fn typed_array_descriptor_boolean_is(descriptor Value, key string, expected bool) bool {
	if !stored_own_property_exists(descriptor, key) {
		return false
	}
	return descriptor_value(descriptor, key).truthy() == expected
}

fn (mut runtime Runtime) typed_array_reject_define_property(target Value, throw_on_failure bool, message string) TypedArrayDefinePropertyOutcome {
	if throw_on_failure {
		runtime.throw_type_error(message)
	}
	return TypedArrayDefinePropertyOutcome{
		handled: true
		result:  DefinePropertyRuntimeResult{
			value: target
		}
	}
}
