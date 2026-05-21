module veloscript_core

fn is_error_constructor(name string) bool {
	return name == 'Error'
}

fn (mut runtime Runtime) new_error(name string, args []Expr) !Value {
	message := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	return error_object_value(name, message)
}

fn error_object_value(name string, message Value) Value {
	text := if message.kind == .undefined { '' } else { message.display() }
	return object_value_with_text({
		'name':    string_value(name)
		'message': string_value(text)
	}, name)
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
