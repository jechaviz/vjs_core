module veloscript_core

fn (mut runtime Runtime) call_reflect_static_values(name string, values []Value) !Value {
	return match name {
		'has' { reflect_has_values(values) }
		'get' { reflect_get_values(values) }
		'ownKeys' { reflect_own_keys_values(values) }
		'apply' { runtime.reflect_apply_values(values) }
		else { error('unsupported Reflect.${name}') }
	}
}

fn reflect_has_values(values []Value) Value {
	if values.len < 2 {
		return bool_value(false)
	}
	return bool_value(has_property(values[0], values[1].display()))
}

fn reflect_get_values(values []Value) Value {
	if values.len < 2 {
		return undefined_value()
	}
	return reflect_get(values[0], values[1].display())
}

fn reflect_get(base Value, key string) Value {
	return match base.kind {
		.object, .func, .native_func {
			object_property_lookup(base, key)
		}
		.array {
			if key == 'length' {
				number_value(base.items.len)
			} else {
				object_property_value(base, key)
			}
		}
		.str {
			if key == 'length' {
				number_value(base.text.len)
			} else {
				object_property_value(base, key)
			}
		}
		else {
			undefined_value()
		}
	}
}

fn reflect_own_keys_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Reflect.ownKeys')!
	return array_value(own_property_names(base)!.map(string_value(it)))
}

fn (mut runtime Runtime) reflect_apply_values(values []Value) !Value {
	if values.len < 3 {
		return error('Reflect.apply requires target, thisArg, and argumentsList')
	}
	args := values[2]
	if args.kind != .array {
		return error('Reflect.apply argumentsList must be an array')
	}
	target := values[0]
	if target.kind == .func {
		return runtime.call_user_function_values(target, args.items, values[1], false)
	}
	if target.kind == .native_func {
		return runtime.call_native_function_values(target, args.items)
	}
	return error('Reflect.apply target is not callable')
}
