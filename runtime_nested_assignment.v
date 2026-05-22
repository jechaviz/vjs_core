module veloscript_core

fn (mut runtime Runtime) can_assign_nested_member(target Expr) bool {
	return target.kind == .member && target.args.len > 0 && target.args[0].kind == .member
		&& member_chain_root(target) != ''
}

fn (mut runtime Runtime) assign_nested_member(target Expr, value Value) !Value {
	root := member_chain_root(target)
	props := member_chain_properties(target)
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
	return ''
}

fn member_chain_properties(expr Expr) []string {
	if expr.kind == .member && expr.args.len > 0 {
		mut props := member_chain_properties(expr.args[0])
		props << expr.value
		return props
	}
	return []string{}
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

