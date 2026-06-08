module veloscript_core

fn is_static_native_function(name string) bool {
	return name.starts_with('Array.') || name.starts_with('ArrayBuffer.')
		|| name.starts_with('Atomics.') || name.starts_with('Date.') || name.starts_with('Global.')
		|| name.starts_with('JSON.') || name.starts_with('Error.') || name.starts_with('Iterator.')
		|| name.starts_with('Math.') || name.starts_with('BigInt.') || name.starts_with('Number.')
		|| name.starts_with('Object.') || name.starts_with('Map.') || name.starts_with('Promise.')
		|| name.starts_with('Proxy.') || name.starts_with('Reflect.') || name.starts_with('RegExp.')
		|| name.starts_with('String.') || name.starts_with('Symbol.')
		|| is_typed_array_static_native(name) || is_temporal_duration_static_native(name)
		|| is_temporal_instant_static_native(name) || is_temporal_plain_date_static_native(name)
		|| is_temporal_plain_time_static_native(name)
		|| is_temporal_plain_date_time_static_native(name)
		|| is_temporal_zoned_date_time_static_native(name) || is_temporal_now_native(name)
}

fn (mut runtime Runtime) call_static_native_function_values(func Value, args []Value) !Value {
	name := func.text
	if name.starts_with('Array.') {
		return runtime.call_array_static_values(name.all_after('Array.'), args)
	}
	if name.starts_with('ArrayBuffer.') {
		return call_array_buffer_static_values(name.all_after('ArrayBuffer.'), args)
	}
	if name.starts_with('Atomics.') {
		return runtime.call_atomics_static_values(name.all_after('Atomics.'), args)
	}
	if name.starts_with('Date.') {
		return runtime.call_date_static_values(name.all_after('Date.'), args)
	}
	if name.starts_with('Global.') {
		global_name := name.all_after('Global.')
		if global_name == 'Array' {
			return runtime.array_constructor_values(args)
		}
		if global_name == 'Function' {
			return runtime.function_constructor_value(args)
		}
		if global_name == 'GeneratorFunction' {
			return runtime.generator_function_constructor_value(args)
		}
		if global_name == 'Object' {
			value := if args.len > 0 { args[0] } else { undefined_value() }
			return runtime.object_constructor_value_for_realm(value, value_realm(func))
		}
		if global_name == 'setTimeout' {
			return runtime.call_global_set_timeout_values(args)
		}
		if is_runtime_coercive_global_builtin(global_name) {
			return runtime.call_runtime_coercive_global_builtin_values(global_name, args)
		}
		return call_global_builtin_values(global_name, args)
	}
	if name.starts_with('Error.') {
		return call_error_static_values(name.all_after('Error.'), args)
	}
	if name.starts_with('JSON.') {
		return runtime.call_json_static_values(name.all_after('JSON.'), args)
	}
	if name.starts_with('Iterator.') {
		return runtime.call_iterator_static_values(name.all_after('Iterator.'), args)
	}
	if name.starts_with('Math.') {
		return runtime.call_math_values(name.all_after('Math.'), args)
	}
	if name.starts_with('Number.') {
		return runtime.call_number_static_values(name.all_after('Number.'), args)
	}
	if name.starts_with('BigInt.') {
		return runtime.call_bigint_static_values(name.all_after('BigInt.'), args)
	}
	if name.starts_with('Object.') {
		method := name.all_after('Object.')
		if method == 'groupBy' {
			return runtime.object_group_by_values(args)
		}
		if method == 'hasOwn' {
			return runtime.object_has_own_static_values_runtime(args)
		}
		if method == 'getOwnPropertyDescriptor' {
			return runtime.object_get_own_property_descriptor_values_runtime(args)
		}
		if method == 'getOwnPropertyDescriptors' {
			return runtime.object_get_own_property_descriptors_values_runtime(args)
		}
		if method == 'getOwnPropertyNames' {
			return runtime.object_get_own_property_names_values_runtime(args)
		}
		if method == 'getOwnPropertySymbols' {
			return runtime.object_get_own_property_symbols_values_runtime(args)
		}
		if method == 'defineProperty' {
			outcome := runtime.object_define_property_values_runtime([]Expr{}, args, true)!
			if runtime.throwing {
				return undefined_value()
			}
			if args.len >= 3 {
				runtime.sync_global_defined_property(args[0], args[1], args[2], outcome.value)
			}
			return outcome.value
		}
		if method == 'fromEntries' {
			return runtime.object_from_entries_values(args)
		}
		return runtime.call_object_static_values(method, args)
	}
	if name.starts_with('Map.') {
		return runtime.call_map_static_values(name.all_after('Map.'), args)
	}
	if name.starts_with('Promise.') {
		return runtime.call_promise_static_values(name.all_after('Promise.'), args)
	}
	if name.starts_with('Proxy.') {
		method := name.all_after('Proxy.')
		if method == 'revocable' {
			return runtime.proxy_revocable_values(args)
		}
		return error('unsupported Proxy.${method}')
	}
	if name.starts_with('Reflect.') {
		return runtime.call_reflect_static_values(name.all_after('Reflect.'), args)
	}
	if name.starts_with('RegExp.') {
		return runtime.call_regexp_static_values(name.all_after('RegExp.'), args)
	}
	if name.starts_with('String.') {
		return runtime.call_string_static_values(name.all_after('String.'), args)
	}
	if name.starts_with('Symbol.') {
		return runtime.call_symbol_static_values(name.all_after('Symbol.'), args)
	}
	if is_temporal_duration_static_native(name) {
		return runtime.call_temporal_duration_static_values(name.all_after('${temporal_duration_name}.'),
			args)
	}
	if is_temporal_instant_static_native(name) {
		return runtime.call_temporal_instant_static_values(name.all_after('${temporal_instant_name}.'),
			args)
	}
	if is_temporal_plain_date_static_native(name) {
		return runtime.call_temporal_plain_date_static_values(name.all_after('${temporal_plain_date_name}.'),
			args)
	}
	if is_temporal_plain_time_static_native(name) {
		return runtime.call_temporal_plain_time_static_values(name.all_after('${temporal_plain_time_name}.'),
			args)
	}
	if is_temporal_plain_date_time_static_native(name) {
		return runtime.call_temporal_plain_date_time_static_values(name.all_after('${temporal_plain_date_time_name}.'),
			args)
	}
	if is_temporal_zoned_date_time_static_native(name) {
		return runtime.call_temporal_zoned_date_time_static_values(name.all_after('${temporal_zoned_date_time_name}.'),
			args)
	}
	if is_temporal_now_native(name) {
		return runtime.call_temporal_now_values(name.all_after('${temporal_now_name}.'), args)
	}
	if is_typed_array_static_native(name) {
		return runtime.call_typed_array_static_values(name, args)
	}
	return error('unsupported static native function ${name}')
}
