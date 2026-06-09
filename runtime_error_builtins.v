module veloscript_core

fn is_error_constructor(name string) bool {
	return match name {
		'Error', 'AggregateError', 'EvalError', 'RangeError', 'ReferenceError', 'SyntaxError',
		'TypeError', 'URIError', 'SuppressedError' {
			true
		}
		else {
			false
		}
	}
}

const error_data_key = '__veloscript_error_data__'

struct ErrorCause {
	found bool
	value Value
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
	return error_constructor_function('Error')
}

fn builtin_aggregate_error_constructor() Value {
	return error_constructor_with_parent(error_constructor_function('AggregateError'))
}

fn builtin_native_error_constructor(name string) Value {
	return error_constructor_with_parent(error_constructor_function(name))
}

fn builtin_suppressed_error_constructor() Value {
	return error_constructor_with_parent(error_constructor_function('SuppressedError'))
}

fn error_constructor_function(name string) Value {
	mut constructor := global_native_function(name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = error_prototype_value(name)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	if name == 'Error' {
		hidden['isError'] = static_native_function('Error', 'isError')
	}
	return constructor.with_hidden_static_methods(hidden)
}

fn error_constructor_with_parent(constructor Value) Value {
	parent := global_native_function('Error')
	mut hidden := constructor.hidden.clone()
	hidden[object_prototype_storage_key] = parent
	return Value{
		kind:      constructor.kind
		text:      constructor.text
		number:    constructor.number
		hidden:    hidden
		has_proto: true
	}
}

fn error_constructor_is_lazy(value Value) bool {
	if value.kind != .native_func || !value.text.starts_with('Global.') {
		return false
	}
	return is_error_constructor(value.text.all_after('Global.'))
}

fn error_constructor_static_property_value(value Value, key string) Value {
	name := value.text.all_after('Global.')
	if key == 'prototype' {
		return match name {
			'AggregateError' { aggregate_error_prototype_object() }
			'SuppressedError' { suppressed_error_prototype_object() }
			else { error_prototype_value(name) }
		}
	}
	if name == 'Error' && key == 'isError' {
		return static_native_function('Error', 'isError')
	}
	return undefined_value()
}

fn error_constructor_static_has_property(value Value, key string) bool {
	name := value.text.all_after('Global.')
	return key == 'prototype' || (name == 'Error' && key == 'isError')
}

fn error_constructor_static_property_names(value Value) []string {
	name := value.text.all_after('Global.')
	if name == 'Error' {
		return ['isError', 'prototype']
	}
	return ['prototype']
}

fn call_error_static_values(name string, values []Value) !Value {
	return match name {
		'isError' { bool_value(values.len > 0 && is_error_object_value(values[0])) }
		else { error('unsupported Error.${name}') }
	}
}

fn is_error_object_value(value Value) bool {
	return value.kind == .object && error_data_key in value.hidden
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
	return error_object_value_with_message_text_and_prototype(name, text,
		static_error_options_cause(options), error_prototype_value(name),
		message.kind != .undefined)
}

fn (mut runtime Runtime) error_object_value_with_options_from_js(name string, message Value, options Value) !Value {
	text := runtime.error_message_text(message)!
	if runtime.throwing {
		return undefined_value()
	}
	cause := runtime.error_options_cause(options)!
	if runtime.throwing {
		return undefined_value()
	}
	return error_object_value_with_message_text_and_prototype(name, text, cause,
		error_prototype_value(name), message.kind != .undefined)
}

fn error_object_value_with_message_text_and_prototype(name string, text string, cause ErrorCause, prototype Value, include_message bool) Value {
	mut hidden := map[string]Value{}
	mut order := []string{}
	hidden[error_data_key] = bool_value(true)
	if include_message {
		hidden['message'] = string_value(text)
		order << 'message'
	}
	if cause.found {
		hidden['cause'] = cause.value
		order << 'cause'
	}
	if order.len > 0 {
		hidden[property_order_storage_key] = property_order_value(order)
	}
	return object_value_with_shallow_prototype({}, hidden, prototype, name)
}

fn (mut runtime Runtime) error_object_value_from_constructor_values(constructor Value, values []Value) !Value {
	name := error_constructor_name_from_value(constructor)
	if name == 'AggregateError' {
		return runtime.aggregate_error_object_value_from_constructor_values(constructor, values)!
	}
	if name == 'SuppressedError' {
		return runtime.suppressed_error_object_value_from_constructor_values(constructor, values)!
	}
	message := if values.len > 0 { values[0] } else { undefined_value() }
	options := if values.len > 1 { values[1] } else { undefined_value() }
	text := runtime.error_message_text(message)!
	if runtime.throwing {
		return undefined_value()
	}
	cause := runtime.error_options_cause(options)!
	if runtime.throwing {
		return undefined_value()
	}
	prototype := runtime.error_constructor_prototype(constructor, name)
	return error_object_value_with_message_text_and_prototype(name, text, cause, prototype,
		message.kind != .undefined)
}

fn (runtime Runtime) error_constructor_prototype(constructor Value, name string) Value {
	prototype := object_property_lookup(constructor, 'prototype')
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return default_realm_prototype(value_realm(constructor), name)
}

fn error_constructor_name_from_value(constructor Value) string {
	if constructor.kind == .native_func && constructor.text.starts_with('Global.') {
		return constructor.text.all_after('Global.')
	}
	return constructor.text
}

fn error_prototype_value(name string) Value {
	return match name {
		'Error' {
			error_prototype_object('Error')
		}
		'EvalError' {
			error_prototype_object('EvalError')
		}
		'RangeError' {
			error_prototype_object('RangeError')
		}
		'ReferenceError' {
			error_prototype_object('ReferenceError')
		}
		'SyntaxError' {
			error_prototype_object('SyntaxError')
		}
		'TypeError' {
			error_prototype_object('TypeError')
		}
		'URIError' {
			error_prototype_object('URIError')
		}
		'AggregateError' {
			aggregate_error_prototype_object()
		}
		'SuppressedError' {
			suppressed_error_prototype_object()
		}
		else {
			error_prototype_object(name)
		}
	}
}

fn error_prototype_object(name string) Value {
	prototype := if name == 'Error' {
		builtin_object_prototype_reference()
	} else {
		error_prototype_value('Error')
	}
	return builtin_object_with_shallow_prototype_identity({}, error_prototype_hidden(name,
		default_realm_name), prototype, name, '${name}.prototype')
}

fn error_prototype_hidden(name string, realm string) map[string]Value {
	mut hidden := {
		'constructor': global_native_function(name)
		'message':     string_value('')
		'name':        string_value(name)
		'toString':    error_prototype_native_function('toString', 0)
	}
	if name == 'Error' {
		hidden[accessor_get_key('stack')] = error_stack_accessor_function('get', realm)
		hidden[accessor_set_key('stack')] = error_stack_accessor_function('set', realm)
	}
	return hidden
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
	return key == 'stack' || error_prototype_reference_property_value(value, key).kind != .undefined
}

fn error_prototype_own_property(value Value, key string) OwnProperty {
	if !error_prototype_is_reference(value) {
		return OwnProperty{}
	}
	if value.text == 'Error' && key == 'stack' {
		identity := object_identity(value) or { '' }
		realm := if identity.starts_with('object:other.') {
			other_realm_name
		} else {
			default_realm_name
		}
		return OwnProperty{
			exists:       true
			get:          error_stack_accessor_function('get', realm)
			set:          error_stack_accessor_function('set', realm)
			configurable: true
			accessor:     true
		}
	}
	property_value := error_prototype_reference_property_value(value, key)
	if property_value.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        property_value
		writable:     true
		configurable: true
	}
}

