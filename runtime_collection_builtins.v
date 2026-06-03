module veloscript_core

fn is_collection_constructor(name string) bool {
	return name == 'Set' || name == 'Map' || name == 'WeakSet' || name == 'WeakMap'
}

fn builtin_map_constructor() Value {
	return function_value_with_name(function_value([], []), 'Map').with_hidden_static_methods({
		'groupBy':   static_native_function('Map', 'groupBy')
		'prototype': builtin_map_prototype_object()
	})
}

fn builtin_set_constructor() Value {
	return function_value_with_name(function_value([], []), 'Set').with_hidden_static_methods({
		'prototype': builtin_set_prototype_object()
	})
}

fn builtin_weak_map_constructor() Value {
	return function_value_with_name(function_value([], []), 'WeakMap').with_hidden_static_methods({
		'prototype': builtin_weak_map_prototype_reference()
	})
}

fn builtin_weak_set_constructor() Value {
	return function_value_with_name(function_value([], []), 'WeakSet').with_hidden_static_methods({
		'prototype': builtin_weak_set_prototype_reference()
	})
}

fn builtin_map_prototype_object() Value {
	return collection_prototype_object('Map', ['clear', 'delete', 'entries', 'forEach', 'get',
		'getOrInsert', 'getOrInsertComputed', 'has', 'keys', 'set', 'values'])
}

fn builtin_set_prototype_object() Value {
	return collection_prototype_object('Set', ['add', 'clear', 'delete', 'entries', 'forEach',
		'has', 'keys', 'values', 'union', 'intersection', 'difference', 'symmetricDifference',
		'isSubsetOf', 'isSupersetOf', 'isDisjointFrom'])
}

fn collection_prototype_object(name string, _methods []string) Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': collection_constructor_property(name)
		tag_key:       string_value(name)
	}
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_identity({}, hidden, '${name}.prototype', '${name}.prototype')
}

fn collection_prototype_reference(name string) Value {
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

fn collection_prototype_is_reference(value Value) bool {
	return value.kind == .object && value.text in ['Map.prototype', 'Set.prototype']
}

fn collection_prototype_owner(value Value) string {
	return value.text.all_before('.prototype')
}

fn collection_method_length(method string) int {
	return match method {
		'set', 'getOrInsert', 'getOrInsertComputed' {
			2
		}
		'union', 'intersection', 'difference', 'symmetricDifference', 'isSubsetOf', 'isSupersetOf',
		'isDisjointFrom' {
			1
		}
		'add', 'delete', 'forEach', 'get', 'has' {
			1
		}
		else {
			0
		}
	}
}

fn collection_constructor_property(name string) Value {
	mut hidden := {
		'prototype': collection_constructor_prototype_reference(name)
	}
	if name == 'Map' {
		hidden['groupBy'] = static_native_function('Map', 'groupBy')
	}
	return function_value_with_name(function_value([], []), name).with_hidden_static_methods(hidden)
}

fn collection_constructor_prototype_reference(name string) Value {
	if name == 'WeakMap' || name == 'WeakSet' {
		return weak_collection_prototype_reference(name)
	}
	return collection_prototype_reference(name)
}

fn collection_prototype_native_function(owner string, method string, length int) Value {
	return function_with_metadata(native_function_value('${owner}.prototype.${method}', 0), if method == 'get.size' {
		'get size'
	} else {
		method
	}, length)
}

fn collection_prototype_member_value(owner string, method string) Value {
	if method == 'constructor' {
		return collection_constructor_property(owner)
	}
	if method == accessor_get_key('size') {
		return collection_prototype_native_function(owner, 'get.size', 0)
	}
	if method == property_key(symbol_iterator_value()) {
		return if owner == 'Set' {
			collection_prototype_native_function(owner, 'values',
				collection_method_length('values'))
		} else {
			collection_prototype_native_function(owner, 'entries', 0)
		}
	}
	if owner == 'Set' && method == 'keys' {
		return collection_prototype_native_function(owner, 'values',
			collection_method_length('values'))
	}
	if owner == 'Set'
		&& method in ['add', 'clear', 'delete', 'entries', 'forEach', 'has', 'keys', 'values', 'union', 'intersection', 'difference', 'symmetricDifference', 'isSubsetOf', 'isSupersetOf', 'isDisjointFrom'] {
		return collection_prototype_native_function(owner, method, collection_method_length(method))
	}
	if owner == 'Map'
		&& method in ['clear', 'delete', 'entries', 'forEach', 'get', 'getOrInsert', 'getOrInsertComputed', 'has', 'keys', 'set', 'values'] {
		return collection_prototype_native_function(owner, method, collection_method_length(method))
	}
	if owner == 'WeakSet' && method in ['add', 'delete', 'has'] {
		return collection_prototype_native_function(owner, method, collection_method_length(method))
	}
	if owner == 'WeakMap'
		&& method in ['delete', 'get', 'getOrInsert', 'getOrInsertComputed', 'has', 'set'] {
		return collection_prototype_native_function(owner, method, collection_method_length(method))
	}
	return undefined_value()
}

fn collection_prototype_reference_property_value(value Value, key string) Value {
	if !collection_prototype_is_reference(value) {
		return undefined_value()
	}
	owner := collection_prototype_owner(value)
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value(owner)
	}
	return collection_prototype_member_value(owner, key)
}

