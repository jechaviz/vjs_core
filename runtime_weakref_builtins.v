module veloscript_core

const weak_ref_target_key = '__veloscript_weak_ref_target__'
const finalization_registry_callback_key = '__veloscript_finalization_registry_callback__'

fn is_weak_ref_constructor(name string) bool {
	return name == 'WeakRef' || name == 'FinalizationRegistry'
}

fn is_weak_ref_native_constructor(name string) bool {
	return name == 'Global.WeakRef' || name == 'Global.FinalizationRegistry'
		|| name == 'OtherRealm.WeakRef' || name == 'OtherRealm.FinalizationRegistry'
}

fn builtin_weak_ref_constructor(name string) Value {
	prototype := if name == 'WeakRef' {
		builtin_weak_ref_prototype_object()
	} else {
		builtin_finalization_registry_prototype_object()
	}
	return weak_ref_constructor_value(name, prototype)
}

fn weak_ref_constructor_value(name string, prototype Value) Value {
	mut value := function_with_metadata(global_native_function(name), name, 1)
	mut hidden := value.hidden.clone()
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return value.with_hidden_static_methods(hidden)
}

fn builtin_weak_ref_prototype_object() Value {
	return weak_ref_prototype_object('WeakRef')
}

fn builtin_finalization_registry_prototype_object() Value {
	return weak_ref_prototype_object('FinalizationRegistry')
}

fn weak_ref_prototype_object(name string) Value {
	mut hidden := {
		'constructor': collection_constructor_property(name)
	}
	tag_key := property_key(symbol_to_string_tag_value())
	hidden[tag_key] = string_value(name)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_reference(),
		'${name}.prototype', '${name}.prototype')
}

fn weak_ref_prototype_is_reference(value Value) bool {
	if value.kind != .object || !weak_ref_prototype_text(value.text) {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:${value.text}'
}

fn weak_ref_prototype_text(text string) bool {
	return text == 'WeakRef.prototype' || text == 'FinalizationRegistry.prototype'
}

fn weak_ref_prototype_owner(value Value) string {
	return value.text.all_before('.prototype')
}

fn weak_ref_prototype_property_value(value Value, key string) Value {
	if !weak_ref_prototype_is_reference(value) || lazy_own_property_deleted(value, key) {
		return undefined_value()
	}
	owner := weak_ref_prototype_owner(value)
	if key == 'constructor' {
		return collection_constructor_property(owner)
	}
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value(owner)
	}
	if weak_ref_prototype_method_name(owner, key) {
		return function_with_metadata(native_function_value('${owner}.prototype.${key}', 0), key, weak_ref_prototype_method_length(owner,
			key))
	}
	return undefined_value()
}

fn weak_ref_prototype_has_property(value Value, key string) bool {
	return weak_ref_prototype_property_value(value, key).kind != .undefined
}

fn weak_ref_prototype_method_names(owner string) []string {
	return match owner {
		'WeakRef' { ['deref'] }
		'FinalizationRegistry' { ['register', 'unregister'] }
		else { []string{} }
	}
}

fn weak_ref_prototype_method_name(owner string, key string) bool {
	return match owner {
		'WeakRef' { key == 'deref' }
		'FinalizationRegistry' { key == 'register' || key == 'unregister' }
		else { false }
	}
}

fn weak_ref_prototype_method_length(owner string, key string) int {
	return match owner {
		'FinalizationRegistry' {
			if key == 'register' {
				2
			} else {
				1
			}
		}
		else {
			0
		}
	}
}

fn is_weak_ref_prototype_native(name string) bool {
	return name.starts_with('WeakRef.prototype.')
		|| name.starts_with('FinalizationRegistry.prototype.')
}

fn weak_ref_native_call_updates_this(name string) bool {
	return name == 'FinalizationRegistry.prototype.register'
		|| name == 'FinalizationRegistry.prototype.unregister'
}

