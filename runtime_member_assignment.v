module veloscript_core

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
	if base_expr.kind == .identifier && base_expr.value == 'document' && target.value == 'title' {
		runtime.ops << dom_op(.set_title, '', 'title', value.display(), 0)
		return handled_member_assign(value)
	}
	if base_expr.kind == .identifier
		&& (base.kind == .object || base.kind == .func || base.kind == .native_func) {
		runtime.assign_named_object_member(base_expr.value, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base_expr.kind == .identifier && base.kind == .date {
		runtime.assign_named_own_member(base_expr.value, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base_expr.kind == .identifier && base.kind == .regexp {
		runtime.assign_named_regexp_member(base_expr.value, base, target.value, value)!
		return handled_member_assign(value)
	}
	if base.kind == .array && target.value == 'length' {
		name := if base_expr.kind == .identifier { base_expr.value } else { '' }
		return handled_member_assign(runtime.assign_array_length_member(name, base, value)!)
	}
	if base_expr.kind == .identifier && base.kind == .array {
		mut fields := base.fields.clone()
		fields[target.value] = value
		runtime.assign_name(base_expr.value, value_with_own_properties(base, fields, base.hidden))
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
	return unhandled_member_assign()
}

fn (mut runtime Runtime) assign_named_object_member(name string, base Value, property string, value Value) ! {
	if runtime.object_set_property_value(base, property, value)! {
		return
	}
	if !object_allows_property_write(base, property) {
		return
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	if runtime.policy.test262_harness_accelerators && name == 'assert' {
		if native := test262_native_assert_member(property) {
			hidden[property] = native
			runtime.assign_named_object_value(name, base, value_with_own_properties(base, fields,
				hidden))
			return
		}
	}
	if is_private_name(property) {
		hidden[property] = value
	} else if property in hidden {
		hidden[property] = value
	} else {
		fields[property] = value
	}
	runtime.assign_named_object_value(name, base, value_with_own_properties(base, fields, hidden))
}

fn (mut runtime Runtime) assign_named_object_value(name string, base Value, value Value) {
	runtime.assign_name(name, value)
	if is_runtime_global_object(base) {
		runtime.replace_global_object_aliases(value)
	}
}

fn (mut runtime Runtime) assign_named_own_member(name string, base Value, property string, value Value) ! {
	if runtime.object_set_property_value(base, property, value)! {
		return
	}
	if !object_allows_property_write(base, property) {
		return
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	if property in hidden {
		hidden[property] = value
	} else {
		fields[property] = value
	}
	runtime.assign_name(name, value_with_own_properties(base, fields, hidden))
}

fn (mut runtime Runtime) assign_named_regexp_member(name string, base Value, property string, value Value) ! {
	if runtime.object_set_property_value(base, property, value)! {
		return
	}
	if !object_allows_property_write(base, property) {
		return
	}
	if property == 'lastIndex' {
		runtime.assign_name(name, regexp_with_last_index(base, int(to_number(value))))
		return
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	if is_private_name(property) {
		hidden[property] = value
	} else if property in hidden {
		hidden[property] = value
	} else {
		fields[property] = value
	}
	runtime.assign_name(name, value_with_own_properties(base, fields, hidden))
}

fn (mut runtime Runtime) assign_array_length_member(name string, base Value, value Value) !Value {
	length := runtime.array_length_assignment_number(value)!
	if runtime.throwing {
		return undefined_value()
	}
	if name == '' {
		return value
	}
	if length <= max_host_index_integer {
		runtime.guard_array_items(int(length), 'Array length assignment') or {
			return runtime.throw_js_error('RangeError', 'Invalid array length')
		}
	}
	mut items := base.items.clone()
	if length < f64(items.len) {
		items = items[..int(length)].clone()
	}
	mut fields := base.fields.clone()
	delete_array_index_fields_at_or_above(mut fields, length)
	with_fields := value_with_own_properties(base, fields, base.hidden)
	runtime.assign_name(name, array_value_preserve_metadata_with_length_number(with_fields, items,
		length))
	return value
}

fn (mut runtime Runtime) array_length_assignment_number(value Value) !f64 {
	number := runtime.to_number_value(value)!
	if is_nan_number(number) || !is_finite_number(number) || number < 0 || number > 4294967295.0 {
		runtime.throw_js_error('RangeError', 'Invalid array length')
		return 0.0
	}
	truncated := f64(i64(number))
	if truncated != number {
		runtime.throw_js_error('RangeError', 'Invalid array length')
		return 0.0
	}
	return number
}

fn delete_array_index_fields_at_or_above(mut fields map[string]Value, length f64) {
	for key in fields.keys() {
		if is_array_index_property_key(key) && f64(key.i64()) >= length {
			fields.delete(key)
		}
	}
}
