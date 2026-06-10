module veloscript_core

const promise_then_finally_native = '__promise_then_finally__'
const promise_catch_finally_native = '__promise_catch_finally__'
const promise_species_getter_native = 'Promise.Symbol.species.get'

struct PromiseFinallyCallbackSlot {
	finalizer Value
	rejected  bool
}

fn is_promise_finally_callback_native(name string) bool {
	return name == promise_then_finally_native || name == promise_catch_finally_native
}

fn promise_species_getter() Value {
	return function_with_metadata(native_function_value(promise_species_getter_native, 0),
		'get [Symbol.species]', 0)
}

fn (mut runtime Runtime) promise_then_native(receiver Value, values []Value) !Value {
	slot := runtime.promise_receiver_slot_index(receiver, 'then')!
	if runtime.throwing {
		return undefined_value()
	}
	constructor := runtime.promise_species_constructor(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	capability := runtime.new_promise_capability(constructor)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.promise_then_values_with_capability(slot, values, capability)!
}

fn (mut runtime Runtime) promise_catch_native(receiver Value, values []Value) !Value {
	then := runtime.promise_get_invoked_method(receiver, 'catch', 'then')!
	if runtime.throwing {
		return undefined_value()
	}
	on_rejected := if values.len > 0 { values[0] } else { undefined_value() }
	return runtime.call_callable_value(then, [undefined_value(), on_rejected], receiver)
}

fn (mut runtime Runtime) promise_finally_native(receiver Value, values []Value) !Value {
	then := runtime.promise_get_invoked_method(receiver, 'finally', 'then')!
	if runtime.throwing {
		return undefined_value()
	}
	on_finally := if values.len > 0 { values[0] } else { undefined_value() }
	if !is_callable(on_finally) {
		return runtime.call_callable_value(then, [on_finally, on_finally], receiver)
	}
	return runtime.call_callable_value(then, [
		runtime.promise_finally_callback(on_finally, false),
		runtime.promise_finally_callback(on_finally, true),
	], receiver)
}

fn (mut runtime Runtime) promise_get_invoked_method(receiver Value, caller string, method string) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Promise.prototype.${caller} receiver is not object coercible')
	}
	return runtime.read_member(receiver, method)!
}

fn (mut runtime Runtime) promise_species_constructor(receiver Value) !Value {
	default_constructor := runtime.lookup('Promise') or { builtin_promise_constructor() }
	constructor := runtime.object_get_property_value(receiver, 'constructor')!
	if runtime.throwing {
		return undefined_value()
	}
	if constructor.kind == .undefined {
		return default_constructor
	}
	if constructor.kind !in [.object, .func, .native_func] {
		return runtime.throw_type_error('Promise constructor property is not an object')
	}
	species := runtime.object_get_property_value(constructor, property_key(symbol_species_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if species.kind == .undefined || species.kind == .null {
		return default_constructor
	}
	if !runtime.reflect_is_constructor_value(species) {
		return runtime.throw_type_error('Promise species constructor is not a constructor')
	}
	return species
}

fn (mut runtime Runtime) promise_finally_callback(finalizer Value, rejected bool) Value {
	slot := runtime.promise_finally_callbacks.len
	runtime.promise_finally_callbacks << PromiseFinallyCallbackSlot{
		finalizer: finalizer
		rejected:  rejected
	}
	native_name := if rejected { promise_catch_finally_native } else { promise_then_finally_native }
	return function_with_metadata(native_function_value(native_name, slot), '', 1)
}

fn (mut runtime Runtime) call_promise_finally_callback(func Value, args []Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.promise_finally_callbacks.len {
		return error('invalid Promise finally callback slot')
	}
	callback := runtime.promise_finally_callbacks[slot]
	result := runtime.call_promise_callback(callback.finalizer, [])!
	if runtime.throwing {
		return result
	}
	if result.kind == .promise {
		promise := runtime.promise_slot(result)!
		if !promise.settled || promise.rejected {
			return result
		}
	}
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if callback.rejected {
		runtime.throwing = true
		runtime.throw_value = value
		return undefined_value()
	}
	return value
}
