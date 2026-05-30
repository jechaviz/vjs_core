module veloscript_core

fn array_iterator_prototype_object(hidden map[string]Value) Value {
	prototype := object_value_with_prototype({}, hidden, builtin_iterator_prototype_object(),
		'Array Iterator')
	mut tagged_hidden := prototype.hidden.clone()
	tagged_hidden[object_identity_key] = string_value('object:ArrayIteratorPrototype')
	return value_with_own_properties(prototype, prototype.fields, tagged_hidden)
}
