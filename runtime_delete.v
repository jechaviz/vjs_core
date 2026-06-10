module veloscript_core

struct DeleteMemberOutcome {
	ok      bool
	value   Value
	updated bool
}

fn (mut runtime Runtime) delete_target(target Expr) !Value {
	if target.kind == .identifier && runtime.is_readonly_global_constant_binding(target.value) {
		return runtime.delete_boolean_result(false)
	}
	if target.kind == .member && target.args.len > 0 && target.args[0].kind != .identifier
		&& member_chain_root(target) != '' {
		props := runtime.member_assignment_properties(target)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.delete_nested_property(member_chain_root(target), props)
	}
	if target.kind == .member && target.args.len > 0 && target.args[0].kind == .identifier {
		return runtime.delete_named_property(target.args[0].value, target.value)
	}
	if target.kind == .index && target.args.len == 2 && target.args[0].kind == .identifier {
		key_value := runtime.eval_expr(target.args[1])!
		if runtime.throwing {
			return undefined_value()
		}
		key := runtime.property_key_value(key_value)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.delete_named_property(target.args[0].value, key)
	}
	if target.kind == .index && target.args.len == 2 && member_chain_root(target) != '' {
		props := runtime.member_assignment_properties(target)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.delete_nested_property(member_chain_root(target), props)
	}
	return bool_value(true)
}

fn (mut runtime Runtime) delete_named_property(name string, key string) !Value {
	base := runtime.lookup(name)!
	if base.kind !in [.object, .array, .func, .native_func, .regexp] {
		return bool_value(true)
	}
	outcome := runtime.delete_value_member_property(base, key)!
	if outcome.updated {
		if is_runtime_global_object(outcome.value) {
			runtime.replace_global_object_aliases(outcome.value)
		} else {
			runtime.assign_name(name, outcome.value)
		}
	}
	return runtime.delete_boolean_result(outcome.ok)
}

fn (mut runtime Runtime) delete_nested_property(root string, props []string) !Value {
	if props.len == 0 {
		return bool_value(true)
	}
	base := runtime.lookup(root)!
	outcome := runtime.delete_nested_member_property(base, props)!
	if outcome.updated {
		runtime.track_nested_deleted_object_identity(outcome.value, props)
		runtime.assign_name(root, outcome.value)
	}
	return runtime.delete_boolean_result(outcome.ok)
}

fn (mut runtime Runtime) track_nested_deleted_object_identity(root Value, props []string) {
	runtime.track_object_identity_tree(root)
	if props.len < 2 {
		return
	}
	mut current := root
	for prop in props[..props.len - 1] {
		current = object_property_lookup(current, prop)
		if current.kind == .undefined {
			return
		}
	}
	if id := object_identity(current) {
		runtime.object_current_by_id[id] = current
	}
}

fn (mut runtime Runtime) delete_nested_member_property(base Value, props []string) !DeleteMemberOutcome {
	if props.len == 0 {
		return DeleteMemberOutcome{
			ok:    true
			value: base
		}
	}
	prop := props[0]
	if props.len == 1 {
		return runtime.delete_value_member_property(base, prop)
	}
	child := object_property_lookup(base, prop)
	outcome := runtime.delete_nested_member_property(child, props[1..])!
	if !outcome.ok || !outcome.updated {
		return DeleteMemberOutcome{
			ok:    outcome.ok
			value: base
		}
	}
	updated := runtime.value_with_member_property(base, prop, outcome.value)!
	return DeleteMemberOutcome{
		ok:      true
		value:   updated
		updated: true
	}
}

fn (mut runtime Runtime) delete_value_member_property(base Value, key string) !DeleteMemberOutcome {
	if is_typed_array_value(base) {
		typed_array_outcome := runtime.typed_array_delete_property(base, key)!
		if typed_array_outcome.handled {
			return DeleteMemberOutcome{
				ok:      typed_array_outcome.ok
				value:   typed_array_outcome.target
				updated: typed_array_outcome.target_updated
			}
		}
	}
	target := runtime.live_global_object_value(base)
	if target.kind !in [.object, .array, .func, .native_func, .regexp] {
		return DeleteMemberOutcome{
			ok:    true
			value: target
		}
	}
	property := runtime.global_object_own_property(target, key) or { own_property(target, key) }
	if property.exists && !property.configurable {
		return DeleteMemberOutcome{
			value: target
		}
	}
	if !property.exists {
		return DeleteMemberOutcome{
			ok:    true
			value: target
		}
	}
	return DeleteMemberOutcome{
		ok:      true
		value:   value_with_deleted_property(target, key)
		updated: true
	}
}

fn value_with_deleted_property(base Value, key string) Value {
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	delete_property_storage(mut fields, mut hidden, key)
	if lazy_virtual_own_property_key(base, key) {
		hidden[lazy_deleted_key(key)] = bool_value(true)
	}
	if base.kind == .array && is_array_index_property_key(key)
		&& key.i64() <= i64(max_host_index_integer) {
		hidden[array_hole_storage_key(int(key.i64()))] = bool_value(true)
	}
	return value_with_own_properties(base, fields, hidden)
}

fn (mut runtime Runtime) delete_boolean_result(ok bool) !Value {
	if !ok && runtime.strict_mode {
		return runtime.throw_type_error('Cannot delete property')
	}
	return bool_value(ok)
}

fn delete_property_storage(mut fields map[string]Value, mut hidden map[string]Value, key string) {
	fields.delete(key)
	hidden.delete(key)
	hidden.delete(accessor_get_key(key))
	hidden.delete(accessor_set_key(key))
	hidden.delete(lazy_deleted_key(key))
	hidden.delete(descriptor_writable_key(key))
	hidden.delete(descriptor_configurable_key(key))
	hidden.delete(descriptor_enumerable_key(key))
	remove_property_order(mut hidden, key)
}