fn error_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Error.prototype.${name}', 0), name, length)
}

fn is_error_prototype_native(name string) bool {
	return name.starts_with('Error.prototype.')
}

fn (mut runtime Runtime) call_error_prototype_native_values(func Value, name string, receiver Value, values []Value) !Value {
	if name == 'get.stack' {
		return runtime.error_stack_getter(receiver)
	}
	if name == 'set.stack' {
		value := if values.len > 0 { values[0] } else { undefined_value() }
		realm := if func.number == 1 { other_realm_name } else { default_realm_name }
		return runtime.error_stack_setter(receiver, value, realm)
	}
	if !is_constructor_return_object(receiver) {
		return runtime.throw_type_error('Error.prototype.${name} receiver is not an object')
	}
	return match name {
		'toString' { runtime.error_to_string(receiver) }
		else { error('unsupported Error.prototype.${name}') }
	}
}

fn aggregate_error_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, {
		'constructor': global_native_function('AggregateError')
		'message':     string_value('')
		'name':        string_value('AggregateError')
	}, error_prototype_value('Error'), 'AggregateError', 'AggregateError.prototype')
}

fn suppressed_error_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, {
		'constructor': global_native_function('SuppressedError')
		'message':     string_value('')
		'name':        string_value('SuppressedError')
	}, error_prototype_value('Error'), 'SuppressedError', 'SuppressedError.prototype')
}

