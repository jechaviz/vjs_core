module veloscript_core

struct AssignmentRef {
	mode     string
	name     string
	property string
	key      Value
	base     Value
	value    Value
}

fn (mut runtime Runtime) compound_assign(target Expr, op string, value_expr Expr) !Value {
	reference := runtime.assignment_ref(target)!
	current := reference.value
	if is_logical_assignment(op) && !logical_assignment_writes(op, current) {
		return current
	}
	value := if is_logical_assignment(op) {
		runtime.eval_expr(value_expr)!
	} else {
		binary_values(compound_binary_operator(op)!, current, runtime.eval_expr(value_expr)!)!
	}
	runtime.write_assignment_ref(reference, value)!
	return value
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
	} else if (base.kind == .object || base.kind == .func || base.kind == .native_func) && name != '' {
		'object_member'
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
			if runtime.object_set_property_value(reference.base, reference.property, value)! {
				return value
			}
			if !object_allows_property_write(reference.base, reference.property) {
				return value
			}
			mut fields := reference.base.fields.clone()
			mut hidden := reference.base.hidden.clone()
			if reference.property in hidden {
				hidden[reference.property] = value
			} else {
				fields[reference.property] = value
			}
			runtime.assign_name(reference.name, value_with_own_properties(reference.base, fields,
				hidden))
			return value
		}
		'proxy_member' {
			return runtime.proxy_set_member(reference.name, reference.base, reference.property, value)!
		}
		'regexp_last_index' {
			runtime.assign_name(reference.name, regexp_with_last_index(reference.base,
				int(to_number(value))))
			return value
		}
		'dom_text' {
			runtime.ops << dom_op(.set_text, reference.base.selector, 'textContent',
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
			runtime.assign_name(name, array_value_preserve_metadata(base, items))
			return value
		}
		.object, .func, .native_func {
			key_text := property_key(key)
			if runtime.object_set_property_value(base, key_text, value)! {
				return value
			}
			if !object_allows_property_write(base, key_text) {
				return value
			}
			mut fields := base.fields.clone()
			mut hidden := base.hidden.clone()
			if key_text in hidden {
				hidden[key_text] = value
			} else {
				fields[key_text] = value
			}
			runtime.assign_name(name, value_with_own_properties(base, fields, hidden))
			return value
		}
		else {
			return error('unsupported index assignment')
		}
	}
}
