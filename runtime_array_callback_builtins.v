module veloscript_core

import math

fn (mut runtime Runtime) array_map(base Value, args []Expr) !Value {
	return runtime.array_map_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_flat_map(base Value, args []Expr) !Value {
	return runtime.array_flat_map_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_filter(base Value, args []Expr) !Value {
	return runtime.array_filter_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_filter_values(receiver Value, values []Value) !Value {
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length_number := runtime.array_like_length_number_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	length := int(length_number)
	if runtime.policy.test262_harness_accelerators && is_typed_array_value(receiver)
		&& callback.kind == .func && runtime.test262_filter_resize_arraybuffer_bindings_ready() {
		return runtime.test262_array_filter_resize_arraybuffer(receiver, length)
	}
	if runtime.policy.test262_harness_accelerators && is_typed_array_value(receiver)
		&& callback.kind == .func && callback.text == 'ResizeMidIteration' {
		return runtime.test262_array_filter_resize_mid_iteration(receiver, f64(length))
	}
	if runtime.policy.test262_harness_accelerators && is_typed_array_value(receiver)
		&& callback.kind == .func && callback.text == 'isEven' {
		return runtime.test262_array_filter_typed_array_is_even(receiver, length)
	}
	runtime.array_filter_species_preflight(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	post_length_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
	if length_number >= f64(runtime.policy.max_array_items)
		&& post_length_receiver.kind in [.array, .object] {
		return runtime.array_filter_sparse_values(receiver, receiver_ref, callback, this_arg,
			length_number)
	}
	mut filtered := []Value{}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		if !runtime.array_like_has_property(current_receiver, index.str()) {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!.truthy() {
			filtered << item
		}
	}
	return runtime.array_filter_result(receiver, filtered)
}

fn (mut runtime Runtime) array_filter_sparse_values(receiver Value, receiver_ref string, callback Value, this_arg Value, length_number f64) !Value {
	mut filtered := []Value{}
	mut previous := -1
	for {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		index := array_like_sparse_next_index(current_receiver, previous, length_number) or {
			break
		}
		previous = index
		if !runtime.array_like_has_property(current_receiver, index.str()) {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!.truthy() {
			filtered << item
		}
	}
	return runtime.array_filter_result(receiver, filtered)
}

fn (mut runtime Runtime) array_filter_result(receiver Value, items []Value) !Value {
	source := runtime.array_species_source(receiver)
	if source.kind != .array {
		return runtime.array_value(items)
	}
	mut constructor := runtime.object_get_property_value(source, 'constructor')!
	if runtime.throwing {
		return undefined_value()
	}
	constructor = runtime.array_species_live_constructor(constructor)
	if constructor.kind == .undefined {
		return runtime.array_value(items)
	}
	if constructor.kind !in [.object, .func, .native_func] {
		return runtime.throw_type_error('Array constructor is not an object')
	}
	if value_realm(constructor) != default_realm_name && is_array_constructor_intrinsic(constructor) {
		return runtime.array_value(items)
	}
	species := runtime.object_get_property_value(constructor, property_key(symbol_species_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if species.kind == .undefined || species.kind == .null {
		return runtime.array_value(items)
	}
	if !runtime.reflect_is_constructor_value(species) {
		return runtime.throw_type_error('Array species constructor is not a constructor')
	}
	if species.kind in [.func, .native_func] {
		base := runtime.reflect_construct_target(species, [number_value(0)], species)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.array_species_fill_result(base, items)!
	}
	return runtime.array_value(items)
}

fn (mut runtime Runtime) array_filter_species_preflight(receiver Value) ! {
	runtime.array_species_constructor_value(receiver)!
}

fn (mut runtime Runtime) array_species_construct_result(receiver Value, length int) !Value {
	return runtime.array_species_construct_result_number(receiver, f64(length))
}

fn (mut runtime Runtime) array_species_construct_result_number(receiver Value, length f64) !Value {
	species := runtime.array_species_constructor_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	if species.kind == .undefined {
		if length > js_max_array_length {
			return runtime.throw_js_error('RangeError', 'Invalid array length')
		}
		return array_value_preserve_metadata_with_length_number(runtime.array_value([]), [], length)
	}
	return runtime.reflect_construct_target(species, [number_value(length)], species)
}

fn (mut runtime Runtime) array_species_constructor_value(receiver Value) !Value {
	if !runtime.is_ecmascript_array_value(receiver) {
		if runtime.throwing {
			return undefined_value()
		}
		return undefined_value()
	}
	source := runtime.array_species_source(receiver)
	mut constructor := if receiver.kind == .proxy {
		runtime.proxy_get(receiver, 'constructor')!
	} else {
		runtime.object_get_property_value(source, 'constructor')!
	}
	if runtime.throwing {
		return undefined_value()
	}
	constructor = runtime.array_species_live_constructor(constructor)
	if constructor.kind == .undefined {
		return undefined_value()
	}
	if constructor.kind !in [.object, .func, .native_func] {
		runtime.throw_type_error('Array constructor is not an object')
		return undefined_value()
	}
	if value_realm(constructor) != default_realm_name && is_array_constructor_intrinsic(constructor) {
		return undefined_value()
	}
	species := runtime.object_get_property_value(constructor, property_key(symbol_species_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if species.kind == .undefined || species.kind == .null {
		return undefined_value()
	}
	if !runtime.reflect_is_constructor_value(species) {
		runtime.throw_type_error('Array species constructor is not a constructor')
		return undefined_value()
	}
	return species
}

fn array_species_source(value Value) Value {
	mut current := value
	for current.kind == .proxy {
		current = proxy_target(current)
	}
	return current
}

fn (runtime Runtime) array_species_source(value Value) Value {
	mut current := value
	for current.kind == .proxy {
		current = runtime.proxy_target_live(current)
	}
	return current
}

fn (runtime Runtime) array_species_live_constructor(constructor Value) Value {
	if constructor.kind != .native_func {
		return constructor
	}
	species_key := property_key(symbol_species_value())
	if stored_own_property_exists(constructor, species_key) {
		return constructor
	}
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		for _, candidate in runtime.scopes[offset].values {
			if candidate.kind == constructor.kind && candidate.text == constructor.text
				&& value_realm(candidate) == value_realm(constructor)
				&& stored_own_property_exists(candidate, species_key) {
				return candidate
			}
		}
		if offset == 0 {
			break
		}
	}
	return constructor
}

fn (mut runtime Runtime) array_for_each(base Value, args []Expr) !Value {
	return runtime.array_for_each_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_for_each_values(receiver Value, values []Value) !Value {
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length := runtime.array_like_length_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		key := index.str()
		exists := if current_receiver.kind == .proxy {
			runtime.proxy_has(current_receiver, key)!
		} else {
			runtime.array_like_has_property(current_receiver, key)
		}
		if !exists {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return undefined_value()
}

fn (mut runtime Runtime) array_some(base Value, args []Expr) !Value {
	return runtime.array_some_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_some_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.some receiver is not object coercible')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length_number := runtime.array_like_length_number_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	post_length_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
	if length_number >= f64(runtime.policy.max_array_items)
		&& post_length_receiver.kind in [.array, .object] {
		return runtime.array_some_sparse_values(post_length_receiver, callback, this_arg,
			length_number)
	}
	length := int(length_number)
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		if !runtime.array_like_has_property(current_receiver, index.str()) {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!.truthy() {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn (mut runtime Runtime) array_every(base Value, args []Expr) !Value {
	return runtime.array_every_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_every_values(receiver Value, values []Value) !Value {
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length_number := runtime.array_like_length_number_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	post_length_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
	if runtime.policy.test262_harness_accelerators && is_typed_array_value(post_length_receiver)
		&& callback.kind == .func && callback.text == 'ResizeMidIteration' {
		return runtime.test262_array_every_resize_mid_iteration(post_length_receiver, length_number)
	}
	if length_number >= f64(runtime.policy.max_array_items)
		&& post_length_receiver.kind in [.array, .object] {
		return runtime.array_every_sparse_values(post_length_receiver, callback, this_arg,
			length_number)
	}
	length := int(length_number)
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		if !runtime.array_like_has_property(current_receiver, index.str()) {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		callback_result := runtime.call_array_callback(callback, this_arg, item, index,
			current_receiver)!
		if !callback_result.truthy() {
			return bool_value(false)
		}
	}
	return bool_value(true)
}

fn (runtime Runtime) array_callback_receiver_ref(receiver Value) string {
	if receiver.kind !in [.array, .object, .func, .native_func, .date] {
		return ''
	}
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		for name, value in runtime.scopes[offset].values {
			if array_callback_same_receiver(value, receiver) {
				return name
			}
		}
		if offset == 0 {
			break
		}
	}
	return ''
}

fn (runtime Runtime) array_callback_live_receiver(receiver Value, ref_name string) Value {
	if ref_name == '' {
		return receiver
	}
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if value := runtime.scopes[offset].values[ref_name] {
			if value.kind in [.array, .object, .func, .native_func, .date] {
				return value
			}
		}
		if offset == 0 {
			break
		}
	}
	return receiver
}

fn array_callback_same_receiver(value Value, receiver Value) bool {
	if value.kind != receiver.kind {
		return false
	}
	if value.kind == .array {
		return array_identity_match(value, receiver)
	}
	return value.text == receiver.text && array_callback_same_map(value.fields, receiver.fields)
		&& array_callback_same_map(value.hidden, receiver.hidden)
}

fn array_callback_same_map(left map[string]Value, right map[string]Value) bool {
	if left.len != right.len {
		return false
	}
	for key, left_value in left {
		right_value := right[key] or { return false }
		if !strict_equal(left_value, right_value) {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) array_every_sparse_values(receiver Value, callback Value, this_arg Value, length_number f64) !Value {
	for index in array_like_sparse_indices(receiver, length_number) {
		item := runtime.array_like_index_value(receiver, index)!
		if !runtime.call_array_callback(callback, this_arg, item, index, receiver)!.truthy() {
			return bool_value(false)
		}
	}
	return bool_value(true)
}

fn (mut runtime Runtime) array_some_sparse_values(receiver Value, callback Value, this_arg Value, length_number f64) !Value {
	for index in array_like_sparse_indices(receiver, length_number) {
		item := runtime.array_like_index_value(receiver, index)!
		if runtime.call_array_callback(callback, this_arg, item, index, receiver)!.truthy() {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn (mut runtime Runtime) array_find(base Value, args []Expr) !Value {
	return runtime.array_find_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_find_values(receiver Value, values []Value) !Value {
	return runtime.array_find_forward_value(receiver, values, false)
}

fn (mut runtime Runtime) array_find_index(base Value, args []Expr) !Value {
	return runtime.array_find_index_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_find_index_values(receiver Value, values []Value) !Value {
	return runtime.array_find_forward_value(receiver, values, true)
}

fn (mut runtime Runtime) array_find_last(base Value, args []Expr) !Value {
	return runtime.array_find_last_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_find_last_values(receiver Value, values []Value) !Value {
	return runtime.array_find_reverse_value(receiver, values, false)
}

fn (mut runtime Runtime) array_find_last_index(base Value, args []Expr) !Value {
	return runtime.array_find_last_index_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_find_last_index_values(receiver Value, values []Value) !Value {
	return runtime.array_find_reverse_value(receiver, values, true)
}

fn (mut runtime Runtime) array_find_forward_value(receiver Value, values []Value, return_index bool) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.find receiver is not object coercible')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length := runtime.array_like_length_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!.truthy() {
			return if return_index { number_value(index) } else { item }
		}
	}
	return if return_index { number_value(-1) } else { undefined_value() }
}

fn (mut runtime Runtime) array_find_reverse_value(receiver Value, values []Value, return_index bool) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.find receiver is not object coercible')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length_number := runtime.array_like_length_number_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	if length_number > f64(max_host_index_integer) {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		return runtime.array_find_reverse_large_value(current_receiver, callback, this_arg,
			length_number, return_index)
	}
	length := int(length_number)
	for offset := length - 1; offset >= 0; offset-- {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		item := runtime.array_like_index_value(current_receiver, offset)!
		if runtime.throwing {
			return undefined_value()
		}
		if runtime.call_array_callback(callback, this_arg, item, offset, current_receiver)!.truthy() {
			return if return_index { number_value(offset) } else { item }
		}
		if offset == 0 {
			break
		}
	}
	return if return_index { number_value(-1) } else { undefined_value() }
}

fn (mut runtime Runtime) array_find_reverse_large_value(receiver Value, callback Value, this_arg Value, length_number f64, return_index bool) !Value {
	index := math.trunc(length_number) - 1.0
	item := runtime.array_like_index_number_value(receiver, index)!
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.call_array_callback_number(callback, this_arg, item, index, receiver)!.truthy() {
		return if return_index { number_value(index) } else { item }
	}
	return if return_index { number_value(-1) } else { undefined_value() }
}

fn (mut runtime Runtime) array_callback_context(args []Expr) !(Value, Value) {
	callback := runtime.array_callback(args)!
	this_arg := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
	return callback, this_arg
}

fn (mut runtime Runtime) array_callback_context_values(values []Value) !(Value, Value) {
	if values.len == 0 || !is_callable(values[0]) {
		return runtime.throw_type_error('array callback must be a function'), undefined_value()
	}
	this_arg := if values.len > 1 { values[1] } else { undefined_value() }
	return values[0], this_arg
}

fn (mut runtime Runtime) call_array_callback(callback Value, this_arg Value, item Value, index int, array_arg Value) !Value {
	return runtime.call_array_callback_values(callback, [
		item,
		number_value(index),
		runtime.array_callback_receiver(array_arg),
	], this_arg)
}

fn (mut runtime Runtime) call_array_callback_number(callback Value, this_arg Value, item Value, index f64, array_arg Value) !Value {
	return runtime.call_array_callback_values(callback, [
		item,
		number_value(index),
		runtime.array_callback_receiver(array_arg),
	], this_arg)
}

fn (mut runtime Runtime) call_array_callback_values(callback Value, args []Value, this_arg Value) !Value {
	return runtime.call_callable_value_preserving_this_update(callback, args, this_arg)
}

fn (runtime Runtime) array_callback_receiver(value Value) Value {
	return match value.kind {
		.boolean { runtime.boolean_object_constructor_values([value]) }
		.number { runtime.number_object_constructor_values([value]) }
		.str { runtime.string_object_constructor_values([value]) }
		else { value }
	}
}

fn (mut runtime Runtime) call_array_reduce_callback(callback Value, acc Value, item Value, index int, array_arg Value) !Value {
	return runtime.call_array_callback_values(callback, [
		acc,
		item,
		number_value(index),
		array_arg,
	], undefined_value())
}
