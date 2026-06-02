module veloscript_core

const typed_array_prototype_prefix = 'TypedArray.prototype.'
const typed_array_to_string_tag_getter_native = 'TypedArray.prototype.get.Symbol.toStringTag'

fn typed_array_intrinsic_constructor_hidden(prototype Value) map[string]Value {
	mut hidden :=
		function_with_metadata(global_native_function('TypedArray'), 'TypedArray', 0).hidden.clone()
	hidden['from'] = static_native_function('TypedArray', 'from')
	hidden['of'] = static_native_function('TypedArray', 'of')
	hidden['prototype'] = prototype
	return hidden
}

fn typed_array_intrinsic_constructor_reference() Value {
	return global_native_function('TypedArray').with_hidden_static_methods(typed_array_intrinsic_constructor_hidden(builtin_typed_array_intrinsic_prototype_reference()))
}

fn builtin_typed_array_intrinsic_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'TypedArray.prototype', 'TypedArray.prototype')
}

fn typed_array_intrinsic_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'TypedArray.prototype' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:TypedArray.prototype'
}

fn builtin_typed_array_intrinsic_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	iterator := typed_array_prototype_method('values', 0)
	mut hidden := {
		'constructor':                         typed_array_intrinsic_constructor_reference()
		'at':                                  typed_array_prototype_method('at', 1)
		accessor_get_key('buffer'):            typed_array_prototype_getter('buffer')
		accessor_get_key('byteLength'):        typed_array_prototype_getter('byteLength')
		accessor_get_key('byteOffset'):        typed_array_prototype_getter('byteOffset')
		'copyWithin':                          typed_array_prototype_method('copyWithin', 2)
		'entries':                             typed_array_prototype_method('entries', 0)
		'every':                               typed_array_prototype_method('every', 1)
		'fill':                                typed_array_prototype_method('fill', 1)
		'filter':                              typed_array_prototype_method('filter', 1)
		'find':                                typed_array_prototype_method('find', 1)
		'findIndex':                           typed_array_prototype_method('findIndex', 1)
		'findLast':                            typed_array_prototype_method('findLast', 1)
		'findLastIndex':                       typed_array_prototype_method('findLastIndex', 1)
		'forEach':                             typed_array_prototype_method('forEach', 1)
		'includes':                            typed_array_prototype_method('includes', 1)
		'indexOf':                             typed_array_prototype_method('indexOf', 1)
		'join':                                typed_array_prototype_method('join', 1)
		'keys':                                typed_array_prototype_method('keys', 0)
		'lastIndexOf':                         typed_array_prototype_method('lastIndexOf', 1)
		'map':                                 typed_array_prototype_method('map', 1)
		'reduce':                              typed_array_prototype_method('reduce', 1)
		'reduceRight':                         typed_array_prototype_method('reduceRight', 1)
		'reverse':                             typed_array_prototype_method('reverse', 0)
		'set':                                 typed_array_prototype_method('set', 1)
		'slice':                               typed_array_prototype_method('slice', 2)
		'some':                                typed_array_prototype_method('some', 1)
		'sort':                                typed_array_prototype_method('sort', 1)
		'subarray':                            typed_array_prototype_method('subarray', 2)
		'toLocaleString':                      typed_array_prototype_method('toLocaleString', 0)
		'toReversed':                          typed_array_prototype_method('toReversed', 0)
		'toSorted':                            typed_array_prototype_method('toSorted', 1)
		'values':                              iterator
		'with':                                typed_array_prototype_method('with', 2)
		property_key(symbol_iterator_value()): iterator
	}
	hidden[accessor_get_key(tag_key)] = typed_array_to_string_tag_getter()
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'TypedArray.prototype', 'TypedArray.prototype')
}

fn typed_array_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('${typed_array_prototype_prefix}${name}', 0),
		name, length)
}

fn typed_array_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${typed_array_prototype_prefix}get.${name}',
		0), 'get ${name}', 0)
}

fn typed_array_to_string_tag_getter() Value {
	return function_with_metadata(native_function_value(typed_array_to_string_tag_getter_native, 0),
		'get [Symbol.toStringTag]', 0)
}

fn typed_array_intrinsic_prototype_reference_property_value(key string) Value {
	if key == 'constructor' {
		return typed_array_intrinsic_constructor_reference()
	}
	if key in ['buffer', 'byteLength', 'byteOffset'] {
		return typed_array_prototype_getter(key)
	}
	if key == accessor_get_key(property_key(symbol_to_string_tag_value())) {
		return typed_array_to_string_tag_getter()
	}
	if key == property_key(symbol_iterator_value()) {
		return typed_array_prototype_method('values', 0)
	}
	return typed_array_prototype_member_value(key)
}

fn typed_array_intrinsic_prototype_reference_has_property(key string) bool {
	if key in ['constructor', 'buffer', 'byteLength', 'byteOffset',
		property_key(symbol_to_string_tag_value()), property_key(symbol_iterator_value())] {
		return true
	}
	if _ := typed_array_prototype_method_length(key) {
		return true
	}
	return false
}

