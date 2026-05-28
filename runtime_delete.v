module veloscript_core

fn (mut runtime Runtime) delete_target(target Expr) !Value {
	if target.kind == .member && target.args.len > 0 && target.args[0].kind != .identifier
		&& member_chain_root(target) != '' {
		props := runtime.member_assignment_properties(target)!
		return runtime.delete_nested_property(member_chain_root(target), props)
	}
	if target.kind == .member && target.args.len > 0 && target.args[0].kind == .identifier {
		return runtime.delete_named_property(target.args[0].value, target.value)
	}
	if target.kind == .index && target.args.len == 2 && target.args[0].kind == .identifier {
		key := property_key(runtime.eval_expr(target.args[1])!)
		return runtime.delete_named_property(target.args[0].value, key)
	}
	if target.kind == .index && target.args.len == 2 && member_chain_root(target) != '' {
		props := runtime.member_assignment_properties(target)!
		return runtime.delete_nested_property(member_chain_root(target), props)
	}
	return bool_value(true)
}

fn (mut runtime Runtime) delete_named_property(name string, key string) !Value {
	base := runtime.lookup(name)!
	if base.kind !in [.object, .array, .func, .native_func, .regexp] {
		return bool_value(true)
	}
	property := own_property(base, key)
	if property.exists && !property.configurable {
		return bool_value(false)
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	delete_property_storage(mut fields, mut hidden, key)
	if base.kind == .array && is_array_index_property_key(key)
		&& key.i64() <= i64(max_host_index_integer) {
		hidden[array_hole_storage_key(int(key.i64()))] = bool_value(true)
	}
	runtime.assign_name(name, value_with_own_properties(base, fields, hidden))
	return bool_value(true)
}

fn (mut runtime Runtime) delete_nested_property(root string, props []string) !Value {
	if props.len == 0 {
		return bool_value(true)
	}
	base := runtime.lookup(root)!
	updated := delete_nested_member_property(base, props)!
	runtime.assign_name(root, updated)
	return bool_value(true)
}

fn delete_nested_member_property(base Value, props []string) !Value {
	if props.len == 0 {
		return base
	}
	prop := props[0]
	if props.len == 1 {
		mut fields := base.fields.clone()
		mut hidden := base.hidden.clone()
		delete_property_storage(mut fields, mut hidden, prop)
		if base.kind == .array && is_array_index_property_key(prop)
			&& prop.i64() <= i64(max_host_index_integer) {
			hidden[array_hole_storage_key(int(prop.i64()))] = bool_value(true)
		}
		return value_with_own_properties(base, fields, hidden)
	}
	child := object_property_lookup(base, prop)
	updated_child := delete_nested_member_property(child, props[1..])!
	return value_with_member_property(base, prop, updated_child)
}

fn delete_property_storage(mut fields map[string]Value, mut hidden map[string]Value, key string) {
	fields.delete(key)
	hidden.delete(key)
	hidden.delete(accessor_get_key(key))
	hidden.delete(accessor_set_key(key))
	hidden.delete(descriptor_writable_key(key))
	hidden.delete(descriptor_configurable_key(key))
	hidden.delete(descriptor_enumerable_key(key))
}
