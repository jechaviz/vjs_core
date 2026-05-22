module veloscript_core

fn (mut runtime Runtime) call_object_prototype_member(name string, base Value, args []Expr) !Value {
	return match name {
		'hasOwnProperty' { runtime.object_has_own_property_member(base, args) }
		'propertyIsEnumerable' { runtime.object_property_is_enumerable_member(base, args) }
		'isPrototypeOf' { runtime.object_is_prototype_of_member(base, args) }
		'valueOf' { base }
		'toString', 'toLocaleString' { object_prototype_to_string(base) }
		else { error('unsupported Object.prototype.${name}') }
	}
}

fn (mut runtime Runtime) object_has_own_property_member(base Value, args []Expr) !Value {
	if args.len == 0 {
		return bool_value(false)
	}
	key := property_key(runtime.eval_expr(args[0])!)
	return bool_value(has_own_property(base, key))
}

fn (mut runtime Runtime) object_property_is_enumerable_member(base Value, args []Expr) !Value {
	if args.len == 0 {
		return bool_value(false)
	}
	key := property_key(runtime.eval_expr(args[0])!)
	property := own_property(base, key)
	return bool_value(property.exists && property.enumerable)
}

fn (mut runtime Runtime) object_is_prototype_of_member(base Value, args []Expr) !Value {
	if args.len == 0 {
		return bool_value(false)
	}
	value := runtime.eval_expr(args[0])!
	return bool_value(object_prototype_chain_contains(base, value))
}

fn object_prototype_to_string(base Value) Value {
	if is_error_object_name(base.text) {
		return error_to_string(base)
	}
	tag := object_property_lookup(base, property_key(symbol_to_string_tag_value()))
	if tag.kind == .str {
		return string_value('[object ${tag.text}]')
	}
	return string_value(base.display())
}

fn is_object_prototype_builtin(name string) bool {
	return name in ['hasOwnProperty', 'propertyIsEnumerable', 'isPrototypeOf', 'valueOf', 'toString',
		'toLocaleString']
}

fn object_prototype_chain_contains(prototype Value, value Value) bool {
	if prototype.kind != .object || value.kind != .object || !value.has_proto {
		return false
	}
	fields := inherited_fields(prototype)
	hidden := inherited_hidden(prototype)
	if fields.len == 0 && hidden.len == 0 {
		return value.proto_fields.len == 0 && value.proto_hidden.len == 0
	}
	for key, expected in fields {
		actual := value.proto_fields[key] or { return false }
		if !strict_equal(actual, expected) {
			return false
		}
	}
	for key, expected in hidden {
		actual := value.proto_hidden[key] or { return false }
		if !strict_equal(actual, expected) {
			return false
		}
	}
	return true
}
