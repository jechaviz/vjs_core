module veloscript_core

fn array_constructor_values(values []Value) Value {
	if values.len == 1 && values[0].kind == .number && is_array_length(values[0].number) {
		return array_value_preserve_metadata_with_length_number(array_value([]), [],
			values[0].number)
	}
	return array_value(values)
}

fn (mut runtime Runtime) array_constructor_values(values []Value) !Value {
	if values.len == 1 && values[0].kind == .number {
		if is_array_length(values[0].number) {
			return array_value_preserve_metadata_with_length_number(runtime.array_value([]), [],
				values[0].number)
		}
		return runtime.throw_js_error('RangeError', 'Invalid array length')
	}
	return runtime.array_value(values)
}

fn is_array_length(value f64) bool {
	return is_integer_number(value) && value >= 0 && value <= js_max_array_length
}

fn (mut runtime Runtime) call_array_member(target Expr, base Value, args []Expr) !Value {
	if is_typed_array_value(base) && typed_array_direct_array_member_name(target.value) {
		return runtime.call_typed_array_member(target, base, args)!
	}
	if base.text == 'Arguments' {
		method := runtime.object_get_property_value(base, target.value)!
		if runtime.throwing {
			return undefined_value()
		}
		if is_callable(method) {
			return runtime.call_callable_value(method, runtime.eval_argument_values(args)!, base)
		}
		return runtime.throw_type_error('${target.value} is not callable')
	}
	if stored_own_property_exists(base, target.value) {
		method := runtime.object_get_property_value(base, target.value)!
		if method.kind == .func {
			return runtime.call_user_function(method, args, base, false)
		}
		if method.kind == .native_func {
			return runtime.call_native_function_values_with_this(method,
				runtime.eval_argument_values(args)!, base)
		}
	}
	if array_member_needs_lookup(base, target.value) {
		method := object_property_lookup(base, target.value)
		if method.kind == .func {
			return runtime.call_user_function(method, args, base, false)
		}
		if method.kind == .native_func && !is_array_prototype_native(method.text)
			&& !array_member_prefers_builtin(target.value, method) {
			return runtime.call_native_function_values_with_this(method,
				runtime.eval_argument_values(args)!, base)
		}
	}
	match target.value {
		'push' {
			receiver := array_receiver_name(target, 'push')!
			value := runtime.array_push_values_with_ref(base, runtime.eval_argument_values(args)!,
				receiver)!
			if runtime.last_call_this_updated {
				runtime.assign_name(receiver, runtime.last_call_this_value)
			}
			return value
		}
		'pop' {
			receiver := array_receiver_name(target, 'pop')!
			value := runtime.array_pop_values_with_ref(base, receiver)!
			if runtime.last_call_this_updated {
				runtime.assign_name(receiver, runtime.last_call_this_value)
			}
			return value
		}
		'shift' {
			receiver := array_receiver_name(target, 'shift')!
			value := runtime.array_shift_values(base)!
			if runtime.last_call_this_updated {
				runtime.assign_name(receiver, runtime.last_call_this_value)
			}
			return value
		}
		'unshift' {
			receiver := array_receiver_name(target, 'unshift')!
			value := runtime.array_unshift_values(base, runtime.eval_argument_values(args)!)!
			if runtime.last_call_this_updated {
				runtime.assign_name(receiver, runtime.last_call_this_value)
			}
			return value
		}
		'concat' {
			return runtime.array_concat_values(base, runtime.eval_argument_values(args)!)
		}
		'reverse' {
			receiver := array_receiver_name(target, 'reverse') or { '' }
			value := runtime.array_reverse_values(base)!
			if receiver != '' && runtime.last_call_this_updated {
				runtime.assign_name(receiver, runtime.last_call_this_value)
			}
			return value
		}
		'fill' {
			result := runtime.array_fill_values(base, runtime.eval_argument_values(args)!)!
			if target.args.len > 0 && target.args[0].kind == .identifier {
				runtime.assign_name(target.args[0].value, result)
			}
			return result
		}
		'sort' {
			receiver := array_receiver_name(target, 'sort') or { '' }
			value := runtime.array_sort_values_with_ref(base, runtime.eval_argument_values(args)!,
				receiver)!
			if receiver != '' && runtime.last_call_this_updated {
				runtime.assign_name(receiver, runtime.last_call_this_value)
			}
			return value
		}
		'toSorted' {
			return runtime.array_to_sorted_values(base, runtime.eval_argument_values(args)!)
		}
		'join' {
			return runtime.array_join_values(base, runtime.eval_argument_values(args)!)
		}
		'toString' {
			return runtime.array_to_string_values(base)
		}
		'toLocaleString' {
			return runtime.array_to_locale_string_values(base)
		}
		'at' {
			return runtime.array_at_values(base, runtime.eval_argument_values(args)!)
		}
		'slice' {
			values := runtime.eval_argument_values(args)!
			return runtime.array_slice_values(base, values)
		}
		'splice' {
			receiver := array_receiver_name(target, 'splice')!
			value := runtime.array_splice_values(base, runtime.eval_argument_values(args)!)!
			if runtime.last_call_this_updated {
				runtime.assign_name(receiver, runtime.last_call_this_value)
			}
			return value
		}
		'map' {
			return runtime.array_map(base, args)!
		}
		'flatMap' {
			return runtime.array_flat_map(base, args)!
		}
		'filter' {
			return runtime.array_filter(base, args)!
		}
		'forEach' {
			return runtime.array_for_each(base, args)!
		}
		'some' {
			return runtime.array_some(base, args)!
		}
		'every' {
			return runtime.array_every(base, args)!
		}
		'find' {
			return runtime.array_find(base, args)!
		}
		'findIndex' {
			return runtime.array_find_index(base, args)!
		}
		'findLast' {
			return runtime.array_find_last(base, args)!
		}
		'findLastIndex' {
			return runtime.array_find_last_index(base, args)!
		}
		'flat' {
			return runtime.array_flat(base, args)!
		}
		'reduce' {
			return runtime.array_reduce_values(base, runtime.eval_argument_values(args)!)
		}
		'reduceRight' {
			return runtime.array_reduce_right_values(base, runtime.eval_argument_values(args)!)
		}
		'toReversed' {
			return runtime.array_to_reversed_values(base)
		}
		'toSpliced' {
			return runtime.array_to_spliced_values(base, runtime.eval_argument_values(args)!)
		}
		'with' {
			return runtime.array_with_values(base, runtime.eval_argument_values(args)!)
		}
		'includes' {
			return runtime.array_includes(base, args)!
		}
		'indexOf' {
			return runtime.array_index_of(base, args)!
		}
		'lastIndexOf' {
			return runtime.array_last_index_of(base, args)!
		}
		'copyWithin' {
			return runtime.array_copy_within(target, base, args)!
		}
		'keys' {
			source_ref := array_iterator_source_ref(target)
			return runtime.iterator_object_from_items_with_ref_and_kind(base.items, source_ref,
				'key')
		}
		'values' {
			source_ref := array_iterator_source_ref(target)
			return runtime.iterator_object_from_items_with_ref_and_kind(base.items, source_ref, '')
		}
		'entries' {
			source_ref := array_iterator_source_ref(target)
			return runtime.iterator_object_from_items_with_ref_and_kind(base.items, source_ref,
				'entry')
		}
		else {
			if is_object_prototype_builtin(target.value) {
				return runtime.call_object_prototype_member(target.value, base, args)
			}
			return error('unsupported Array.prototype.${target.value}')
		}
	}
}

