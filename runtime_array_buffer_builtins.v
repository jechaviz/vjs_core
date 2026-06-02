module veloscript_core

const array_buffer_max_byte_length_key = '__veloscript_array_buffer_max_byte_length__'
const array_buffer_resizable_key = '__veloscript_array_buffer_resizable__'
const array_buffer_detached_key = '__veloscript_array_buffer_detached__'
const array_buffer_immutable_key = '__veloscript_array_buffer_immutable__'

fn (mut runtime Runtime) new_array_buffer_like(name string, args []Expr) !Value {
	return match name {
		'ArrayBuffer' { runtime.array_buffer_constructor_values(runtime.eval_argument_values(args)!) }
		'SharedArrayBuffer' { runtime.shared_array_buffer_constructor_values(runtime.eval_argument_values(args)!) }
		'DataView' { runtime.data_view_constructor_values(runtime.eval_argument_values(args)!) }
		else { error('unsupported binary constructor ${name}') }
	}
}

fn (mut runtime Runtime) new_array_buffer_like_values(native_name string, values []Value) !Value {
	name := array_buffer_native_constructor_name(native_name)
	return match name {
		'ArrayBuffer' { runtime.array_buffer_constructor_values(values) }
		'SharedArrayBuffer' { runtime.shared_array_buffer_constructor_values(values) }
		'DataView' { runtime.data_view_constructor_values(values) }
		else { error('unsupported binary constructor ${name}') }
	}
}

fn array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	if length < 0 {
		return error('ArrayBuffer length must be non-negative')
	}
	return array_buffer_constructor_value_with_length(values, length)
}

fn array_buffer_constructor_value_with_length(values []Value, length int) !Value {
	resizable := array_buffer_options_resizable(values)
	max_length := array_buffer_max_byte_length(values, length)!
	mut bytes := []Value{cap: length}
	for _ in 0 .. length {
		bytes << number_value(0)
	}
	return array_buffer_value_with_capacity(bytes, max_length, resizable)
}

fn (mut runtime Runtime) array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 {
		runtime.to_index_value(values[0], 'ArrayBuffer length')!
	} else {
		0
	}
	if runtime.throwing {
		return undefined_value()
	}
	if length > 0 {
		runtime.guard_array_items(length, 'ArrayBuffer constructor') or {
			return runtime.throw_js_error('RangeError', 'ArrayBuffer allocation failed')
		}
	}
	return runtime.array_buffer_value_with_identity(runtime.array_buffer_constructor_value_with_length(values,
		length)!)
}

fn (mut runtime Runtime) array_buffer_constructor_value_with_length(values []Value, length int) !Value {
	option := runtime.array_buffer_max_byte_length_option(values, length)!
	if runtime.throwing {
		return undefined_value()
	}
	mut bytes := []Value{cap: length}
	for _ in 0 .. length {
		bytes << number_value(0)
	}
	return array_buffer_value_with_capacity(bytes, option.max_length, option.resizable)
}

fn array_buffer_options_resizable(values []Value) bool {
	return values.len >= 2 && values[1].kind == .object && has_property(values[1], 'maxByteLength')
}

fn array_buffer_max_byte_length(values []Value, length int) !int {
	if values.len < 2 || values[1].kind == .undefined {
		return length
	}
	options := values[1]
	if options.kind != .object || !has_property(options, 'maxByteLength') {
		return length
	}
	max_length := int(to_number(object_property_lookup(options, 'maxByteLength')))
	if max_length < length {
		return error('ArrayBuffer maxByteLength below byteLength')
	}
	return max_length
}

struct ArrayBufferMaxByteLengthOption {
	max_length int
	resizable  bool
}

