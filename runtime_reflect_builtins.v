module veloscript_core

import time

fn (mut runtime Runtime) call_reflect_static(name string, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	return match name {
		'defineProperty' { runtime.reflect_define_property(args, values) }
		'deleteProperty' { runtime.reflect_delete_property(args, values) }
		'preventExtensions' { runtime.reflect_prevent_extensions(args, values) }
		'set' { runtime.reflect_set(args, values) }
		'setPrototypeOf' { runtime.reflect_set_prototype_of(args, values) }
		else { runtime.call_reflect_static_values(name, values) }
	}
}

fn (mut runtime Runtime) call_reflect_static_values(name string, values []Value) !Value {
	return match name {
		'has' { runtime.reflect_has_values(values)! }
		'get' { runtime.reflect_get_values(values)! }
		'getOwnPropertyDescriptor' { runtime.reflect_get_own_property_descriptor_values(values)! }
		'getPrototypeOf' { runtime.object_get_prototype_of_values(values)! }
		'ownKeys' { runtime.reflect_own_keys_values(values)! }
		'apply' { runtime.reflect_apply_values(values) }
		'construct' { runtime.reflect_construct_values(values) }
		'defineProperty' { runtime.reflect_define_property_values(values)! }
		'deleteProperty' { runtime.reflect_delete_property_values(values)! }
		'isExtensible' { object_is_extensible_values(values) }
		'preventExtensions' { runtime.reflect_prevent_extensions_values(values) }
		'set' { runtime.reflect_set_values(values)! }
		'setPrototypeOf' { reflect_set_prototype_of_values(values) }
		else { error('unsupported Reflect.${name}') }
	}
}

fn (mut runtime Runtime) reflect_define_property(args []Expr, values []Value) !Value {
	if values.len >= 3 && values[0].kind == .proxy {
		return bool_value(runtime.proxy_define_property(values[0], property_key(values[1]),
			values[2])!)
	}
	outcome := runtime.object_define_property_values_runtime(args, values, false)!
	if runtime.throwing {
		return undefined_value()
	}
	if outcome.ok {
		runtime.assign_reflect_target(args, outcome.value)
	}
	return bool_value(outcome.ok)
}

fn (mut runtime Runtime) reflect_delete_property(args []Expr, values []Value) !Value {
	if values.len >= 2 && values[0].kind == .proxy {
		return bool_value(runtime.proxy_delete_property(values[0], property_key(values[1]))!)
	}
	if values.len < 2 || values[0].kind !in [.object, .array, .func, .native_func, .regexp] {
		return bool_value(false)
	}
	key := runtime.property_key_value(values[1])!
	if runtime.throwing {
		return undefined_value()
	}
	outcome := runtime.delete_value_member_property(values[0], key)!
	if outcome.updated {
		runtime.assign_reflect_target(args, outcome.value)
	}
	return bool_value(outcome.ok)
}

fn (mut runtime Runtime) reflect_prevent_extensions(args []Expr, values []Value) !Value {
	result := runtime.object_prevent_extensions_values(values) or { return bool_value(false) }
	runtime.assign_reflect_target(args, result)
	return bool_value(true)
}

fn (mut runtime Runtime) reflect_set_prototype_of(args []Expr, values []Value) !Value {
	result := object_set_prototype_of_values(values) or { return bool_value(false) }
	runtime.assign_reflect_target(args, result)
	return bool_value(true)
}

