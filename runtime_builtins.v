module veloscript_core

import math

fn (mut runtime Runtime) call_object_static(name string, args []Expr) !Value {
	match name {
		'assign' {
			return runtime.object_assign(args)
		}
		'keys' {
			if args.len == 0 {
				return error('Object.keys requires an argument')
			}
			base := runtime.eval_expr(args[0])!
			if base.kind == .proxy {
				return runtime.proxy_object_keys(base)!
			}
			return runtime.object_keys(base)!
		}
		'values' {
			if args.len == 0 {
				return error('Object.values requires an argument')
			}
			return object_values(runtime.eval_expr(args[0])!)!
		}
		'entries' {
			if args.len == 0 {
				return error('Object.entries requires an argument')
			}
			return object_entries(runtime.eval_expr(args[0])!)!
		}
		'groupBy' {
			return runtime.object_group_by(args)
		}
		'fromEntries' {
			return runtime.object_from_entries_values(runtime.eval_argument_values(args)!)
		}
		'is', 'isFrozen', 'isSealed', 'isExtensible' {
			return call_object_static_values(name, runtime.eval_argument_values(args)!)
		}
		'getOwnPropertyDescriptors' {
			return runtime.object_get_own_property_descriptors_values_runtime(runtime.eval_argument_values(args)!)
		}
		'getOwnPropertySymbols' {
			return runtime.object_get_own_property_symbols(args)
		}
		'freeze' {
			return runtime.object_freeze(args)
		}
		'seal' {
			return runtime.object_seal(args)
		}
		'preventExtensions' {
			return runtime.object_prevent_extensions(args)
		}
		'hasOwn' {
			return runtime.object_has_own_static(args)
		}
		'getOwnPropertyDescriptor' {
			return runtime.object_get_own_property_descriptor(args)
		}
		'getOwnPropertyNames' {
			return runtime.object_get_own_property_names(args)
		}
		'defineProperty' {
			return runtime.object_define_property(args)
		}
		'defineProperties' {
			return runtime.object_define_properties(args)
		}
		'create' {
			return runtime.object_create(args)
		}
		'getPrototypeOf' {
			return runtime.object_get_prototype_of(args)
		}
		'setPrototypeOf' {
			return runtime.object_set_prototype_of(args)
		}
		else {
			return error('unsupported Object.${name}')
		}
	}
}

fn call_object_static_values(name string, values []Value) !Value {
	return match name {
		'assign' { object_assign_values(values) }
		'keys' { object_keys(first_object_static_arg(values, 'Object.keys')!) }
		'values' { object_values(first_object_static_arg(values, 'Object.values')!) }
		'entries' { object_entries(first_object_static_arg(values, 'Object.entries')!) }
		'is' { object_is_values(values) }
		'hasOwn' { object_has_own_static_values(values) }
		'freeze' { object_freeze_values(values) }
		'seal' { object_seal_values(values) }
		'preventExtensions' { object_prevent_extensions_values(values) }
		'isFrozen' { object_is_frozen_values(values) }
		'isSealed' { object_is_sealed_values(values) }
		'isExtensible' { object_is_extensible_values(values) }
		'getOwnPropertyDescriptor' { object_get_own_property_descriptor_values(values) }
		'getOwnPropertyDescriptors' { object_get_own_property_descriptors_values(values) }
		'getOwnPropertyNames' { object_get_own_property_names_values(values) }
		'getOwnPropertySymbols' { object_get_own_property_symbols_values(values) }
		'defineProperty' { object_define_property_values(values) }
		'defineProperties' { object_define_properties_values(values) }
		'create' { object_create_values(values) }
		'getPrototypeOf' { object_get_prototype_of_values(values) }
		'setPrototypeOf' { object_set_prototype_of_values(values) }
		else { error('unsupported Object.${name}') }
	}
}

fn (mut runtime Runtime) object_assign(args []Expr) !Value {
	target := object_assign_values(runtime.eval_argument_values(args)!)!
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, target)
	}
	return target
}

fn (mut runtime Runtime) call_object_member(name string, base Value, args []Expr) !Value {
	return runtime.call_object_prototype_member(name, base, args)
}

fn (mut runtime Runtime) object_keys(base Value) !Value {
	keys := runtime.object_key_names(base)!
	mut items := []Value{cap: keys.len}
	for key in keys {
		items << string_value(key)
	}

	return runtime.array_value(items)
}

fn object_keys(base Value) !Value {
	mut runtime := Runtime{}
	return runtime.object_keys(base)
}

fn (runtime Runtime) object_key_names(base Value) ![]string {
	if is_typed_array_value(base) {
		return runtime.typed_array_key_names(base)
	}
	return object_key_names(base)
}

fn object_values(base Value) !Value {
	keys := object_key_names(base)!
	mut items := []Value{cap: keys.len}
	for key in keys {
		items << object_property_value(base, key)
	}
	return array_value(items)
}

fn object_entries(base Value) !Value {
	keys := object_key_names(base)!
	mut items := []Value{cap: keys.len}
	for key in keys {
		items << array_value([string_value(key), object_property_value(base, key)])
	}
	return array_value(items)
}