fn typed_array_intrinsic_prototype_reference_property_names() []string {
	return [
		'constructor',
		'buffer',
		'byteLength',
		'byteOffset',
		'at',
		'copyWithin',
		'entries',
		'every',
		'fill',
		'filter',
		'find',
		'findIndex',
		'findLast',
		'findLastIndex',
		'forEach',
		'includes',
		'indexOf',
		'join',
		'keys',
		'lastIndexOf',
		'map',
		'reduce',
		'reduceRight',
		'reverse',
		'set',
		'slice',
		'some',
		'sort',
		'subarray',
		'toLocaleString',
		'toReversed',
		'toSorted',
		'values',
		'with',
	]
}

fn typed_array_prototype_member_value(name string) Value {
	if length := typed_array_prototype_method_length(name) {
		return typed_array_prototype_method(name, length)
	}
	return undefined_value()
}

fn typed_array_prototype_method_length(name string) ?int {
	return match name {
		'at' { 1 }
		'copyWithin' { 2 }
		'entries' { 0 }
		'every' { 1 }
		'fill' { 1 }
		'filter' { 1 }
		'find' { 1 }
		'findIndex' { 1 }
		'findLast' { 1 }
		'findLastIndex' { 1 }
		'forEach' { 1 }
		'includes' { 1 }
		'indexOf' { 1 }
		'join' { 1 }
		'keys' { 0 }
		'lastIndexOf' { 1 }
		'map' { 1 }
		'reduce' { 1 }
		'reduceRight' { 1 }
		'reverse' { 0 }
		'set' { 1 }
		'slice' { 2 }
		'some' { 1 }
		'sort' { 1 }
		'subarray' { 2 }
		'toLocaleString' { 0 }
		'toReversed' { 0 }
		'toSorted' { 1 }
		'values' { 0 }
		'with' { 2 }
		else { none }
	}
}

fn is_typed_array_prototype_native(name string) bool {
	return name.starts_with(typed_array_prototype_prefix)
}

fn typed_array_prototype_native_name(name string) string {
	return name.all_after(typed_array_prototype_prefix)
}

fn (mut runtime Runtime) call_typed_array_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if name == 'get.Symbol.toStringTag' {
		return typed_array_to_string_tag_value(receiver)
	}
	if !is_typed_array_value(receiver) {
		return runtime.throw_type_error('TypedArray.prototype.${name} receiver is not a TypedArray')
	}
	return match name {
		'at' { runtime.typed_array_at_values(receiver, values)! }
		'get.buffer' { runtime.typed_array_buffer_receiver_value(receiver) }
		'get.byteLength' { runtime.typed_array_byte_length_value(receiver) }
		'get.byteOffset' { runtime.typed_array_byte_offset_getter_value(receiver) }
		'copyWithin' { runtime.typed_array_copy_within_values(receiver, values)! }
		'entries' { runtime.typed_array_entries(receiver)! }
		'every' { runtime.typed_array_every_values(receiver, values)! }
		'fill' { runtime.typed_array_fill_values(receiver, values)! }
		'filter' { runtime.typed_array_filter_values(receiver, values)! }
		'find' { runtime.typed_array_find_values(receiver, values)! }
		'findIndex' { runtime.typed_array_find_index_values(receiver, values)! }
		'findLast' { runtime.typed_array_find_last_values(receiver, values)! }
		'findLastIndex' { runtime.typed_array_find_last_index_values(receiver, values)! }
		'forEach' { runtime.typed_array_for_each_values(receiver, values)! }
		'includes' { runtime.typed_array_includes_values(receiver, values)! }
		'indexOf' { runtime.typed_array_index_of_values(receiver, values)! }
		'join' { runtime.typed_array_join_values(receiver, values)! }
		'keys' { runtime.typed_array_keys(receiver)! }
		'lastIndexOf' { runtime.typed_array_last_index_of_values(receiver, values)! }
		'map' { runtime.typed_array_map_values(receiver, values)! }
		'reduce' { runtime.typed_array_reduce_values(receiver, values)! }
		'reduceRight' { runtime.typed_array_reduce_right_values(receiver, values)! }
		'reverse' { runtime.typed_array_reverse_values(receiver)! }
		'set' { runtime.typed_array_set_values(receiver, values)! }
		'slice' { runtime.typed_array_slice_values(receiver, values)! }
		'some' { runtime.typed_array_some_values(receiver, values)! }
		'sort' { runtime.typed_array_sort_values(receiver, values)! }
		'subarray' { runtime.typed_array_subarray_values(receiver, values)! }
		'toLocaleString' { runtime.typed_array_to_locale_string_values(receiver)! }
		'toReversed' { runtime.typed_array_to_reversed_values(receiver)! }
		'toSorted' { runtime.typed_array_to_sorted_values(receiver, values)! }
		'values' { runtime.typed_array_values(receiver)! }
		'with' { runtime.typed_array_with_values(receiver, values)! }
		else { error('unsupported TypedArray.prototype.${name}') }
	}
}

fn typed_array_to_string_tag_value(receiver Value) Value {
	if !is_typed_array_value(receiver) {
		return undefined_value()
	}
	return string_value(receiver.text)
}
