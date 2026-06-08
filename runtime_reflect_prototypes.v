module veloscript_core

fn (mut runtime Runtime) reflect_new_target_prototype(new_target Value, constructor_name string) !Value {
	prototype := runtime.object_get_property_value(new_target, 'prototype')!
	if runtime.throwing {
		return prototype
	}
	if is_object_like_prototype(prototype) {
		return prototype
	}
	if new_target.kind == .proxy && runtime.proxy_is_revoked(new_target) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	return default_realm_prototype(value_realm(new_target), constructor_name)
}

fn default_realm_prototype(realm string, constructor_name string) Value {
	if constructor_name == 'Object' && realm == other_realm_name {
		return other_realm_object_prototype_object()
	}
	if constructor_name == 'Object' {
		return builtin_object_prototype_object()
	}
	if constructor_name == 'Function' && realm == other_realm_name {
		return other_realm_function_prototype_object_with_global(undefined_value())
	}
	if constructor_name == 'Function' {
		return builtin_function_prototype_object()
	}
	if constructor_name == 'GeneratorFunction' && realm == other_realm_name {
		return other_realm_generator_function_prototype_object()
	}
	if constructor_name == 'GeneratorFunction' {
		return builtin_generator_function_prototype_object()
	}
	if constructor_name == 'Boolean' && realm == other_realm_name {
		return other_realm_boolean_prototype_object()
	}
	if constructor_name == 'Boolean' {
		return builtin_boolean_prototype_object()
	}
	if constructor_name == 'Number' && realm == other_realm_name {
		return other_realm_number_prototype_object()
	}
	if constructor_name == 'Number' {
		return builtin_number_prototype_object()
	}
	if constructor_name == 'String' && realm == other_realm_name {
		return other_realm_string_prototype_object()
	}
	if constructor_name == 'String' {
		return builtin_string_prototype_object()
	}
	if constructor_name == 'BigInt' && realm == other_realm_name {
		return other_realm_bigint_prototype_object()
	}
	if constructor_name == 'BigInt' {
		return builtin_bigint_prototype_object()
	}
	if constructor_name == 'Date' && realm == other_realm_name {
		return other_realm_date_prototype_object()
	}
	if constructor_name == 'Date' {
		return builtin_date_prototype_object()
	}
	if constructor_name == 'ArrayBuffer' && realm == other_realm_name {
		return other_realm_array_buffer_prototype_object()
	}
	if constructor_name == 'ArrayBuffer' {
		return builtin_array_buffer_prototype_object()
	}
	if constructor_name == 'SharedArrayBuffer' && realm == other_realm_name {
		return other_realm_shared_array_buffer_prototype_object()
	}
	if constructor_name == 'SharedArrayBuffer' {
		return builtin_shared_array_buffer_prototype_object()
	}
	if constructor_name == 'DataView' && realm == other_realm_name {
		return other_realm_data_view_prototype_object()
	}
	if constructor_name == 'DataView' {
		return builtin_data_view_prototype_object()
	}
	if is_error_constructor(constructor_name) && realm == other_realm_name {
		return other_realm_error_prototype_object(constructor_name)
	}
	if is_error_constructor(constructor_name) {
		return error_prototype_value(constructor_name)
	}
	if constructor_name == 'AggregateError' && realm == other_realm_name {
		return other_realm_aggregate_error_prototype_object()
	}
	if constructor_name == 'AggregateError' {
		return aggregate_error_prototype_object()
	}
	if constructor_name == 'SuppressedError' && realm == other_realm_name {
		return other_realm_suppressed_error_prototype_object()
	}
	if constructor_name == 'SuppressedError' {
		return suppressed_error_prototype_object()
	}
	if is_disposable_stack_constructor(constructor_name) && realm == other_realm_name {
		return other_realm_disposable_stack_prototype_object(constructor_name)
	}
	if is_disposable_stack_constructor(constructor_name) {
		return builtin_disposable_stack_prototype_object(constructor_name)
	}
	if is_weak_ref_constructor(constructor_name) && realm == other_realm_name {
		return other_realm_weak_ref_prototype_object(constructor_name)
	}
	if constructor_name == 'WeakRef' {
		return builtin_weak_ref_prototype_object()
	}
	if constructor_name == 'FinalizationRegistry' {
		return builtin_finalization_registry_prototype_object()
	}
	if is_collection_constructor(constructor_name) && realm == other_realm_name {
		return other_realm_collection_prototype_object(constructor_name)
	}
	if is_collection_constructor(constructor_name) {
		return collection_constructor_prototype_reference(constructor_name)
	}
	if constructor_name == 'Iterator' && realm == other_realm_name {
		return other_realm_iterator_prototype_object()
	}
	if constructor_name == 'Iterator' {
		return builtin_iterator_prototype_reference()
	}
	if constructor_name == 'AsyncGeneratorFunction' && realm == other_realm_name {
		return other_realm_async_generator_function_prototype_object()
	}
	if constructor_name == 'AsyncGeneratorFunction' {
		return builtin_async_generator_function_prototype_object()
	}
	if constructor_name == 'AsyncFunction' && realm == other_realm_name {
		return other_realm_async_function_prototype_object()
	}
	if constructor_name == 'AsyncFunction' {
		return builtin_async_function_prototype_object()
	}
	if constructor_name == temporal_duration_name {
		return builtin_temporal_duration_prototype_object()
	}
	if constructor_name == temporal_plain_date_name {
		return builtin_temporal_plain_date_prototype_object()
	}
	if constructor_name == temporal_plain_date_time_name {
		return builtin_temporal_plain_date_time_prototype_object()
	}
	if constructor_name == temporal_plain_month_day_name {
		return builtin_temporal_plain_month_day_prototype_object()
	}
	if constructor_name == temporal_plain_year_month_name {
		return builtin_temporal_plain_year_month_prototype_object()
	}
	if constructor_name == temporal_zoned_date_time_name {
		return builtin_temporal_zoned_date_time_prototype_object()
	}
	if is_typed_array_constructor(constructor_name) && realm == other_realm_name {
		return other_realm_typed_array_prototype_object(constructor_name)
	}
	if is_typed_array_constructor(constructor_name) {
		return builtin_typed_array_prototype_object(constructor_name)
	}
	return object_value({})
}
