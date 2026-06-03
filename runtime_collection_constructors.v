module veloscript_core

fn (mut runtime Runtime) new_collection(name string, args []Expr) !Value {
	return runtime.new_collection_values(name, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) new_collection_values(name string, values []Value) !Value {
	return match name {
		'Set' {
			constructor := runtime.lookup('Set') or { builtin_set_constructor() }
			runtime.new_set_values(values, constructor)
		}
		'Map' {
			runtime.new_map_values(values)
		}
		'WeakSet' {
			runtime.new_weak_set_values(values)
		}
		'WeakMap' {
			runtime.new_weak_map_values(values)
		}
		else {
			error('unsupported collection ${name}')
		}
	}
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

fn (mut runtime Runtime) new_map_values(values []Value) !Value {
	if values.len == 0 || values[0].kind == .undefined || values[0].kind == .null {
		return runtime.collection_value_with_identity(map_value([]))
	}
	mut entries := []Value{cap: runtime_collection_source_initial_capacity(values[0])}
	for entry in runtime.iterable_items_value(values[0])! {
		pair := runtime.iterable_entry_key_value_pair(entry, 'Map constructor')!
		if runtime.throwing {
			return undefined_value()
		}
		map_upsert(mut entries, pair.key, pair.value)
	}
	return runtime.collection_value_with_identity(map_value(entries))
}

fn (mut runtime Runtime) new_weak_set_values(values []Value) !Value {
	if values.len == 0 || values[0].kind == .undefined || values[0].kind == .null {
		return runtime.collection_value_with_identity(weak_set_value([]))
	}
	mut items := []Value{cap: runtime_collection_source_initial_capacity(values[0])}
	for item in runtime.iterable_items_value(values[0])! {
		validate_weak_key('WeakSet', item)!
		set_insert(mut items, item)
	}
	return runtime.collection_value_with_identity(weak_set_value(items))
}

fn (mut runtime Runtime) new_weak_map_values(values []Value) !Value {
	if values.len == 0 || values[0].kind == .undefined || values[0].kind == .null {
		return runtime.collection_value_with_identity(weak_map_value([]))
	}
	mut entries := []Value{cap: runtime_collection_source_initial_capacity(values[0])}
	for entry in runtime.iterable_items_value(values[0])! {
		pair := runtime.iterable_entry_key_value_pair(entry, 'WeakMap constructor')!
		if runtime.throwing {
			return undefined_value()
		}
		validate_weak_key('WeakMap', pair.key)!
		map_upsert(mut entries, pair.key, pair.value)
	}
	return runtime.collection_value_with_identity(weak_map_value(entries))
}
