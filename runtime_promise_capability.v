module veloscript_core

const promise_capability_executor_native = '__promise_capability_executor__'

struct PromiseCapability {
mut:
	promise Value
	resolve Value
	reject  Value
}

fn promise_value_with_constructor(slot int, constructor Value) Value {
	mut promise := promise_value(slot)
	hidden := promise_hidden_with_constructor(promise.hidden, constructor)
	return value_with_own_properties(promise, promise.fields, hidden)
}

fn promise_with_constructor(value Value, constructor Value) Value {
	if value.kind != .promise {
		return value
	}
	hidden := promise_hidden_with_constructor(value.hidden, constructor)
	return value_with_own_properties(value, value.fields, hidden)
}

fn promise_hidden_with_constructor(source map[string]Value, constructor Value) map[string]Value {
	mut hidden := source.clone()
	hidden['constructor'] = constructor
	prototype := object_property_lookup(constructor, 'prototype')
	if is_object_like_prototype(prototype) {
		hidden[object_prototype_storage_key] = prototype
	}
	return hidden
}

fn promise_resolving_function(name string, slot int) Value {
	return function_with_metadata(native_function_value(name, slot), '', 1)
}

fn promise_resolve_function(slot int) Value {
	return promise_resolving_function(promise_resolve_native, slot)
}

fn promise_reject_function(slot int) Value {
	return promise_resolving_function(promise_reject_native, slot)
}

fn (mut runtime Runtime) new_promise_values(values []Value, constructor Value) !Value {
	if values.len == 0 || !is_callable(values[0]) {
		return error('Promise resolver is not a function')
	}
	slot := runtime.add_pending_promise_slot()
	runtime.call_callable_value(values[0], [
		promise_resolve_function(slot),
		promise_reject_function(slot),
	], undefined_value())!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(slot, thrown, true)!
	}
	return promise_value_with_constructor(slot, constructor)
}

fn (mut runtime Runtime) call_promise_static_values_with_this(name string, values []Value, this_arg Value) !Value {
	match name {
		'resolve' {
			value := if values.len > 0 { values[0] } else { undefined_value() }
			return runtime.promise_resolve_value_with_constructor(value, this_arg)!
		}
		'reject' {
			value := if values.len > 0 { values[0] } else { undefined_value() }
			return runtime.promise_reject_value_with_constructor(value, this_arg)!
		}
		'all' {
			source := if values.len > 0 { values[0] } else { array_value([]) }
			return runtime.promise_all(source, this_arg)!
		}
		'allSettled' {
			source := if values.len > 0 { values[0] } else { array_value([]) }
			return runtime.promise_all_settled(source, this_arg)!
		}
		'any' {
			source := if values.len > 0 { values[0] } else { array_value([]) }
			return runtime.promise_any(source, this_arg)!
		}
		'race' {
			source := if values.len > 0 { values[0] } else { array_value([]) }
			return runtime.promise_race(source, this_arg)!
		}
		'try' {
			return runtime.promise_try(values, this_arg)!
		}
		'withResolvers' {
			return runtime.promise_with_resolvers(this_arg)!
		}
		else {
			return error('unsupported Promise.${name}')
		}
	}
}

fn (mut runtime Runtime) promise_try(values []Value, constructor Value) !Value {
	capability := runtime.new_promise_capability(constructor)!
	if runtime.throwing {
		return undefined_value()
	}
	if values.len == 0 || !is_callable(values[0]) {
		message := error_object_value('TypeError',
			string_value('Promise.try callback must be a function'))
		runtime.call_callable_value_preserving_this_update(capability.reject, [
			message,
		], undefined_value())!
		return capability.promise
	}
	result := runtime.call_callable_value_preserving_this_update(values[0], values[1..],
		undefined_value())!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.call_callable_value_preserving_this_update(capability.reject, [thrown],
			undefined_value())!
		return capability.promise
	}
	runtime.call_callable_value_preserving_this_update(capability.resolve, [result],
		undefined_value())!
	return capability.promise
}

fn (mut runtime Runtime) promise_resolve_value_with_constructor(value Value, constructor Value) !Value {
	promise_constructor := runtime.promise_static_receiver_constructor(constructor)!
	if runtime.throwing {
		return undefined_value()
	}
	if value.kind == .promise {
		value_constructor := runtime.object_get_property_value(value, 'constructor')!
		if runtime.throwing {
			return undefined_value()
		}
		if strict_equal(value_constructor, promise_constructor) {
			return value
		}
	}
	capability := runtime.new_promise_capability(promise_constructor)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.call_callable_value_preserving_this_update(capability.resolve, [value],
		undefined_value())!
	return capability.promise
}

fn (mut runtime Runtime) promise_reject_value_with_constructor(value Value, constructor Value) !Value {
	promise_constructor := runtime.promise_static_receiver_constructor(constructor)!
	if runtime.throwing {
		return undefined_value()
	}
	if is_plain_promise_constructor_value(promise_constructor) {
		return runtime.settled_promise(value, true)
	}
	capability := runtime.new_promise_capability(promise_constructor)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.call_callable_value_preserving_this_update(capability.reject, [value],
		undefined_value())!
	return capability.promise
}

fn (mut runtime Runtime) promise_static_receiver_constructor(constructor Value) !Value {
	if !runtime.reflect_is_constructor_value(constructor) {
		return runtime.throw_type_error('Promise static receiver is not a constructor')
	}
	return constructor
}