fn typed_array_direct_array_member_name(name string) bool {
	return match name {
		'at', 'copyWithin', 'entries', 'every', 'fill', 'filter', 'find', 'findIndex', 'findLast',
		'findLastIndex', 'forEach', 'includes', 'indexOf', 'join', 'keys', 'lastIndexOf', 'map',
		'reduce', 'reduceRight', 'reverse', 'set', 'setFromBase64', 'setFromHex', 'slice', 'some',
		'sort', 'subarray', 'toBase64', 'toHex', 'toLocaleString', 'toReversed', 'toSorted',
		'values', 'with' {
			true
		}
		else {
			false
		}
	}
}

fn array_member_prefers_builtin(name string, method Value) bool {
	return is_object_prototype_native(method.text) && array_direct_builtin_member_name(name)
}

fn array_member_needs_lookup(base Value, name string) bool {
	if !array_direct_builtin_member_name(name) {
		return true
	}
	if name in base.proto_fields || name in base.proto_hidden
		|| accessor_get_key(name) in base.proto_hidden {
		return true
	}
	prototype := array_stored_prototype(base) or { return false }
	return !array_prototype_reference_is_live_default(prototype)
}

fn array_direct_builtin_member_name(name string) bool {
	return match name {
		'at', 'concat', 'copyWithin', 'entries', 'every', 'fill', 'filter', 'find', 'findIndex',
		'findLast', 'findLastIndex', 'flat', 'flatMap', 'forEach', 'includes', 'indexOf', 'join',
		'keys', 'lastIndexOf', 'map', 'pop', 'push', 'reduce', 'reduceRight', 'reverse', 'shift',
		'slice', 'some', 'sort', 'splice', 'toReversed', 'toSorted', 'toSpliced', 'unshift',
		'values', 'with' {
			true
		}
		else {
			false
		}
	}
}

fn array_iterator_source_ref(target Expr) string {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		return target.args[0].value
	}
	return ''
}

struct ArrayConcatAccumulator {
mut:
	items  []Value
	fields map[string]Value
	length f64
}

fn array_concat_spreads(value Value) bool {
	spreadable := object_property_lookup(value, property_key(symbol_is_concat_spreadable_value()))
	if spreadable.kind != .undefined {
		return spreadable.truthy()
	}
	source := array_species_source(value)
	return source.kind == .array && !is_typed_array_value(source)
}
