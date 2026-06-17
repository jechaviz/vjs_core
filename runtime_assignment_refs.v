module vjs_core

struct AssignmentRef {
	mode     string
	name     string
	property string
	key      Value
	base     Value
	value    Value
}

fn (mut runtime Runtime) assign(target Expr, value Value) !Value {
	if runtime.throwing {
		return undefined_value()
	}
	if target.kind == .object || target.kind == .array {
		runtime.bind_pattern(target, value, false)!
		return value
	}
	member_result := runtime.assign_direct_member(target, value)!
	if member_result.handled {
		return member_result.value
	}
	if target.kind == .index && target.args.len == 2 && target.args[0].kind == .identifier {
		return runtime.assign_index(target.args[0].value, target.args[1], value)!
	}
	nested_index_result := runtime.assign_nested_index_member(target, value)!
	if nested_index_result.handled {
		return nested_index_result.value
	}
	if runtime.can_assign_nested_member(target) {
		return runtime.assign_nested_member(target, value)!
	}
	if target.kind == .identifier {
		return runtime.assign_identifier(target.value, value)!
	}
	return error('unsupported assignment target')
}

fn (mut runtime Runtime) assign_expr(target Expr, value_expr Expr) !Value {
	value := runtime.eval_expr(value_expr)!
	if runtime.throwing {
		return undefined_value()
	}
	result := runtime.assign(target, value)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.record_member_assignment_ref(target, value_expr)!
	return result
}

fn (mut runtime Runtime) assign_index(name string, key_expr Expr, value Value) !Value {
	key := runtime.eval_expr(key_expr)!
	return runtime.assign_index_value(name, key, value)
}

fn (mut runtime Runtime) compound_assign(target Expr, op string, value_expr Expr) !Value {
	reference := runtime.assignment_ref(target)!
	if runtime.throwing {
		return undefined_value()
	}
	current := reference.value
	if is_logical_assignment(op) && !logical_assignment_writes(op, current) {
		return current
	}
	value := if is_logical_assignment(op) {
		runtime.eval_expr(value_expr)!
	} else {
		runtime.binary_values(compound_binary_operator(op)!, current,
			runtime.eval_expr(value_expr)!)!
	}
	runtime.write_assignment_ref(reference, value)!
	return value
}

fn (mut runtime Runtime) postfix_update(target Expr, op string) !Value {
	reference := runtime.assignment_ref(target)!
	if runtime.throwing {
		return undefined_value()
	}
	current := reference.value
	step := if current.kind == .bigint { bigint_value('1') } else { literal_value('1') }
	value := runtime.binary_values(compound_binary_operator(op)!, current, step)!
	runtime.write_assignment_ref(reference, value)!
	return current
}

fn compound_binary_operator(op string) !string {
	return match op {
		'+=' { '+' }
		'-=' { '-' }
		'*=' { '*' }
		'**=' { '**' }
		'/=' { '/' }
		'&=' { '&' }
		'|=' { '|' }
		'^=' { '^' }
		'<<=' { '<<' }
		'>>=' { '>>' }
		'>>>=' { '>>>' }
		else { error('unsupported compound assignment operator ${op}') }
	}
}

fn is_logical_assignment(op string) bool {
	return op == '&&=' || op == '||=' || op == '??='
}

fn logical_assignment_writes(op string, current Value) bool {
	return match op {
		'&&=' { current.truthy() }
		'||=' { !current.truthy() }
		'??=' { current.is_nullish() }
		else { false }
	}
}

fn (mut runtime Runtime) assignment_ref(target Expr) !AssignmentRef {
	if is_call_assignment_target(target) {
		runtime.eval_expr(target)!
		if runtime.throwing {
			return AssignmentRef{
				mode: 'abrupt'
			}
		}
		runtime.throw_js_error('ReferenceError', 'invalid assignment target')
		return AssignmentRef{
			mode: 'abrupt'
		}
	}
	if target.kind == .identifier {
		return AssignmentRef{
			mode:  'name'
			name:  target.value
			value: runtime.lookup(target.value)!
		}
	}
	if target.kind == .member && target.args.len > 0 {
		return runtime.member_assignment_ref(target)!
	}
	if target.kind == .index && target.args.len == 2 {
		return runtime.index_assignment_ref(target)!
	}
	return error('unsupported assignment target')
}

