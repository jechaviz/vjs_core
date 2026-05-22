module veloscript_core

fn (mut runtime Runtime) throw_js_error(name string, message string) Value {
	runtime.throwing = true
	runtime.throw_value = error_object_value(name, string_value(message))
	return undefined_value()
}

fn (mut runtime Runtime) throw_type_error(message string) Value {
	return runtime.throw_js_error('TypeError', message)
}

fn (mut runtime Runtime) throw_syntax_error(message string) Value {
	return runtime.throw_js_error('SyntaxError', message)
}
