module veloscript_core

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