fn (mut runtime Runtime) call_weak_ref_prototype_native_values(native_name string, receiver Value, values []Value) !Value {
	if native_name == 'WeakRef.prototype.deref' {
		return runtime.weak_ref_deref_value(receiver)
	}
	if native_name == 'FinalizationRegistry.prototype.register' {
		return runtime.finalization_registry_register_values(receiver, values)
	}
	if native_name == 'FinalizationRegistry.prototype.unregister' {
		return runtime.finalization_registry_unregister_values(receiver, values)
	}
	return error('unsupported weak reference native ${native_name}')
}

fn (mut runtime Runtime) new_weak_ref_like(name string, args []Expr) !Value {
	return match name {
		'WeakRef' { runtime.new_weak_ref(args)! }
		'FinalizationRegistry' { runtime.new_finalization_registry(args)! }
		else { error('unsupported weak reference constructor ${name}') }
	}
}

fn (mut runtime Runtime) new_weak_ref_like_values(name string, values []Value) !Value {
	return match name {
		'WeakRef' { runtime.new_weak_ref_values(values)! }
		'FinalizationRegistry' { runtime.new_finalization_registry_values(values)! }
		else { error('unsupported weak reference constructor ${name}') }
	}
}

fn (mut runtime Runtime) new_weak_ref(args []Expr) !Value {
	return runtime.new_weak_ref_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) new_weak_ref_values(values []Value) !Value {
	if values.len == 0 {
		return runtime.throw_type_error('WeakRef target must be an object')
	}
	target := values[0]
	if !is_weak_key(target) {
		return runtime.throw_type_error('WeakRef target must be an object')
	}
	return weak_ref_value(target)
}

fn (mut runtime Runtime) new_finalization_registry(args []Expr) !Value {
	return runtime.new_finalization_registry_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) new_finalization_registry_values(values []Value) !Value {
	if values.len == 0 {
		return runtime.throw_type_error('FinalizationRegistry cleanup callback must be a function')
	}
	callback := values[0]
	if callback.kind != .func && callback.kind != .native_func {
		return runtime.throw_type_error('FinalizationRegistry cleanup callback must be a function')
	}
	return finalization_registry_value(callback, [])
}

fn weak_ref_value(target Value) Value {
	return object_value_with_shallow_prototype({}, {
		weak_ref_target_key: target
	}, builtin_weak_ref_prototype_object(), 'WeakRef')
}

fn finalization_registry_value(callback Value, entries []Value) Value {
	return object_value_with_shallow_prototype({}, {
		finalization_registry_callback_key: callback
	}, builtin_finalization_registry_prototype_object(), 'FinalizationRegistry').with_items(entries)
}

fn weak_ref_has_target(value Value) bool {
	return value.kind == .object && weak_ref_target_key in value.hidden
}

fn finalization_registry_has_cells(value Value) bool {
	return value.kind == .object && finalization_registry_callback_key in value.hidden
}

fn (mut runtime Runtime) weak_ref_deref_value(receiver Value) !Value {
	if !weak_ref_has_target(receiver) {
		return runtime.throw_type_error('WeakRef.prototype.deref receiver has incompatible type')
	}
	return receiver.hidden[weak_ref_target_key] or { undefined_value() }
}

fn finalization_registry_value_like(base Value, entries []Value) Value {
	callback := base.hidden[finalization_registry_callback_key] or { undefined_value() }
	return finalization_registry_value(callback, entries)
}

fn (mut runtime Runtime) reset_weak_ref_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn (mut runtime Runtime) commit_weak_ref_this_update(receiver Value, updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
	runtime.sync_identity_aliases(receiver, updated)
}

fn (mut runtime Runtime) validate_finalization_registry_receiver(receiver Value) !Value {
	if !finalization_registry_has_cells(receiver) {
		return runtime.throw_type_error('FinalizationRegistry receiver has incompatible type')
	}
	return undefined_value()
}

fn (mut runtime Runtime) validate_finalization_registry_target(target Value) !Value {
	if !is_weak_key(target) {
		return runtime.throw_type_error('FinalizationRegistry target key must be an object')
	}
	return undefined_value()
}