fn (mut runtime Runtime) member_assignment_ref(target Expr) !AssignmentRef {
	base_expr := target.args[0]
	base := runtime.eval_expr(base_expr)!
	name := if base_expr.kind == .identifier { base_expr.value } else { '' }
	mode := if name == 'document' && target.value == 'title' {
		'document_title'
	} else if base.kind == .dom_node && target.value == 'textContent' {
		'dom_text'
	} else if base.kind == .dom_node && target.value == 'className' {
		'dom_class'
	} else if base.kind == .dom_node && target.value == 'value' {
		'dom_value'
	} else if base.kind == .dom_node && target.value == 'innerHTML' {
		'dom_inner_html'
	} else if base.kind == .dom_style {
		'dom_style'
	} else if is_runtime_global_object(runtime.live_global_object_value(base)) {
		'global_member'
	} else if (base.kind == .object || base.kind == .func || base.kind == .native_func)
		&& name != '' {
		'object_member'
	} else if base.kind == .date && name != '' {
		'own_member'
	} else if base.kind == .proxy && name != '' {
		'proxy_member'
	} else if base.kind == .regexp && name != '' && target.value == 'lastIndex' {
		'regexp_last_index'
	} else {
		'unsupported_member'
	}
	return AssignmentRef{
		mode:     mode
		name:     name
		property: target.value
		base:     base
		value:    runtime.read_member(base, target.value)!
	}
}

fn (mut runtime Runtime) index_assignment_ref(target Expr) !AssignmentRef {
	base_expr := target.args[0]
	base := runtime.eval_expr(base_expr)!
	key := runtime.eval_expr(target.args[1])!
	name := if base_expr.kind == .identifier { base_expr.value } else { '' }
	mode := if name != '' { 'index' } else { 'unsupported_index' }
	return AssignmentRef{
		mode:  mode
		name:  name
		key:   key
		base:  base
		value: runtime.read_index(base, key)!
	}
}

fn (mut runtime Runtime) write_assignment_ref(reference AssignmentRef, value Value) !Value {
	match reference.mode {
		'name' {
			return runtime.assign_identifier(reference.name, value)!
		}
		'document_title' {
			runtime.ops << dom_op(.set_title, '', 'title', value.display(), 0)
			return value
		}
		'object_member' {
			runtime.assign_named_object_member(reference.name, reference.base, reference.property,
				value)!
			return value
		}
		'global_member' {
			runtime.assign_global_object_member(reference.name, reference.base, reference.property,
				value)!
			return value
		}
		'own_member' {
			runtime.assign_named_own_member(reference.name, reference.base, reference.property,
				value)!
			return value
		}
		'proxy_member' {
			return runtime.proxy_set_member(reference.name, reference.base, reference.property,
				value)!
		}
		'regexp_last_index' {
			runtime.assign_named_regexp_member(reference.name, reference.base, reference.property,
				value)!
			return value
		}
		'dom_text' {
			runtime.ops << dom_op(.set_text, reference.base.selector, 'textContent',
				value.display(), 0)
			return value
		}
		'dom_class' {
			runtime.ops << dom_op(.set_attr, reference.base.selector, 'class', value.display(),
				0)
			return value
		}
		'dom_value' {
			runtime.ops << dom_op(.set_attr, reference.base.selector, 'value', value.display(),
				0)
			return value
		}
		'dom_inner_html' {
			runtime.ops << dom_op(.set_inner_html, reference.base.selector, 'innerHTML',
				value.display(), 0)
			return value
		}
		'dom_style' {
			runtime.ops << dom_op(.set_style, reference.base.selector, css_property_name(reference.property),
				value.display(), 0)
			return value
		}
		'index' {
			return runtime.assign_index_value(reference.name, reference.key, value)
		}
		else {
			return error('unsupported assignment target')
		}
	}
}

