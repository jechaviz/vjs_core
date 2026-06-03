module veloscript_core

fn builtin_iterator_constructor() Value {
	return global_native_function('Iterator')
}

fn iterator_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Iterator'
}

fn iterator_constructor_static_property_value(value Value, key string) Value {
	return match key {
		'concat' {
			static_native_function('Iterator', 'concat')
		}
		'from' {
			static_native_function('Iterator', 'from')
		}
		'prototype' {
			if value_realm(value) == other_realm_name {
				other_realm_iterator_prototype_object()
			} else {
				builtin_iterator_prototype_reference()
			}
		}
		'zip' {
			static_native_function('Iterator', 'zip')
		}
		'zipKeyed' {
			static_native_function('Iterator', 'zipKeyed')
		}
		else {
			undefined_value()
		}
	}
}

fn iterator_constructor_static_has_property(key string) bool {
	return match key {
		'concat', 'from', 'prototype', 'zip', 'zipKeyed' { true }
		else { false }
	}
}

fn iterator_constructor_static_property_names() []string {
	return ['concat', 'from', 'prototype', 'zip', 'zipKeyed']
}

fn (mut runtime Runtime) call_iterator_static_values(name string, values []Value) !Value {
	return match name {
		'concat' { runtime.iterator_concat_values(values) }
		'from' { runtime.iterator_from_values(values) }
		'zip' { runtime.iterator_zip_values(values, false) }
		'zipKeyed' { runtime.iterator_zip_values(values, true) }
		else { error('unsupported Iterator.${name}') }
	}
}

fn is_iterator_native_function(func Value) bool {
	return func.kind == .native_func
		&& func.text in [iterator_factory_native, iterator_next_native, iterator_return_native, iterator_identity_native, iterator_dispose_native, iterator_constructor_getter_native, iterator_constructor_setter_native, iterator_to_string_tag_getter_native, iterator_to_string_tag_setter_native, async_iterator_identity_native, async_iterator_async_dispose_native, iterator_map_native, iterator_filter_native, iterator_take_native, iterator_drop_native, iterator_flat_map_native, iterator_some_native, iterator_every_native, iterator_find_native, iterator_reduce_native, iterator_for_each_native, iterator_to_array_native]
}

fn (mut runtime Runtime) call_iterator_native_function_values(func Value, args []Value) !Value {
	return match func.text {
		iterator_factory_native {
			runtime.call_iterator_factory(func)
		}
		iterator_next_native {
			runtime.call_iterator_next(func)
		}
		iterator_return_native {
			runtime.call_iterator_return(func)
		}
		iterator_identity_native {
			if int(func.number) == iterator_prototype_unbound_slot {
				undefined_value()
			} else {
				runtime.validate_iterator_slot(int(func.number))!
				runtime.iterator_object(int(func.number))
			}
		}
		iterator_dispose_native {
			runtime.call_iterator_dispose_with_receiver(undefined_value())
		}
		iterator_constructor_getter_native {
			runtime.call_iterator_constructor_getter()
		}
		iterator_constructor_setter_native {
			runtime.call_iterator_constructor_setter(undefined_value(), args)
		}
		iterator_to_string_tag_getter_native {
			call_iterator_to_string_tag_getter()
		}
		iterator_to_string_tag_setter_native {
			runtime.call_iterator_to_string_tag_setter(undefined_value(), args)
		}
		iterator_map_native {
			runtime.call_iterator_map(func, args)
		}
		iterator_filter_native {
			runtime.call_iterator_filter(func, args)
		}
		iterator_take_native {
			runtime.call_iterator_take(func, args)
		}
		iterator_drop_native {
			runtime.call_iterator_drop(func, args)
		}
		iterator_flat_map_native {
			runtime.call_iterator_flat_map(func, args)
		}
		iterator_some_native {
			runtime.call_iterator_some(func, args)
		}
		iterator_every_native {
			runtime.call_iterator_every(func, args)
		}
		iterator_find_native {
			runtime.call_iterator_find(func, args)
		}
		iterator_reduce_native {
			runtime.call_iterator_reduce(func, args)
		}
		iterator_for_each_native {
			runtime.call_iterator_for_each(func, args)
		}
		iterator_to_array_native {
			runtime.call_iterator_to_array(func)
		}
		async_iterator_identity_native {
			undefined_value()
		}
		async_iterator_async_dispose_native {
			runtime.call_async_iterator_async_dispose_with_receiver(undefined_value())
		}
		else {
			error('unsupported iterator native function ${func.text}')
		}
	}
}
