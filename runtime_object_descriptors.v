module veloscript_core

struct OwnProperty {
	exists     bool
	value      Value
	enumerable bool
}

fn (mut runtime Runtime) object_has_own_static(args []Expr) !Value {
	return object_has_own_static_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_get_own_property_descriptor(args []Expr) !Value {
	return object_get_own_property_descriptor_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_get_own_property_names(args []Expr) !Value {
	return object_get_own_property_names_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_get_own_property_symbols(args []Expr) !Value {
	return object_get_own_property_symbols_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_define_property(args []Expr) !Value {
	result := object_define_property_values(runtime.eval_argument_values(args)!)!
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, result)
	}
	return result
}

fn (mut runtime Runtime) object_define_properties(args []Expr) !Value {
	result := object_define_properties_values(runtime.eval_argument_values(args)!)!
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
				if !is_symbol_property_key(key) && key !in keys {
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
