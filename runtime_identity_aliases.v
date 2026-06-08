module veloscript_core

fn (runtime Runtime) runtime_identity(prefix string, id int) string {
	return '${prefix}:${runtime.current_module_url}:${id}'
}

fn value_identity(value Value) ?string {
	if value.kind == .array {
		return array_identity(value)
	}
	if value.kind == .object {
		return object_identity(value)
	}
	if value.kind == .func {
		return function_identity(value)
	}
	if value.kind == .set || value.kind == .map {
		return collection_identity(value)
	}
	if value.kind == .date || value.kind == .regexp || value.kind == .proxy {
		return object_identity(value)
	}
	return none
}

fn same_value_identity(left Value, right Value) bool {
	left_id := value_identity(left) or { return false }
	right_id := value_identity(right) or { return false }
	return left_id == right_id
}

fn (mut runtime Runtime) sync_identity_aliases(original Value, updated Value) {
	identity := value_identity(original) or { return }
	if updated_id := value_identity(updated) {
		if updated_id != identity {
			return
		}
	} else {
		return
	}
	for offset in 0 .. runtime.scopes.len {
		mut names := []string{}
		for name, value in runtime.scopes[offset].values {
			value_id := value_identity(value) or { continue }
			if value_id == identity {
				names << name
			}
		}
		for name in names {
			runtime.scopes[offset].values[name] = updated
			if offset == 0 {
				runtime.sync_global_binding_property(name, updated)
			}
		}
	}
}

fn (runtime Runtime) live_identity_value(value Value) Value {
	if value.kind == .object {
		if current := runtime.current_object_value(value) {
			return current
		}
	}
	if value.kind == .set || value.kind == .map {
		if current := runtime.current_collection_value(value) {
			return current
		}
	}
	identity := value_identity(value) or { return value }
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		for _, candidate in runtime.scopes[offset].values {
			candidate_id := value_identity(candidate) or { continue }
			if candidate_id == identity {
				return candidate
			}
		}
	}
	return value
}

fn (runtime Runtime) live_stored_prototype(base Value) ?Value {
	prototype := direct_prototype_value(base) or { return none }
	if prototype.kind == .array && array_prototype_reference_is_live_default(prototype) {
		return none
	}
	if typed_array_intrinsic_prototype_is_reference(prototype) {
		return runtime.current_constructor_prototype('TypedArray',
			builtin_typed_array_intrinsic_prototype_object())
	}
	return runtime.live_identity_value(prototype)
}
