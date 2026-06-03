module veloscript_core

const regexp_subclass_key = '__veloscript_regexp_subclass'

fn (mut runtime Runtime) class_expression_value(parent string) Value {
	if parent == 'RegExp' {
		return function_with_metadata(native_function_value('Velo.RegExpSubclass', 0), '', 0)
	}
	return runtime.scoped_function_value([], []Expr{}, '', []Stmt{})
}

fn regexp_with_subclass(base Value) Value {
	mut hidden := base.hidden.clone()
	hidden[regexp_subclass_key] = bool_value(true)
	return value_with_own_properties(base, base.fields, hidden)
}

fn regexp_is_subclass(base Value) bool {
	marker := base.hidden[regexp_subclass_key] or { return false }
	return marker.truthy()
}

fn (mut runtime Runtime) regexp_subclass_value(values []Value) !Value {
	return regexp_with_subclass(runtime.regexp_constructor_runtime_values(values)!)
}
