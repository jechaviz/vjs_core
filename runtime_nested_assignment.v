module veloscript_core

fn (mut runtime Runtime) can_assign_nested_member(target Expr) bool {
	if target.kind == .member && target.args.len > 0 && target.args[0].kind == .member {
		return member_chain_root(target) != ''
	}
	return target.kind == .index && target.args.len == 2 && target.args[0].kind != .identifier
		&& member_chain_root(target) != ''
}

fn (mut runtime Runtime) assign_nested_member(target Expr, value Value) !Value {
	root := member_chain_root(target)
	props := runtime.member_assignment_properties(target)!
	if root == '' || props.len == 0 {
		return error('unsupported assignment target')
	}
	base := runtime.lookup(root)!
	updated := set_nested_member_property(base, props, value)!
	runtime.assign_name(root, updated)
	return value
}

fn member_chain_root(expr Expr) string {
	if expr.kind == .identifier {
		return expr.value
	}
	if expr.kind == .member && expr.args.len > 0 {
		return member_chain_root(expr.args[0])
	}
	if expr.kind == .index && expr.args.len > 0 {
		return member_chain_root(expr.args[0])
	}
	return ''
}

fn (mut runtime Runtime) member_assignment_properties(expr Expr) ![]string {
	if expr.kind == .identifier {
		return []string{}
	}
	if expr.kind == .member && expr.args.len > 0 {
		mut props := runtime.member_assignment_properties(expr.args[0])!
		props << expr.value
		return props
	}
	if expr.kind == .index && expr.args.len == 2 {
		mut props := runtime.member_assignment_properties(expr.args[0])!
		props << property_key(runtime.eval_expr(expr.args[1])!)
		return props
	}
	return error('unsupported assignment target')
}

fn set_nested_member_property(base Value, props []string, value Value) !Value {
	prop := props[0]
	if props.len == 1 {
		return value_with_member_property(base, prop, value)!
	}
	mut child := object_property_lookup(base, prop)
	if child.kind == .undefined {
		child = object_value({})
	}
	updated_child := set_nested_member_property(child, props[1..], value)!
	return value_with_member_property(base, prop, updated_child)
}

fn value_with_member_property(base Value, prop string, value Value) !Value {
	if base.kind == .array {
		mut fields := base.fields.clone()
		mut hidden := base.hidden.clone()
		if is_private_name(prop) || prop in hidden {
			hidden[prop] = value
		} else {
			fields[prop] = value
		}
		return value_with_own_properties(base, fields, hidden)
	}
	if base.kind !in [.object, .func, .native_func] {
		return error('unsupported assignment target')
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	if prop == 'prototype' || is_private_name(prop) {
		hidden[prop] = value
	} else {
		fields[prop] = value
	}
	return value_with_own_properties(base, fields, hidden)
}
