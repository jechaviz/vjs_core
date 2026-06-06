module veloscript_core

fn (mut runtime Runtime) object(expr Expr) !Value {
	mut fields := map[string]Value{}
	mut hidden := map[string]Value{}
	mut property_order := []string{}
	mut prototype := undefined_value()
	for index, value_expr in expr.args {
		value := runtime.eval_expr(value_expr)!
		key := expr.keys[index]
		if key == '__spread__' {
			runtime.merge_object_spread(mut fields, value)!
			continue
		}
		entry_key := runtime.object_entry_key(expr, index)!
		if key == '__proto__' && value.kind in [.object, .array, .func, .native_func, .proxy, .null] {
			prototype = value
			continue
		}
		if is_accessor_storage_key(entry_key) {
			hidden[entry_key] = value
			visible_key := accessor_visible_key(entry_key)
			hidden[descriptor_enumerable_key(visible_key)] = bool_value(true)
			if !is_symbol_property_key(visible_key) && !is_array_index_property_key(visible_key)
				&& visible_key !in property_order {
				property_order << visible_key
			}
		} else {
			fields[entry_key] = value
			if !is_symbol_property_key(entry_key) && !is_array_index_property_key(entry_key)
				&& entry_key !in property_order {
				property_order << entry_key
			}
		}
	}
	if property_order.len > 0 {
		hidden[property_order_storage_key] = string_value(property_order.join('|'))
	}
	base := if prototype.kind == .undefined {
		object_value_with_shallow_prototype(fields, hidden, runtime.current_constructor_prototype_existing('Object') or {
			builtin_object_prototype_reference()
		}, '')
	} else if prototype.kind == .null {
		mut null_hidden := hidden.clone()
		null_hidden[null_prototype_object_key] = bool_value(true)
		object_value_with_hidden(fields, null_hidden, '')
	} else {
		object_value_with_shallow_prototype(fields, hidden, prototype, '')
	}
	return runtime.object_value_with_identity(base)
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
	key := runtime.eval_expr(expr.key_exprs[index])!
	if runtime.throwing {
		return ''
	}
	return runtime.property_key_value(key)!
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
			source := runtime.eval_expr(arg.args[0])!
			if runtime.throwing {
				return values
			}
			values << runtime.iterable_items_value(source)!
		} else {
			value := runtime.eval_expr(arg)!
			if runtime.throwing {
				return values
			}
			values << value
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
