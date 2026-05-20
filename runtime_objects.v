module veloscript_core

fn (mut runtime Runtime) member(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	return match base.kind {
		.object {
			base.fields[expr.value] or { undefined_value() }
		}
		.array {
			if expr.value == 'length' {
				number_value(base.items.len)
			} else {
				undefined_value()
			}
		}
		.str {
			if expr.value == 'length' {
				number_value(base.text.len)
			} else {
				undefined_value()
			}
		}
		.dom_node {
			match expr.value {
				'textContent' {
					node := runtime.dom.find(base.selector) or { return undefined_value() }
					string_value(node.text)
				}
				'classList' {
					class_list_value(base.selector)
				}
				else {
					undefined_value()
				}
			}
		}
		else {
			undefined_value()
		}
	}
}

fn (mut runtime Runtime) index(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	key := runtime.eval_expr(expr.args[1])!
	return match base.kind {
		.array {
			index := int(key.number)
			if index >= 0 && index < base.items.len {
				base.items[index]
			} else {
				undefined_value()
			}
		}
		.object {
			base.fields[key.display()] or { undefined_value() }
		}
		else {
			undefined_value()
		}
	}
}

fn (mut runtime Runtime) call(expr Expr) !Value {
	if expr.args.len == 0 {
		return error('call target missing')
	}
	target := expr.args[0]
	if target.kind == .member {
		return runtime.call_member(target, expr.args[1..])!
	}
	if target.kind == .identifier && target.value == 'setTimeout' {
		return runtime.call_set_timeout(expr.args[1..])!
	}
	value := runtime.eval_expr(target)!
	if value.kind == .func {
		return runtime.call_user_function(value, expr.args[1..], undefined_value(), false)!
	}
	return error('unsupported call')
}

fn (mut runtime Runtime) new_object(expr Expr) !Value {
	if expr.args.len == 0 {
		return error('new target missing')
	}
	target := expr.args[0]
	if target.kind == .call {
		func := runtime.eval_expr(target.args[0])!
		if func.kind != .func {
			return error('new target is not a function')
		}
		return runtime.call_user_function(func, target.args[1..], object_value({}), true)
	}
	func := runtime.eval_expr(target)!
	if func.kind != .func {
		return error('new target is not a function')
	}
	return runtime.call_user_function(func, []Expr{}, object_value({}), true)
}

fn (mut runtime Runtime) call_user_function(func Value, arg_exprs []Expr, this_value Value, is_constructor bool) !Value {
	mut values := map[string]Value{}
	values['this'] = this_value
	for index, param in func.params {
		values[param] = if index < arg_exprs.len {
			runtime.eval_expr(arg_exprs[index])!
		} else {
			undefined_value()
		}
	}
	saved_returning := runtime.returning
	saved_return_value := runtime.return_value
	saved_breaking := runtime.breaking
	saved_continuing := runtime.continuing
	saved_throwing := runtime.throwing
	saved_throw_value := runtime.throw_value
	saved_loop_depth := runtime.loop_depth
	runtime.returning = false
	runtime.breaking = false
	runtime.continuing = false
	runtime.throwing = false
	runtime.return_value = undefined_value()
	runtime.throw_value = undefined_value()
	runtime.loop_depth = 0
	runtime.call_depth++
	runtime.scopes << Scope{
		values: values
	}
	runtime.eval_block(func.body)!
	scope_index := runtime.scopes.len - 1
	constructed := runtime.scopes[scope_index].values['this'] or { this_value }
	result := if is_constructor {
		if runtime.returning && runtime.return_value.kind == .object {
			runtime.return_value
		} else {
			constructed
		}
	} else if runtime.returning {
		runtime.return_value
	} else {
		undefined_value()
	}
	runtime.scopes.delete(runtime.scopes.len - 1)
	runtime.call_depth--
	if runtime.throwing {
		runtime.returning = saved_returning
		runtime.breaking = saved_breaking
		runtime.continuing = saved_continuing
		runtime.loop_depth = saved_loop_depth
		return result
	}
	runtime.returning = saved_returning
	runtime.breaking = saved_breaking
	runtime.continuing = saved_continuing
	runtime.throwing = saved_throwing
	runtime.return_value = saved_return_value
	runtime.throw_value = saved_throw_value
	runtime.loop_depth = saved_loop_depth
	return result
}

