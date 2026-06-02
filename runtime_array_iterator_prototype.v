module veloscript_core

fn array_iterator_prototype_object(hidden map[string]Value) Value {
	mut prototype := object_value_with_shallow_prototype({}, hidden,
		builtin_iterator_prototype_reference(), 'Array Iterator')
	prototype.hidden[object_identity_key] = string_value('object:ArrayIteratorPrototype')
	return prototype
}
