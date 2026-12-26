module vjs_core

fn (mut runtime Runtime) index(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	key := runtime.eval_expr(expr.args[1])!
	return runtime.read_index(base, key)!
}

fn (mut runtime Runtime) optional_index(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	if base.is_nullish() {
		return undefined_value()
	}
	key := runtime.eval_expr(expr.args[1])!
	return runtime.read_index(base, key)!
}

fn (mut runtime Runtime) read_index(base Value, key Value) !Value {
	if base.kind == .undefined || base.kind == .null {
		return runtime.throw_type_error('Cannot read properties of ${nullish_type_name(base)} (reading \'${index_key_display(key)}\')')
	}
	return match base.kind {
		.array {
			if is_typed_array_value(base) {
				key_text := runtime.property_key_value(key)!
				if runtime.throwing {
					return undefined_value()
				}
				return runtime.typed_array_get_property(base, key_text, base)
			}
			if key.kind != .number {
				key_text := runtime.property_key_value(key)!
				if runtime.throwing {
					return undefined_value()
				}
				if is_array_index_property_key(key_text) {
					return runtime.object_get_property_value(base, key_text)
				}
				return object_property_lookup(base, key_text)
			}
			key_text := property_key(key)
			if is_array_index_property_key(key_text) {
				if key_text.i64() > i64(max_host_index_integer) {
					return runtime.object_get_property_value(base, key_text)
				}
			}
			index := int(key.number)
			if index >= 0 {
				runtime.object_get_property_value(base, index.str())!
			} else {
				object_property_lookup(base, property_key(key))
			}
		}
		.object {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.object_get_property_value(base, key_text)!
		}
		.proxy {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.proxy_get(base, key_text)!
		}
		.func, .native_func {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.object_get_property_value(base, key_text)!
		}
		.regexp {
			if is_symbol_split_key(key) {
				regexp_prototype_native_function_for_realm(regexp_realm(base), 'split', 2)
			} else {
				key_text := runtime.property_key_value(key)!
				if runtime.throwing {
					return undefined_value()
				}
				runtime.object_get_property_value(base, key_text)!
			}
		}
		.date {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.object_get_property_value(base, key_text)!
		}
		.promise {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.object_get_property_value(base, key_text)!
		}
		.set, .map {
			if is_symbol_iterator_key(key) && base.text != 'WeakSet' && base.text != 'WeakMap' {
				if base.kind == .set {
					return collection_prototype_member_value('Set', 'values')
				}
				return collection_prototype_member_value('Map', 'entries')
			}
			undefined_value()
		}
		.str {
			if is_symbol_iterator_key(key) {
				return runtime.iterator_factory_value(string_iterator_items(base.text))
			}
			if key.kind != .number {
				return undefined_value()
			}
			index := int(key.number)
			unit := string_utf16_unit_at(base.text, index) or { return undefined_value() }
			string_value(string_from_utf16_unit(unit))
		}
		else {
			undefined_value()
		}
	}
}

// index_key_display renders the computed property key for the TypeError message
// raised by indexing into undefined/null (e.g. null[0] -> "0").
fn index_key_display(key Value) string {
	if key.kind == .symbol {
		return property_key(key)
	}
	return key.display()
}