fn (mut runtime Runtime) array_buffer_max_byte_length_option(values []Value, length int) !ArrayBufferMaxByteLengthOption {
	if values.len < 2 || values[1].kind == .undefined {
		return ArrayBufferMaxByteLengthOption{
			max_length: length
		}
	}
	options := values[1]
	if options.kind != .object || !has_property(options, 'maxByteLength') {
		return ArrayBufferMaxByteLengthOption{
			max_length: length
		}
	}
	max_value := runtime.object_get_property_value(options, 'maxByteLength')!
	if max_value.kind == .undefined {
		return ArrayBufferMaxByteLengthOption{
			max_length: length
		}
	}
	max_length := runtime.to_index_value(max_value, 'ArrayBuffer maxByteLength')!
	if runtime.throwing {
		return ArrayBufferMaxByteLengthOption{}
	}
	if max_length < length {
		runtime.throw_js_error('RangeError', 'ArrayBuffer maxByteLength below byteLength')
		return ArrayBufferMaxByteLengthOption{}
	}
	return ArrayBufferMaxByteLengthOption{
		max_length: max_length
		resizable:  true
	}
}

fn (mut runtime Runtime) array_buffer_options_max_below_length(values []Value) !bool {
	if values.len < 2 || values[1].kind != .object || !has_property(values[1], 'maxByteLength') {
		return false
	}
	length_value := if values.len > 0 { values[0] } else { undefined_value() }
	length := runtime.to_index_value(length_value, 'ArrayBuffer length')!
	if runtime.throwing {
		return false
	}
	max_value := object_property_lookup(values[1], 'maxByteLength')
	if max_value.kind == .undefined {
		return false
	}
	max_length := runtime.to_index_value(max_value, 'ArrayBuffer maxByteLength')!
	if runtime.throwing {
		return false
	}
	return max_length < length
}

fn array_buffer_value(bytes []Value) Value {
	return array_buffer_value_with_capacity(bytes, bytes.len, false)
}

fn array_buffer_value_with_capacity(bytes []Value, max_byte_length int, resizable bool) Value {
	return array_buffer_value_with_state(bytes, max_byte_length, resizable, false)
}

fn array_buffer_value_with_state(bytes []Value, max_byte_length int, resizable bool, detached bool) Value {
	prototype := builtin_array_buffer_prototype_object()
	return Value{
		kind:         .object
		text:         'ArrayBuffer'
		hidden:       {
			array_buffer_max_byte_length_key: number_value(max_byte_length)
			array_buffer_resizable_key:       bool_value(resizable)
			array_buffer_detached_key:        bool_value(detached)
		}
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        bytes.clone()
	}
}

fn array_buffer_value_preserve_metadata(base Value, bytes []Value) Value {
	return Value{
		kind:         base.kind
		text:         base.text
		fields:       base.fields.clone()
		hidden:       base.hidden.clone()
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		items:        bytes.clone()
	}
}

fn array_buffer_detached_value() Value {
	return array_buffer_value_with_state([], 0, false, true)
}

fn array_buffer_detached(base Value) bool {
	return array_buffer_metadata_bool(base, array_buffer_detached_key, 'detached')
}

fn array_buffer_metadata_bool(base Value, internal_key string, legacy_key string) bool {
	if marker := base.hidden[internal_key] {
		return marker.truthy()
	}
	return object_property_lookup(base, legacy_key).truthy()
}

fn array_buffer_metadata_number(base Value, internal_key string, legacy_key string) Value {
	if marker := base.hidden[internal_key] {
		return marker
	}
	return object_property_lookup(base, legacy_key)
}

fn is_array_buffer_value(value Value) bool {
	return value.kind == .object
		&& (value.text == 'ArrayBuffer' || value.text == 'SharedArrayBuffer')
}

fn is_shared_array_buffer_value(value Value) bool {
	return value.kind == .object && value.text == 'SharedArrayBuffer'
}

fn call_array_buffer_static_values(name string, values []Value) !Value {
	if name == 'isView' {
		value := first_array_buffer_arg(values)
		is_view := is_data_view_value(value)
			|| (value.kind == .array && is_typed_array_constructor(value.text))
		return bool_value(is_view)
	}
	return error('unsupported ArrayBuffer.${name}')
}

