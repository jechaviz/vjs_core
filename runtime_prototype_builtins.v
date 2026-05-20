module veloscript_core

fn (mut runtime Runtime) object_create(args []Expr) !Value {
	prototype := if args.len > 0 { runtime.eval_expr(args[0])! } else { null_value() }
	if prototype.kind == .null {
		return object_value({})
	}
	if prototype.kind != .object {
		return error('Object.create prototype must be object or null')
	}
	return object_value_with_prototype({}, {}, prototype, '')
}

fn (mut runtime Runtime) object_get_prototype_of(args []Expr) !Value {
	if args.len == 0 {
		return error('Object.getPrototypeOf requires an argument')
	}
	base := runtime.eval_expr(args[0])!
	if base.kind != .object {
		return error('Object.getPrototypeOf target is not object coercible')
	}
	return object_prototype_value(base)
}

fn (mut runtime Runtime) object_set_prototype_of(args []Expr) !Value {
	if args.len < 2 {
		return error('Object.setPrototypeOf requires target and prototype')
	}
	target := runtime.eval_expr(args[0])!
	prototype := runtime.eval_expr(args[1])!
	if target.kind != .object {
		return error('Object.setPrototypeOf target is not object coercible')
	}
	if prototype.kind != .object && prototype.kind != .null {
		return error('Object.setPrototypeOf prototype must be object or null')
	}
	result := if prototype.kind == .null {
		object_value_with_hidden(target.fields, target.hidden, target.text)
	} else {
		object_value_with_prototype(target.fields, target.hidden, prototype, target.text)
	}
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, result)
	}
	return result
}

fn object_property_lookup(base Value, key string) Value {
	if value := base.fields[key] {
		return value
	}
	if value := base.hidden[key] {
		return value
	}
	if value := base.proto_fields[key] {
		return value
	}
	if value := base.proto_hidden[key] {
		return value
	}
	return undefined_value()
}

fn has_property(base Value, key string) bool {
	if has_own_property(base, key) {
		return true
	}
	if base.kind == .object {
		if _ := base.proto_fields[key] {
			return true
		}
		if _ := base.proto_hidden[key] {
			return true
		}
	}
	return false
}

fn object_prototype_value(base Value) Value {
	if !base.has_proto {
		return null_value()
	}
	return object_value_with_hidden(base.proto_fields, base.proto_hidden, '')
}

fn object_value_preserve_prototype(fields map[string]Value, hidden map[string]Value, base Value) Value {
	return Value{
		kind:         .object
		text:         base.text
		fields:       fields.clone()
		hidden:       hidden.clone()
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
	}
}

fn inherited_fields(prototype Value) map[string]Value {
	mut fields := prototype.proto_fields.clone()
	for key, value in prototype.fields {
		fields[key] = value
	}
	return fields
}

fn inherited_hidden(prototype Value) map[string]Value {
	mut hidden := prototype.proto_hidden.clone()
	for key, value in prototype.hidden {
		hidden[key] = value
	}
	return hidden
}