fn object_is_values(values []Value) Value {
	left := if values.len > 0 { values[0] } else { undefined_value() }
	right := if values.len > 1 { values[1] } else { undefined_value() }
	return bool_value(same_value(left, right))
}

fn object_key_names(base Value) ![]string {
	match base.kind {
		.object, .promise {
			return ordered_property_keys(base,
				sorted_property_keys(string_property_keys(base.fields)))
		}
		.func, .native_func {
			return ordered_property_keys(base,
				sorted_property_keys(string_property_keys(base.fields)))
		}
		.regexp {
			return ordered_property_keys(base,
				sorted_property_keys(string_property_keys(base.fields)))
		}
		.array {
			mut keys := []string{cap: base.items.len + base.fields.len}
			for index in 0 .. base.items.len {
				keys << index.str()
			}
			mut key_index := property_key_index_for(keys)
			for key in sorted_property_keys(string_property_keys(base.fields)) {
				append_unique_property_key(mut keys, key, mut key_index)
			}
			for key in sorted_property_keys(array_hidden_enumerable_property_keys(base)) {
				append_unique_property_key(mut keys, key, mut key_index)
			}
			return keys
		}
		.proxy {
			return object_key_names(proxy_target(base))!
		}
		.str {
			mut keys := []string{cap: base.text.len}
			for index in 0 .. base.text.len {
				keys << index.str()
			}
			return keys
		}
		.set, .map {
			return []
		}
		.number, .bigint, .boolean, .symbol {
			return []
		}
		else {
			return error('Object target is not object coercible')
		}
	}
}

fn array_hidden_enumerable_property_keys(base Value) []string {
	mut keys := []string{cap: base.hidden.len}
	mut index := property_key_index_for(keys)
	for key, _ in base.hidden {
		if is_internal_storage_key(key) {
			continue
		}
		if is_accessor_storage_key(key) {
			visible := accessor_visible_key(key)
			if !is_symbol_property_key(visible)
				&& property_descriptor_enumerable(base, visible, false) {
				append_unique_property_key(mut keys, visible, mut index)
			}
			continue
		}
		if !is_symbol_property_key(key) && property_descriptor_enumerable(base, key, false) {
			keys << key
		}
	}
	return keys
}

fn ordered_property_keys(base Value, fallback []string) []string {
	order_keys := property_order_keys(base.hidden)
	if order_keys.len == 0 {
		return fallback
	}
	mut ordered := []string{cap: fallback.len}
	fallback_index := property_key_index_for(fallback)
	mut ordered_index := property_key_index_for(ordered)
	for key in fallback {
		if is_array_index_property_key(key) {
			append_unique_property_key(mut ordered, key, mut ordered_index)
		}
	}
	for key in order_keys {
		if property_key_seen(fallback, fallback_index, key) && !is_array_index_property_key(key) {
			append_unique_property_key(mut ordered, key, mut ordered_index)
		}
	}
	for key in fallback {
		append_unique_property_key(mut ordered, key, mut ordered_index)
	}
	return ordered
}

fn string_property_keys(fields map[string]Value) []string {
	mut keys := []string{cap: fields.len}
	for key, _ in fields {
		if !is_symbol_property_key(key) {
			keys << key
		}
	}
	return keys
}

fn sorted_property_keys(keys []string) []string {
	mut indexes := []i64{cap: keys.len}
	mut names := []string{cap: keys.len}
	for key in keys {
		if is_array_index_property_key(key) {
			indexes << key.i64()
		} else {
			names << key
		}
	}
	indexes.sort()
	names.sort()
	mut ordered := []string{cap: keys.len}
	for index in indexes {
		ordered << index.str()
	}
	ordered << names
	return ordered
}

fn is_array_index_property_key(key string) bool {
	if key == '' || (key.len > 1 && key[0] == `0`) {
		return false
	}
	for ch in key {
		if ch < `0` || ch > `9` {
			return false
		}
	}
	index := key.i64()
	return index >= 0 && index < 4294967295 && index.str() == key
}

fn object_property_value(base Value, key string) Value {
	match base.kind {
		.object {
			if key in base.fields {
				return base.fields[key]
			}
			if key in base.hidden {
				return base.hidden[key]
			}
			return undefined_value()
		}
		.func, .native_func {
			if key in base.fields {
				return base.fields[key]
			}
			if key in base.hidden {
				return base.hidden[key]
			}
			return undefined_value()
		}
		.array {
			if key == 'length' {
				return number_value(array_logical_length_number(base))
			}
			if key in base.fields {
				return base.fields[key]
			}
			if key in base.hidden {
				return base.hidden[key]
			}
			if is_array_index_property_key(key) {
				index := key.int()
				return array_index_value(base, index)
			}
			return undefined_value()
		}
		.regexp {
			if key == 'lastIndex' {
				return regexp_last_index_value(base)
			}
			if key in base.fields {
				return base.fields[key]
			}
			if key in base.hidden {
				return base.hidden[key]
			}
			return undefined_value()
		}
		.proxy {
			return object_property_value(proxy_target(base), key)
		}
		.str {
			index := key.int()
			if index >= 0 && index < base.text.len {
				return string_value(base.text[index].ascii_str())
			}
		}
		else {}
	}

	return undefined_value()
}