fn (mut runtime Runtime) aggregate_error_object_value_from_values(values []Value) !Value {
	return runtime.aggregate_error_object_value_from_constructor_values(global_native_function('AggregateError'),
		values)!
}

fn (mut runtime Runtime) aggregate_error_object_value_from_constructor_values(constructor Value, values []Value) !Value {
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
	cause := runtime.error_options_cause(options)!
	if runtime.throwing {
		return undefined_value()
	}
	prototype := runtime.error_constructor_prototype(constructor, 'AggregateError')
	return aggregate_error_object_value_with_message_text(errors, text, cause,
		message.kind != .undefined, prototype)
}

fn aggregate_error_object_value(errors []Value, message Value, options Value) Value {
	text := if message.kind == .undefined { '' } else { message.display() }
	return aggregate_error_object_value_with_message_text(errors, text,
		static_error_options_cause(options), message.kind != .undefined,
		error_prototype_value('AggregateError'))
}

fn aggregate_error_object_value_with_message_text(errors []Value, message string, cause ErrorCause, include_message bool, prototype Value) Value {
	mut hidden := map[string]Value{}
	mut order := []string{}
	hidden[error_data_key] = bool_value(true)
	if include_message {
		hidden['message'] = string_value(message)
		order << 'message'
	}
	hidden['errors'] = array_value(errors)
	order << 'errors'
	if cause.found {
		hidden['cause'] = cause.value
		order << 'cause'
	}
	hidden[property_order_storage_key] = property_order_value(order)
	return object_value_with_shallow_prototype({}, hidden, prototype, 'AggregateError')
}

fn (mut runtime Runtime) error_message_text(message Value) !string {
	if message.kind == .undefined {
		return ''
	}
	return runtime.to_js_string_value(message)!
}

fn (mut runtime Runtime) suppressed_error_object_value_from_values(values []Value) !Value {
	return runtime.suppressed_error_object_value_from_constructor_values(global_native_function('SuppressedError'),
		values)!
}

fn (mut runtime Runtime) suppressed_error_object_value_from_constructor_values(constructor Value, values []Value) !Value {
	error_value := if values.len > 0 { values[0] } else { undefined_value() }
	suppressed := if values.len > 1 { values[1] } else { undefined_value() }
	message := if values.len > 2 { values[2] } else { undefined_value() }
	mut hidden := map[string]Value{}
	mut order := []string{}
	hidden[error_data_key] = bool_value(true)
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
	prototype := runtime.error_constructor_prototype(constructor, 'SuppressedError')
	return runtime.object_value_with_identity(object_value_with_shallow_prototype({}, hidden,
		prototype, 'SuppressedError'))
}

fn (mut runtime Runtime) error_options_cause(options Value) !ErrorCause {
	if !is_ecmascript_object_value(options) {
		return ErrorCause{}
	}
	if !runtime.has_property_runtime(options, 'cause')! {
		return ErrorCause{}
	}
	if runtime.throwing {
		return ErrorCause{}
	}
	cause := runtime.object_get_property_value(options, 'cause')!
	if runtime.throwing {
		return ErrorCause{}
	}
	return ErrorCause{
		found: true
		value: cause
	}
}

fn static_error_options_cause(options Value) ErrorCause {
	if !is_ecmascript_object_value(options) || !has_property(options, 'cause') {
		return ErrorCause{}
	}
	return ErrorCause{
		found: true
		value: object_property_lookup(options, 'cause')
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
