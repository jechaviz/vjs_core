module veloscript_core

fn is_error_constructor(name string) bool {
	return name in ['Error', 'AggregateError', 'EvalError', 'RangeError', 'ReferenceError',
		'SyntaxError', 'TypeError', 'URIError', 'SuppressedError']
}

const cached_error_prototype_value = Value{
	kind:   .object
	text:   'Error'
	hidden: {
		object_identity_key: Value{
			kind: .str
			text: 'object:Error.prototype'
		}
	}
}
const cached_eval_error_prototype_value = Value{
	kind:   .object
	text:   'EvalError'
	hidden: {
		object_identity_key: Value{
			kind: .str
			text: 'object:EvalError.prototype'
		}
	}
}
const cached_range_error_prototype_value = Value{
	kind:   .object
	text:   'RangeError'
	hidden: {
		object_identity_key: Value{
			kind: .str
			text: 'object:RangeError.prototype'
		}
	}
}
const cached_reference_error_prototype_value = Value{
	kind:   .object
	text:   'ReferenceError'
	hidden: {
		object_identity_key: Value{
			kind: .str
			text: 'object:ReferenceError.prototype'
		}
	}
}
const cached_syntax_error_prototype_value = Value{
	kind:   .object
	text:   'SyntaxError'
	hidden: {
		object_identity_key: Value{
			kind: .str
			text: 'object:SyntaxError.prototype'
		}
	}
}
const cached_type_error_prototype_value = Value{
	kind:   .object
	text:   'TypeError'
	hidden: {
		object_identity_key: Value{
			kind: .str
			text: 'object:TypeError.prototype'
		}
	}
}
const cached_uri_error_prototype_value = Value{
	kind:   .object
	text:   'URIError'
	hidden: {
		object_identity_key: Value{
			kind: .str
			text: 'object:URIError.prototype'
		}
	}
}

fn builtin_error_constructor() Value {
	return global_native_function('Error').with_hidden_static_methods({
		'isError':   static_native_function('Error', 'isError')
		'prototype': error_prototype_value('Error')
	})
}

fn builtin_aggregate_error_constructor() Value {
	mut hidden := global_native_function('AggregateError').hidden.clone()
	hidden['length'] = number_value(2)
	hidden['name'] = string_value('AggregateError')
	hidden['prototype'] = aggregate_error_prototype_object()
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	return error_constructor_with_parent(global_native_function('AggregateError').with_hidden_static_methods(hidden))
}

fn builtin_native_error_constructor(name string) Value {
	if name == 'SuppressedError' {
		return builtin_suppressed_error_constructor()
	}
	mut hidden := global_native_function(name).hidden.clone()
	hidden['prototype'] = error_prototype_value(name)
	return error_constructor_with_parent(global_native_function(name).with_hidden_static_methods(hidden))
}

fn builtin_suppressed_error_constructor() Value {
	mut hidden := global_native_function('SuppressedError').hidden.clone()
	hidden['length'] = number_value(3)
	hidden['name'] = string_value('SuppressedError')
	hidden['prototype'] = suppressed_error_prototype_object()
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	return error_constructor_with_parent(global_native_function('SuppressedError').with_hidden_static_methods(hidden))
}

fn error_constructor_with_parent(constructor Value) Value {
	parent := builtin_error_constructor()
	mut hidden := constructor.hidden.clone()
	hidden[object_prototype_storage_key] = parent
	return Value{
		kind:      constructor.kind
		text:      constructor.text
		number:    constructor.number
		fields:    constructor.fields.clone()
		hidden:    hidden
		has_proto: true
	}
}

fn call_error_static_values(name string, values []Value) !Value {
	return match name {
		'isError' { bool_value(values.len > 0 && is_error_object_value(values[0])) }
		else { error('unsupported Error.${name}') }
	}
}

fn is_error_object_value(value Value) bool {
	return value.kind == .object && is_error_object_name(value.text)
}

fn is_error_object_name(name string) bool {
	return is_error_constructor(name)
}

