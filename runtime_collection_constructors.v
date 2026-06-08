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

fn (mut runtime Runtime) new_collection_values_for_constructor(constructor Value, values []Value) !Value {
	name := collection_constructor_intrinsic_name(constructor)
	mut result := runtime.new_collection_values(name, values)!
	if runtime.throwing {
		return result
	}
	realm := collection_constructor_intrinsic_realm(constructor)
	if realm == default_realm_name {
		return result
	}
	prototype := default_realm_prototype(realm, name)
	result = collection_value_with_prototype(result, prototype)
	return runtime.collection_value_with_identity(result)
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
	mut receiver := runtime.collection_value_with_identity(map_value([]))
	adder := runtime.object_get_property_value(receiver, 'set')!
	if runtime.throwing {
		return undefined_value()
	}
	if !is_callable(adder) {
		return runtime.throw_type_error('Map constructor set method is not callable')
	}
	record := runtime.iterator_get_iterator(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	mut next := record.next
	for {
		step := runtime.iterator_step_value(IteratorDirectRecord{
			iterator: record.iterator
			next:     next
		})!
		next = step.next
		if runtime.throwing || step.done {
			return runtime.live_identity_value(receiver)
		}
		pair := runtime.iterable_entry_key_value_pair(step.value, 'Map constructor')!
		if runtime.throwing {
			runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
				iterator: record.iterator
				next:     next
			})
			return undefined_value()
		}
		runtime.call_callable_value_preserving_this_update(adder, [pair.key, pair.value], receiver)!
		if runtime.throwing {
			runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
				iterator: record.iterator
				next:     next
			})
			return undefined_value()
		}
		receiver = runtime.live_identity_value(receiver)
	}
	return runtime.live_identity_value(receiver)
}

fn (mut runtime Runtime) new_weak_set_values(values []Value) !Value {
	if values.len == 0 || values[0].kind == .undefined || values[0].kind == .null {
		return runtime.collection_value_with_identity(weak_set_value([]))
	}
	mut items := []Value{cap: runtime_collection_source_initial_capacity(values[0])}
	for item in runtime.iterable_items_value(values[0])! {
		runtime.validate_weak_key_value('WeakSet', item)!
		if runtime.throwing {
			return undefined_value()
		}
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
		runtime.validate_weak_key_value('WeakMap', pair.key)!
		if runtime.throwing {
			return undefined_value()
		}
		map_upsert(mut entries, pair.key, pair.value)
	}
	return runtime.collection_value_with_identity(weak_map_value(entries))
}
