module veloscript_core

fn is_call_assignment_target(expr Expr) bool {
	return expr.kind == .call || expr.kind == .optional_call
}

fn (mut runtime Runtime) scoped_function_value(params []string, defaults []Expr, rest string, body []Stmt) Value {
	return runtime.function_value_with_identity(function_value_with_body_strict(function_value_with_closure(params,
		defaults, rest, body, runtime.capture_function_closure(params, defaults, rest, body)),
		runtime.strict_mode))
}

fn (mut runtime Runtime) scoped_named_function_value(name string, params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := runtime.scoped_function_value(params, defaults, rest, body)
	return function_expression_name_binding(value, name)
}

fn (mut runtime Runtime) scoped_arrow_function_value(params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := function_value_with_arrow_this(function_value_with_body_strict(function_value_with_closure(params,
		defaults, rest, body, runtime.capture_function_closure(params, defaults, rest, body)),
		runtime.strict_mode), runtime.current_this_value())
	return runtime.function_value_with_identity(value)
}

fn (mut runtime Runtime) scoped_generator_function_value(params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := function_value_with_flags(function_value_with_body_strict(function_value_with_closure(params,
		defaults, rest, body, runtime.capture_function_closure(params, defaults, rest, body)),
		runtime.strict_mode), generator_function_flag)
	return runtime.function_value_with_identity(function_value_with_generator_prototype(value))
}

fn (mut runtime Runtime) scoped_named_generator_function_value(name string, params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := runtime.scoped_generator_function_value(params, defaults, rest, body)
	return function_expression_name_binding(value, name)
}

fn (mut runtime Runtime) scoped_async_function_value(params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := function_value_with_flags(function_value_with_body_strict(function_value_with_closure(params,
		defaults, rest, body, runtime.capture_function_closure(params, defaults, rest, body)),
		runtime.strict_mode), async_function_flag)
	return runtime.function_value_with_identity(function_value_with_async_prototype(value))
}

fn (mut runtime Runtime) scoped_named_async_function_value(name string, params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := runtime.scoped_async_function_value(params, defaults, rest, body)
	return function_expression_name_binding(value, name)
}

fn (mut runtime Runtime) scoped_async_arrow_function_value(params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := function_value_with_arrow_this(function_value_with_flags(function_value_with_body_strict(function_value_with_closure(params,
		defaults, rest, body, runtime.capture_function_closure(params, defaults, rest, body)),
		runtime.strict_mode), async_function_flag), runtime.current_this_value())
	return runtime.function_value_with_identity(function_value_with_async_prototype(value))
}

fn (mut runtime Runtime) scoped_async_generator_function_value(params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := function_value_with_flags(function_value_with_body_strict(function_value_with_closure(params,
		defaults, rest, body, runtime.capture_function_closure(params, defaults, rest, body)),
		runtime.strict_mode), async_generator_function_flag)
	return runtime.function_value_with_identity(function_value_with_async_generator_prototype(value))
}

fn (mut runtime Runtime) scoped_named_async_generator_function_value(name string, params []string, defaults []Expr, rest string, body []Stmt) Value {
	value := runtime.scoped_async_generator_function_value(params, defaults, rest, body)
	return function_expression_name_binding(value, name)
}

fn function_expression_name_binding(value Value, name string) Value {
	if name == '' {
		return value
	}
	named := function_value_with_name_property(value, name)
	mut closure := named.closure.clone()
	closure[name] = named
	return Value{
		...named
		closure: closure
	}
}

fn function_value_with_name_property(value Value, name string) Value {
	mut named := function_value_with_name(value, name)
	mut hidden := named.hidden.clone()
	hidden['name'] = string_value(name)
	return value_with_own_properties(named, named.fields, hidden)
}
