module veloscript_core

fn (mut runtime Runtime) object_group_by(args []Expr) !Value {
	return runtime.object_group_by_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_group_by_values(values []Value) !Value {
	if values.len < 2 {
		return error('Object.groupBy requires items and callback')
	}
	items := iterable_items(values[0])!
	callback := values[1]
	if callback.kind != .func && callback.kind != .native_func {
		return error('Object.groupBy callback must be a function')
	}
	mut fields := map[string]Value{}
	for index, item in items {
		key := property_key(runtime.call_callable_value(callback, [item, number_value(index)],
			undefined_value())!)
		append_grouped_value(mut fields, key, item)
	}
	return object_value(fields)
}

fn append_grouped_value(mut fields map[string]Value, key string, item Value) {
	group := fields[key] or { array_value([]) }
	mut items := group.items.clone()
	items << item
	fields[key] = array_value(items)
}
