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
