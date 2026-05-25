module veloscript_core

fn (runtime Runtime) current_constructor_prototype(name string, fallback Value) Value {
	constructor := runtime.lookup(name) or { return fallback }
	prototype := object_property_lookup(constructor, 'prototype')
	if prototype.kind == .object {
		return prototype
	}
	return fallback
}
