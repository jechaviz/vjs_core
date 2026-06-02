module veloscript_core

const closure_alias_contains_max_depth = 32

fn value_contains_function_identity(value Value, id string, depth int) bool {
	if depth > closure_alias_contains_max_depth {
		return false
	}
	return match value.kind {
		.func {
			if current_id := function_identity(value) {
				if current_id == id {
					return true
				}
			}

			value_map_contains_function_identity(value.fields, id, false, depth + 1)
				|| value_map_contains_function_identity(value.hidden, id, true, depth + 1)
				|| value_map_contains_function_identity(value.methods, id, false, depth + 1)
		}
		.object, .native_func {
			value_map_contains_function_identity(value.fields, id, false, depth + 1)
				|| value_map_contains_function_identity(value.hidden, id, true, depth + 1)
				|| value_map_contains_function_identity(value.methods, id, false, depth + 1)
		}
		.array, .set, .map {
			value_items_contain_function_identity(value.items, id, depth + 1)
				|| value_map_contains_function_identity(value.fields, id, false, depth + 1)
				|| value_map_contains_function_identity(value.hidden, id, true, depth + 1)
		}
		else {
			false
		}
	}
}

fn value_items_contain_function_identity(items []Value, id string, depth int) bool {
	for item in items {
		if value_contains_function_identity(item, id, depth) {
			return true
		}
	}
	return false
}

fn value_map_contains_function_identity(values map[string]Value, id string, skip_internal bool, depth int) bool {
	for key, item in values {
		if skip_internal && is_internal_storage_key(key) {
			continue
		}
		if value_contains_function_identity(item, id, depth) {
			return true
		}
	}
	return false
}