fn (mut runtime Runtime) new_error(name string, args []Expr) !Value {
	if name == 'AggregateError' {
		return runtime.aggregate_error_object_value_from_values(runtime.eval_argument_values(args)!)!
	}
	if name == 'SuppressedError' {
		return runtime.suppressed_error_object_value_from_values(runtime.eval_argument_values(args)!)!
	}
	message := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	options := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
	return runtime.error_object_value_with_options_from_js(name, message, options)
}

fn error_object_value(name string, message Value) Value {
	return error_object_value_with_options(name, message, undefined_value())
}

fn error_object_value_from_values(name string, values []Value) !Value {
	message := if values.len > 0 { values[0] } else { undefined_value() }
	options := if values.len > 1 { values[1] } else { undefined_value() }
	return error_object_value_with_options(name, message, options)
}

fn (mut runtime Runtime) error_object_value_from_values_js(name string, values []Value) !Value {
	message := if values.len > 0 { values[0] } else { undefined_value() }
	options := if values.len > 1 { values[1] } else { undefined_value() }
	return runtime.error_object_value_with_options_from_js(name, message, options)
}

fn error_object_value_with_options(name string, message Value, options Value) Value {
	text := if message.kind == .undefined { '' } else { message.display() }
	return error_object_value_with_message_text(name, text, options)
}

fn (mut runtime Runtime) error_object_value_with_options_from_js(name string, message Value, options Value) !Value {
	text := runtime.error_message_text(message)!
	if runtime.throwing {
		return undefined_value()
	}
	return error_object_value_with_message_text(name, text, options)
}

fn error_object_value_with_message_text(name string, text string, options Value) Value {
	mut hidden := map[string]Value{}
	if error_options_has_cause(options) {
		hidden['cause'] = object_property_lookup(options, 'cause')
	}
	return object_value_with_shallow_prototype({
		'name':    string_value(name)
		'message': string_value(text)
	}, hidden, error_prototype_value(name), name)
}

fn error_prototype_value(name string) Value {
	return match name {
		'Error' {
			cached_error_prototype_value
		}
		'EvalError' {
			cached_eval_error_prototype_value
		}
		'RangeError' {
			cached_range_error_prototype_value
		}
		'ReferenceError' {
			cached_reference_error_prototype_value
		}
		'SyntaxError' {
			cached_syntax_error_prototype_value
		}
		'TypeError' {
			cached_type_error_prototype_value
		}
		'URIError' {
			cached_uri_error_prototype_value
		}
		else {
			builtin_object_with_identity({}, {}, name, '${name}.prototype')
		}
	}
}

fn error_prototype_is_reference(value Value) bool {
	if value.kind != .object || !is_error_constructor(value.text) {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:${value.text}.prototype'
}

fn error_prototype_reference_property_value(value Value, key string) Value {
	if !error_prototype_is_reference(value) {
		return undefined_value()
	}
	return match key {
		'constructor' { global_native_function(value.text) }
		'message' { string_value('') }
		'name' { string_value(value.text) }
		'toString' { error_prototype_native_function('toString', 0) }
		else { undefined_value() }
	}
}

fn error_prototype_reference_has_property(value Value, key string) bool {
	return error_prototype_reference_property_value(value, key).kind != .undefined
}

fn error_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Error.prototype.${name}', 0), name, length)
}

fn is_error_prototype_native(name string) bool {
	return name.starts_with('Error.prototype.')
}

fn (mut runtime Runtime) call_error_prototype_native_values(name string, receiver Value, _ []Value) !Value {
	if !is_constructor_return_object(receiver) {
		return runtime.throw_type_error('Error.prototype.${name} receiver is not an object')
	}
	return match name {
		'toString' { runtime.error_to_string(receiver) }
		else { error('unsupported Error.prototype.${name}') }
	}
}

fn aggregate_error_prototype_object() Value {
	return builtin_object_with_shallow_prototype_identity({}, {
		'constructor': global_native_function('AggregateError')
		'message':     string_value('')
		'name':        string_value('AggregateError')
	}, error_prototype_value('Error'), 'AggregateError', 'AggregateError.prototype')
}

