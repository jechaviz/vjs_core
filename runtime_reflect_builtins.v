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
		'preventExtensions' { reflect_prevent_extensions_values(values) }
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
	if values.len < 2 || values[0].kind !in [.object, .func, .native_func] {
		return bool_value(false)
	}
	key := property_key(values[1])
	property := own_property(values[0], key)
	if property.exists && !property.configurable {
		return bool_value(false)
	}
	mut fields := values[0].fields.clone()
	mut hidden := values[0].hidden.clone()
	delete_property_storage(mut fields, mut hidden, key)
	runtime.assign_reflect_target(args, value_with_own_properties(values[0], fields, hidden))
	return bool_value(true)
}

fn (mut runtime Runtime) reflect_prevent_extensions(args []Expr, values []Value) !Value {
	result := object_prevent_extensions_values(values) or { return bool_value(false) }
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

fn (mut runtime Runtime) reflect_has_values(values []Value) !Value {
	if values.len < 2 {
		return bool_value(false)
	}
	if values[0].kind == .proxy {
		return bool_value(runtime.proxy_has(values[0], property_key(values[1]))!)
	}
	return bool_value(has_property(values[0], property_key(values[1])))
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
			if key == 'length' {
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
	if values.len < 2 || values[0].kind != .object {
		return bool_value(false)
	}
	key := property_key(values[1])
	if values[0].frozen || key in values[0].hidden {
		return bool_value(false)
	}
	return bool_value(true)
}

fn reflect_prevent_extensions_values(values []Value) !Value {
	object_prevent_extensions_values(values) or { return bool_value(false) }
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
	mut keys := own_property_names(base)!.map(string_value(it))
	keys << own_property_symbols(base)!
	return array_value(keys)
}

fn (mut runtime Runtime) reflect_apply_values(values []Value) !Value {
	if values.len < 3 {
		return error('Reflect.apply requires target, thisArg, and argumentsList')
	}
	args := array_argument_list_items(values[2]) or {
		return error('Reflect.apply argumentsList must be array-like')
	}
	return runtime.call_callable_value(values[0], args, values[1])
}

fn (mut runtime Runtime) reflect_construct_values(values []Value) !Value {
	if values.len < 2 {
		return error('Reflect.construct requires target and argumentsList')
	}
	target := values[0]
	args := array_argument_list_items(values[1]) or {
		return error('Reflect.construct argumentsList must be array-like')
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
	if target.kind == .native_func {
		return runtime.reflect_construct_native_target(target, args, new_target)!
	}
	if target.kind == .func {
		return match target.text {
			'Date' { reflect_construct_date_values(args) }
			'Set' { reflect_construct_set_values(args)! }
			'Map' { reflect_construct_map_values(args)! }
			'Promise' { runtime.reflect_construct_promise_values(args)! }
			else { runtime.reflect_construct_user_function(target, args, new_target)! }
		}
	}
	return error('Reflect.construct target is not a constructor')
}

fn (mut runtime Runtime) reflect_construct_native_target(target Value, args []Value, new_target Value) !Value {
	name := target.text.all_after('Global.')
	mut result := undefined_value()
	if name == 'Array' {
		result = runtime.array_constructor_values(args)!
	} else if is_global_object_array_constructor(name) || is_error_constructor(name) {
		result = call_global_builtin_values(name, args)!
	} else if is_typed_array_native(target.text) {
		result = runtime.typed_array_constructor_values(name, args)!
	} else if is_array_buffer_native(target.text) {
		match array_buffer_native_constructor_name(target.text) {
			'ArrayBuffer' {
				result = runtime.array_buffer_constructor_values(args)!
			}
			'SharedArrayBuffer' {
				result = runtime.shared_array_buffer_constructor_values(args)!
			}
			'DataView' {
				result = data_view_constructor_values(args)!
			}
			else {
				return error('unsupported binary constructor ${target.text}')
			}
		}
	} else if is_proxy_constructor(name) {
		result = proxy_constructor_values(args)!
	} else {
		return error('Reflect.construct target is not a constructor')
	}
	return runtime.reflect_apply_new_target(result, target, new_target)
}

fn reflect_construct_date_values(args []Value) !Value {
	if args.len == 0 {
		return date_value(f64(time.now().unix_milli()))
	}
	return date_value(date_ms_from_value(args[0])!)
}

fn reflect_construct_set_values(args []Value) !Value {
	if args.len == 0 || args[0].kind == .undefined || args[0].kind == .null {
		return set_value([])
	}
	mut items := []Value{}
	for item in iterable_items(args[0])! {
		set_insert(mut items, item)
	}
	return set_value(items)
}

fn reflect_construct_map_values(args []Value) !Value {
	if args.len == 0 || args[0].kind == .undefined || args[0].kind == .null {
		return map_value([])
	}
	mut entries := []Value{}
	for pair in iterable_items(args[0])! {
		if pair.kind != .array || pair.items.len < 2 {
			return error('Map constructor entry is not a key/value pair')
		}
		map_upsert(mut entries, pair.items[0], pair.items[1])
	}
	return map_value(entries)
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

fn (mut runtime Runtime) reflect_construct_user_function(func Value, arg_values []Value, new_target Value) !Value {
	mut values := map[string]Value{}
	values['this'] = runtime.reflect_object_with_constructor(object_value({}), new_target)!
	values[new_target_binding_name] = new_target
	if func.uses_arguments {
		values['arguments'] = arguments_value(arg_values)
	}
	for index, param in func.params {
		values[param] = if index < arg_values.len {
			arg_values[index]
		} else {
			undefined_value()
		}
	}
	if func.rest != '' {
		values[func.rest] = if arg_values.len > func.params.len {
			array_value(arg_values[func.params.len..])
		} else {
			array_value([])
		}
	}
	saved_returning := runtime.returning
	saved_return_value := runtime.return_value
	saved_breaking := runtime.breaking
	saved_continuing := runtime.continuing
	saved_throwing := runtime.throwing
	saved_throw_value := runtime.throw_value
	saved_loop_depth := runtime.loop_depth
	runtime.returning = false
	runtime.breaking = false
	runtime.continuing = false
	runtime.throwing = false
	runtime.return_value = undefined_value()
	runtime.throw_value = undefined_value()
	runtime.loop_depth = 0
	runtime.call_depth++
	has_closure := func.closure.len > 0
	if has_closure {
		runtime.scopes << Scope{
			values:     func.closure
			is_closure: true
		}
	}
	runtime.scopes << Scope{
		values: values
	}
	runtime.apply_default_params(func, arg_values.len)!
	runtime.eval_block(func.body)!
	scope_index := runtime.scopes.len - 1
	constructed := runtime.scopes[scope_index].values['this'] or { object_value({}) }
	result := if runtime.returning && is_constructor_return_object(runtime.return_value) {
		runtime.return_value
	} else {
		runtime.reflect_object_with_constructor(constructed, new_target)!
	}
	runtime.scopes.delete(runtime.scopes.len - 1)
	if has_closure {
		runtime.scopes.delete(runtime.scopes.len - 1)
	}
	runtime.call_depth--
	if runtime.throwing {
		runtime.returning = saved_returning
		runtime.breaking = saved_breaking
		runtime.continuing = saved_continuing
		runtime.loop_depth = saved_loop_depth
		return result
	}
	runtime.returning = saved_returning
	runtime.breaking = saved_breaking
	runtime.continuing = saved_continuing
	runtime.throwing = saved_throwing
	runtime.return_value = saved_return_value
	runtime.throw_value = saved_throw_value
	runtime.loop_depth = saved_loop_depth
	return result
}

fn reflect_is_constructor(value Value) bool {
	return match value.kind {
		.func { true }
		.native_func { is_constructible_global_native(value.text) }
		else { false }
	}
}

fn (runtime Runtime) reflect_is_constructor_value(value Value) bool {
	if value.kind == .proxy {
		return runtime.reflect_is_constructor_value(proxy_target(value))
	}
	if is_bound_function(value) {
		slot := int(value.number)
		if slot < 0 || slot >= runtime.bound_functions.len {
			return false
		}
		return runtime.reflect_is_constructor_value(runtime.bound_functions[slot].target)
	}
	return reflect_is_constructor(value)
}

fn (mut runtime Runtime) reflect_apply_new_target(value Value, target Value, new_target Value) !Value {
	if reflect_same_constructor(target, new_target) {
		return value
	}
	if value.kind != .object {
		return value
	}
	return runtime.reflect_object_with_constructor(value, new_target)
}

fn reflect_same_constructor(left Value, right Value) bool {
	return left.kind == right.kind && left.text == right.text
}

fn (mut runtime Runtime) reflect_object_with_constructor(value Value, new_target Value) !Value {
	mut fields := value.fields.clone()
	for method_name, method in reflect_constructor_methods(new_target) {
		fields[method_name] = method
	}
	prototype := runtime.reflect_new_target_prototype(new_target, value.text)!
	has_proto := prototype.kind == .object
	mut hidden := value.hidden.clone()
	if has_proto {
		hidden[object_prototype_storage_key] = prototype
	}
	result := Value{
		kind:         .object
		text:         reflect_result_name(value, new_target)
		fields:       fields
		hidden:       hidden
		has_proto:    has_proto
		proto_fields: if has_proto {
			inherited_fields(prototype)
		} else {
			value.proto_fields.clone()
		}
		proto_hidden: if has_proto {
			inherited_hidden(prototype)
		} else {
			value.proto_hidden.clone()
		}
		extensible:   value.extensible
		sealed:       value.sealed
		frozen:       value.frozen
		items:        value.items.clone()
	}
	return runtime.object_value_with_identity(result)
}

fn reflect_result_name(value Value, new_target Value) string {
	if is_array_buffer_value(value) || is_data_view_value(value) {
		return value.text
	}
	return reflect_constructor_name(new_target)
}

fn (mut runtime Runtime) reflect_new_target_prototype(new_target Value, constructor_name string) !Value {
	prototype := runtime.object_get_property_value(new_target, 'prototype')!
	if prototype.kind == .object {
		return prototype
	}
	return default_realm_prototype(value_realm(new_target), constructor_name)
}

fn default_realm_prototype(realm string, constructor_name string) Value {
	if constructor_name == 'ArrayBuffer' && realm == other_realm_name {
		return other_realm_array_buffer_prototype_object()
	}
	if constructor_name == 'ArrayBuffer' {
		return builtin_array_buffer_prototype_object()
	}
	if constructor_name == 'AggregateError' && realm == other_realm_name {
		return other_realm_aggregate_error_prototype_object()
	}
	if constructor_name == 'AggregateError' {
		return aggregate_error_prototype_object()
	}
	return object_value({})
}

fn reflect_constructor_methods(value Value) map[string]Value {
	if value.kind == .func {
		return value.methods.clone()
	}
	return {}
}

fn reflect_constructor_name(value Value) string {
	if value.kind == .native_func && value.text.starts_with('Global.') {
		return value.text.all_after('Global.')
	}
	return value.text
}
