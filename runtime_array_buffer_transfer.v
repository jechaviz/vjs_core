module veloscript_core

import math

const max_host_index_integer = 2147483647.0

fn (mut runtime Runtime) array_buffer_transfer(target Expr, base Value, args []Expr) !Value {
	new_length := runtime.array_buffer_transfer_length(base, args)!
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.array_buffer_is_detached(base) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	if array_buffer_immutable(base) {
		return runtime.throw_type_error('ArrayBuffer is immutable')
	}
	current := runtime.current_array_buffer_value(base)
	resizable := target.value == 'transfer' && array_buffer_resizable(current)
	max_length := if resizable { array_buffer_max_length(current) } else { new_length }
	if new_length > max_length {
		return runtime.throw_js_error('RangeError', 'ArrayBuffer transfer length out of range')
	}
	mut bytes := []Value{cap: new_length}
	limit := if new_length < current.items.len { new_length } else { current.items.len }
	bytes << current.items[..limit]
	for _ in limit .. new_length {
		bytes << number_value(0)
	}
	runtime.assign_array_buffer_receiver(target, array_buffer_detached_value())
	mut result := array_buffer_value_with_capacity(bytes, max_length, resizable)
	if target.value == 'transferToImmutable' {
		result = array_buffer_value_with_immutable(result)
	}
	return runtime.array_buffer_value_with_identity(result)
}

fn (mut runtime Runtime) array_buffer_transfer_length(base Value, args []Expr) !int {
	if args.len == 0 {
		return runtime.current_array_buffer_value(base).items.len
	}
	value := runtime.eval_expr(args[0])!
	if value.kind == .undefined {
		return runtime.current_array_buffer_value(base).items.len
	}
	return runtime.to_index_value(value, 'ArrayBuffer transfer length')!
}

fn (mut runtime Runtime) to_index_value(value Value, label string) !int {
	primitive := runtime.to_primitive_value(value, 'number')!
	if runtime.throwing {
		return 0
	}
	if primitive.kind == .symbol {
		runtime.throw_type_error('Cannot convert a Symbol value to a number')
		return 0
	}
	if primitive.kind == .bigint {
		runtime.throw_type_error('Cannot convert a BigInt value to a number')
		return 0
	}
	number := to_number(primitive)
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		runtime.throw_js_error('RangeError', '${label} out of range')
		return 0
	}
	integer := math.trunc(number)
	if integer == 0 {
		return 0
	}
	if integer < 0 || integer > js_max_safe_integer || integer > max_host_index_integer {
		runtime.throw_js_error('RangeError', '${label} out of range')
		return 0
	}
	return int(integer)
}

fn (mut runtime Runtime) array_buffer_resize(target Expr, base Value, args []Expr) !Value {
	if array_buffer_immutable(base) {
		return runtime.throw_type_error('ArrayBuffer is immutable')
	}
	new_length := if args.len > 0 {
		runtime.to_index_value(runtime.eval_expr(args[0])!, 'ArrayBuffer resize length')!
	} else {
		0
	}
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.array_buffer_is_detached(base) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	if !array_buffer_resizable(base) {
		return runtime.throw_type_error('ArrayBuffer is not resizable')
	}
	max_length := array_buffer_max_length(base)
	if new_length < 0 || new_length > max_length {
		return runtime.throw_js_error('RangeError', 'ArrayBuffer resize length out of range')
	}
	current := runtime.current_array_buffer_value(base)
	mut bytes := []Value{cap: new_length}
	limit := if new_length < current.items.len { new_length } else { current.items.len }
	bytes << current.items[..limit]
	for _ in limit .. new_length {
		bytes << number_value(0)
	}
	resized := array_buffer_value_preserve_metadata_pruned(current, bytes)
	runtime.assign_array_buffer_receiver(target, runtime.array_buffer_value_preserve_identity(current,
		resized))
	return undefined_value()
}

fn array_buffer_value_preserve_metadata_pruned(base Value, bytes []Value) Value {
	mut hidden := base.hidden.clone()
	for key, _ in base.hidden {
		if typed_array_buffer_materialized_key_outside_length(key, bytes.len) {
			hidden.delete(key)
		}
	}
	return Value{
		kind:         base.kind
		text:         base.text
		fields:       base.fields.clone()
		hidden:       hidden
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		items:        bytes.clone()
	}
}

fn typed_array_buffer_materialized_key_outside_length(key string, length int) bool {
	if !key.starts_with(typed_array_buffer_materialized_prefix) {
		return false
	}
	byte_index := key.all_after_last(':').int()
	return byte_index >= length
}

fn array_buffer_resizable(base Value) bool {
	return array_buffer_metadata_bool(base, array_buffer_resizable_key, 'resizable')
}

fn array_buffer_max_length(base Value) int {
	value := array_buffer_metadata_number(base, array_buffer_max_byte_length_key, 'maxByteLength')
	if value.kind == .number {
		return int(value.number)
	}
	return base.items.len
}

fn array_buffer_immutable(base Value) bool {
	return array_buffer_metadata_bool(base, array_buffer_immutable_key, 'immutable')
}

fn array_buffer_value_with_immutable(value Value) Value {
	mut hidden := value.hidden.clone()
	hidden[array_buffer_immutable_key] = bool_value(true)
	return value_with_own_properties(value, value.fields, hidden)
}

fn (mut runtime Runtime) assign_array_buffer_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}
