module veloscript_core

fn (mut runtime Runtime) add_scoped_class_methods(mut methods map[string]Value, mut static_methods map[string]Value, class_methods []ClassMethod, instance_super Value, static_super Value) ! {
	for method in class_methods {
		method_name := runtime.class_element_name(method.name, method.name_expr)!
		value := runtime.scoped_class_method_value(method, if method.is_static {
			static_super
		} else {
			instance_super
		})
		storage_name := class_method_storage_name(method_name, method.accessor)
		if method.is_static {
			static_methods[storage_name] = value
		} else {
			methods[storage_name] = value
		}
	}
}

fn class_method_storage_name(name string, accessor string) string {
	return match accessor {
		'get' { accessor_get_key(name) }
		'set' { accessor_set_key(name) }
		else { name }
	}
}

fn class_prototype_with_methods(prototype Value, methods map[string]Value) Value {
	if methods.len == 0 {
		return prototype
	}
	mut hidden := prototype.hidden.clone()
	for name, method in methods {
		if is_private_name(name) {
			continue
		}
		hidden[name] = method
	}
	return value_with_own_properties(prototype, prototype.fields, hidden)
}

fn (mut runtime Runtime) scoped_class_method_value(method ClassMethod, super_value Value) Value {
	mut closure := runtime.capture_function_closure(method.params, method.defaults, method.rest,
		method.body)
	if super_value.kind != .undefined {
		closure['super'] = super_value
	}
	mut value := function_value_with_closure(method.params, method.defaults, method.rest,
		method.body, closure)
	match method.mode {
		'__generator__' {
			value = function_value_with_generator_prototype(function_value_with_flags(value,
				generator_function_flag))
		}
		'__async_function__' {
			value = function_value_with_async_prototype(function_value_with_flags(value,
				async_function_flag))
		}
		'__async_generator__' {
			value = function_value_with_async_generator_prototype(function_value_with_flags(value,
				async_generator_function_flag))
		}
		else {}
	}

	return runtime.function_value_with_identity(function_with_parsed_source(value, method.source))
}
