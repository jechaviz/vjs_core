module veloscript_core

fn inferred_binding_initializer_value(name string, initializer Expr, value Value) Value {
	if !initializer_accepts_inferred_name(initializer) || value.kind != .func || value.text != '' {
		return value
	}
	return function_value_with_name_property(value, name)
}

fn initializer_accepts_inferred_name(expr Expr) bool {
	return match expr.kind {
		.literal {
			expr.name == '' && expr.value in [
				'__function__',
				'__generator__',
				'__async_function__',
				'__async_generator__',
				'__arrow_function__',
				'__async_arrow_function__',
			]
		}
		.class_expr { expr.value == '' }
		else { false }
	}
}