fn collection_prototype_reference_has_property(value Value, key string) bool {
	if collection_prototype_is_reference(value) && key == 'size' {
		return true
	}
	return collection_prototype_reference_property_value(value, key).kind != .undefined
}

fn collection_prototype_method_names(owner string) []string {
	return match owner {
		'Map' {
			['constructor', 'size', 'clear', 'delete', 'entries', 'forEach', 'get', 'getOrInsert',
				'getOrInsertComputed', 'has', 'keys', 'set', 'values']
		}
		'Set' {
			['constructor', 'size', 'add', 'clear', 'delete', 'entries', 'forEach', 'has', 'keys',
				'values', 'union', 'intersection', 'difference', 'symmetricDifference',
				'isSubsetOf', 'isSupersetOf', 'isDisjointFrom']
		}
		else {
			[]string{}
		}
	}
}

fn collection_prototype_own_property(base Value, key string) OwnProperty {
	if !collection_prototype_is_reference(base) {
		return OwnProperty{}
	}
	owner := collection_prototype_owner(base)
	if key == 'size' {
		return OwnProperty{
			exists:       true
			get:          collection_prototype_member_value(owner, accessor_get_key('size'))
			set:          undefined_value()
			configurable: true
			accessor:     true
		}
	}
	value := collection_prototype_reference_property_value(base, key)
	if value.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        value
		writable:     key != property_key(symbol_to_string_tag_value())
		configurable: true
	}
}

fn collection_instance_member_value(base Value, method string) Value {
	if base.kind == .set {
		if base.text == 'WeakSet' {
			return collection_prototype_member_value('WeakSet', method)
		}
		return collection_prototype_member_value('Set', method)
	}
	if base.text == 'WeakMap' {
		return collection_prototype_member_value('WeakMap', method)
	}
	return collection_prototype_member_value('Map', method)
}

fn is_collection_prototype_native(name string) bool {
	return name.starts_with('Map.prototype.') || name.starts_with('Set.prototype.')
		|| name.starts_with('WeakMap.prototype.') || name.starts_with('WeakSet.prototype.')
}

