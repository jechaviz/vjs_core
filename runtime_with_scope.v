module veloscript_core

fn (mut runtime Runtime) resolve_identifier(name string) !Value {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if runtime.scopes[offset].is_with {
			object := runtime.scopes[offset].with_object
			if runtime.with_scope_has_binding(object, name)! {
				return runtime.object_get_property_value(object, name)!
			}
			continue
		}
		if value := runtime.scopes[offset].values[name] {
			return value
		}
	}
	return error('undefined name ${name}')
}

fn (mut runtime Runtime) has_binding_runtime(name string) bool {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if runtime.scopes[offset].is_with {
			if runtime.with_scope_has_binding(runtime.scopes[offset].with_object, name) or { false } {
				return true
			}
			continue
		}
		if _ := runtime.scopes[offset].values[name] {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) with_scope_has_binding(object Value, name string) !bool {
	if !runtime.has_property_runtime(object, name)! {
		return false
	}
	unscopables_key := property_key(symbol_unscopables_value())
	unscopables := runtime.object_get_property_value(object, unscopables_key)!
	if unscopables.kind == .undefined || unscopables.kind == .null {
		return true
	}
	blocked := runtime.object_get_property_value(runtime.object_constructor_value(unscopables),
		name)!
	return !blocked.truthy()
}
