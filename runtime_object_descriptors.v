module veloscript_core

struct OwnProperty {
	exists     bool
	value      Value
	enumerable bool
}

fn (mut runtime Runtime) object_has_own_static(args []Expr) !Value {
	if args.len < 2 {
		return bool_value(false)
	}
	base := runtime.eval_expr(args[0])!
	key := runtime.eval_expr(args[1])!.display()
	return bool_value(has_own_property(base, key))
}

fn (mut runtime Runtime) object_get_own_property_descriptor(args []Expr) !Value {
	if args.len < 2 {
		return undefined_value()
	}
	base := runtime.eval_expr(args[0])!
	key := runtime.eval_expr(args[1])!.display()
	property := own_property(base, key)
	if !property.exists {
		return undefined_value()
	}
	return object_value({
		'value':        property.value
		'writable':     bool_value(true)
		'enumerable':   bool_value(property.enumerable)
		'configurable': bool_value(true)
	})
}

fn (mut runtime Runtime) object_get_own_property_names(args []Expr) !Value {
	if args.len == 0 {
		return error('Object.getOwnPropertyNames requires an argument')
	}
	return array_value(own_property_names(runtime.eval_expr(args[0])!)!.map(string_value(it)))
}

fn (mut runtime Runtime) object_define_property(args []Expr) !Value {
	if args.len < 3 {
		return error('Object.defineProperty requires target, key, and descriptor')
	}
	target := runtime.eval_expr(args[0])!
	if target.kind != .object {
		return error('Object.defineProperty target is not object coercible')
	}
	key := runtime.eval_expr(args[1])!.display()
	descriptor := runtime.eval_expr(args[2])!
	if descriptor.kind != .object {
		return error('Object.defineProperty descriptor must be an object')
	}
	value := descriptor_value(descriptor, 'value')
	enumerable := descriptor_value(descriptor, 'enumerable').truthy()
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	if enumerable {
		fields[key] = value
		hidden.delete(key)
	} else {
		hidden[key] = value
		fields.delete(key)
	}
	result := object_value_preserve_prototype(fields, hidden, target)
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, result)
	}
	return result
}

fn descriptor_value(descriptor Value, key string) Value {
	return descriptor.fields[key] or { descriptor.hidden[key] or { undefined_value() } }
}

fn own_property(base Value, key string) OwnProperty {
	match base.kind {
		.object {
			if value := base.fields[key] {
				return OwnProperty{
					exists:     true
					value:      value
					enumerable: true
				}
			}
			if value := base.hidden[key] {
				return OwnProperty{
					exists: true
					value:  value
				}
			}
		}
		.func, .native_func {
			if value := base.fields[key] {
				return OwnProperty{
					exists:     true
					value:      value
					enumerable: true
				}
			}
			if value := base.hidden[key] {
				return OwnProperty{
					exists: true
					value:  value
				}
			}
		}
		.array {
			if key == 'length' {
				return OwnProperty{
					exists: true
					value:  number_value(base.items.len)
				}
			}
			if array_index_exists(base, key) {
				return OwnProperty{
					exists:     true
					value:      object_property_value(base, key)
					enumerable: true
				}
			}
		}
		.str {
			if key == 'length' {
				return OwnProperty{
					exists: true
					value:  number_value(base.text.len)
				}
			}
			if string_index_exists(base, key) {
				return OwnProperty{
					exists:     true
					value:      object_property_value(base, key)
					enumerable: true
				}
			}
		}
		else {}
	}

	return OwnProperty{}
}

fn own_property_names(base Value) ![]string {
	mut keys := object_key_names(base)!
	match base.kind {
		.object, .func, .native_func {
			for key in base.hidden.keys() {
				if key !in keys {
					keys << key
				}
			}
			keys.sort()
		}
		.array, .str {
			keys << 'length'
		}
		else {}
	}

	return keys
}
