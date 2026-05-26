module veloscript_core

fn is_error_constructor(name string) bool {
	return name in ['Error', 'AggregateError', 'EvalError', 'RangeError', 'ReferenceError',
		'SyntaxError', 'TypeError', 'URIError', 'SuppressedError']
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
	mut hidden := global_native_function(name).hidden.clone()
	hidden['prototype'] = error_prototype_value(name)
	return error_constructor_with_parent(global_native_function(name).with_hidden_static_methods(hidden))
}

fn error_constructor_with_parent(constructor Value) Value {
	parent := builtin_error_constructor()
	return Value{
		kind:         constructor.kind
		text:         constructor.text
		number:       constructor.number
		fields:       constructor.fields.clone()
		hidden:       constructor.hidden.clone()
		has_proto:    true
		proto_fields: inherited_fields(parent)
		proto_hidden: inherited_hidden(parent)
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
		return suppressed_error_object_value_from_values(runtime.eval_argument_values(args)!)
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
	mut hidden := {
		'constructor': global_native_function(name)
	}
	if error_options_has_cause(options) {
		hidden['cause'] = object_property_lookup(options, 'cause')
	}
	return object_value_with_prototype({
		'name':    string_value(name)
		'message': string_value(text)
	}, hidden, error_prototype_value(name), name)
}

fn error_prototype_value(name string) Value {
	return object_value_with_hidden({}, {
		'constructor': global_native_function(name)
		'message':     string_value('')
	}, '')
}

fn aggregate_error_prototype_object() Value {
	return object_value_with_prototype({}, {
		'constructor': global_native_function('AggregateError')
		'message':     string_value('')
		'name':        string_value('AggregateError')
	}, error_prototype_value('Error'), 'AggregateError')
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
	return object_value_with_prototype(fields, hidden, error_prototype_value('AggregateError'),
		'AggregateError')
}

fn (mut runtime Runtime) error_message_text(message Value) !string {
	if message.kind == .undefined {
		return ''
	}
	return runtime.to_js_string_value(message)!
}

fn suppressed_error_object_value_from_values(values []Value) Value {
	error_value := if values.len > 0 { values[0] } else { undefined_value() }
	suppressed := if values.len > 1 { values[1] } else { undefined_value() }
	message := if values.len > 2 { values[2] } else { undefined_value() }
	return object_value_with_text({
		'name':       string_value('SuppressedError')
		'message':    if message.kind == .undefined {
			string_value('')
		} else {
			string_value(message.display())
		}
		'error':      error_value
		'suppressed': suppressed
	}, 'SuppressedError')
}

fn error_options_has_cause(options Value) bool {
	return match options.kind {
		.object, .func, .native_func { has_property(options, 'cause') }
		else { false }
	}
}

fn error_to_string(base Value) Value {
	name := (base.fields['name'] or { string_value('Error') }).display()
	message := (base.fields['message'] or { string_value('') }).display()
	if name == '' {
		return string_value(message)
	}
	if message == '' {
		return string_value(name)
	}
	return string_value('${name}: ${message}')
}
