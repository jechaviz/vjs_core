module veloscript_core

fn (runtime Runtime) current_constructor_prototype(name string, default_prototype Value) Value {
	constructor := runtime.lookup(name) or { return default_prototype }
	prototype := runtime.live_identity_value(object_property_lookup(constructor, 'prototype'))
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return default_prototype
}

fn (runtime Runtime) current_constructor_prototype_existing(name string) ?Value {
	constructor := runtime.lookup(name) or { return none }
	prototype := runtime.live_identity_value(object_property_lookup(constructor, 'prototype'))
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return none
}

fn (runtime Runtime) current_object_prototype_property(name string) Value {
	prototype := runtime.current_constructor_prototype_existing('Object') or {
		if !is_object_prototype_builtin(name) {
			return undefined_value()
		}
		builtin_object_prototype_reference()
	}
	return object_property_lookup(prototype, name)
}

fn (runtime Runtime) current_array_prototype_property(name string) Value {
	prototype := runtime.current_constructor_prototype('Array', builtin_array_prototype_object())
	return object_property_lookup(prototype, name)
}

fn (runtime Runtime) current_primitive_prototype(value Value) ?Value {
	return match value.kind {
		.boolean {
			runtime.current_constructor_prototype_existing('Boolean') or {
				builtin_boolean_prototype_object()
			}
		}
		.number {
			runtime.current_constructor_prototype_existing('Number') or {
				builtin_number_prototype_reference()
			}
		}
		.bigint {
			runtime.current_constructor_prototype_existing('BigInt') or {
				builtin_bigint_prototype_reference()
			}
		}
		.str {
			runtime.current_constructor_prototype_existing('String') or {
				builtin_string_prototype_reference()
			}
		}
		.symbol {
			runtime.current_constructor_prototype_existing('Symbol') or {
				builtin_symbol_prototype_reference()
			}
		}
		else {
			none
		}
	}
}

fn (mut runtime Runtime) current_primitive_prototype_property_value(value Value, key string) !Value {
	prototype := runtime.current_primitive_prototype(value) or { return undefined_value() }
	property := runtime.prototype_own_property_value(prototype, key, value)!
	if property.kind != .undefined || has_own_property(prototype, key) {
		return property
	}
	value_from_prototype := object_property_lookup(prototype, key)
	if value_from_prototype.kind != .undefined || has_property(prototype, key) {
		return value_from_prototype
	}
	return runtime.current_object_prototype_property_value(key, value)!
}

fn (runtime Runtime) primitive_prototype_has_property(value Value, key string) bool {
	prototype := runtime.current_primitive_prototype(value) or { return false }
	return has_own_property(prototype, key) || has_property(prototype, key)
		|| is_object_prototype_builtin(key)
}
