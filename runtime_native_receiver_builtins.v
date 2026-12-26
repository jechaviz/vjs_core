module vjs_core

fn (mut runtime Runtime) call_native_function_values_with_this(func Value, args []Value, this_arg Value) !Value {
	if is_host_fetch_response_native(func.text) {
		return runtime.call_host_fetch_response_native(func, this_arg)
	}
	if is_observer_native(func.text) {
		return runtime.call_observer_native(func.text, this_arg, args)
	}
	if is_event_native(func.text) {
		return undefined_value()
	}
	if is_browser_api_native(func.text) {
		return call_browser_api_native(func.text, args)
	}
	if is_text_codec_native(func.text) {
		return runtime.call_text_codec_native(func.text, args)!
	}
	if is_url_native(func.text) {
		return runtime.call_url_native(func.text, this_arg, args)!
	}
	if is_function_prototype_native(func.text) {
		name := func.text.all_after('Function.prototype.')
		return match name {
			'call' { runtime.function_call_values(this_arg, args) }
			'apply' { runtime.function_apply_values(this_arg, args) }
			'bind' { runtime.function_bind_values(this_arg, args) }
			'toString' { runtime.function_to_string_value(this_arg) }
			else { runtime.call_function_member_values(name, this_arg, args) }
		}
	}
	if is_array_prototype_native(func.text) {
		return runtime.call_array_prototype_native_values(func.text.all_after('Array.prototype.'),
			this_arg, args)
	}
	if func.text == array_species_getter_native {
		return this_arg
	}
	if func.text == typed_array_species_getter_native {
		return this_arg
	}
	if func.text == promise_species_getter_native {
		return this_arg
	}
	if func.text == regexp_species_getter_native {
		return this_arg
	}
	if func.text == collection_species_getter_native {
		return this_arg
	}
	if func.text.starts_with('Array.') {
		return runtime.call_array_static_values_with_this(func.text.all_after('Array.'), args,
			this_arg)
	}
	if is_promise_prototype_native(func.text) {
		return runtime.call_promise_prototype_native_values(func.text.all_after('Promise.prototype.'),
			this_arg, args)
	}
	if func.text.starts_with('Promise.') {
		return runtime.call_promise_static_values_with_this(func.text.all_after('Promise.'), args,
			this_arg)
	}
	if is_typed_array_static_native(func.text) {
		return runtime.call_typed_array_static_values_with_this(func.text, args, this_arg)
	}
	if is_object_prototype_native(func.text) {
		return runtime.call_object_prototype_native_values(func.text.all_after('Object.prototype.'),
			this_arg, args)
	}
	if is_error_prototype_native(func.text) {
		return runtime.call_error_prototype_native_values(func,
			func.text.all_after('Error.prototype.'), this_arg, args)
	}
	if is_disposable_stack_prototype_native(func.text) {
		return runtime.call_disposable_stack_prototype_native_values(func, this_arg, args)
	}
	if is_date_prototype_native(func.text) {
		return runtime.call_date_prototype_native_values(func.text.all_after('Date.prototype.'),
			this_arg, args)
	}
	if is_string_prototype_native(func.text) {
		return runtime.call_string_prototype_native_values(func.text.all_after('String.prototype.'),
			this_arg, args)
	}
	if is_number_prototype_native(func.text) {
		return runtime.call_number_prototype_native_values(func.text.all_after('Number.prototype.'),
			this_arg, args)
	}
	if is_boolean_prototype_native(func.text) {
		return runtime.call_boolean_prototype_native_values(func.text.all_after('Boolean.prototype.'),
			this_arg, args)
	}
	if is_bigint_prototype_native(func.text) {
		return runtime.call_bigint_prototype_native_values(func.text.all_after('BigInt.prototype.'),
			this_arg, args)
	}
	if is_symbol_prototype_native(func.text) {
		return runtime.call_symbol_prototype_native_values(func.text.all_after('Symbol.prototype.'),
			this_arg)
	}
	if is_array_buffer_prototype_native(func.text) {
		return runtime.call_array_buffer_prototype_native_values(array_buffer_prototype_native_name(func.text),
			this_arg, args)
	}
	if is_shared_array_buffer_prototype_native(func.text) {
		return runtime.call_shared_array_buffer_prototype_native_values(shared_array_buffer_prototype_native_name(func.text),
			this_arg, args)
	}
	if is_data_view_prototype_native(func.text) {
		return runtime.call_data_view_prototype_native_values(data_view_prototype_native_name(func.text),
			this_arg, args)
	}
	if is_typed_array_prototype_native(func.text) {
		return runtime.call_typed_array_prototype_native_values(typed_array_prototype_native_name(func.text),
			this_arg, args)
	}
	if is_collection_prototype_native(func.text) {
		return runtime.call_collection_prototype_native_values(func.text, this_arg, args)
	}
	if is_weak_ref_prototype_native(func.text) {
		return runtime.call_weak_ref_prototype_native_values(func.text, this_arg, args)
	}
	if is_temporal_duration_prototype_native(func.text) {
		return runtime.call_temporal_duration_prototype_native_values(func, this_arg, args)
	}
	if is_temporal_plain_date_prototype_native(func.text) {
		return runtime.call_temporal_plain_date_prototype_native_values(func, this_arg, args)
	}
	if is_temporal_instant_prototype_native(func.text) {
		return runtime.call_temporal_instant_prototype_native_values(func, this_arg, args)
	}
	if is_temporal_plain_time_prototype_native(func.text) {
		return runtime.call_temporal_plain_time_prototype_native_values(func, this_arg, args)
	}
	if is_temporal_calendar_carrier_prototype_native(func.text) {
		return runtime.call_temporal_calendar_carrier_prototype_native_values(func, this_arg, args)
	}
	if is_temporal_zoned_date_time_prototype_native(func.text) {
		return runtime.call_temporal_zoned_date_time_prototype_native_values(func, this_arg, args)
	}
	if is_temporal_global_getter_native(func.text) {
		return runtime.call_temporal_global_getter(func.text, this_arg)
	}
	if is_regexp_prototype_native(func.text) {
		name := func.text.all_after('RegExp.prototype.')
		if this_arg.kind != .regexp {
			return runtime.throw_type_error('RegExp.prototype.${name} receiver is not RegExp')
		}
		if regexp_is_subclass(this_arg) {
			return runtime.throw_type_error('RegExp.prototype.${name} receiver is subclass')
		}
		if !regexp_native_realm_matches(func, this_arg) {
			return runtime.throw_type_error('RegExp.prototype.${name} receiver realm mismatch')
		}
		return runtime.call_regexp_prototype_native_values(name, this_arg, args)
	}
	if is_regexp_annex_b_accessor_native(func.text) {
		return runtime.call_regexp_annex_b_accessor(func, this_arg, args)
	}
	if func.text == iterator_next_native {
		return runtime.call_iterator_next_with_receiver(func, this_arg)
	}
	if func.text == iterator_return_native {
		return runtime.call_iterator_return_with_receiver(func, this_arg)
	}
	if func.text == iterator_identity_native {
		return this_arg
	}
	if func.text == async_iterator_identity_native {
		return this_arg
	}
	if func.text == async_iterator_async_dispose_native {
		return runtime.call_async_iterator_async_dispose_with_receiver(this_arg)
	}
	if func.text == 'OtherRealm.eval' {
		if args.len == 0 || args[0].kind != .str {
			return if args.len == 0 { undefined_value() } else { args[0] }
		}
		return runtime.other_realm_eval_source_text(args[0].text, this_arg)
	}
	if func.text == generator_iterator_native || func.text == async_generator_iterator_native {
		return this_arg
	}
	if func.text in [generator_next_native, generator_return_native, generator_throw_native] {
		return runtime.call_generator_native_with_receiver(func, this_arg, args)
	}
	if func.text in [async_generator_next_native, async_generator_return_native,
		async_generator_throw_native] {
		return runtime.call_async_generator_native_with_receiver(func, this_arg, args)
	}
	if is_generator_native_function(func) {
		return runtime.call_generator_native_function_values(func, args)
	}
	if func.text == iterator_dispose_native {
		return runtime.call_iterator_dispose_with_receiver(this_arg)
	}
	if func.text == iterator_constructor_getter_native {
		return runtime.call_iterator_constructor_getter()
	}
	if func.text == iterator_constructor_setter_native {
		return runtime.call_iterator_constructor_setter(this_arg, args)
	}
	if func.text == iterator_to_string_tag_getter_native {
		return call_iterator_to_string_tag_getter()
	}
	if func.text == iterator_to_string_tag_setter_native {
		return runtime.call_iterator_to_string_tag_setter(this_arg, args)
	}
	if func.text == iterator_to_array_native {
		return runtime.call_iterator_to_array_with_receiver(this_arg)
	}
	if func.text == iterator_map_native {
		return runtime.call_iterator_map_with_receiver(this_arg, args)
	}
	if func.text == iterator_filter_native {
		return runtime.call_iterator_filter_with_receiver(this_arg, args)
	}
	if func.text == iterator_take_native {
		return runtime.call_iterator_take_with_receiver(this_arg, args)
	}
	if func.text == iterator_drop_native {
		return runtime.call_iterator_drop_with_receiver(this_arg, args)
	}
	if func.text == iterator_flat_map_native {
		return runtime.call_iterator_flat_map_with_receiver(this_arg, args)
	}
	if func.text == iterator_some_native {
		return runtime.call_iterator_some_with_receiver(this_arg, args)
	}
	if func.text == iterator_every_native {
		return runtime.call_iterator_every_with_receiver(this_arg, args)
	}
	if func.text == iterator_find_native {
		return runtime.call_iterator_find_with_receiver(this_arg, args)
	}
	if func.text == iterator_reduce_native {
		return runtime.call_iterator_reduce_with_receiver(this_arg, args)
	}
	if func.text == iterator_for_each_native {
		return runtime.call_iterator_for_each_with_receiver(this_arg, args)
	}
	if func.text == array_buffer_species_getter_native {
		return this_arg
	}
	if is_abstract_module_source_native(func.text) {
		return runtime.call_abstract_module_source_native(func.text, this_arg)
	}
	return runtime.call_native_function_values(func, args)
}
