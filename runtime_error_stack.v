module veloscript_core

const error_stack_value_key = '__veloscript_error_stack__'

fn error_stack_accessor_function(kind string, realm string) Value {
	slot := if realm == other_realm_name { 1 } else { 0 }
	name := if kind == 'get' { 'get stack' } else { 'set stack' }
	length := if kind == 'get' { 0 } else { 1 }
	return function_with_metadata(native_function_value('Error.prototype.${kind}.stack', slot),
		name, length)
}

fn (mut runtime Runtime) error_stack_getter(receiver Value) !Value {
	if !is_ecmascript_object_value(receiver) {
		return runtime.throw_type_error('Error.prototype.stack receiver is not an object')
	}
	if !is_error_object_value(receiver) {
		return undefined_value()
	}
	if stack := receiver.hidden[error_stack_value_key] {
		if stack.kind == .str {
			return stack
		}
	}
	message := object_property_lookup(receiver, 'message').display()
	return string_value('${receiver.text}: ${message}')
}

fn (mut runtime Runtime) error_stack_setter(receiver Value, value Value, realm string) !Value {
	if !is_ecmascript_object_value(receiver) {
		return runtime.throw_type_error('Error.prototype.stack receiver is not an object')
	}
	if value.kind != .str {
		return runtime.throw_type_error('Error.prototype.stack value is not a string')
	}
	if error_stack_home_prototype_is_reference(receiver, realm) {
		return runtime.throw_type_error('Error.prototype.stack cannot be set on Error.prototype')
	}
	if receiver.kind == .proxy {
		return runtime.error_stack_set_proxy_receiver(receiver, value)
	}
	property := own_property(receiver, 'stack')
	if !property.exists {
		return runtime.error_stack_create_data_property(receiver, value)
	}
	if property.accessor {
		if !is_callable(property.set) {
			return runtime.throw_type_error('Cannot write getter-only stack')
		}
		runtime.call_callable_value(property.set, [value], receiver)!
		return undefined_value()
	}
	if !property.writable {
		return runtime.throw_type_error('Cannot write stack')
	}
	return runtime.error_stack_update_data_property(receiver, value)
}

fn error_stack_home_prototype_is_reference(value Value, realm string) bool {
	if value.kind != .object || value.text != 'Error' {
		return false
	}
	identity := object_identity(value) or { return false }
	expected := if realm == other_realm_name {
		'object:other.Error.prototype'
	} else {
		'object:Error.prototype'
	}
	return identity == expected
}

fn (mut runtime Runtime) error_stack_set_proxy_receiver(receiver Value, value Value) !Value {
	descriptor := runtime.proxy_get_own_property_descriptor(receiver, 'stack')!
	if runtime.throwing {
		return undefined_value()
	}
	if descriptor.kind == .undefined {
		return runtime.error_stack_define_proxy_property(receiver, value)
	}
	runtime.proxy_set_member('', receiver, 'stack', value) or {
		return runtime.throw_type_error(err.msg())
	}
	if runtime.throwing {
		return undefined_value()
	}
	return undefined_value()
}

fn (mut runtime Runtime) error_stack_define_proxy_property(receiver Value, value Value) !Value {
	handler := proxy_handler(receiver)
	define_trap := runtime.proxy_trap_value(handler, 'defineProperty')!
	had_define_trap := is_proxy_trap_callable(define_trap)
	defined := runtime.proxy_define_property(receiver, 'stack',
		array_mutation_data_descriptor(value))!
	if runtime.throwing {
		return undefined_value()
	}
	if !defined {
		return runtime.throw_type_error('Proxy defineProperty trap returned false')
	}
	if !had_define_trap {
		updated := runtime.array_mutation_proxy_with_data_property(receiver, 'stack', value)
		runtime.error_stack_publish_receiver_update(receiver, updated)
	}
	return undefined_value()
}

fn (mut runtime Runtime) error_stack_create_data_property(receiver Value, value Value) !Value {
	outcome := runtime.object_define_property_values_runtime([]Expr{}, [receiver,
		string_value('stack'), array_mutation_data_descriptor(value)], false)!
	if runtime.throwing {
		return undefined_value()
	}
	if !outcome.ok {
		return runtime.throw_type_error('Cannot define stack on receiver')
	}
	runtime.error_stack_publish_receiver_update(receiver, outcome.value)
	return undefined_value()
}

fn (mut runtime Runtime) error_stack_update_data_property(receiver Value, value Value) !Value {
	descriptor := object_value({
		'value': value
	})
	outcome := runtime.object_define_property_values_runtime([]Expr{}, [receiver,
		string_value('stack'), descriptor], false)!
	if runtime.throwing {
		return undefined_value()
	}
	if !outcome.ok {
		return runtime.throw_type_error('Cannot write stack')
	}
	runtime.error_stack_publish_receiver_update(receiver, outcome.value)
	return undefined_value()
}

fn (mut runtime Runtime) error_stack_publish_receiver_update(receiver Value, updated Value) {
	current := match receiver.kind {
		.proxy {
			runtime.proxy_value_preserve_identity(receiver, updated)
		}
		.object {
			runtime.object_value_preserve_identity(receiver, updated)
		}
		.date {
			runtime.date_value_preserve_identity(receiver, updated)
		}
		else {
			runtime.sync_identity_aliases(receiver, updated)
			updated
		}
	}

	runtime.last_call_this_updated = true
	runtime.last_call_this_value = current
}