fn (mut runtime Runtime) validate_finalization_registry_token(token Value, allow_undefined bool) !Value {
	if token.kind == .undefined && allow_undefined {
		return undefined_value()
	}
	if !is_weak_key(token) {
		return runtime.throw_type_error('FinalizationRegistry unregister token key must be an object')
	}
	return undefined_value()
}

fn (mut runtime Runtime) finalization_registry_register_values(receiver Value, values []Value) !Value {
	runtime.reset_weak_ref_this_update()
	runtime.validate_finalization_registry_receiver(receiver)!
	if values.len == 0 {
		return runtime.throw_type_error('FinalizationRegistry.register requires target')
	}
	weak_target := values[0]
	runtime.validate_finalization_registry_target(weak_target)!
	held_value := if values.len > 1 { values[1] } else { undefined_value() }
	if strict_equal(weak_target, held_value) {
		return runtime.throw_type_error('FinalizationRegistry target and held value must differ')
	}
	cleanup_token := if values.len > 2 { values[2] } else { undefined_value() }
	runtime.validate_finalization_registry_token(cleanup_token, true)!
	mut entries := receiver.items.clone()
	entries << array_value([weak_target, held_value, cleanup_token])
	runtime.commit_weak_ref_this_update(receiver, finalization_registry_value_like(receiver,
		entries))
	return undefined_value()
}

fn (mut runtime Runtime) finalization_registry_unregister_values(receiver Value, values []Value) !Value {
	runtime.reset_weak_ref_this_update()
	runtime.validate_finalization_registry_receiver(receiver)!
	unregister_token := if values.len > 0 { values[0] } else { undefined_value() }
	runtime.validate_finalization_registry_token(unregister_token, false)!
	mut entries := receiver.items.clone()
	mut removed := false
	mut index := entries.len - 1
	for entries.len > 0 && index >= 0 {
		entry := entries[index]
		if entry.kind == .array && entry.items.len >= 3
			&& same_value_zero(entry.items[2], unregister_token) {
			entries.delete(index)
			removed = true
		}
		index--
	}
	runtime.commit_weak_ref_this_update(receiver, finalization_registry_value_like(receiver,
		entries))
	return bool_value(removed)
}

fn is_weak_ref_object(value Value) bool {
	return value.kind == .object
		&& (value.text == 'WeakRef' || value.text == 'FinalizationRegistry')
}

fn (mut runtime Runtime) call_weak_ref_object_member(target Expr, base Value, args []Expr) !Value {
	if base.text == 'WeakRef' {
		return call_weak_ref_member(target.value, base)
	}
	if base.text == 'FinalizationRegistry' {
		return runtime.call_finalization_registry_member(target, base, args)!
	}
	return error('unsupported weak reference object ${base.text}')
}

fn call_weak_ref_member(name string, base Value) !Value {
	return match name {
		'deref' { base.hidden[weak_ref_target_key] or { undefined_value() } }
		else { error('unsupported WeakRef.prototype.${name}') }
	}
}

fn (mut runtime Runtime) call_finalization_registry_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'register' { runtime.finalization_registry_register(target, base, args)! }
		'unregister' { runtime.finalization_registry_unregister(target, base, args)! }
		else { error('unsupported FinalizationRegistry.prototype.${target.value}') }
	}
}

fn (mut runtime Runtime) finalization_registry_register(target Expr, base Value, args []Expr) !Value {
	result := runtime.finalization_registry_register_values(base,
		runtime.eval_argument_values(args)!)!
	if runtime.last_call_this_updated {
		runtime.assign_weak_ref_receiver(target, runtime.last_call_this_value)
	}
	return result
}

fn (mut runtime Runtime) finalization_registry_unregister(target Expr, base Value, args []Expr) !Value {
	result := runtime.finalization_registry_unregister_values(base,
		runtime.eval_argument_values(args)!)!
	if runtime.last_call_this_updated {
		runtime.assign_weak_ref_receiver(target, runtime.last_call_this_value)
	}
	return result
}

fn (mut runtime Runtime) assign_weak_ref_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}
