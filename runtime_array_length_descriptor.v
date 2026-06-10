module veloscript_core

struct DefinePropertyRuntimeResult {
	ok    bool
	value Value
}

fn (mut runtime Runtime) object_define_property_values_runtime(args []Expr, values []Value, throw_on_failure bool) !DefinePropertyRuntimeResult {
	if values.len < 3 {
		return error('Object.defineProperty requires target, key, and descriptor')
	}
	target := runtime.live_global_object_value(values[0])
	key := property_key(values[1])
	descriptor := runtime.to_property_descriptor_object(values[2])!
	if runtime.throwing {
		return DefinePropertyRuntimeResult{
			value: target
		}
	}
	live_descriptor := runtime.object_define_property_live_descriptor(descriptor)
	if target.kind == .array && target.text != 'Arguments' && !is_typed_array_value(target)
		&& key == 'length' {
		return runtime.array_define_length_property(args, target, live_descriptor, throw_on_failure)!
	}
	if is_typed_array_value(target) {
		typed_array_outcome := runtime.typed_array_define_own_property_values(args, target, key,
			live_descriptor, throw_on_failure)!
		if typed_array_outcome.handled {
			return typed_array_outcome.result
		}
	}
	mut live_values := values.clone()
	live_values[0] = target
	live_values[2] = live_descriptor
	mut value := object_define_property_values(live_values) or {
		if throw_on_failure {
			return error(err.msg())
		}
		return DefinePropertyRuntimeResult{
			ok:    false
			value: target
		}
	}
	if target.kind == .object && value.kind == .object {
		value = runtime.object_value_preserve_identity(target, value)
	}
	if target.kind == .date && value.kind == .date {
		value = runtime.date_value_preserve_identity(target, value)
	}
	return DefinePropertyRuntimeResult{
		ok:    true
		value: value
	}
}

fn (mut runtime Runtime) object_define_property_live_descriptor(descriptor Value) Value {
	mut fields := descriptor.fields.clone()
	mut hidden := descriptor.hidden.clone()
	for key in ['get', 'set', 'value'] {
		if value := fields[key] {
			fields[key] = runtime.function_with_current_live_closure(value)
		}
		if value := hidden[key] {
			hidden[key] = runtime.function_with_current_live_closure(value)
		}
	}
	return value_with_own_properties(descriptor, fields, hidden)
}

fn (mut runtime Runtime) array_define_length_property(args []Expr, base Value, descriptor Value, throw_on_failure bool) !DefinePropertyRuntimeResult {
	mut current := runtime.current_first_argument_value(args, base)
	mut updated := current
	mut length_changed := false
	if stored_own_property_exists(descriptor, 'value') {
		length := runtime.array_length_assignment_number(descriptor_value(descriptor, 'value'))!
		if runtime.throwing {
			return DefinePropertyRuntimeResult{
				value: current
			}
		}
		current = runtime.current_first_argument_value(args, current)
		if !runtime.array_length_descriptor_is_valid(current, descriptor, length, true,
			throw_on_failure)! {
			return DefinePropertyRuntimeResult{
				value: current
			}
		}
		updated = runtime.array_with_assigned_length(current, length)!
		if runtime.throwing {
			return DefinePropertyRuntimeResult{
				value: current
			}
		}
		length_changed = true
	} else if !runtime.array_length_descriptor_is_valid(current, descriptor,
		array_logical_length_number(current), false, throw_on_failure)! {
		return DefinePropertyRuntimeResult{
			value: current
		}
	}
	updated = array_sync_length_writable(updated, descriptor)
	if !length_changed && updated.kind != .array {
		updated = current
	}
	return DefinePropertyRuntimeResult{
		ok:    true
		value: updated
	}
}

fn (mut runtime Runtime) array_length_descriptor_is_valid(base Value, descriptor Value, length f64, has_value bool, throw_on_failure bool) !bool {
	if stored_own_property_exists(descriptor, 'configurable')
		&& descriptor_value(descriptor, 'configurable').truthy() {
		return runtime.reject_array_length_descriptor(throw_on_failure,
			'Cannot redefine array length')
	}
	if stored_own_property_exists(descriptor, 'enumerable')
		&& descriptor_value(descriptor, 'enumerable').truthy() {
		return runtime.reject_array_length_descriptor(throw_on_failure,
			'Cannot redefine array length')
	}
	if stored_own_property_exists(descriptor, 'get')
		|| stored_own_property_exists(descriptor, 'set') {
		return runtime.reject_array_length_descriptor(throw_on_failure,
			'Cannot redefine array length')
	}
	if !property_descriptor_writable(base, 'length') {
		if has_value && length != array_logical_length_number(base) {
			return runtime.reject_array_length_descriptor(throw_on_failure,
				'Cannot redefine array length')
		}
		if stored_own_property_exists(descriptor, 'writable')
			&& descriptor_value(descriptor, 'writable').truthy() {
			return runtime.reject_array_length_descriptor(throw_on_failure,
				'Cannot redefine array length')
		}
	}
	return true
}

fn (mut runtime Runtime) reject_array_length_descriptor(throw_on_failure bool, message string) bool {
	if throw_on_failure {
		runtime.throw_type_error(message)
	}
	return false
}

fn array_sync_length_writable(base Value, descriptor Value) Value {
	if !stored_own_property_exists(descriptor, 'writable') {
		return base
	}
	mut hidden := base.hidden.clone()
	if descriptor_value(descriptor, 'writable').truthy() {
		hidden.delete(descriptor_writable_key('length'))
	} else {
		hidden[descriptor_writable_key('length')] = bool_value(false)
	}
	return value_with_own_properties(base, base.fields, hidden)
}

fn (mut runtime Runtime) current_first_argument_value(args []Expr, default_value Value) Value {
	if args.len > 0 && args[0].kind == .identifier {
		return runtime.lookup(args[0].value) or { default_value }
	}
	return default_value
}

fn (mut runtime Runtime) array_with_assigned_length(base Value, length f64) !Value {
	if length <= max_host_index_integer {
		runtime.guard_array_items(int(length), 'Array length assignment') or {
			return runtime.throw_js_error('RangeError', 'Invalid array length')
		}
	}
	mut items := base.items.clone()
	if length < f64(items.len) {
		items = items[..int(length)].clone()
	}
	mut fields := base.fields.clone()
	delete_array_index_fields_at_or_above(mut fields, length)
	with_fields := value_with_own_properties(base, fields, base.hidden)
	return array_value_preserve_metadata_with_length_number(with_fields, items, length)
}

fn (mut runtime Runtime) reflect_set_array_length(args []Expr, base Value, value Value) !bool {
	length := runtime.array_length_assignment_number(value)!
	if runtime.throwing {
		return false
	}
	current := runtime.current_first_argument_value(args, base)
	if !property_descriptor_writable(current, 'length') {
		return false
	}
	updated := runtime.array_with_assigned_length(current, length)!
	if runtime.throwing {
		return false
	}
	runtime.assign_reflect_target(args, updated)
	return true
}
