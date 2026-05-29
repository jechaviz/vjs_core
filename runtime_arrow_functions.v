module veloscript_core

const arrow_function_this_key = '__veloscript_arrow_this'

fn function_value_with_arrow_this(base Value, lexical_this Value) Value {
	mut hidden := base.hidden.clone()
	hidden[arrow_function_this_key] = lexical_this
	return value_with_own_properties(base, base.fields, hidden)
}

fn is_arrow_function(func Value) bool {
	return func.kind == .func && arrow_function_this_key in func.hidden
}

fn arrow_function_this(func Value) Value {
	return func.hidden[arrow_function_this_key] or { undefined_value() }
}

fn (mut runtime Runtime) current_this_value() Value {
	return runtime.lookup('this') or { runtime.global_this_value() }
}
