module vjs_core

struct MemberAssignResult {
	handled bool
	value   Value
}

fn handled_member_assign(value Value) MemberAssignResult {
	return MemberAssignResult{
		handled: true
		value:   value
	}
}

fn unhandled_member_assign() MemberAssignResult {
	return MemberAssignResult{}
}

fn (mut runtime Runtime) assign_direct_member(target Expr, value Value) !MemberAssignResult {
	if target.kind != .member || target.args.len == 0 {
		return unhandled_member_assign()
	}
	base_expr := target.args[0]
	base := runtime.eval_expr(base_expr)!
	base_name := member_base_assignment_name(base_expr)
	if base_expr.kind == .identifier && base_expr.value == 'document' && target.value == 'title' {
		runtime.ops << dom_op(.set_title, '', 'title', value.display(), 0)
		return handled_member_assign(value)
	}
	if is_runtime_global_object(runtime.live_global_object_value(base)) {
		runtime.assign_global_object_member(base_name, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base_expr.kind == .identifier
		&& (base.kind == .object || base.kind == .func || base.kind == .native_func) {
		runtime.assign_named_object_member(base_expr.value, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base_expr.kind != .identifier && is_ecmascript_object_value(base) {
		if runtime.object_set_property_value(base, target.value, value)! {
			return handled_member_assign(value)
		}
		if runtime.throwing {
			return handled_member_assign(undefined_value())
		}
	}
	if base_expr.kind == .identifier && base.kind == .date {
		runtime.assign_named_own_member(base_expr.value, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base_expr.kind == .identifier && base.kind == .regexp {
		runtime.assign_named_regexp_member(base_expr.value, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base_expr.kind == .identifier && base.kind == .promise {
		runtime.assign_named_own_member(base_expr.value, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base.kind == .array && target.value == 'length' {
		name := if base_expr.kind == .identifier { base_expr.value } else { '' }
		return handled_member_assign(runtime.assign_array_length_member(name, base, value)!)
	}
	if base_expr.kind == .identifier && base.kind == .array {
		runtime.assign_named_array_property(base_expr.value, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base_expr.kind == .identifier && base.kind == .proxy {
		return handled_member_assign(runtime.proxy_set_member(base_expr.value, base, target.value,
			value)!)
	}
	if base.kind == .dom_node && target.value == 'textContent' {
		runtime.ops << dom_op(.set_text, base.selector, 'textContent', value.display(), 0)
		return handled_member_assign(value)
	}
	if base.kind == .dom_node && target.value == 'className' {
		runtime.ops << dom_op(.set_attr, base.selector, 'class', value.display(), 0)
		return handled_member_assign(value)
	}
	if base.kind == .dom_node && target.value == 'value' {
		runtime.ops << dom_op(.set_attr, base.selector, 'value', value.display(), 0)
		return handled_member_assign(value)
	}
	if base.kind == .dom_node && target.value == 'innerHTML' {
		runtime.ops << dom_op(.set_inner_html, base.selector, 'innerHTML', value.display(),
			0)
		return handled_member_assign(value)
	}
	if base.kind == .dom_style {
		runtime.ops << dom_op(.set_style, base.selector, css_property_name(target.value),
			value.display(), 0)
		return handled_member_assign(value)
	}
	if base.kind == .dom_dataset {
		runtime.ops << dom_op(.set_attr, base.selector, dataset_attr_name(target.value),
			value.display(), 0)
		return handled_member_assign(value)
	}
	return unhandled_member_assign()
}

fn member_base_assignment_name(base_expr Expr) string {
	if base_expr.kind != .identifier {
		return ''
	}
	return base_expr.value
}

fn (mut runtime Runtime) assign_global_object_member(name string, base Value, property string, value Value) ! {
	target := runtime.live_global_object_value(base)
	if accessor_set_key(property) in target.hidden || accessor_get_key(property) in target.hidden {
		if runtime.object_set_property_value(target, property, value)! {
			return
		}
	}
	if !object_allows_property_write(target, property) {
		return
	}
	existed := own_property(target, property).exists
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	hidden.delete(lazy_deleted_key(property))
	append_property_order(mut hidden, property, existed)
	if is_private_name(property) || global_object_assignment_prefers_hidden(target, property)
		|| property in hidden {
		hidden[property] = value
	} else {
		fields[property] = value
	}
	updated := value_with_own_properties_owned(target, fields, hidden)
	if runtime.scopes.len > 0 {
		runtime.scopes[0].values[property] = value
	}
	if name != '' {
		runtime.track_global_object_alias(name)
	}
	runtime.replace_global_object_aliases(updated)
	runtime.sync_identity_aliases(base, updated)
}

fn (mut runtime Runtime) assign_nested_index_member(target Expr, value Value) !MemberAssignResult {
	if target.kind != .index || target.args.len != 2 {
		return unhandled_member_assign()
	}
	if target.args[0].kind == .identifier {
		return unhandled_member_assign()
	}
	root := member_chain_root(target)
	if root != '' {
		props := runtime.member_assignment_properties(target)!
		if runtime.throwing {
			return handled_member_assign(undefined_value())
		}
		base := runtime.lookup(root)!
		updated := runtime.value_with_nested_member_property(base, props, value)!
		runtime.track_object_identity_tree(updated)
		runtime.assign_name(root, updated)
		return handled_member_assign(value)
	}
	base_expr := target.args[0]
	if base_expr.kind !in [.member, .index] {
		return unhandled_member_assign()
	}
	base := runtime.eval_expr(base_expr)!
	key_value := runtime.eval_expr(target.args[1])!
	key := runtime.property_key_value(key_value)!
	if runtime.throwing {
		return handled_member_assign(undefined_value())
	}
	updated_value := runtime.value_with_assigned_own_property(base, key, value)!
	if runtime.throwing {
		return handled_member_assign(undefined_value())
	}
	updated := runtime.object_value_preserve_identity(base, updated_value)
	runtime.assign(base_expr, updated)!
	return handled_member_assign(value)
}

fn (mut runtime Runtime) value_with_assigned_own_property(base Value, property string, value Value) !Value {
	if runtime.object_set_property_value(base, property, value)! {
		return base
	}
	if !object_allows_property_write(base, property) {
		return base
	}
	if base.kind == .array && (property == 'length' || is_array_index_property_key(property)) {
		return runtime.value_with_member_property(base, property, value)
	}
	existed := own_property(base, property).exists
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	hidden.delete(lazy_deleted_key(property))
	append_property_order(mut hidden, property, existed)
	if property in hidden {
		hidden[property] = value
	} else {
		fields[property] = value
	}
	return value_with_own_properties_owned(base, fields, hidden)
}

fn (mut runtime Runtime) assign_named_object_member(name string, base Value, property string, value Value) ! {
	target := runtime.live_global_object_value(base)
	if runtime.object_set_property_value(target, property, value)! {
		return
	}
	if runtime.assign_typed_array_prototype_property(name, target, property, value)! {
		return
	}
	if !object_allows_property_write(target, property) {
		return
	}
	existed := own_property(target, property).exists
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	hidden.delete(lazy_deleted_key(property))
	append_property_order(mut hidden, property, existed)
	if runtime.policy.test262_harness_accelerators && name == 'assert' {
		if native := test262_native_assert_member(property) {
			hidden[property] = native
			runtime.assign_named_object_value(name, target, value_with_own_properties_owned(target,
				fields, hidden))
			return
		}
	}
	if property == 'prototype' || is_private_name(property)
		|| global_object_assignment_prefers_hidden(target, property) {
		hidden[property] = value
	} else if property in hidden {
		hidden[property] = value
	} else {
		fields[property] = value
	}
	runtime.assign_named_object_value(name, target, value_with_own_properties_owned(target, fields,
		hidden))
}

fn (mut runtime Runtime) assign_named_object_value(name string, base Value, value Value) {
	if is_runtime_global_object(base) {
		runtime.track_global_object_alias(name)
		runtime.replace_global_object_aliases(value)
		return
	}
	runtime.assign_name(name, value)
}

fn (mut runtime Runtime) assign_named_own_member(name string, base Value, property string, value Value) ! {
	target := runtime.live_global_object_value(base)
	if runtime.object_set_property_value(target, property, value)! {
		return
	}
	if runtime.assign_typed_array_prototype_property(name, target, property, value)! {
		return
	}
	if !object_allows_property_write(target, property) {
		return
	}
	existed := own_property(target, property).exists
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	hidden.delete(lazy_deleted_key(property))
	append_property_order(mut hidden, property, existed)
	if property == 'prototype' || property in hidden
		|| global_object_assignment_prefers_hidden(target, property) {
		hidden[property] = value
	} else {
		fields[property] = value
	}
	updated := value_with_own_properties_owned(target, fields, hidden)
	if target.kind == .date {
		runtime.assign_name(name, runtime.date_value_preserve_identity(target, updated))
		return
	}
	runtime.assign_name(name, updated)
}

fn (mut runtime Runtime) assign_named_regexp_member(name string, base Value, property string, value Value) ! {
	if runtime.object_set_property_value(base, property, value)! {
		return
	}
	if !object_allows_property_write(base, property) {
		return
	}
	existed := own_property(base, property).exists
	if property == 'lastIndex' {
		runtime.assign_name(name, runtime.regexp_value_preserve_identity(base, regexp_with_last_index(base,
			int(to_number(value)))))
		return
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	hidden.delete(lazy_deleted_key(property))
	append_property_order(mut hidden, property, existed)
	if is_private_name(property) {
		hidden[property] = value
	} else if property in hidden {
		hidden[property] = value
	} else {
		fields[property] = value
	}
	runtime.assign_name(name, value_with_own_properties_owned(base, fields, hidden))
}

fn (mut runtime Runtime) assign_array_length_member(name string, base Value, value Value) !Value {
	length := runtime.array_length_assignment_number(value)!
	if runtime.throwing {
		return undefined_value()
	}
	if name == '' {
		return value
	}
	current := runtime.lookup(name) or { base }
	if !property_descriptor_writable(current, 'length') {
		if runtime.strict_mode {
			return runtime.throw_type_error('Cannot assign to read only array length')
		}
		return value
	}
	runtime.assign_name(name, runtime.array_with_assigned_length(current, length)!)
	return value
}

fn (mut runtime Runtime) array_length_assignment_number(value Value) !f64 {
	uint_source := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0.0
	}
	length := f64(to_uint32_value(number_value(uint_source)))
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0.0
	}
	if is_nan_number(number) || !is_finite_number(number) || length != number {
		runtime.throw_js_error('RangeError', 'Invalid array length')
		return 0.0
	}
	return length
}

fn delete_array_index_fields_at_or_above(mut fields map[string]Value, length f64) {
	for key in fields.keys() {
		if is_array_index_property_key(key) && f64(key.i64()) >= length {
			fields.delete(key)
		}
	}
}
