module veloscript_core

fn (runtime Runtime) current_constructor_prototype(name string, fallback Value) Value {
	constructor := runtime.lookup(name) or { return fallback }
	prototype := runtime.live_identity_value(object_property_lookup(constructor, 'prototype'))
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return fallback
}

fn (runtime Runtime) current_object_prototype_property(name string) Value {
	prototype := runtime.current_constructor_prototype('Object', builtin_object_prototype_object())
	return object_property_lookup(prototype, name)
}

fn (runtime Runtime) current_array_prototype_property(name string) Value {
	prototype := runtime.current_constructor_prototype('Array', builtin_array_prototype_object())
	return object_property_lookup(prototype, name)
}

fn (runtime Runtime) current_primitive_prototype(value Value) ?Value {
	return match value.kind {
		.boolean {
			runtime.current_constructor_prototype('Boolean', builtin_boolean_prototype_object())
		}
		.number {
			runtime.current_constructor_prototype('Number', builtin_number_prototype_object())
		}
		.bigint {
			runtime.current_constructor_prototype('BigInt', builtin_bigint_prototype_object())
		}
		.str {
			runtime.current_constructor_prototype('String', builtin_string_prototype_object())
		}
		.symbol {
			runtime.current_constructor_prototype('Symbol', builtin_symbol_prototype_object())
		}
		else {
			none
		}
	}
}

fn (mut runtime Runtime) current_primitive_prototype_property_value(value Value, key string) !Value {
	prototype := runtime.current_primitive_prototype(value) or { return undefined_value() }
	return runtime.prototype_own_property_value(prototype, key, value)!
}

fn (runtime Runtime) primitive_prototype_has_property(value Value, key string) bool {
	prototype := runtime.current_primitive_prototype(value) or { return false }
	return has_own_property(prototype, key)
}