fn first_array_buffer_arg(values []Value) Value {
	if values.len > 0 {
		return values[0]
	}
	return undefined_value()
}

fn (mut runtime Runtime) call_array_buffer_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if !is_array_buffer_value(receiver) {
		return runtime.throw_type_error('ArrayBuffer.prototype.${name} receiver is not an ArrayBuffer')
	}
	if is_shared_array_buffer_value(receiver) {
		return runtime.throw_type_error('ArrayBuffer.prototype.${name} receiver is a SharedArrayBuffer')
	}
	return match name {
		'get.byteLength' {
			if runtime.array_buffer_is_detached(receiver) {
				number_value(0)
			} else {
				number_value(receiver.items.len)
			}
		}
		'get.detached' {
			bool_value(runtime.array_buffer_is_detached(receiver))
		}
		'get.immutable' {
			bool_value(array_buffer_immutable(receiver))
		}
		'get.maxByteLength' {
			if runtime.array_buffer_is_detached(receiver) {
				number_value(0)
			} else {
				array_buffer_metadata_number(receiver, array_buffer_max_byte_length_key,
					'maxByteLength')
			}
		}
		'get.resizable' {
			bool_value(array_buffer_resizable(receiver))
		}
		'slice' {
			runtime.array_buffer_slice_values(receiver, values)!
		}
		'sliceToImmutable' {
			runtime.array_buffer_slice_to_immutable_values(receiver, values)!
		}
		else {
			error('unsupported ArrayBuffer.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) call_array_buffer_member(target Expr, base Value, args []Expr) !Value {
	if is_shared_array_buffer_value(base) {
		return match target.value {
			'grow' {
				values := runtime.eval_argument_values(args)!
				result := runtime.shared_array_buffer_grow_values(base, values)!
				if runtime.last_call_this_updated && target.args[0].kind == .identifier {
					runtime.assign_name(target.args[0].value, runtime.last_call_this_value)
				}
				result
			}
			'slice' {
				runtime.array_buffer_slice_values(base, runtime.eval_argument_values(args)!)!
			}
			else {
				error('unsupported SharedArrayBuffer.prototype.${target.value}')
			}
		}
	}
	return match target.value {
		'slice' {
			runtime.array_buffer_slice_values(base, runtime.eval_argument_values(args)!)!
		}
		'sliceToImmutable' {
			runtime.array_buffer_slice_to_immutable_values(base,
				runtime.eval_argument_values(args)!)!
		}
		'transfer', 'transferToFixedLength', 'transferToImmutable' {
			runtime.array_buffer_transfer(target, base, args)!
		}
		'resize' {
			runtime.array_buffer_resize(target, base, args)!
		}
		else {
			error('unsupported ArrayBuffer.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) array_buffer_slice_values(receiver Value, values []Value) !Value {
	if !is_array_buffer_value(receiver) {
		return runtime.throw_type_error('ArrayBuffer.prototype.slice receiver is not an ArrayBuffer')
	}
	if runtime.array_buffer_is_detached(receiver) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	length := receiver.items.len
	start := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	end := if values.len > 1 && values[1].kind != .undefined {
		runtime.to_number_value(values[1])!
	} else {
		f64(length)
	}
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.array_buffer_is_detached(receiver) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	from := clamp_index_number(start, length)
	to := clamp_index_number(end, length)
	if to < from {
		return runtime.array_buffer_value_with_identity(array_buffer_default_slice_value(receiver,
			[]))
	}
	current := runtime.current_array_buffer_value(receiver)
	if current.items.len < to {
		return runtime.throw_js_error('RangeError', 'ArrayBuffer shrank below slice end')
	}
	items := current.items[from..to]
	species := runtime.array_buffer_slice_species_constructor(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	if reflect_same_constructor(species, array_buffer_default_slice_constructor(receiver)) {
		return runtime.array_buffer_value_with_identity(array_buffer_default_slice_value(receiver,
			items))
	}
	result := runtime.reflect_construct_target(species, [number_value(items.len)], species)!
	if runtime.throwing {
		return undefined_value()
	}
	if !is_array_buffer_value(result) {
		return runtime.throw_type_error('ArrayBuffer species constructor did not return an ArrayBuffer')
	}
	if same_array_buffer_identity(result, receiver) {
		return runtime.throw_type_error('ArrayBuffer species constructor returned receiver')
	}
	if array_buffer_immutable(result) {
		return runtime.throw_type_error('ArrayBuffer species constructor returned immutable ArrayBuffer')
	}
	if result.items.len < items.len {
		return runtime.throw_type_error('ArrayBuffer species constructor returned too small ArrayBuffer')
	}
	mut result_items := result.items.clone()
	for index, item in items {
		result_items[index] = item
	}
	return runtime.array_buffer_value_with_identity(array_buffer_value_preserve_metadata(result,
		result_items))
}

fn (mut runtime Runtime) array_buffer_slice_species_constructor(receiver Value) !Value {
	constructor := object_property_lookup(receiver, 'constructor')
	if constructor.kind == .undefined {
		return array_buffer_default_slice_constructor(receiver)
	}
	if constructor.kind !in [.object, .func, .native_func] {
		return runtime.throw_type_error('ArrayBuffer constructor property is not an object')
	}
	species_key := property_key(symbol_species_value())
	live_constructor := runtime.live_array_buffer_species_constructor(constructor)
	mut species := runtime.object_get_property_value(live_constructor, species_key)!
	if species.kind == .undefined {
		if referenced := runtime.referenced_member_value(receiver, 'constructor') {
			species = runtime.object_get_property_value(referenced, species_key)!
		}
	}
	if species.kind == .undefined || species.kind == .null {
		return array_buffer_default_slice_constructor(receiver)
	}
	if !runtime.reflect_is_constructor_value(species) {
		return runtime.throw_type_error('ArrayBuffer species constructor is not a constructor')
	}
	return species
}

fn (runtime Runtime) live_array_buffer_species_constructor(constructor Value) Value {
	if constructor.kind != .native_func || !constructor.text.starts_with('Global.') {
		return constructor
	}
	name := array_buffer_native_constructor_name(constructor.text)
	if name !in ['ArrayBuffer', 'SharedArrayBuffer'] {
		return constructor
	}
	live := runtime.lookup(name) or { return constructor }
	if live.kind == .native_func && live.text == constructor.text {
		return live
	}
	return constructor
}

fn array_buffer_default_slice_constructor(receiver Value) Value {
	if is_shared_array_buffer_value(receiver) {
		return global_native_function('SharedArrayBuffer')
	}
	return global_native_function('ArrayBuffer')
}

fn array_buffer_default_slice_value(receiver Value, items []Value) Value {
	if is_shared_array_buffer_value(receiver) {
		return shared_array_buffer_value(items)
	}
	return array_buffer_value(items)
}

fn (mut runtime Runtime) array_buffer_slice_to_immutable_values(receiver Value, values []Value) !Value {
	if !is_array_buffer_value(receiver) {
		return runtime.throw_type_error('ArrayBuffer.prototype.sliceToImmutable receiver is not an ArrayBuffer')
	}
	if runtime.array_buffer_is_detached(receiver) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	length := receiver.items.len
	start := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	end := if values.len > 1 && values[1].kind != .undefined {
		runtime.to_number_value(values[1])!
	} else {
		f64(length)
	}
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.array_buffer_is_detached(receiver) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	from := clamp_index_number(start, length)
	to := clamp_index_number(end, length)
	current := runtime.current_array_buffer_value(receiver)
	if current.items.len < to {
		return runtime.throw_js_error('RangeError', 'ArrayBuffer shrank below sliceToImmutable end')
	}
	items := if to < from { []Value{} } else { current.items[from..to] }
	return value_with_fields(runtime.array_buffer_value_with_identity(array_buffer_value(items)), {
		'immutable': bool_value(true)
	})
}
