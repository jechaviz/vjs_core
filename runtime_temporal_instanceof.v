module veloscript_core

fn temporal_instanceof_prototype_chain(left Value, right Value) bool {
	if right.kind != .native_func || !is_temporal_native_constructor(right.text) {
		return false
	}
	if left.kind !in [.object, .array, .func, .native_func] {
		return false
	}
	prototype := object_property_lookup(right, 'prototype')
	if !is_object_like_prototype(prototype) {
		return false
	}
	return object_prototype_chain_contains(prototype, left)
}
