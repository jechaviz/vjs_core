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
	if runtime.throwing {
		return undefined_value()
	}
	if root == '' || props.len == 0 {
		return error('unsupported assignment target')
	}
	base := runtime.lookup(root)!
	updated := runtime.value_with_nested_member_property(base, props, value)!
	runtime.track_object_identity_tree(updated)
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
		if runtime.throwing {
			return props
		}
		key_value := runtime.eval_expr(expr.args[1])!
		if runtime.throwing {
			return props
		}
		key := runtime.property_key_value(key_value)!
		if runtime.throwing {
			return props
		}
		props << key
		return props
	}
	return error('unsupported assignment target')
}

fn (mut runtime Runtime) value_with_nested_member_property(base Value, props []string, value Value) !Value {
	prop := props[0]
	if props.len == 1 {
		return runtime.value_with_member_property(base, prop, value)!
	}
	mut child := runtime.object_get_property_value(base, prop)!
	if child.kind == .undefined {
		child = object_value({})
	}
	updated_child := runtime.value_with_nested_member_property(child, props[1..], value)!
	return runtime.value_with_member_property(base, prop, updated_child)
}

fn (mut runtime Runtime) value_with_member_property(base Value, prop string, value Value) !Value {
	if is_typed_array_value(base) {
		if prop == 'length' {
			return base
		}
		outcome := runtime.typed_array_set_property(base, prop, value, base)!
		if runtime.throwing {
			return base
		}
		if outcome.target_updated {
			return outcome.target
		}
		if outcome.receiver_updated {
			return outcome.receiver
		}
		return base
	}
	return value_with_ordinary_member_property(base, prop, value)
}

fn value_with_ordinary_member_property(base Value, prop string, value Value) !Value {
	if base.kind == .array {
		if prop == 'length' {
			length := f64(i64(to_number(value)))
			if length < 0 || length > 4294967295.0 || length != to_number(value) {
				return error('Invalid array length')
			}
			mut items := base.items.clone()
			if length < f64(items.len) {
				items = items[..int(length)].clone()
			}
			mut fields := base.fields.clone()
			delete_array_index_fields_at_or_above(mut fields, length)
			with_fields := value_with_own_properties(base, fields, base.hidden)
			return array_value_preserve_metadata_with_length_number(with_fields, items, length)
		}
		if is_array_index_property_key(prop) {
			if prop.i64() > i64(max_host_index_integer) {
				mut fields := base.fields.clone()
				fields[prop] = value
				with_field := value_with_own_properties(base, fields, base.hidden)
				return array_value_preserve_metadata_with_length_number(with_field, base.items, array_length_after_index_key_write(base,
					prop))
			}
			index := int(prop.i64())
			mut items := base.items.clone()
			mut fields := base.fields.clone()
			mut hidden := base.hidden.clone()
			hidden.delete(prop)
			hidden.delete(array_hole_storage_key(index))
			if index > items.len {
				fields[prop] = value
				with_field := value_with_own_properties(base, fields, hidden)
				return array_value_preserve_metadata_with_length_number(with_field, items, array_length_after_index_write_number(base,
					index))
			}
			fields.delete(prop)
			if index == items.len {
				items << value
			} else {
				items[index] = value
			}
			with_items := value_with_own_properties_owned(base, fields, hidden)
			return array_value_preserve_metadata_with_length(with_items, items, array_length_after_index_write(base,
				index))
		}
		mut fields := base.fields.clone()
		mut hidden := base.hidden.clone()
		hidden.delete(lazy_deleted_key(prop))
		if is_private_name(prop) || prop in hidden {
			hidden[prop] = value
		} else {
			fields[prop] = value
		}
		return value_with_own_properties_owned(base, fields, hidden)
	}
	if base.kind !in [.object, .func, .native_func, .promise, .regexp, .date, .set, .map] {
		return error('unsupported assignment target')
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	hidden.delete(lazy_deleted_key(prop))
	if prop == 'prototype' || is_private_name(prop)
		|| global_object_assignment_prefers_hidden(base, prop) {
		hidden[prop] = value
	} else {
		fields[prop] = value
	}
	return value_with_own_properties_owned(base, fields, hidden)
}
