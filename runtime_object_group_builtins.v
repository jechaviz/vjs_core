module veloscript_core

fn (mut runtime Runtime) object_group_by(args []Expr) !Value {
	return runtime.object_group_by_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_group_by_values(values []Value) !Value {
	if values.len < 2 {
		return error('Object.groupBy requires items and callback')
	}
	items := runtime.iterable_items_value(values[0])!
	callback := values[1]
	if callback.kind != .func && callback.kind != .native_func {
		return error('Object.groupBy callback must be a function')
	}
	mut fields := map[string]Value{}
	mut hidden := map[string]Value{}
	hidden[null_prototype_object_key] = bool_value(true)
	for index, item in items {
		key_value := runtime.call_callable_value(callback, [item, number_value(index)],
			undefined_value())!
		if runtime.throwing {
			return undefined_value()
		}
		key := runtime.property_key_value(key_value)!
		if runtime.throwing {
			return undefined_value()
		}
		existed := key in fields
		append_property_order(mut hidden, key, existed)
		append_grouped_value(mut fields, key, item)
	}
	return object_value_with_hidden(fields, hidden, '')
}

fn append_grouped_value(mut fields map[string]Value, key string, item Value) {
	group := fields[key] or { array_value([]) }
	mut items := group.items.clone()
	items << item
	fields[key] = array_value(items)
}
