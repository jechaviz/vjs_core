module veloscript_core

const object_identity_key = '__veloscript_object_id'
const object_identity_tree_max_depth = 24
const object_identity_tree_item_limit = 1024

fn (mut runtime Runtime) object_value_with_identity(value Value) Value {
	if value.kind != .object {
		return value
	}
	if marker := value.hidden[object_identity_key] {
		if marker.kind == .str {
			if !is_compact_global_object_reference(value) {
				runtime.object_current_by_id[marker.text] = value
			}
		}
		return value
	}
	id := runtime.runtime_identity('object', runtime.object_next_id)
	runtime.object_next_id++
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value(id)
	result := value_with_own_properties_owned(value, value.fields, hidden)
	runtime.object_current_by_id[id] = result
	return result
}

fn (mut runtime Runtime) object_value_preserve_identity(base Value, value Value) Value {
	id := object_identity(base) or { return runtime.object_value_with_identity(value) }
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value(id)
	result := value_with_own_properties_owned(value, value.fields, hidden)
	runtime.object_current_by_id[id] = result
	runtime.sync_identity_aliases(base, result)
	runtime.track_object_identity_tree(result)
	return result
}

fn (runtime Runtime) current_object_value(value Value) ?Value {
	id := object_identity(value) or { return none }
	current := runtime.object_current_by_id[id] or { return none }
	if current.kind == .object {
		return current
	}
	return none
}

fn (mut runtime Runtime) track_object_identity_tree(value Value) {
	mut seen := map[string]bool{}
	runtime.track_object_identity_tree_value(value, mut seen, 0)
}

fn (mut runtime Runtime) track_object_identity_tree_value(value Value, mut seen map[string]bool, depth int) {
	if depth > object_identity_tree_max_depth {
		return
	}
	if identity := value_identity(value) {
		if seen[identity] {
			return
		}
		seen[identity] = true
	}
	if id := object_identity(value) {
		runtime.track_object_identity_current(id, value, depth)
	}
	match value.kind {
		.object, .func, .native_func, .proxy, .promise {
			runtime.track_object_identity_map(value.fields, mut seen, depth + 1)
			runtime.track_object_identity_map(value.hidden, mut seen, depth + 1)
			runtime.track_object_identity_map(value.methods, mut seen, depth + 1)
		}
		.array, .set, .map {
			if value.items.len <= object_identity_tree_item_limit {
				for item in value.items {
					runtime.track_object_identity_tree_value(item, mut seen, depth + 1)
				}
			}
			runtime.track_object_identity_map(value.fields, mut seen, depth + 1)
			runtime.track_object_identity_map(value.hidden, mut seen, depth + 1)
		}
		else {}
	}
}

fn (mut runtime Runtime) track_object_identity_current(id string, value Value, depth int) {
	if depth > 0 && object_identity_payload_size(value) == 0 {
		return
	}
	if depth > 0 && runtime.tracked_identity_child_is_empty_alias(id, value) {
		return
	}
	runtime.object_current_by_id[id] = value
}

fn (runtime Runtime) tracked_identity_child_is_empty_alias(id string, value Value) bool {
	if object_identity_payload_size(value) > 0 {
		return false
	}
	current := runtime.object_current_by_id[id] or { return false }
	return object_identity_payload_size(current) > 0
}

fn object_identity_payload_size(value Value) int {
	mut count := value.fields.len + value.methods.len + value.items.len
	for key, _ in value.hidden {
		if key == object_identity_key {
			continue
		}
		count++
	}
	return count
}

fn (mut runtime Runtime) track_object_identity_map(values map[string]Value, mut seen map[string]bool, depth int) {
	for _, item in values {
		runtime.track_object_identity_tree_value(item, mut seen, depth)
	}
}

fn (mut runtime Runtime) object_constructor_value(value Value) Value {
	return runtime.object_constructor_value_for_realm(value, default_realm_name)
}

fn (mut runtime Runtime) object_constructor_value_for_realm(value Value, realm string) Value {
	result := match value.kind {
		.undefined, .null {
			object_value_with_prototype({}, {}, runtime.constructor_prototype_for_realm('Object',
				realm, builtin_object_prototype_object()), '')
		}
		.boolean {
			runtime.boolean_object_constructor_values_for_realm([value], realm)
		}
		.number {
			runtime.number_object_constructor_values_for_realm([value], realm)
		}
		.str {
			runtime.string_object_constructor_values_for_realm([value], realm)
		}
		.bigint {
			object_value_with_prototype({}, primitive_wrapper_value_hidden(value), runtime.constructor_prototype_for_realm('BigInt',
				realm, builtin_bigint_prototype_reference()), 'BigInt')
		}
		.symbol {
			object_value_with_prototype({}, primitive_wrapper_value_hidden(value), runtime.constructor_prototype_for_realm('Symbol',
				realm, builtin_symbol_prototype_reference()), 'Symbol')
		}
		else {
			object_constructor_value(value)
		}
	}

	if result.kind == .object {
		return runtime.object_value_with_identity(result)
	}
	return result
}

fn (runtime Runtime) constructor_prototype_for_realm(name string, realm string, default_value Value) Value {
	if realm == default_realm_name {
		return runtime.current_constructor_prototype(name, default_value)
	}
	return runtime.live_identity_value(default_realm_prototype(realm, name))
}

fn object_identity(value Value) ?string {
	marker := value.hidden[object_identity_key] or { return none }
	if marker.kind != .str {
		return none
	}
	return marker.text
}

fn same_object_identity(left Value, right Value) bool {
	left_id := object_identity(left) or { return false }
	right_id := object_identity(right) or { return false }
	return left_id == right_id
}

fn builtin_object_with_identity(fields map[string]Value, hidden map[string]Value, text string, id string) Value {
	mut tagged := hidden.clone()
	tagged[object_identity_key] = string_value('object:${id}')
	return Value{
		kind:   .object
		text:   text
		fields: fields.clone()
		hidden: tagged
	}
}

fn builtin_object_with_prototype_identity(fields map[string]Value, hidden map[string]Value, prototype Value, text string, id string) Value {
	mut tagged := object_value_with_prototype(fields, hidden, prototype, text)
	mut tagged_hidden := tagged.hidden.clone()
	tagged_hidden[object_identity_key] = string_value('object:${id}')
	return value_with_own_properties_owned(tagged, tagged.fields, tagged_hidden)
}

fn builtin_object_with_shallow_prototype_identity(fields map[string]Value, hidden map[string]Value, prototype Value, text string, id string) Value {
	mut tagged_hidden := hidden.clone()
	if is_object_like_prototype(prototype) {
		tagged_hidden[object_prototype_storage_key] = prototype
	}
	tagged_hidden[object_identity_key] = string_value('object:${id}')
	return Value{
		kind:      .object
		text:      text
		fields:    fields.clone()
		hidden:    tagged_hidden
		has_proto: is_object_like_prototype(prototype)
	}
}
