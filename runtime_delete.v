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
	if base.kind !in [.object, .array, .func, .native_func] {
		return bool_value(true)
	}
	property := own_property(base, key)
	if property.exists && !property.configurable {
		return bool_value(false)
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	fields.delete(key)
	hidden.delete(key)
	runtime.assign_name(name, value_with_own_properties(base, fields, hidden))
	return bool_value(true)
}
