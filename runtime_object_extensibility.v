module veloscript_core

fn (mut runtime Runtime) object_freeze(args []Expr) !Value {
	result := object_freeze_values(runtime.eval_argument_values(args)!)!
	runtime.assign_object_static_target(args, result)
	return result
}

fn (mut runtime Runtime) object_seal(args []Expr) !Value {
	result := object_seal_values(runtime.eval_argument_values(args)!)!
	runtime.assign_object_static_target(args, result)
	return result
}

fn (mut runtime Runtime) object_prevent_extensions(args []Expr) !Value {
	result := object_prevent_extensions_values(runtime.eval_argument_values(args)!)!
	runtime.assign_object_static_target(args, result)
	return result
}

fn (mut runtime Runtime) assign_object_static_target(args []Expr, value Value) {
	if args.len > 0 && args[0].kind == .identifier {
		runtime.assign_name(args[0].value, value)
	}
}

fn object_freeze_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.freeze')!
	if base.kind != .object {
		return base
	}
	return object_extensibility_value(base, false, true, true)
}

fn object_seal_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.seal')!
	if base.kind != .object {
		return base
	}
	return object_extensibility_value(base, false, true, base.frozen)
}

fn object_prevent_extensions_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.preventExtensions')!
	if base.kind != .object {
		return base
	}
	return object_extensibility_value(base, false, base.sealed, base.frozen)
}

fn object_is_frozen_values(values []Value) Value {
	if values.len == 0 || values[0].kind != .object {
		return bool_value(true)
	}
	return bool_value(values[0].frozen)
}

fn object_is_sealed_values(values []Value) Value {
	if values.len == 0 || values[0].kind != .object {
		return bool_value(true)
	}
	return bool_value(values[0].sealed || values[0].frozen)
}

fn object_is_extensible_values(values []Value) Value {
	if values.len == 0 || !is_object_like_prototype(values[0]) {
		return bool_value(false)
	}
	return bool_value(values[0].extensible)
}

fn object_extensibility_value(base Value, extensible bool, sealed bool, frozen bool) Value {
	return Value{
		kind:         .object
		text:         base.text
		fields:       base.fields.clone()
		hidden:       base.hidden.clone()
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   extensible
		sealed:       sealed
		frozen:       frozen
	}
}

fn object_allows_property_write(base Value, key string) bool {
	if !function_metadata_writable(base, key) {
		return false
	}
	if !property_descriptor_writable(base, key) {
		return false
	}
	if base.frozen {
		return false
	}
	if base.extensible {
		return true
	}
	return key in base.fields || key in base.hidden
}

fn function_metadata_writable(base Value, key string) bool {
	return !(base.kind in [.func, .native_func] && key in ['length', 'name'])
}
