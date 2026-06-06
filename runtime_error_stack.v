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

fn (mut runtime Runtime) error_stack_setter(receiver Value, value Value) !Value {
	if !is_ecmascript_object_value(receiver) {
		return runtime.throw_type_error('Error.prototype.stack receiver is not an object')
	}
	if value.kind != .str {
		return runtime.throw_type_error('Error.prototype.stack value is not a string')
	}
	if error_prototype_is_reference(receiver) {
		return runtime.throw_type_error('Error.prototype.stack cannot be set on Error.prototype')
	}
	if !receiver.extensible && !stored_own_property_exists(receiver, 'stack') {
		return runtime.throw_type_error('Cannot define stack on non-extensible object')
	}
	if stored_own_property_exists(receiver, 'stack')
		&& !property_descriptor_writable(receiver, 'stack') {
		return runtime.throw_type_error('Cannot write stack')
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	fields['stack'] = value
	append_property_order(mut hidden, 'stack', stored_own_property_exists(receiver, 'stack'))
	updated := value_with_own_properties(receiver, fields, hidden)
	if object_identity(receiver) != none {
		runtime.object_value_preserve_identity(receiver, updated)
	}
	return undefined_value()
}