fn (mut runtime Runtime) assign_index_value(name string, key Value, value Value) !Value {
	base := runtime.lookup(name)!
	match base.kind {
		.array {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			if is_typed_array_value(base) {
				return runtime.assign_typed_array_property(name, base, key_text, value)
			}
			if runtime.assign_typed_array_prototype_property(name, base, key_text, value)! {
				return value
			}
			if is_array_index_property_key(key_text) {
				if key_text.i64() > i64(max_host_index_integer) {
					return runtime.assign_array_sparse_index(name, base, key_text, value)
				}
				return runtime.assign_array_numeric_index(name, base, int(key_text.i64()), value)
			}
			if key.kind != .number {
				return runtime.assign_named_array_property(name, base, key_text, value)
			}
			if !number_is_array_index_property(key.number) {
				return runtime.assign_named_array_property(name, base, key_text, value)
			}
			return runtime.assign_array_numeric_index(name, base, int(key.number), value)
		}
		.object, .func, .native_func, .date {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.assign_named_own_member(name, base, key_text, value)!
			return value
		}
		.regexp {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.assign_named_regexp_member(name, base, key_text, value)!
			return value
		}
		.proxy {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			return runtime.proxy_set_member(name, base, key_text, value)
		}
		else {
			return error('unsupported index assignment')
		}
	}
}

fn (mut runtime Runtime) assign_named_array_property(name string, base Value, key string, value Value) !Value {
	if is_typed_array_value(base) {
		return runtime.assign_typed_array_property(name, base, key, value)
	}
	if runtime.object_set_property_value(base, key, value)! {
		return value
	}
	if !object_allows_property_write(base, key) {
		return value
	}
	existed := own_property(base, key).exists
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	append_property_order(mut hidden, key, existed)
	if key in hidden {
		hidden[key] = value
	} else {
		fields[key] = value
	}
	runtime.assign_name(name, value_with_own_properties_owned(base, fields, hidden))
	return value
}

fn (mut runtime Runtime) assign_typed_array_property(name string, base Value, key string, value Value) !Value {
	outcome := runtime.typed_array_set_property_with_refs(base, key, value, base, name, name)!
	if runtime.throwing {
		return undefined_value()
	}
	if outcome.target_updated {
		runtime.assign_name(name, outcome.target)
	} else if outcome.receiver_updated {
		runtime.assign_name(name, outcome.receiver)
	}
	if !outcome.ok && runtime.strict_mode {
		return runtime.throw_type_error('Cannot set TypedArray property')
	}
	return value
}

fn (mut runtime Runtime) assign_typed_array_prototype_property(name string, base Value, key string, value Value) !bool {
	outcome := runtime.typed_array_set_via_prototype_with_refs(base, key, value, base, name)!
	if !outcome.handled {
		return false
	}
	if runtime.throwing {
		return true
	}
	if outcome.receiver_updated {
		runtime.assign_name(name, outcome.receiver)
	}
	if !outcome.ok && runtime.strict_mode {
		runtime.throw_type_error('Cannot set TypedArray prototype property')
	}
	return true
}

fn number_is_array_index_property(number f64) bool {
	return is_finite_number(number) && number >= 0 && number < 4294967295.0
		&& number == f64(int(number))
}

fn (mut runtime Runtime) assign_array_sparse_index(name string, base Value, key string, value Value) !Value {
	mut fields := base.fields.clone()
	fields[key] = value
	with_field := value_with_own_properties(base, fields, base.hidden)
	updated := array_value_after_index_assignment(with_field, base.items,
		array_length_after_index_key_write(base, key))
	runtime.assign_name(name, updated)
	return value
}