fn (mut runtime Runtime) new_promise_capability(constructor Value) !PromiseCapability {
	if !is_promise_capability_constructor(constructor) {
		runtime.throw_type_error('Promise capability receiver is not a constructor')
		return PromiseCapability{}
	}
	if is_plain_promise_constructor_value(constructor) {
		slot := runtime.add_pending_promise_slot()
		return PromiseCapability{
			promise: promise_value_with_constructor(slot, constructor)
			resolve: promise_resolve_function(slot)
			reject:  promise_reject_function(slot)
		}
	}
	slot := runtime.promise_capabilities.len
	runtime.promise_capabilities << PromiseCapability{}
	executor := function_with_metadata(native_function_value(promise_capability_executor_native, slot),
		'', 2)
	constructed := runtime.call_user_function_values(constructor, [executor],
		runtime.constructor_this_value(constructor), true)!
	if runtime.throwing {
		return PromiseCapability{}
	}
	mut capability := runtime.promise_capabilities[slot]
	capability.promise = promise_with_constructor(constructed, constructor)
	if !is_callable(capability.resolve) || !is_callable(capability.reject) {
		runtime.throw_type_error('Promise capability executor did not initialize resolving functions')
		return PromiseCapability{}
	}
	runtime.promise_capabilities[slot] = capability
	return capability
}

fn (mut runtime Runtime) call_promise_capability_executor(func Value, args []Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.promise_capabilities.len {
		return error('invalid Promise capability slot')
	}
	mut capability := runtime.promise_capabilities[slot]
	if capability.resolve.kind != .undefined || capability.reject.kind != .undefined {
		return runtime.throw_type_error('Promise capability executor already initialized')
	}
	capability.resolve = if args.len > 0 { args[0] } else { undefined_value() }
	capability.reject = if args.len > 1 { args[1] } else { undefined_value() }
	runtime.promise_capabilities[slot] = capability
	return undefined_value()
}

fn is_plain_promise_constructor_value(value Value) bool {
	return value.kind == .func && value.text == 'Promise'
}

fn is_promise_capability_constructor(value Value) bool {
	if value.kind != .func {
		return false
	}
	return !is_generator_function(value) && !is_async_function(value)
		&& !is_async_generator_function(value)
}

fn constructor_extends_promise(constructor Value) bool {
	parent := constructor.closure['super'] or { return false }
	if is_plain_promise_constructor_value(parent) {
		return true
	}
	if parent.kind == .func {
		return constructor_extends_promise(parent)
	}
	return false
}

fn promise_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Promise.prototype.${name}', 0), name,
		length)
}

fn promise_prototype_member_value(name string) Value {
	return match name {
		'then' { promise_prototype_native_function('then', 2) }
		'catch' { promise_prototype_native_function('catch', 1) }
		'finally' { promise_prototype_native_function('finally', 1) }
		else { undefined_value() }
	}
}

fn is_promise_prototype_native(name string) bool {
	return name.starts_with('Promise.prototype.')
}

fn (mut runtime Runtime) call_promise_prototype_native_values(name string, receiver Value, values []Value) !Value {
	return match name {
		'then' { runtime.promise_then_native(receiver, values)! }
		'catch' { runtime.promise_catch_native(receiver, values)! }
		'finally' { runtime.promise_finally_native(receiver, values)! }
		else { error('unsupported Promise.prototype.${name}') }
	}
}

fn (mut runtime Runtime) promise_receiver_slot_index(receiver Value, name string) !int {
	if receiver.kind != .promise {
		runtime.throw_type_error('Promise.prototype.${name} receiver is not a Promise')
		return -1
	}
	return runtime.promise_slot_index(receiver)!
}

fn (mut runtime Runtime) promise_then_values(source int, values []Value) !Value {
	child := runtime.add_pending_promise_slot()
	reaction := PromiseReaction{
		kind:      .then_reaction
		fulfilled: if values.len > 0 { values[0] } else { undefined_value() }
		rejected:  if values.len > 1 { values[1] } else { undefined_value() }
		child:     child
	}
	runtime.react_or_queue(source, reaction)!
	return promise_value(child)
}

fn (mut runtime Runtime) promise_then_values_with_capability(source int, values []Value, capability PromiseCapability) !Value {
	child := if capability.promise.kind == .promise {
		runtime.promise_slot_index(capability.promise)!
	} else {
		runtime.add_pending_promise_slot()
	}
	reaction := PromiseReaction{
		kind:      .then_reaction
		fulfilled: if values.len > 0 { values[0] } else { undefined_value() }
		rejected:  if values.len > 1 { values[1] } else { undefined_value() }
		child:     child
		resolve:   capability.resolve
		reject:    capability.reject
	}
	runtime.react_or_queue(source, reaction)!
	return capability.promise
}

fn (mut runtime Runtime) promise_catch_values(source int, values []Value) !Value {
	child := runtime.add_pending_promise_slot()
	reaction := PromiseReaction{
		kind:      .catch_reaction
		fulfilled: if values.len > 0 { values[0] } else { undefined_value() }
		child:     child
	}
	runtime.react_or_queue(source, reaction)!
	return promise_value(child)
}

fn (mut runtime Runtime) promise_finally_values(source int, values []Value) !Value {
	child := runtime.add_pending_promise_slot()
	reaction := PromiseReaction{
		kind:      .finally_reaction
		finalizer: if values.len > 0 { values[0] } else { undefined_value() }
		child:     child
	}
	runtime.react_or_queue(source, reaction)!
	return promise_value(child)
}