fn (mut runtime Runtime) reflect_set(args []Expr, values []Value) !Value {
	if values.len >= 3 && values[0].kind == .proxy {
		receiver := if args.len > 0 && args[0].kind == .identifier { args[0].value } else { '' }
		runtime.proxy_set_member(receiver, values[0], property_key(values[1]), values[2])!
		return bool_value(true)
	}
	if values.len < 3 || !reflect_can_set_target(values[0]) {
		return bool_value(false)
	}
	key := property_key(values[1])
	if values[0].kind == .array && key == 'length' {
		ok := runtime.reflect_set_array_length(args, values[0], values[2])!
		if runtime.throwing {
			return undefined_value()
		}
		return bool_value(ok)
	}
	receiver := if values.len > 3 { values[3] } else { values[0] }
	target_ref := if args.len > 0 && args[0].kind == .identifier { args[0].value } else { '' }
	receiver_ref := if args.len > 3 && args[3].kind == .identifier {
		args[3].value
	} else {
		target_ref
	}
	typed_array_outcome := runtime.typed_array_set_property_with_refs(values[0], key, values[2],
		receiver, target_ref, receiver_ref)!
	if typed_array_outcome.handled {
		runtime.assign_reflect_set_outcome(args, typed_array_outcome)!
		if runtime.throwing {
			return undefined_value()
		}
		return bool_value(typed_array_outcome.ok)
	}
	prototype_outcome := runtime.typed_array_set_via_prototype_with_refs(values[0], key, values[2],
		receiver, receiver_ref)!
	if prototype_outcome.handled {
		runtime.assign_reflect_set_outcome(args, prototype_outcome)!
		if runtime.throwing {
			return undefined_value()
		}
		return bool_value(prototype_outcome.ok)
	}
	if runtime.object_set_property_value_with_receiver(values[0], key, values[2], receiver)! {
		return bool_value(true)
	}
	if values[0].kind != .object {
		return bool_value(false)
	}
	if !object_allows_property_write(values[0], key) {
		return bool_value(false)
	}
	mut fields := values[0].fields.clone()
	mut hidden := values[0].hidden.clone()
	if key in hidden {
		hidden[key] = values[2]
	} else {
		fields[key] = values[2]
	}
	runtime.assign_reflect_target(args, object_value_preserve_prototype(fields, hidden, values[0]))
	return bool_value(true)
}

fn (mut runtime Runtime) assign_reflect_target(args []Expr, value Value) {
	if args.len > 0 && args[0].kind == .identifier {
		runtime.assign_name(args[0].value, value)
	}
}

fn (mut runtime Runtime) assign_reflect_set_outcome(args []Expr, outcome TypedArraySetOutcome) ! {
	if outcome.target_updated {
		runtime.assign_reflect_target(args, outcome.target)
	}
	if outcome.receiver_updated {
		if args.len > 3 && args[3].kind == .identifier {
			runtime.assign_name(args[3].value, outcome.receiver)
		} else if args.len > 0 {
			runtime.assign_reflect_target(args, outcome.receiver)
		}
	}
}

fn (mut runtime Runtime) reflect_has_values(values []Value) !Value {
	if values.len < 2 {
		return bool_value(false)
	}
	key := runtime.property_key_value(values[1])!
	if runtime.throwing {
		return undefined_value()
	}
	if values[0].kind == .proxy {
		return bool_value(runtime.proxy_has(values[0], key)!)
	}
	return bool_value(runtime.has_property_runtime(values[0], key)!)
}

fn (mut runtime Runtime) reflect_get_values(values []Value) !Value {
	if values.len < 2 {
		return undefined_value()
	}
	if values[0].kind == .proxy {
		return runtime.proxy_get(values[0], property_key(values[1]))!
	}
	receiver := if values.len > 2 { values[2] } else { values[0] }
	return runtime.reflect_get_with_receiver(values[0], property_key(values[1]), receiver)!
}

fn reflect_get(base Value, key string) Value {
	return match base.kind {
		.object, .func, .native_func {
			object_property_lookup(base, key)
		}
		.array {
			if key == 'length' {
				number_value(base.items.len)
			} else {
				object_property_value(base, key)
			}
		}
		.str {
			if key == 'length' {
				number_value(base.text.len)
			} else {
				object_property_value(base, key)
			}
		}
		else {
			undefined_value()
		}
	}
}