fn (mut runtime Runtime) call_collection_prototype_native_values(native_name string, receiver Value, values []Value) !Value {
	owner := native_name.all_before('.prototype.')
	method := native_name.all_after('.prototype.')
	if owner == 'Map' && receiver.kind == .map && receiver.text == '' {
		return runtime.call_map_prototype_value_method(method, receiver, values)
	}
	if owner == 'Set' && receiver.kind == .set && receiver.text == '' {
		if is_set_composition_method(method) {
			return runtime.call_set_composition_value_method(method, receiver, values)
		}
		return runtime.call_set_prototype_value_method(method, receiver, values)
	}
	if owner == 'WeakMap' && receiver.kind == .map && receiver.text == 'WeakMap' {
		return runtime.call_weak_map_prototype_value_method(method, receiver, values)
	}
	if owner == 'WeakSet' && receiver.kind == .set && receiver.text == 'WeakSet' {
		return runtime.call_weak_set_prototype_value_method(method, receiver, values)
	}
	return runtime.throw_type_error('${owner}.prototype.${method} receiver has incompatible type')
}

fn (mut runtime Runtime) call_set_prototype_value_method(method string, receiver Value, values []Value) !Value {
	match method {
		'add' {
			value := if values.len > 0 { values[0] } else { undefined_value() }
			return runtime.set_add_receiver_value(receiver, value)!
		}
		'delete' {
			value := if values.len > 0 { values[0] } else { undefined_value() }
			_, deleted := runtime.set_delete_receiver_value(receiver, value)!
			return bool_value(deleted)
		}
		'clear' {
			runtime.set_clear_receiver_value(receiver)
			return undefined_value()
		}
		'get.size' {
			return number_value(receiver.items.len)
		}
		'has' {
			mut needle := undefined_value()
			if values.len > 0 {
				needle = values[0]
			}
			return bool_value(set_index(receiver.items, needle) >= 0)
		}
		'keys', 'values' {
			return runtime.iterator_object_from_source_with_kind(receiver, '', false)
		}
		'entries' {
			return runtime.iterator_object_from_source_with_kind(receiver, 'set_entry', false)
		}
		'forEach' {
			return runtime.set_for_each_values(receiver, values)!
		}
		else {
			return error('unsupported Set.prototype.${method}')
		}
	}
}

fn (mut runtime Runtime) call_map_prototype_value_method(method string, receiver Value, values []Value) !Value {
	match method {
		'set' {
			key := if values.len > 0 { values[0] } else { undefined_value() }
			value := if values.len > 1 { values[1] } else { undefined_value() }
			return runtime.map_set_receiver_value(receiver, key, value)!
		}
		'delete' {
			key := if values.len > 0 { values[0] } else { undefined_value() }
			_, deleted := runtime.map_delete_receiver_value(receiver, key)!
			return bool_value(deleted)
		}
		'clear' {
			runtime.map_clear_receiver_value(receiver)
			return undefined_value()
		}
		'get.size' {
			return number_value(receiver.items.len)
		}
		'get' {
			mut key := undefined_value()
			if values.len > 0 {
				key = values[0]
			}
			index := map_entry_index(receiver.items, key)
			if index < 0 {
				return undefined_value()
			}
			return receiver.items[index].items[1]
		}
		'has' {
			mut key := undefined_value()
			if values.len > 0 {
				key = values[0]
			}
			return bool_value(map_entry_index(receiver.items, key) >= 0)
		}
		'keys' {
			return runtime.iterator_object_from_source_with_kind(receiver, 'map_key', false)
		}
		'values' {
			return runtime.iterator_object_from_source_with_kind(receiver, 'map_value', false)
		}
		'entries' {
			return runtime.iterator_object_from_source_with_kind(receiver, 'map_entry', false)
		}
		'forEach' {
			return runtime.map_for_each_values(receiver, values)!
		}
		'getOrInsert' {
			key := if values.len > 0 { values[0] } else { undefined_value() }
			value := if values.len > 1 { values[1] } else { undefined_value() }
			return runtime.map_get_or_insert_receiver_value(receiver, key, value)!
		}
		'getOrInsertComputed' {
			key := if values.len > 0 { values[0] } else { undefined_value() }
			callback := if values.len > 1 { values[1] } else { undefined_value() }
			return runtime.map_get_or_insert_computed_receiver_value(receiver, key, callback)!
		}
		else {
			return error('unsupported Map.prototype.${method}')
		}
	}
}