fn (mut runtime Runtime) call_member(target Expr, args []Expr) !Value {
	if target.args.len == 0 {
		return error('member call target missing')
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Math' {
		return runtime.call_math(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Array' {
		return runtime.call_array_static(target.value, args)!
	}
	base := runtime.eval_expr(target.args[0])!
	if base.kind == .object && target.args[0].kind == .identifier
		&& target.args[0].value == 'document' {
		if target.value == 'querySelector' {
			selector := runtime.eval_expr(args[0])!.display()
			if _ := runtime.dom.find(selector) {
				return dom_node_value(selector)
			}
			return null_value()
		}
	}
	if base.kind == .class_list {
		name := runtime.eval_expr(args[0])!.display()
		match target.value {
			'add' { runtime.ops << dom_op(.add_class, base.selector, 'class', name, 0) }
			'remove' { runtime.ops << dom_op(.remove_class, base.selector, 'class', name, 0) }
			'toggle' { runtime.ops << dom_op(.add_class, base.selector, 'class', name, 0) }
			else { return error('unsupported classList.${target.value}') }
		}

		return null_value()
	}
	if base.kind == .array {
		return runtime.call_array_member(target, base, args)!
	}
	if base.kind == .str {
		return runtime.call_string_member(target.value, base, args)!
	}
	if base.kind == .dom_node && target.value == 'addEventListener' {
		if !runtime.policy.allow_events {
			return error('events blocked by policy')
		}
		event_name := runtime.eval_expr(args[0])!.display()
		runtime.ops << dom_op(.add_event, base.selector, event_name, 'callback', 0)
		return null_value()
	}
	return error('unsupported member call ${target.value}')
}

fn (mut runtime Runtime) call_array_static(name string, args []Expr) !Value {
	match name {
		'isArray' {
			if args.len == 0 {
				return bool_value(false)
			}
			return bool_value(runtime.eval_expr(args[0])!.kind == .array)
		}
		else {
			return error('unsupported Array.${name}')
		}
	}
}

fn (mut runtime Runtime) call_math(name string, args []Expr) !Value {
	first := if args.len > 0 { runtime.eval_expr(args[0])!.number } else { 0.0 }
	second := if args.len > 1 { runtime.eval_expr(args[1])!.number } else { first }
	return match name {
		'abs' { number_value(abs_number(first)) }
		'max' { number_value(max_number(first, second)) }
		'min' { number_value(min_number(first, second)) }
		'floor' { number_value(int(first)) }
		else { error('unsupported Math.${name}') }
	}
}

fn abs_number(value f64) f64 {
	if value < 0 {
		return -value
	}
	return value
}

fn max_number(left f64, right f64) f64 {
	if left > right {
		return left
	}
	return right
}

fn min_number(left f64, right f64) f64 {
	if left < right {
		return left
	}
	return right
}

fn (mut runtime Runtime) call_array_member(target Expr, base Value, args []Expr) !Value {
	match target.value {
		'push' {
			if target.args[0].kind != .identifier {
				return error('array push requires assignable receiver')
			}
			mut items := base.items.clone()
			for arg in args {
				items << runtime.eval_expr(arg)!
			}
			runtime.assign_name(target.args[0].value, array_value(items))
			return number_value(items.len)
		}
		'pop' {
			if target.args[0].kind != .identifier {
				return error('array pop requires assignable receiver')
			}
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[items.len - 1] }
			if items.len > 0 {
				items.delete(items.len - 1)
			}
			runtime.assign_name(target.args[0].value, array_value(items))
			return value
		}
		'join' {
			sep := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { ',' }
			return string_value(base.items.map(it.display()).join(sep))
		}
		else {
			return error('unsupported Array.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) call_string_member(name string, base Value, args []Expr) !Value {
	match name {
		'charAt' {
			index := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			if index < 0 || index >= base.text.len {
				return string_value('')
			}
			return string_value(base.text[index].ascii_str())
		}
		else {
			return error('unsupported String.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) call_set_timeout(args []Expr) !Value {
	if !runtime.policy.allow_timers {
		return error('timers blocked by policy')
	}
	delay := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
	runtime.ops << dom_op(.timer, '', 'setTimeout', 'callback', delay)
	return number_value(0)
}

fn (mut runtime Runtime) assign(target Expr, value Value) !Value {
	if target.kind == .member && target.args.len > 0 {
		base := runtime.eval_expr(target.args[0])!
		if target.args[0].kind == .identifier && target.args[0].value == 'document'
			&& target.value == 'title' {
			runtime.ops << dom_op(.set_title, '', 'title', value.display(), 0)
			return value
		}
		if target.args[0].kind == .identifier && base.kind == .object {
			mut fields := base.fields.clone()
			fields[target.value] = value
			runtime.assign_name(target.args[0].value, object_value(fields))
			return value
		}
		if base.kind == .dom_node && target.value == 'textContent' {
			runtime.ops << dom_op(.set_text, base.selector, 'textContent', value.display(), 0)
			return value
		}
	}
	if target.kind == .index && target.args.len == 2 && target.args[0].kind == .identifier {
		return runtime.assign_index(target.args[0].value, target.args[1], value)!
	}
	if target.kind == .identifier {
		return runtime.assign_name(target.value, value)
	}
	return error('unsupported assignment target')
}

fn (mut runtime Runtime) assign_index(name string, key_expr Expr, value Value) !Value {
	base := runtime.lookup(name)!
	key := runtime.eval_expr(key_expr)!
	match base.kind {
		.array {
			mut items := base.items.clone()
			index := int(key.number)
			if index < 0 {
				return error('negative array index')
			}
			for items.len < index {
				items << undefined_value()
			}
			if index == items.len {
				items << value
			} else {
				items[index] = value
			}
			runtime.assign_name(name, array_value(items))
			return value
		}
		.object {
			mut fields := base.fields.clone()
			fields[key.display()] = value
			runtime.assign_name(name, object_value(fields))
			return value
		}
		else {
			return error('unsupported index assignment')
		}
	}
}

fn (mut runtime Runtime) object(expr Expr) !Value {
	mut fields := map[string]Value{}
	for index, key in expr.keys {
		fields[key] = runtime.eval_expr(expr.args[index])!
	}
	return object_value(fields)
}

fn (mut runtime Runtime) array(expr Expr) !Value {
	mut items := []Value{cap: expr.args.len}
	for item in expr.args {
		items << runtime.eval_expr(item)!
	}
	return array_value(items)
}
