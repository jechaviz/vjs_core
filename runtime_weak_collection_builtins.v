module veloscript_core

fn builtin_weak_map_prototype_object() Value {
	return weak_collection_prototype_object('WeakMap', ['delete', 'get', 'getOrInsert',
		'getOrInsertComputed', 'has', 'set'])
}

fn builtin_weak_map_prototype_reference() Value {
	return weak_collection_prototype_reference('WeakMap')
}

fn builtin_weak_set_prototype_object() Value {
	return weak_collection_prototype_object('WeakSet', ['add', 'delete', 'has'])
}

fn builtin_weak_set_prototype_reference() Value {
	return weak_collection_prototype_reference('WeakSet')
}

fn weak_collection_prototype_object(name string, _methods []string) Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': collection_constructor_property(name)
		tag_key:       string_value(name)
	}
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_identity({}, hidden, '${name}.prototype', '${name}.prototype')
}

fn weak_collection_prototype_reference(name string) Value {
	return Value{
		kind:   .object
		text:   '${name}.prototype'
		hidden: {
			object_identity_key: Value{
				kind: .str
				text: 'object:${name}.prototype'
			}
		}
	}
}

fn weak_collection_prototype_is_reference(value Value) bool {
	return value.kind == .object && value.text in ['WeakMap.prototype', 'WeakSet.prototype']
}

fn weak_collection_prototype_owner(value Value) string {
	return value.text.all_before('.prototype')
}

fn weak_collection_prototype_property_value(value Value, key string) Value {
	if !weak_collection_prototype_is_reference(value) {
		return undefined_value()
	}
	owner := weak_collection_prototype_owner(value)
	if key == 'constructor' {
		return collection_constructor_property(owner)
	}
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value(owner)
	}
	return collection_prototype_member_value(owner, key)
}

fn weak_collection_prototype_has_property(value Value, key string) bool {
	return weak_collection_prototype_property_value(value, key).kind != .undefined
}

fn weak_collection_prototype_method_names(owner string) []string {
	return match owner {
		'WeakMap' { ['constructor', 'delete', 'get', 'getOrInsert', 'getOrInsertComputed', 'has',
				'set'] }
		'WeakSet' { ['constructor', 'add', 'delete', 'has'] }
		else { []string{} }
	}
}

fn weak_key_can_be_held(key Value) bool {
	return is_weak_key(key)
}

fn (mut runtime Runtime) weak_set_add_receiver_value(receiver Value, value Value) !Value {
	if !weak_key_can_be_held(value) {
		return runtime.throw_type_error('WeakSet key must be an object')
	}
	mut items := receiver.items.clone()
	set_insert(mut items, value)
	result := set_value_like(receiver, items)
	runtime.commit_collection_this_update(receiver, result)
	return result
}

fn (mut runtime Runtime) weak_set_delete_receiver_value(receiver Value, value Value) (Value, bool) {
	if !weak_key_can_be_held(value) {
		return receiver, false
	}
	mut items := receiver.items.clone()
	index := set_index(items, value)
	if index < 0 {
		return receiver, false
	}
	items.delete(index)
	result := set_value_like(receiver, items)
	runtime.commit_collection_this_update(receiver, result)
	return result, true
}

fn (mut runtime Runtime) weak_map_set_receiver_value(receiver Value, key Value, value Value) !Value {
	if !weak_key_can_be_held(key) {
		return runtime.throw_type_error('WeakMap key must be an object')
	}
	mut entries := receiver.items.clone()
	map_upsert(mut entries, key, value)
	result := map_value_like(receiver, entries)
	runtime.commit_collection_this_update(receiver, result)
	return result
}

fn (mut runtime Runtime) weak_map_delete_receiver_value(receiver Value, key Value) (Value, bool) {
	if !weak_key_can_be_held(key) {
		return receiver, false
	}
	mut entries := receiver.items.clone()
	index := map_entry_index(entries, key)
	if index < 0 {
		return receiver, false
	}
	entries.delete(index)
	result := map_value_like(receiver, entries)
	runtime.commit_collection_this_update(receiver, result)
	return result, true
}

fn weak_map_get_receiver_value(receiver Value, key Value) Value {
	if !weak_key_can_be_held(key) {
		return undefined_value()
	}
	index := map_entry_index(receiver.items, key)
	if index < 0 {
		return undefined_value()
	}
	return receiver.items[index].items[1]
}

fn weak_map_has_receiver_value(receiver Value, key Value) Value {
	if !weak_key_can_be_held(key) {
		return bool_value(false)
	}
	return bool_value(map_entry_index(receiver.items, key) >= 0)
}

fn weak_set_has_receiver_value(receiver Value, value Value) Value {
	if !weak_key_can_be_held(value) {
		return bool_value(false)
	}
	return bool_value(set_index(receiver.items, value) >= 0)
}

