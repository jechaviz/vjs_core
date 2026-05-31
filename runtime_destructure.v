module veloscript_core

fn (mut runtime Runtime) bind_pattern(pattern Expr, value Value, declare bool) ! {
	match pattern.kind {
		.identifier {
			runtime.bind_name(pattern.value, value, declare)
		}
		.object {
			runtime.bind_object_pattern(pattern, value, declare)!
		}
		.array {
			runtime.bind_array_pattern(pattern, value, declare)!
		}
		.assignment {
			runtime.bind_default_pattern(pattern, value, declare)!
		}
		.member, .index {
			if declare {
				return error('unsupported binding target')
			}
			runtime.assign(pattern, value)!
		}
		.spread {
			if pattern.args.len == 0 {
				return error('rest binding target missing')
			}
			runtime.bind_pattern(pattern.args[0], value, declare)!
		}
		else {
			return error('unsupported destructuring target')
		}
	}
}

fn (mut runtime Runtime) bind_default_pattern(pattern Expr, value Value, declare bool) ! {
	if pattern.args.len < 2 {
		return error('default destructuring initializer missing')
	}
	mut bound := value
	if value.kind == .undefined {
		bound = runtime.eval_expr(pattern.args[1])!
	}
	runtime.bind_pattern(pattern.args[0], bound, declare)!
}

fn (mut runtime Runtime) bind_name(name string, value Value, declare bool) {
	if declare {
		runtime.declare(name, value)
		return
	}
	runtime.assign_name(name, value)
}

fn (mut runtime Runtime) bind_object_pattern(pattern Expr, value Value, declare bool) ! {
	if value.kind in [.null, .undefined] {
		return error('object destructuring target is not object coercible')
	}
	mut excluded := []string{}
	for index, key in pattern.keys {
		target := pattern.args[index]
		if key == '__spread__' {
			runtime.bind_pattern(target, object_rest(value, excluded), declare)!
			continue
		}
		excluded << key
		item := runtime.object_get_property_value(value, key)!
		runtime.bind_pattern(target, item, declare)!
	}
}

fn (mut runtime Runtime) bind_array_pattern(pattern Expr, value Value, declare bool) ! {
	if value.kind != .array && value.kind != .str {
		return error('array destructuring target is not iterable')
	}
	items := destructurable_items(value)
	for index, target in pattern.args {
		if target.kind == .spread {
			rest := if index < items.len { items[index..] } else { []Value{} }
			runtime.bind_pattern(target, array_value(rest), declare)!
			break
		}
		item := if index < items.len { items[index] } else { undefined_value() }
		runtime.bind_pattern(target, item, declare)!
	}
}

fn destructurable_items(value Value) []Value {
	if value.kind == .array {
		return value.items.clone()
	}
	if value.kind == .str {
		mut items := []Value{cap: value.text.len}
		for index in 0 .. value.text.len {
			items << string_value(value.text[index].ascii_str())
		}
		return items
	}
	return []
}

fn object_rest(value Value, excluded []string) Value {
	mut fields := map[string]Value{}
	for key, item in value.fields {
		if key in excluded {
			continue
		}
		fields[key] = item
	}
	return object_value(fields)
}