fn (mut runtime Runtime) reflect_get_with_receiver(base Value, key string, receiver Value) !Value {
	return match base.kind {
		.object, .func, .native_func {
			runtime.object_get_property_value_with_receiver(base, key, receiver)!
		}
		.array {
			if is_typed_array_value(base) {
				runtime.typed_array_get_property(base, key, receiver)!
			} else if key == 'length' {
				number_value(base.items.len)
			} else {
				runtime.object_get_property_value_with_receiver(base, key, receiver)!
			}
		}
		.str {
			if key == 'length' {
				number_value(base.text.len)
			} else {
				runtime.object_get_property_value_with_receiver(base, key, receiver)!
			}
		}
		else {
			undefined_value()
		}
	}
}

fn (mut runtime Runtime) reflect_get_own_property_descriptor_values(values []Value) !Value {
	if values.len >= 2 && values[0].kind == .proxy {
		return runtime.proxy_get_own_property_descriptor(values[0], property_key(values[1]))!
	}
	if values.len >= 2 && is_typed_array_value(values[0]) {
		property := runtime.typed_array_own_property(values[0], property_key(values[1]))!
		return own_property_descriptor_value(property)
	}
	if values.len >= 2 {
		if property := runtime.global_object_own_property(values[0], property_key(values[1])) {
			return own_property_descriptor_value(property)
		}
	}
	return object_get_own_property_descriptor_values(values)
}

fn (mut runtime Runtime) reflect_define_property_values(values []Value) !Value {
	if values.len >= 3 && values[0].kind == .proxy {
		return bool_value(runtime.proxy_define_property(values[0], property_key(values[1]),
			values[2])!)
	}
	outcome := runtime.object_define_property_values_runtime([]Expr{}, values, false)!
	if runtime.throwing {
		return undefined_value()
	}
	return bool_value(outcome.ok)
}

fn (mut runtime Runtime) reflect_delete_property_values(values []Value) !Value {
	if values.len >= 2 && values[0].kind == .proxy {
		return bool_value(runtime.proxy_delete_property(values[0], property_key(values[1]))!)
	}
	if values.len < 2 || values[0].kind !in [.object, .array, .func, .native_func, .regexp] {
		return bool_value(false)
	}
	key := runtime.property_key_value(values[1])!
	if runtime.throwing {
		return undefined_value()
	}
	outcome := runtime.delete_value_member_property(values[0], key)!
	return bool_value(outcome.ok)
}

fn (mut runtime Runtime) reflect_prevent_extensions_values(values []Value) !Value {
	runtime.object_prevent_extensions_values(values) or { return bool_value(false) }
	return bool_value(true)
}

fn reflect_set_prototype_of_values(values []Value) Value {
	object_set_prototype_of_values(values) or { return bool_value(false) }
	return bool_value(true)
}

fn (mut runtime Runtime) reflect_set_values(values []Value) !Value {
	if values.len >= 3 && values[0].kind == .proxy {
		runtime.proxy_set_member('', values[0], property_key(values[1]), values[2])!
		return bool_value(true)
	}
	if values.len < 3 || !reflect_can_set_target(values[0]) {
		return bool_value(false)
	}
	key := property_key(values[1])
	if values[0].kind == .array && key == 'length' {
		return bool_value(runtime.reflect_set_array_length([]Expr{}, values[0], values[2])!)
	}
	receiver := if values.len > 3 { values[3] } else { values[0] }
	typed_array_outcome := runtime.typed_array_set_property(values[0], key, values[2], receiver)!
	if typed_array_outcome.handled {
		return bool_value(typed_array_outcome.ok)
	}
	prototype_outcome := runtime.typed_array_set_via_prototype(values[0], key, values[2], receiver)!
	if prototype_outcome.handled {
		return bool_value(prototype_outcome.ok)
	}
	if runtime.object_set_property_value_with_receiver(values[0], key, values[2], receiver)! {
		return bool_value(true)
	}
	if values[0].kind != .object {
		return bool_value(false)
	}
	if !object_allows_property_write(values[0], key) {
		return bool_value(false)
	}
	return bool_value(true)
}

fn reflect_can_set_target(value Value) bool {
	return value.kind in [.object, .func, .native_func, .array, .str]
}

