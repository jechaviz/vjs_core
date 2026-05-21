module veloscript_core

fn (mut runtime Runtime) member(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	return runtime.read_member(base, expr.value)!
}

fn (mut runtime Runtime) optional_member(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	if base.is_nullish() {
		return undefined_value()
	}
	return runtime.read_member(base, expr.value)!
}

fn (mut runtime Runtime) read_member(base Value, name string) !Value {
	return match base.kind {
		.proxy {
			runtime.proxy_get(base, name)!
		}
		.object {
			object_property_lookup(base, name)
		}
		.func, .native_func {
			value := object_property_lookup(base, name)
			if value.kind == .undefined {
				function_member_value(name)
			} else {
				value
			}
		}
		.array {
			if name == 'length' {
				number_value(base.items.len)
			} else if base.text != '' && name == 'BYTES_PER_ELEMENT' {
				number_value(typed_array_bytes(base.text))
			} else {
				object_property_lookup(base, name)
			}
		}
		.set, .map {
			if name == 'size' {
				number_value(base.items.len)
			} else {
				undefined_value()
			}
		}
		.str {
			if name == 'length' {
				number_value(base.text.len)
			} else {
				undefined_value()
			}
		}
		.symbol {
			symbol_member_value(name, base)
		}
		.regexp {
			match name {
				'global' { bool_value(base.flags.contains('g')) }
				'ignoreCase' { bool_value(base.flags.contains('i')) }
				'multiline' { bool_value(base.flags.contains('m')) }
				'dotAll' { bool_value(base.flags.contains('s')) }
				'unicode' { bool_value(base.flags.contains('u')) }
				'sticky' { bool_value(base.flags.contains('y')) }
				'source' { string_value(regexp_source_pattern(base.text)) }
				'flags' { string_value(base.flags) }
				'lastIndex' { number_value(base.number) }
				else { undefined_value() }
			}
		}
		.dom_node {
			match name {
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
	return runtime.read_index(base, key)!
}

fn (mut runtime Runtime) optional_index(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	if base.is_nullish() {
		return undefined_value()
	}
	key := runtime.eval_expr(expr.args[1])!
	return runtime.read_index(base, key)!
}

fn (mut runtime Runtime) read_index(base Value, key Value) !Value {
	return match base.kind {
		.array {
			if is_symbol_iterator_key(key) {
				return runtime.iterator_factory_value(base.items)
			}
			if key.kind != .number {
				return undefined_value()
			}
			index := int(key.number)
			if index >= 0 && index < base.items.len {
				base.items[index]
			} else {
				undefined_value()
			}
		}
		.object {
			object_property_lookup(base, property_key(key))
		}
		.proxy {
			runtime.proxy_get(base, property_key(key))!
		}
		.func, .native_func {
			object_property_lookup(base, property_key(key))
		}
		.set, .map {
			if is_symbol_iterator_key(key) {
				return runtime.iterator_factory_value(base.items)
			}
			undefined_value()
		}
		.str {
			if is_symbol_iterator_key(key) {
				return runtime.iterator_factory_value(string_iterator_items(base.text))
			}
			if key.kind != .number {
				return undefined_value()
			}
			index := int(key.number)
			if index >= 0 && index < base.text.len {
				string_value(base.text[index].ascii_str())
			} else {
				undefined_value()
			}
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
	if target.kind == .member || target.kind == .optional_member {
		return runtime.call_member(target, expr.args[1..])!
	}
	if target.kind == .identifier && target.value == 'setTimeout' {
		return runtime.call_set_timeout(expr.args[1..])!
	}
	if target.kind == .identifier && is_global_builtin(target.value) {
		return runtime.call_global_builtin(target.value, expr.args[1..])!
	}
	value := runtime.eval_expr(target)!
	if value.kind == .func {
		return runtime.call_user_function(value, expr.args[1..], undefined_value(), false)!
	}
	if value.kind == .native_func {
		return runtime.call_native_function(value, expr.args[1..])!
	}
	return error('unsupported call')
}

fn (mut runtime Runtime) optional_call(expr Expr) !Value {
	if expr.args.len == 0 {
		return error('optional call target missing')
	}
	target := expr.args[0]
	if target.kind == .member || target.kind == .optional_member {
		return runtime.call_member_optional(target, expr.args[1..])!
	}
	value := runtime.eval_expr(target)!
	if value.is_nullish() {
		return undefined_value()
	}
	if value.kind == .func {
		return runtime.call_user_function(value, expr.args[1..], undefined_value(), false)!
	}
	if value.kind == .native_func {
		return runtime.call_native_function(value, expr.args[1..])!
	}
	return error('unsupported optional call')
}

fn (mut runtime Runtime) call_user_function(func Value, arg_exprs []Expr, this_value Value, is_constructor bool) !Value {
	arg_values := runtime.eval_argument_values(arg_exprs)!
	return runtime.call_user_function_values(func, arg_values, this_value, is_constructor)
}

fn (mut runtime Runtime) call_user_function_values(func Value, arg_values []Value, this_value Value, is_constructor bool) !Value {
	mut values := map[string]Value{}
	values['this'] = this_value
	for index, param in func.params {
		values[param] = if index < arg_values.len {
			arg_values[index]
		} else {
			undefined_value()
		}
	}
	if func.rest != '' {
		values[func.rest] = if arg_values.len > func.params.len {
			array_value(arg_values[func.params.len..])
		} else {
			array_value([])
		}
	}
	saved_returning := runtime.returning
	saved_return_value := runtime.return_value
	saved_breaking := runtime.breaking
	saved_continuing := runtime.continuing
	saved_throwing := runtime.throwing
	saved_throw_value := runtime.throw_value
	saved_loop_depth := runtime.loop_depth
	saved_strict_mode := runtime.strict_mode
	runtime.returning = false
	runtime.breaking = false
	runtime.continuing = false
	runtime.throwing = false
	runtime.return_value = undefined_value()
	runtime.throw_value = undefined_value()
	runtime.loop_depth = 0
	runtime.strict_mode = runtime.strict_mode || has_strict_directive(func.body)
	runtime.call_depth++
	has_closure := func.closure.len > 0
	if has_closure {
		runtime.scopes << Scope{
			values: func.closure
		}
	}
	runtime.scopes << Scope{
		values: values
	}
	runtime.apply_default_params(func, arg_values.len)!
	runtime.eval_block(func.body)!
	scope_index := runtime.scopes.len - 1
	constructed := runtime.scopes[scope_index].values['this'] or { this_value }
	result := if is_constructor {
		if runtime.returning && runtime.return_value.kind == .object {
			runtime.return_value
		} else {
			attach_methods(constructed, func.methods, func.text)
		}
	} else if runtime.returning {
		runtime.return_value
	} else {
		undefined_value()
	}
	runtime.scopes.delete(runtime.scopes.len - 1)
	if has_closure {
		runtime.scopes.delete(runtime.scopes.len - 1)
	}
	runtime.call_depth--
	if runtime.throwing {
		runtime.returning = saved_returning
		runtime.breaking = saved_breaking
		runtime.continuing = saved_continuing
		runtime.loop_depth = saved_loop_depth
		runtime.strict_mode = saved_strict_mode
		return result
	}
	runtime.returning = saved_returning
	runtime.breaking = saved_breaking
	runtime.continuing = saved_continuing
	runtime.throwing = saved_throwing
	runtime.return_value = saved_return_value
	runtime.throw_value = saved_throw_value
	runtime.loop_depth = saved_loop_depth
	runtime.strict_mode = saved_strict_mode
	return result
}

fn attach_methods(value Value, methods map[string]Value, name string) Value {
	if value.kind != .object {
		return value
	}
	mut fields := value.fields.clone()
	for method_name, method in methods {
		fields[method_name] = method
	}
	return Value{
		kind:         .object
		text:         name
		fields:       fields
		hidden:       value.hidden.clone()
		has_proto:    value.has_proto
		proto_fields: value.proto_fields.clone()
		proto_hidden: value.proto_hidden.clone()
	}
}

fn (mut runtime Runtime) apply_default_params(func Value, provided int) ! {
	scope_index := runtime.scopes.len - 1
	for index, param in func.params {
		if index >= func.defaults.len || func.defaults[index].kind == .empty {
			continue
		}
		current := runtime.scopes[scope_index].values[param] or { undefined_value() }
		if index >= provided || current.kind == .undefined {
			runtime.scopes[scope_index].values[param] = runtime.eval_expr(func.defaults[index])!
		}
	}
}

fn (mut runtime Runtime) call_member(target Expr, args []Expr) !Value {
	return runtime.call_member_with_mode(target, args, false)
}

fn (mut runtime Runtime) call_member_optional(target Expr, args []Expr) !Value {
	return runtime.call_member_with_mode(target, args, true)
}

fn (mut runtime Runtime) call_member_with_mode(target Expr, args []Expr, optional_method bool) !Value {
	if target.args.len == 0 {
		return error('member call target missing')
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Math' {
		return runtime.call_math(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Object' {
		return runtime.call_object_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Array' {
		return runtime.call_array_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'JSON' {
		return runtime.call_json_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Number' {
		return runtime.call_number_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'String' {
		return runtime.call_string_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Date' {
		return runtime.call_date_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Promise' {
		return runtime.call_promise_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Reflect' {
		return runtime.call_reflect_static(target.value, args)!
	}
	base := runtime.eval_expr(target.args[0])!
	if base.is_nullish() && (target.kind == .optional_member || optional_method
		|| expr_contains_optional(target.args[0])) {
		return undefined_value()
	}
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
	if base.kind == .object {
		if is_array_buffer_value(base) {
			return runtime.call_array_buffer_member(target, base, args)!
		}
		if is_data_view_value(base) {
			return runtime.call_data_view_member(target, base, args)!
		}
		method := object_property_lookup(base, target.value)
		if method.kind != .undefined {
			if optional_method && method.is_nullish() {
				return undefined_value()
			}
			if method.kind == .func {
				return runtime.call_user_function(method, args, base, false)!
			}
			if method.kind == .native_func {
				return runtime.call_native_function(method, args)!
			}
		}
		if optional_method && !has_object_builtin(target.value) {
			return undefined_value()
		}
		return runtime.call_object_member(target.value, base, args)!
	}
	if base.kind == .proxy {
		return runtime.call_proxy_member(target, base, args, optional_method)!
	}
	if base.kind == .func || base.kind == .native_func {
		if has_function_member(target.value) {
			return runtime.call_function_member(target.value, base, args)
		}
		method := object_property_lookup(base, target.value)
		if method.kind == .func {
			return runtime.call_user_function(method, args, base, false)!
		}
		if method.kind == .native_func {
			return runtime.call_native_function(method, args)!
		}
		if optional_method {
			return undefined_value()
		}
		return error('unsupported function static ${target.value}')
	}
	if base.kind == .array {
		return runtime.call_array_member(target, base, args)!
	}
	if base.kind == .set {
		return runtime.call_set_member(target, base, args)!
	}
	if base.kind == .map {
		return runtime.call_map_member(target, base, args)!
	}
	if base.kind == .promise {
		return runtime.call_promise_member(target.value, base, args)!
	}
	if base.kind == .str {
		return runtime.call_string_member(target.value, base, args)!
	}
	if base.kind == .number {
		return runtime.call_number_member(target.value, base, args)!
	}
	if base.kind == .boolean {
		return runtime.call_boolean_member(target.value, base, args)!
	}
	if base.kind == .symbol {
		return call_symbol_member(target.value, base)!
	}
	if base.kind == .regexp {
		return runtime.call_regexp_member(target.value, base, args, target.args[0])!
	}
	if base.kind == .date {
		return runtime.call_date_member(target.value, base, args)!
	}
	if base.kind == .dom_node && target.value == 'addEventListener' {
		if !runtime.policy.allow_events {
			return error('events blocked by policy')
		}
		event_name := runtime.eval_expr(args[0])!.display()
		runtime.ops << dom_op(.add_event, base.selector, event_name, 'callback', 0)
		return null_value()
	}
	if optional_method {
		return undefined_value()
	}
	return error('unsupported member call ${target.value}')
}

fn expr_contains_optional(expr Expr) bool {
	if expr.kind == .optional_member || expr.kind == .optional_index || expr.kind == .optional_call {
		return true
	}
	for arg in expr.args {
		if expr_contains_optional(arg) {
			return true
		}
	}
	return false
}

fn has_object_builtin(name string) bool {
	return is_object_prototype_builtin(name)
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
	if target.kind == .object || target.kind == .array {
		runtime.bind_pattern(target, value, false)!
		return value
	}
	if target.kind == .member && target.args.len > 0 {
		base := runtime.eval_expr(target.args[0])!
		if target.args[0].kind == .identifier && target.args[0].value == 'document'
			&& target.value == 'title' {
			runtime.ops << dom_op(.set_title, '', 'title', value.display(), 0)
			return value
		}
		if target.args[0].kind == .identifier && base.kind == .object {
			if !object_allows_property_write(base, target.value) {
				return value
			}
			mut fields := base.fields.clone()
			fields[target.value] = value
			runtime.assign_name(target.args[0].value, object_value_preserve_prototype(fields,
				base.hidden, base))
			return value
		}
		if target.args[0].kind == .identifier && base.kind == .proxy {
			return runtime.proxy_set_member(target.args[0].value, base, target.value, value)!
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
		return runtime.assign_identifier(target.value, value)!
	}
	return error('unsupported assignment target')
}

fn (mut runtime Runtime) assign_index(name string, key_expr Expr, value Value) !Value {
	key := runtime.eval_expr(key_expr)!
	return runtime.assign_index_value(name, key, value)
}

fn (mut runtime Runtime) object(expr Expr) !Value {
	mut fields := map[string]Value{}
	for index, key in expr.keys {
		value := runtime.eval_expr(expr.args[index])!
		if key == '__spread__' {
			runtime.merge_object_spread(mut fields, value)!
			continue
		}
		fields[key] = value
	}
	return object_value(fields)
}

fn (mut runtime Runtime) array(expr Expr) !Value {
	mut items := []Value{cap: expr.args.len}
	for item in expr.args {
		if item.kind == .spread {
			items << iterable_items(runtime.eval_expr(item.args[0])!)!
		} else {
			items << runtime.eval_expr(item)!
		}
	}
	return array_value(items)
}

fn (mut runtime Runtime) eval_argument_values(args []Expr) ![]Value {
	mut values := []Value{cap: args.len}
	for arg in args {
		if arg.kind == .spread {
			values << iterable_items(runtime.eval_expr(arg.args[0])!)!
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