fn (mut runtime Runtime) new_collection(name string, args []Expr) !Value {
	return match name {
		'Set' { runtime.new_set(args)! }
		'Map' { runtime.new_map(args)! }
		'WeakSet' { runtime.new_weak_set(args)! }
		'WeakMap' { runtime.new_weak_map(args)! }
		else { error('unsupported collection ${name}') }
	}
}

fn (mut runtime Runtime) new_set(args []Expr) !Value {
	return runtime.new_set_values(runtime.eval_argument_values(args)!, runtime.lookup('Set') or {
		builtin_set_constructor()
	})
}

fn (mut runtime Runtime) new_set_values(values []Value, constructor Value) !Value {
	if values.len == 0 {
		return runtime.collection_value_with_identity(set_value_with_constructor([], constructor))
	}
	source := values[0]
	if source.kind == .undefined || source.kind == .null {
		return runtime.collection_value_with_identity(set_value_with_constructor([], constructor))
	}
	mut items := []Value{cap: runtime_collection_source_initial_capacity(source)}
	for item in runtime.iterable_items_value(source)! {
		set_insert(mut items, item)
	}
	return runtime.collection_value_with_identity(set_value_with_constructor(items, constructor))
}

fn (mut runtime Runtime) new_map(args []Expr) !Value {
	if args.len == 0 {
		return runtime.collection_value_with_identity(map_value([]))
	}
	source := runtime.eval_expr(args[0])!
	if source.kind == .undefined || source.kind == .null {
		return runtime.collection_value_with_identity(map_value([]))
	}
	mut entries := []Value{cap: runtime_collection_source_initial_capacity(source)}
	for entry in runtime.iterable_items_value(source)! {
		pair := runtime.iterable_entry_key_value_pair(entry, 'Map constructor')!
		if runtime.throwing {
			return undefined_value()
		}
		map_upsert(mut entries, pair.key, pair.value)
	}
	return runtime.collection_value_with_identity(map_value(entries))
}

fn (mut runtime Runtime) new_weak_set(args []Expr) !Value {
	if args.len == 0 {
		return runtime.collection_value_with_identity(weak_set_value([]))
	}
	source := runtime.eval_expr(args[0])!
	if source.kind == .undefined || source.kind == .null {
		return runtime.collection_value_with_identity(weak_set_value([]))
	}
	mut items := []Value{cap: runtime_collection_source_initial_capacity(source)}
	for item in runtime.iterable_items_value(source)! {
		validate_weak_key('WeakSet', item)!
		set_insert(mut items, item)
	}
	return runtime.collection_value_with_identity(weak_set_value(items))
}

fn (mut runtime Runtime) new_weak_map(args []Expr) !Value {
	if args.len == 0 {
		return runtime.collection_value_with_identity(weak_map_value([]))
	}
	source := runtime.eval_expr(args[0])!
	if source.kind == .undefined || source.kind == .null {
		return runtime.collection_value_with_identity(weak_map_value([]))
	}
	mut entries := []Value{cap: runtime_collection_source_initial_capacity(source)}
	for entry in runtime.iterable_items_value(source)! {
		pair := runtime.iterable_entry_key_value_pair(entry, 'WeakMap constructor')!
		if runtime.throwing {
			return undefined_value()
		}
		validate_weak_key('WeakMap', pair.key)!
		map_upsert(mut entries, pair.key, pair.value)
	}
	return runtime.collection_value_with_identity(weak_map_value(entries))
}

fn (mut runtime Runtime) call_map_static_values(name string, values []Value) !Value {
	return match name {
		'groupBy' { runtime.map_group_by_values(values) }
		else { error('unsupported Map.${name}') }
	}
}

fn (mut runtime Runtime) map_group_by_values(values []Value) !Value {
	if values.len < 2 {
		return error('Map.groupBy requires items and callback')
	}
	callback := values[1]
	if callback.kind != .func && callback.kind != .native_func {
		return error('Map.groupBy callback must be a function')
	}
	mut entries := []Value{cap: runtime_collection_source_initial_capacity(values[0])}
	for index, item in runtime.iterable_items_value(values[0])! {
		key :=
			runtime.call_callable_value(callback, [item, number_value(index)], undefined_value())!
		map_group_append(mut entries, key, item)
	}
	return runtime.collection_value_with_identity(map_value(entries))
}