fn suppressed_error_prototype_object() Value {
	return builtin_object_with_shallow_prototype_identity({}, {
		'constructor': global_native_function('SuppressedError')
		'message':     string_value('')
		'name':        string_value('SuppressedError')
	}, error_prototype_value('Error'), 'SuppressedError', 'SuppressedError.prototype')
}

fn (mut runtime Runtime) aggregate_error_object_value_from_values(values []Value) !Value {
	source := if values.len > 0 { values[0] } else { undefined_value() }
	message := if values.len > 1 { values[1] } else { undefined_value() }
	options := if values.len > 2 { values[2] } else { undefined_value() }
	text := runtime.error_message_text(message)!
	if runtime.throwing {
		return undefined_value()
	}
	errors := runtime.iterable_items_value(source) or { return runtime.throw_type_error(err.msg()) }
	if runtime.throwing {
		return undefined_value()
	}
	return aggregate_error_object_value_with_message_text(errors, text, options,
		message.kind != .undefined)
}

fn aggregate_error_object_value_from_values(values []Value) !Value {
	source := if values.len > 0 { values[0] } else { array_value([]) }
	message := if values.len > 1 { values[1] } else { undefined_value() }
	options := if values.len > 2 { values[2] } else { undefined_value() }
	return aggregate_error_object_value(iterable_items(source)!, message, options)
}

fn aggregate_error_object_value(errors []Value, message Value, options Value) Value {
	text := if message.kind == .undefined { '' } else { message.display() }
	return aggregate_error_object_value_with_message_text(errors, text, options,
		message.kind != .undefined)
}

fn aggregate_error_object_value_with_message_text(errors []Value, message string, options Value, include_message bool) Value {
	mut fields := {
		'name':   string_value('AggregateError')
		'errors': array_value(errors)
	}
	if include_message {
		fields['message'] = string_value(message)
	}
	mut hidden := map[string]Value{}
	if error_options_has_cause(options) {
		hidden['cause'] = object_property_lookup(options, 'cause')
	}
	return object_value_with_shallow_prototype(fields, hidden,
		error_prototype_value('AggregateError'), 'AggregateError')
}

fn (mut runtime Runtime) error_message_text(message Value) !string {
	if message.kind == .undefined {
		return ''
	}
	return runtime.to_js_string_value(message)!
}

fn (mut runtime Runtime) suppressed_error_object_value_from_values(values []Value) !Value {
	error_value := if values.len > 0 { values[0] } else { undefined_value() }
	suppressed := if values.len > 1 { values[1] } else { undefined_value() }
	message := if values.len > 2 { values[2] } else { undefined_value() }
	mut hidden := map[string]Value{}
	mut order := []string{}
	if message.kind != .undefined {
		text := runtime.error_message_text(message)!
		if runtime.throwing {
			return undefined_value()
		}
		hidden['message'] = string_value(text)
		order << 'message'
	}
	hidden['error'] = error_value
	hidden['suppressed'] = suppressed
	order << 'error'
	order << 'suppressed'
	hidden[property_order_storage_key] = string_value(order.join('|'))
	return runtime.object_value_with_identity(object_value_with_shallow_prototype({}, hidden,
		suppressed_error_prototype_object(), 'SuppressedError'))
}

fn error_options_has_cause(options Value) bool {
	return match options.kind {
		.object, .func, .native_func { has_property(options, 'cause') }
		else { false }
	}
}

fn (mut runtime Runtime) error_to_string(base Value) !Value {
	name_value := runtime.object_get_property_value(base, 'name')!
	if runtime.throwing {
		return undefined_value()
	}
	name := if name_value.kind == .undefined {
		'Error'
	} else {
		runtime.to_js_string_value(name_value)!
	}
	if runtime.throwing {
		return undefined_value()
	}
	message_value := runtime.object_get_property_value(base, 'message')!
	if runtime.throwing {
		return undefined_value()
	}
	message := if message_value.kind == .undefined {
		''
	} else {
		runtime.to_js_string_value(message_value)!
	}
	if runtime.throwing {
		return undefined_value()
	}
	if name == '' {
		return string_value(message)
	}
	if message == '' {
		return string_value(name)
	}
	return string_value('${name}: ${message}')
}
