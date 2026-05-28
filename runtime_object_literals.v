module veloscript_core

fn (mut runtime Runtime) object(expr Expr) !Value {
	mut fields := map[string]Value{}
	mut hidden := map[string]Value{}
	for index, value_expr in expr.args {
		value := runtime.eval_expr(value_expr)!
		key := expr.keys[index]
		if key == '__spread__' {
			runtime.merge_object_spread(mut fields, value)!
			continue
		}
		entry_key := runtime.object_entry_key(expr, index)!
		if is_accessor_storage_key(entry_key) {
			hidden[entry_key] = value
		} else {
			fields[entry_key] = value
		}
	}
	return runtime.object_value_with_identity(object_value_with_hidden(fields, hidden, ''))
}

fn (mut runtime Runtime) object_entry_key(expr Expr, index int) !string {
	key := expr.keys[index]
	if key == '__computed__' {
		return runtime.computed_object_entry_key(expr, index)!
	}
	if key == '__computed_accessor_get__' {
		return accessor_get_key(runtime.computed_object_entry_key(expr, index)!)
	}
	if key == '__computed_accessor_set__' {
		return accessor_set_key(runtime.computed_object_entry_key(expr, index)!)
	}
	return key
}

fn (mut runtime Runtime) computed_object_entry_key(expr Expr, index int) !string {
	if index >= expr.key_exprs.len {
		return error('computed object key missing')
	}
	return property_key(runtime.eval_expr(expr.key_exprs[index])!)
}

fn (mut runtime Runtime) array(expr Expr) !Value {
	mut items := []Value{cap: expr.args.len}
	mut holes := []int{}
	for index, item in expr.args {
		if item.kind == .empty {
			items << undefined_value()
			holes << index
		} else if item.kind == .spread {
			items << runtime.iterable_items_value(runtime.eval_expr(item.args[0])!)!
		} else {
			items << runtime.eval_expr(item)!
		}
	}
	return array_value_with_holes(runtime.array_value(items), holes)
}

fn (mut runtime Runtime) eval_argument_values(args []Expr) ![]Value {
	mut values := []Value{cap: args.len}
	for arg in args {
		if arg.kind == .spread {
			values << runtime.iterable_items_value(runtime.eval_expr(arg.args[0])!)!
		} else {
			values << runtime.eval_expr(arg)!
		}
	}
	return values
}

fn (mut runtime Runtime) merge_object_spread(mut fields map[string]Value, value Value) ! {
	match value.kind {
		.object {
			for key, item in value.fields {
				fields[key] = item
			}
		}
		.array {
			for index, item in value.items {
				fields[index.str()] = item
			}
		}
		else {
			return error('object spread target is not object coercible')
		}
	}
}
