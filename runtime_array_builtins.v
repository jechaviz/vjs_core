module veloscript_core

fn array_constructor_values(values []Value) Value {
	if values.len == 1 && values[0].kind == .number && is_array_length(values[0].number) {
		return array_value_preserve_metadata_with_length(array_value([]), [], int(values[0].number))
	}
	return array_value(values)
}

fn (mut runtime Runtime) array_constructor_values(values []Value) !Value {
	if values.len == 1 && values[0].kind == .number {
		if is_array_length(values[0].number) {
			length := int(values[0].number)
			runtime.guard_array_items(length, 'Array constructor')!
			return runtime.array_value_with_length([], length)
		}
		return runtime.throw_js_error('RangeError', 'Invalid array length')
	}
	return runtime.array_value(values)
}

fn is_array_length(value f64) bool {
	return is_integer_number(value) && value >= 0
}

fn (mut runtime Runtime) call_array_member(target Expr, base Value, args []Expr) !Value {
	if is_typed_array_value(base)
		&& target.value in ['slice', 'subarray', 'set', 'setFromBase64', 'setFromHex', 'toBase64', 'toHex', 'toReversed', 'toSorted', 'with', 'fill', 'copyWithin', 'reverse', 'sort', 'map', 'filter', 'includes', 'indexOf', 'lastIndexOf', 'keys', 'values', 'entries'] {
		return runtime.call_typed_array_member(target, base, args)!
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
	method := object_property_lookup(base, target.value)
	if method.kind == .func {
		return runtime.call_user_function(method, args, base, false)
	}
	if method.kind == .native_func && !is_array_prototype_native(method.text)
		&& !array_member_prefers_builtin(target.value, method) {
		return runtime.call_native_function_values_with_this(method,
			runtime.eval_argument_values(args)!, base)
	}
	match target.value {
		'push' {
			receiver := array_receiver_name(target, 'push')!
			mut items := base.items.clone()
			items << runtime.eval_argument_values(args)!
			runtime.assign_name(receiver, array_value(items))
			return number_value(items.len)
		}
		'pop' {
			receiver := array_receiver_name(target, 'pop')!
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[items.len - 1] }
			if items.len > 0 {
				items.delete(items.len - 1)
			}
			runtime.assign_name(receiver, array_value(items))
			return value
		}
		'shift' {
			receiver := array_receiver_name(target, 'shift')!
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[0] }
			if items.len > 0 {
				items.delete(0)
			}
			runtime.assign_name(receiver, array_value(items))
			return value
		}
		'unshift' {
			receiver := array_receiver_name(target, 'unshift')!
			mut items := runtime.eval_argument_values(args)!
			items << base.items
			runtime.assign_name(receiver, array_value(items))
			return number_value(items.len)
		}
		'concat' {
			return runtime.array_concat_values(base, runtime.eval_argument_values(args)!)
		}
		'reverse' {
			receiver := array_receiver_name(target, 'reverse')!
			mut items := base.items.clone()
			for left := 0; left < items.len / 2; left++ {
				right := items.len - 1 - left
				tmp := items[left]
				items[left] = items[right]
				items[right] = tmp
			}
			value := array_value(items)
			runtime.assign_name(receiver, value)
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
			receiver := array_receiver_name(target, 'sort')!
			mut comparator := undefined_value()
			if args.len > 0 {
				comparator = runtime.eval_expr(args[0])!
				if comparator.kind != .undefined && comparator.kind != .func {
					return error('array sort comparator must be a function')
				}
			}
			mut items := base.items.clone()
			runtime.sort_array_items(mut items, comparator)!
			result := array_value(items)
			runtime.assign_name(receiver, result)
			return result
		}
		'toSorted' {
			mut comparator := undefined_value()
			if args.len > 0 {
				comparator = runtime.eval_expr(args[0])!
				if comparator.kind != .undefined && comparator.kind != .func {
					return error('array toSorted comparator must be a function')
				}
			}
			mut items := base.items.clone()
			runtime.sort_array_items(mut items, comparator)!
			return array_value(items)
		}
		'join' {
			sep := if args.len > 0 {
				array_join_separator(runtime.eval_expr(args[0])!)
			} else {
				','
			}
			return string_value(array_join_value(base, sep))
		}
		'toString' {
			if base.text == 'Arguments' {
				return string_value('[object Arguments]')
			}
			return string_value(array_join_value(base, ','))
		}
		'toLocaleString' {
			return string_value(runtime.array_to_locale_string(base.items)!)
		}
		'at' {
			return runtime.array_at_values(base, runtime.eval_argument_values(args)!)
		}
		'slice' {
			values := runtime.eval_argument_values(args)!
			start_number := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
			end_number := if values.len > 1 && values[1].kind != .undefined {
				runtime.to_number_value(values[1])!
			} else {
				f64(base.items.len)
			}
			from := clamp_index_number(start_number, base.items.len)
			to := clamp_index_number(end_number, base.items.len)
			if to < from {
				return array_value([])
			}
			return array_value(base.items[from..to])
		}
		'splice' {
			return runtime.array_splice(target, base, args)!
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
			callback := runtime.array_callback(args)!
			if base.items.len == 0 && args.len < 2 {
				return error('reduce of empty array with no initial value')
			}
			array_arg := array_value(base.items)
			mut index := 0
			mut acc := if args.len > 1 {
				runtime.eval_expr(args[1])!
			} else {
				index = 1
				base.items[0]
			}
			for index < base.items.len {
				acc = runtime.call_array_reduce_callback(callback, acc, base.items[index], index,
					array_arg)!
				index++
			}
			return acc
		}
		'reduceRight' {
			if base.items.len == 0 && args.len > 1 {
				_ := runtime.array_callback(args)!
				return runtime.eval_expr(args[1])!
			}
			return runtime.array_reduce_right(base, args)!
		}
		'toReversed' {
			mut items := base.items.clone()
			for left := 0; left < items.len / 2; left++ {
				right := items.len - 1 - left
				tmp := items[left]
				items[left] = items[right]
				items[right] = tmp
			}
			return array_value(items)
		}
		'toSpliced' {
			return runtime.array_to_spliced(base, args)!
		}
		'with' {
			if args.len < 2 {
				return error('array with requires index and value')
			}
			index := relative_index(int(runtime.eval_expr(args[0])!.number), base.items.len)
			if index < 0 || index >= base.items.len {
				return error('array with index out of range')
			}
			mut items := base.items.clone()
			items[index] = runtime.eval_expr(args[1])!
			return array_value(items)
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

fn array_member_prefers_builtin(name string, method Value) bool {
	return is_object_prototype_native(method.text)
		&& name in ['push', 'pop', 'shift', 'unshift', 'concat', 'reverse', 'fill', 'sort', 'toSorted', 'join', 'at', 'slice', 'splice', 'map', 'flatMap', 'filter', 'forEach', 'some', 'every', 'find', 'findIndex', 'findLast', 'findLastIndex', 'flat', 'reduce', 'reduceRight', 'toReversed', 'toSpliced', 'with', 'includes', 'indexOf', 'lastIndexOf', 'copyWithin', 'keys', 'values', 'entries']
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