fn (mut runtime Runtime) reflect_own_keys_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Reflect.ownKeys')!
	if base.kind == .proxy {
		return array_value(runtime.proxy_own_keys(base)!)
	}
	if is_typed_array_value(base) {
		return array_value(runtime.typed_array_own_keys(base))
	}
	return array_value_owned(string_values_with_symbols_owned(own_property_names(base)!,
		own_property_symbols(base)!))
}

fn (mut runtime Runtime) reflect_apply_values(values []Value) !Value {
	if values.len < 3 {
		return error('Reflect.apply requires target, thisArg, and argumentsList')
	}
	args := runtime.array_argument_list_items(values[2])!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.call_callable_value(values[0], args, values[1])
}

fn (mut runtime Runtime) reflect_construct_values(values []Value) !Value {
	if values.len < 2 {
		return error('Reflect.construct requires target and argumentsList')
	}
	target := values[0]
	args := runtime.array_argument_list_items(values[1])!
	if runtime.throwing {
		return undefined_value()
	}
	new_target := if values.len > 2 { values[2] } else { target }
	if !runtime.reflect_is_constructor_value(target) {
		return runtime.throw_type_error('Reflect.construct target is not a constructor')
	}
	if !runtime.reflect_is_constructor_value(new_target) {
		return runtime.throw_type_error('Reflect.construct newTarget is not a constructor')
	}
	return runtime.reflect_construct_target(target, args, new_target)
}

fn (mut runtime Runtime) reflect_construct_target(target Value, args []Value, new_target Value) !Value {
	if is_bound_function(target) {
		return runtime.bound_function_construct_values(target, args, new_target)
	}
	if target.kind == .proxy {
		return runtime.proxy_construct_value(target, args, new_target)
	}
	if target.kind == .native_func {
		return runtime.reflect_construct_native_target(target, args, new_target)!
	}
	if target.kind == .func {
		return match target.text {
			'Date' { runtime.reflect_construct_date_values(args) }
			'Set', 'Map' { runtime.new_collection_values(target.text, args)! }
			'Promise' { runtime.reflect_construct_promise_values(args)! }
			else { runtime.reflect_construct_user_function(target, args, new_target)! }
		}
	}
	return error('Reflect.construct target is not a constructor')
}

