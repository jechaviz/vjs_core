module veloscript_core

fn is_error_constructor(name string) bool {
	return name in ['Error', 'AggregateError', 'EvalError', 'RangeError', 'ReferenceError',
		'SyntaxError', 'TypeError', 'URIError', 'SuppressedError']
}

fn builtin_error_constructor() Value {
	return global_native_function('Error').with_hidden_static_methods({
		'isError': static_native_function('Error', 'isError')
	})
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
		return aggregate_error_object_value_from_values(runtime.eval_argument_values(args)!)!
	}
	if name == 'SuppressedError' {
		return suppressed_error_object_value_from_values(runtime.eval_argument_values(args)!)
	}
	message := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	options := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
	return error_object_value_with_options(name, message, options)
}

fn error_object_value(name string, message Value) Value {
	return error_object_value_with_options(name, message, undefined_value())
}

fn error_object_value_from_values(name string, values []Value) !Value {
	message := if values.len > 0 { values[0] } else { undefined_value() }
	options := if values.len > 1 { values[1] } else { undefined_value() }
	return error_object_value_with_options(name, message, options)
}

fn error_object_value_with_options(name string, message Value, options Value) Value {
	text := if message.kind == .undefined { '' } else { message.display() }
	mut hidden := map[string]Value{}
	hidden['constructor'] = global_native_function(name)
	if error_options_has_cause(options) {
		hidden['cause'] = object_property_lookup(options, 'cause')
	}
	return object_value_with_hidden({
		'name':    string_value(name)
		'message': string_value(text)
	}, hidden, name)
}

fn aggregate_error_object_value_from_values(values []Value) !Value {
	source := if values.len > 0 { values[0] } else { array_value([]) }
	message := if values.len > 1 { values[1] } else { undefined_value() }
	options := if values.len > 2 { values[2] } else { undefined_value() }
	return aggregate_error_object_value(iterable_items(source)!, message, options)
}

fn aggregate_error_object_value(errors []Value, message Value, options Value) Value {
	mut fields := {
		'name':    string_value('AggregateError')
		'message': if message.kind == .undefined { string_value('') } else { string_value(message.display()) }
		'errors':  array_value(errors)
	}
	mut hidden := map[string]Value{}
	if error_options_has_cause(options) {
		hidden['cause'] = object_property_lookup(options, 'cause')
	}
	return object_value_with_hidden(fields, hidden, 'AggregateError')
}

fn suppressed_error_object_value_from_values(values []Value) Value {
	error_value := if values.len > 0 { values[0] } else { undefined_value() }
	suppressed := if values.len > 1 { values[1] } else { undefined_value() }
	message := if values.len > 2 { values[2] } else { undefined_value() }
	return object_value_with_text({
		'name':       string_value('SuppressedError')
		'message':    if message.kind == .undefined { string_value('') } else { string_value(message.display()) }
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
