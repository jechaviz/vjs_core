module veloscript_core

fn (runtime Runtime) current_constructor_prototype(name string, fallback Value) Value {
	constructor := runtime.lookup(name) or { return fallback }
	prototype := object_property_lookup(constructor, 'prototype')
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