fn (mut runtime Runtime) iteration_values(base Value, mode string) ![]Value {
	if mode == 'in' {
		items := runtime.object_keys(base)!.items
		runtime.guard_array_items(items.len, 'for-in key materialization')!
		return items
	}
	if mode == 'of' {
		return runtime.iterable_items_value(base)
	}
	return error('unsupported iteration mode ${mode}')
}

fn (mut runtime Runtime) iterable_items_value(base Value) ![]Value {
	if base.kind in [.object, .func, .native_func, .boolean, .number, .bigint, .str, .symbol] {
		iterator_method := runtime.object_get_property_value(base,
			property_key(symbol_iterator_value()))!
		if runtime.throwing {
			return []
		}
		if is_callable(iterator_method) {
			iterator :=
				runtime.call_callable_value_preserving_this_update(iterator_method, [], base)!
			if runtime.throwing {
				return []
			}
			if !iterator_concat_is_object(iterator) {
				runtime.throw_type_error('iterator is not an object')
				return []
			}
			return runtime.iterator_object_items(iterator)
		}
		if iterator_method.kind != .undefined {
			runtime.throw_type_error('iterator method is not callable')
			return []
		}
	}
	if base.kind == .array || base.kind == .str
		|| ((base.kind == .set || base.kind == .map) && base.text != 'WeakSet'
		&& base.text != 'WeakMap') {
		items := if base.kind == .str { base.text.len } else { base.items.len }
		runtime.guard_array_items(items, 'iterator materialization')!
	}
	return iterable_items(base)
}

fn iterable_items(base Value) ![]Value {
	match base.kind {
		.array {
			return base.items.clone()
		}
		.set, .map {
			if base.text == 'WeakSet' || base.text == 'WeakMap' {
				return error('value is not iterable')
			}
			return base.items.clone()
		}
		.str {
			mut items := []Value{cap: base.text.len}
			for index in 0 .. base.text.len {
				items << string_value(base.text[index].ascii_str())
			}
			return items
		}
		else {
			return error('value is not iterable')
		}
	}
}

fn has_own_property(base Value, key string) bool {
	match base.kind {
		.object {
			if key in base.fields {
				return true
			}
			if global_object_lazy_builtin_property_exists(base, key) {
				return true
			}
			if lazy_static_object_has_own_property(base, key) {
				return true
			}
			if temporal_object_is_lazy(base) && temporal_object_has_property(key) {
				return true
			}
			if lazy_reference_object_has_property(base, key) {
				return true
			}
			if array_buffer_reference_has_own_property(base, key) {
				return true
			}
			if accessor_get_key(key) in base.hidden {
				return true
			}
			if accessor_set_key(key) in base.hidden {
				return true
			}
			return key in base.hidden
		}
		.func, .native_func {
			if key in base.fields {
				return true
			}
			if lazy_visible_own_property_key(base, key) {
				return true
			}
			if lazy_constructor_static_has_property(base, key) {
				return true
			}
			if user_function_virtual_prototype_key(base, key) {
				return true
			}
			if function_lazy_metadata_key(base, key) {
				return true
			}
			if accessor_get_key(key) in base.hidden {
				return true
			}
			if accessor_set_key(key) in base.hidden {
				return true
			}
			return key in base.hidden
		}
		.array {
			if key == 'length' || array_index_exists(base, key) {
				return true
			}
			if accessor_get_key(key) in base.hidden {
				return true
			}
			if accessor_set_key(key) in base.hidden {
				return true
			}
			if key in base.fields {
				return true
			}
			if array_prototype_reference_has_own_property(base, key) {
				return true
			}
			return key in base.hidden
		}
		.regexp {
			return key == 'lastIndex' || stored_own_property_exists(base, key)
		}
		.date {
			return stored_own_property_exists(base, key)
		}
		.proxy {
			return has_property(proxy_target(base), key)
		}
		.str {
			return key == 'length' || string_index_exists(base, key)
		}
		else {
			return false
		}
	}
}

fn array_index_exists(base Value, key string) bool {
	if key in base.fields {
		return true
	}
	index := key.i64()
	if index.str() != key || index > i64(max_host_index_integer) {
		return false
	}
	return array_index_is_materialized(base, int(index))
}

fn string_index_exists(base Value, key string) bool {
	index := key.int()
	return index.str() == key && index >= 0 && index < base.text.len
}

fn clamp_index(value int, length int) int {
	if value < 0 {
		adjusted := length + value
		if adjusted < 0 {
			return 0
		}
		return adjusted
	}
	if value > length {
		return length
	}
	return value
}

fn clamp_index_number(value f64, length int) int {
	if is_nan_number(value) {
		return 0
	}
	if value == math.inf(1) {
		return length
	}
	if value == math.inf(-1) {
		return 0
	}
	truncated := math.trunc(value)
	if truncated >= f64(length) {
		return length
	}
	if truncated <= f64(-length) {
		return 0
	}
	return clamp_index(int(truncated), length)
}
