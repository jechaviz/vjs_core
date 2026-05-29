module veloscript_core

fn (mut runtime Runtime) typed_array_from_iterable_value(name string, source Value) !Value {
	if source.kind == .array {
		return runtime.typed_array_from_array_like_source(name, source,
			array_logical_length(source))
	}
	if source.kind == .object {
		iterator_method := object_property_lookup(source, property_key(symbol_iterator_value()))
		if !is_callable(iterator_method) {
			length := object_property_lookup(source, 'length')
			if length.kind != .undefined {
				return runtime.typed_array_from_array_like_source(name, source,
					int(to_number(length)))
			}
		}
	}
	items := runtime.typed_array_source_items_value(source)!
	if runtime.throwing {
		return undefined_value()
	}
	mut values := []Value{cap: items.len}
	for item in items {
		values << runtime.typed_array_coerce_element(name, item)!
	}
	return typed_array_value_owned(name, values)
}

fn (mut runtime Runtime) typed_array_from_array_like_source(name string, source Value, count int) !Value {
	runtime.guard_array_items(count, 'typed array source materialization')!
	mut values := []Value{cap: count}
	for index in 0 .. count {
		item := if source.kind == .array {
			object_property_value(source, index.str())
		} else {
			object_property_lookup(source, index.str())
		}
		values << runtime.typed_array_coerce_element(name, item)!
	}
	return typed_array_value_owned(name, values)
}

fn (mut runtime Runtime) typed_array_source_items_value(source Value) ![]Value {
	if source.kind == .array {
		count := array_logical_length(source)
		runtime.guard_array_items(count, 'typed array source materialization')!
		mut items := []Value{cap: count}
		for index in 0 .. count {
			items << object_property_value(source, index.str())
		}
		return items
	}
	if source.kind == .object {
		iterator_method := object_property_lookup(source, property_key(symbol_iterator_value()))
		if is_callable(iterator_method) {
			return runtime.iterable_items_value(source)
		}
		length := object_property_lookup(source, 'length')
		if length.kind != .undefined {
			count := int(to_number(length))
			mut items := []Value{cap: count}
			for index in 0 .. count {
				items << object_property_lookup(source, index.str())
			}
			return items
		}
	}
	return runtime.iterable_items_value(source)
}
