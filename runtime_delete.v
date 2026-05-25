module veloscript_core

fn (mut runtime Runtime) delete_target(target Expr) !Value {
	if target.kind == .member && target.args.len > 0 && target.args[0].kind == .identifier {
		return runtime.delete_named_property(target.args[0].value, target.value)
	}
	if target.kind == .index && target.args.len == 2 && target.args[0].kind == .identifier {
		key := property_key(runtime.eval_expr(target.args[1])!)
		return runtime.delete_named_property(target.args[0].value, key)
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

fn delete_property_storage(mut fields map[string]Value, mut hidden map[string]Value, key string) {
	fields.delete(key)
	hidden.delete(key)
	hidden.delete(accessor_get_key(key))
	hidden.delete(accessor_set_key(key))
	hidden.delete(descriptor_writable_key(key))
	hidden.delete(descriptor_configurable_key(key))
}