fn (mut runtime Runtime) reflect_construct_native_target(target Value, args []Value, new_target Value) !Value {
	name := target.text.all_after('Global.')
	mut result := undefined_value()
	mut prechecked_prototype := undefined_value()
	mut has_prechecked_prototype := false
	if name == 'BigInt' {
		return runtime.throw_type_error('BigInt is not a constructor')
	} else if name == 'Iterator' {
		if reflect_same_constructor(target, new_target) {
			return runtime.throw_type_error('Iterator constructor requires a distinct newTarget')
		}
		result = runtime.object_value_with_identity(object_value_with_prototype({}, {},
			builtin_iterator_prototype_reference(), 'Iterator'))
	} else if target.text == async_function_constructor_native {
		result = runtime.async_function_constructor_value(args)!
	} else if target.text == generator_function_constructor_native {
		result = runtime.generator_function_constructor_value(args)!
	} else if target.text == other_realm_generator_function_constructor_native {
		result = runtime.other_realm_generator_function_constructor_value(target, args)!
	} else if target.text == other_realm_async_function_constructor_native {
		result = runtime.other_realm_async_function_constructor_value(target, args)!
	} else if target.text == async_generator_function_constructor_native {
		result = runtime.async_generator_function_constructor_value(args)!
	} else if target.text == other_realm_async_generator_function_constructor_native {
		result = runtime.other_realm_async_generator_function_constructor_value(target, args)!
	} else if is_temporal_native_constructor(target.text) {
		return runtime.temporal_construct_values_with_new_target(target.text, args, target,
			new_target)!
	} else if name == 'Array' {
		result = runtime.array_constructor_values(args)!
	} else if name == 'Boolean' {
		result = runtime.boolean_object_constructor_values(args)
	} else if name == 'Number' {
		result = runtime.number_object_constructor_values_js(args)!
	} else if name == 'SuppressedError' {
		result = runtime.suppressed_error_object_value_from_constructor_values(target, args)!
	} else if is_disposable_stack_constructor(name) {
		result = runtime.disposable_stack_construct_value(name)
	} else if is_error_constructor(name) {
		result = runtime.error_object_value_from_constructor_values(target, args)!
	} else if name == 'Object' {
		value := if args.len > 0 { args[0] } else { undefined_value() }
		result = runtime.object_constructor_value_for_realm(value, value_realm(target))
	} else if is_global_object_array_constructor(name) {
		result = call_global_builtin_values(name, args)!
	} else if name == 'Function' {
		result = runtime.function_constructor_value(args)!
	} else if name == 'Date' {
		result = runtime.reflect_construct_date_values(args)!
	} else if name == 'RegExp' {
		result = runtime.regexp_constructor_runtime_values(args)!
	} else if collection_constructor_is_lazy(target) {
		result = runtime.new_collection_values_for_constructor(target, args)!
	} else if target.text == 'OtherRealm.Function' {
		result = runtime.other_realm_function_value(target, args)!
	} else if is_typed_array_native(target.text) {
		result = runtime.typed_array_constructor_values(name, args)!
	} else if is_array_buffer_native(target.text) {
		binary_name := array_buffer_native_constructor_name(target.text)
		if binary_name in ['ArrayBuffer', 'SharedArrayBuffer']
			&& !reflect_same_constructor(target, new_target) {
			if runtime.array_buffer_options_max_below_length(args)! {
				return runtime.throw_js_error('RangeError',
					'ArrayBuffer maxByteLength below byteLength')
			}
			if runtime.throwing {
				return undefined_value()
			}
			prechecked_prototype = runtime.reflect_new_target_prototype(new_target, binary_name)!
			if runtime.throwing {
				return prechecked_prototype
			}
			has_prechecked_prototype = true
		}
		match array_buffer_native_constructor_name(target.text) {
			'ArrayBuffer' {
				result = runtime.array_buffer_constructor_values(args)!
			}
			'SharedArrayBuffer' {
				result = runtime.shared_array_buffer_constructor_values(args)!
			}
			'DataView' {
				result = runtime.data_view_constructor_values(args)!
			}
			else {
				return error('unsupported binary constructor ${target.text}')
			}
		}
	} else if is_proxy_constructor(name) {
		result = runtime.proxy_constructor_runtime_values(args)!
	} else if is_weak_ref_native_constructor(target.text) {
		result = runtime.new_weak_ref_like_values(target.text.all_after('.'), args)!
	} else {
		return error('Reflect.construct target is not a constructor')
	}
	if runtime.throwing {
		return result
	}
	final := if has_prechecked_prototype {
		runtime.reflect_apply_new_target_with_prototype(result, target, new_target,
			prechecked_prototype)!
	} else {
		runtime.reflect_apply_new_target(result, target, new_target)!
	}
	if array_buffer_native_constructor_name(target.text) == 'DataView' && is_data_view_value(final) {
		if !runtime.data_view_validate_constructed_view(final) {
			return undefined_value()
		}
	}
	return final
}

fn (mut runtime Runtime) reflect_construct_date_values(args []Value) !Value {
	if args.len == 0 {
		return runtime.date_value_with_identity(date_value(f64(time.now().unix_milli())))
	}
	ms := runtime.date_ms_from_value(args[0])!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.date_value_with_identity(date_value(time_clip(ms)))
}

fn (mut runtime Runtime) reflect_construct_promise_values(args []Value) !Value {
	if args.len == 0 || args[0].kind != .func {
		return error('Promise resolver is not a function')
	}
	slot := runtime.add_pending_promise_slot()
	runtime.call_user_function_values(args[0], [
		native_function_value(promise_resolve_native, slot),
		native_function_value(promise_reject_native, slot),
	], undefined_value(), false)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(slot, thrown, true)!
	}
	return promise_value(slot)
}