fn (mut runtime Runtime) call_set_member(target Expr, base Value, args []Expr) !Value {
	if base.text == 'WeakSet' {
		return runtime.call_weak_set_member(target, base, args)
	}
	match target.value {
		'add' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			result := runtime.set_add_receiver_value(base, value)!
			runtime.assign_collection_receiver(target, result)
			return result
		}
		'has' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, value)!
			return bool_value(set_index(base.items, value) >= 0)
		}
		'delete' {
			value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			result, deleted := runtime.set_delete_receiver_value(base, value)!
			runtime.assign_collection_receiver(target, result)
			return bool_value(deleted)
		}
		'clear' {
			runtime.ensure_strong_collection_member(base, target.value)!
			result := runtime.set_clear_receiver_value(base)
			runtime.assign_collection_receiver(target, result)
			return undefined_value()
		}
		'keys', 'values' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return runtime.iterator_object_from_source_with_kind(base, '', false)
		}
		'entries' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return runtime.iterator_object_from_source_with_kind(base, 'set_entry', false)
		}
		'forEach' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return runtime.set_for_each_exprs(base, args)!
		}
		else {
			runtime.ensure_strong_collection_member(base, target.value)!
			if is_set_composition_method(target.value) {
				return runtime.call_set_composition_member(target.value, base, args)!
			}
			return error('unsupported Set.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) call_map_member(target Expr, base Value, args []Expr) !Value {
	if base.text == 'WeakMap' {
		return runtime.call_weak_map_member(target, base, args)
	}
	match target.value {
		'set' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			value := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			result := runtime.map_set_receiver_value(base, key, value)!
			runtime.assign_collection_receiver(target, result)
			return result
		}
		'get' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, key)!
			index := map_entry_index(base.items, key)
			if index < 0 {
				return undefined_value()
			}
			return base.items[index].items[1]
		}
		'has' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			runtime.validate_weak_collection_key(base, key)!
			return bool_value(map_entry_index(base.items, key) >= 0)
		}
		'delete' {
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			result, deleted := runtime.map_delete_receiver_value(base, key)!
			runtime.assign_collection_receiver(target, result)
			return bool_value(deleted)
		}
		'clear' {
			runtime.ensure_strong_collection_member(base, target.value)!
			result := runtime.map_clear_receiver_value(base)
			runtime.assign_collection_receiver(target, result)
			return undefined_value()
		}
		'keys' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return runtime.iterator_object_from_source_with_kind(base, 'map_key', false)
		}
		'values' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return runtime.iterator_object_from_source_with_kind(base, 'map_value', false)
		}
		'entries' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return runtime.iterator_object_from_source_with_kind(base, 'map_entry', false)
		}
		'forEach' {
			runtime.ensure_strong_collection_member(base, target.value)!
			return runtime.map_for_each_exprs(base, args)!
		}
		'getOrInsert' {
			runtime.ensure_strong_collection_member(base, target.value)!
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			value := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			result := runtime.map_get_or_insert_receiver_value(base, key, value)!
			if runtime.last_call_this_updated {
				runtime.assign_collection_receiver(target, runtime.last_call_this_value)
			}
			return result
		}
		'getOrInsertComputed' {
			runtime.ensure_strong_collection_member(base, target.value)!
			key := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			callback := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			result := runtime.map_get_or_insert_computed_receiver_value(base, key, callback)!
			if runtime.last_call_this_updated {
				runtime.assign_collection_receiver(target, runtime.last_call_this_value)
			}
			return result
		}
		else {
			runtime.ensure_strong_collection_member(base, target.value)!
			return error('unsupported Map.prototype.${target.value}')
		}
	}
}