fn (mut runtime Runtime) assign_array_numeric_index(name string, base Value, index int, value Value) !Value {
	if index < 0 {
		return error('negative array index')
	}
	stored := if is_typed_array_value(base) {
		runtime.typed_array_coerce_element(base.text, value)!
	} else {
		value
	}
	if runtime.assign_array_numeric_index_in_scope(name, index, stored)! {
		return value
	}
	mut items := base.items.clone()
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	key := index.str()
	hidden.delete(key)
	hidden.delete(array_hole_storage_key(index))
	if index > items.len {
		fields[key] = stored
		with_field := value_with_own_properties_owned(base, fields, hidden)
		updated := array_value_after_index_assignment(with_field, items, array_length_after_index_write_number(base,
			index))
		runtime.assign_name(name, updated)
		return value
	}
	fields.delete(key)
	if index == items.len {
		items << stored
	} else {
		items[index] = stored
	}
	with_items := value_with_own_properties_owned(base, fields, hidden)
	updated := if is_typed_array_value(base) {
		array_value_preserve_metadata(base, items)
	} else if base.text == 'Arguments' {
		array_value_preserve_metadata(with_items, items)
	} else {
		array_value_preserve_metadata_with_length(with_items, items, array_length_after_index_write(base,
			index))
	}
	runtime.assign_name(name, updated)
	return value
}

fn array_value_after_index_assignment(base Value, items []Value, length f64) Value {
	if base.text == 'Arguments' {
		return array_value_preserve_metadata(base, items)
	}
	return array_value_preserve_metadata_with_length_number(base, items, length)
}

fn (mut runtime Runtime) assign_array_numeric_index_in_scope(name string, index int, stored Value) !bool {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if _ := runtime.scopes[offset].values[name] {
			current := runtime.scopes[offset].values[name]
			key := index.str()
			if is_typed_array_value(current) {
				runtime.scopes[offset].values[name] = runtime.typed_array_set_current_index(current,
					index, stored)!
			} else if array_index_is_materialized(current, index) {
				runtime.scopes[offset].values[name].items[index] = stored
				runtime.scopes[offset].values[name].fields.delete(key)
				runtime.scopes[offset].values[name].hidden.delete(key)
				runtime.scopes[offset].values[name].hidden.delete(array_hole_storage_key(index))
			} else if index == current.items.len {
				runtime.scopes[offset].values[name].items << stored
				runtime.scopes[offset].values[name].fields.delete(key)
				runtime.scopes[offset].values[name].hidden.delete(key)
				runtime.scopes[offset].values[name].hidden.delete(array_hole_storage_key(index))
			} else if index < array_logical_length(current) {
				runtime.scopes[offset].values[name].fields[key] = stored
			} else {
				runtime.scopes[offset].values[name].fields[key] = stored
			}
			if !is_typed_array_value(runtime.scopes[offset].values[name])
				&& runtime.scopes[offset].values[name].text != 'Arguments' {
				new_length := array_length_after_index_write(runtime.scopes[offset].values[name],
					index)
				set_array_logical_length(mut runtime.scopes[offset].values[name], new_length)
			}
			updated := runtime.scopes[offset].values[name]
			if runtime.scopes[offset].is_closure {
				runtime.propagate_closure_assignment(name, updated, offset - 1)
			}
			if same_value_identity(current, updated) {
				runtime.sync_identity_aliases(current, updated)
			}
			return true
		}
	}
	return false
}

fn array_length_after_index_write(base Value, index int) int {
	return int(array_length_after_index_write_number(base, index))
}

fn array_length_after_index_write_number(base Value, index int) f64 {
	current := array_logical_length_number(base)
	next := f64(index + 1)
	if next > current {
		return next
	}
	return current
}

fn array_length_after_index_key_write(base Value, key string) f64 {
	current := array_logical_length_number(base)
	next := f64(key.i64() + 1)
	if next > current {
		return next
	}
	return current
}