fn (mut runtime Runtime) weak_map_get_or_insert_receiver_value(receiver Value, key Value, value Value) !Value {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	if !weak_key_can_be_held(key) {
		return runtime.throw_type_error('WeakMap key must be an object')
	}
	index := map_entry_index(receiver.items, key)
	if index >= 0 {
		return receiver.items[index].items[1]
	}
	result := runtime.weak_map_set_receiver_value(receiver, key, value)!
	inserted_index := map_entry_index(result.items, key)
	return map_entry_value_at(result.items, inserted_index)
}

fn (mut runtime Runtime) weak_map_get_or_insert_computed_receiver_value(receiver Value, key Value, callback Value) !Value {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	if !is_callable(callback) {
		return runtime.throw_type_error('WeakMap.prototype.getOrInsertComputed callback must be a function')
	}
	if !weak_key_can_be_held(key) {
		return runtime.throw_type_error('WeakMap key must be an object')
	}
	index := map_entry_index(receiver.items, key)
	if index >= 0 {
		return receiver.items[index].items[1]
	}
	value := runtime.call_callable_value(callback, [key], undefined_value())!
	if runtime.throwing {
		runtime.last_call_this_updated = false
		runtime.last_call_this_value = undefined_value()
		return undefined_value()
	}
	result := runtime.weak_map_set_receiver_value(receiver, key, value)!
	inserted_index := map_entry_index(result.items, key)
	return map_entry_value_at(result.items, inserted_index)
}

fn (mut runtime Runtime) call_weak_set_prototype_value_method(method string, receiver Value, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	match method {
		'add' {
			return runtime.weak_set_add_receiver_value(receiver, value)!
		}
		'delete' {
			_, deleted := runtime.weak_set_delete_receiver_value(receiver, value)
			return bool_value(deleted)
		}
		'has' {
			return weak_set_has_receiver_value(receiver, value)
		}
		else {
			return error('unsupported WeakSet.prototype.${method}')
		}
	}
}

fn (mut runtime Runtime) call_weak_map_prototype_value_method(method string, receiver Value, values []Value) !Value {
	key := if values.len > 0 { values[0] } else { undefined_value() }
	match method {
		'set' {
			value := if values.len > 1 { values[1] } else { undefined_value() }
			return runtime.weak_map_set_receiver_value(receiver, key, value)!
		}
		'delete' {
			_, deleted := runtime.weak_map_delete_receiver_value(receiver, key)
			return bool_value(deleted)
		}
		'get' {
			return weak_map_get_receiver_value(receiver, key)
		}
		'has' {
			return weak_map_has_receiver_value(receiver, key)
		}
		'getOrInsert' {
			value := if values.len > 1 { values[1] } else { undefined_value() }
			return runtime.weak_map_get_or_insert_receiver_value(receiver, key, value)!
		}
		'getOrInsertComputed' {
			callback := if values.len > 1 { values[1] } else { undefined_value() }
			return runtime.weak_map_get_or_insert_computed_receiver_value(receiver, key, callback)!
		}
		else {
			return error('unsupported WeakMap.prototype.${method}')
		}
	}
}

fn (mut runtime Runtime) call_weak_set_member(target Expr, base Value, args []Expr) !Value {
	value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	match target.value {
		'add' {
			result := runtime.weak_set_add_receiver_value(base, value)!
			runtime.assign_collection_receiver(target, result)
			return result
		}
		'delete' {
			result, deleted := runtime.weak_set_delete_receiver_value(base, value)
			runtime.assign_collection_receiver(target, result)
			return bool_value(deleted)
		}
		'has' {
			return weak_set_has_receiver_value(base, value)
		}
		else {
			return error('unsupported WeakSet.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) call_weak_map_member(target Expr, base Value, args []Expr) !Value {
	key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	match target.value {
		'set' {
			value := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			result := runtime.weak_map_set_receiver_value(base, key, value)!
			runtime.assign_collection_receiver(target, result)
			return result
		}
		'delete' {
			result, deleted := runtime.weak_map_delete_receiver_value(base, key)
			runtime.assign_collection_receiver(target, result)
			return bool_value(deleted)
		}
		'get' {
			return weak_map_get_receiver_value(base, key)
		}
		'has' {
			return weak_map_has_receiver_value(base, key)
		}
		'getOrInsert' {
			value := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			result := runtime.weak_map_get_or_insert_receiver_value(base, key, value)!
			if runtime.last_call_this_updated {
				runtime.assign_collection_receiver(target, runtime.last_call_this_value)
			}
			return result
		}
		'getOrInsertComputed' {
			callback := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			result := runtime.weak_map_get_or_insert_computed_receiver_value(base, key, callback)!
			if runtime.last_call_this_updated {
				runtime.assign_collection_receiver(target, runtime.last_call_this_value)
			}
			return result
		}
		else {
			return error('unsupported WeakMap.prototype.${target.value}')
		}
	}
}
