module veloscript_core

const array_buffer_species_getter_native = 'ArrayBuffer.Symbol.species.get'
const array_buffer_prototype_prefix = 'ArrayBuffer.prototype.'
const data_view_prototype_prefix = 'DataView.prototype.'

fn is_array_buffer_constructor(name string) bool {
	return name == 'ArrayBuffer' || name == 'SharedArrayBuffer' || name == 'DataView'
}

fn is_array_buffer_native(name string) bool {
	return is_array_buffer_native_constructor_name(array_buffer_native_constructor_name(name))
}

fn array_buffer_native_constructor_name(name string) string {
	if name.starts_with('Global.') {
		return name.all_after('Global.')
	}
	if name.starts_with('OtherRealm.') {
		return name.all_after('OtherRealm.')
	}
	return ''
}

fn builtin_array_buffer_constructor() Value {
	return global_native_function('ArrayBuffer')
}

fn builtin_shared_array_buffer_constructor() Value {
	return global_native_function('SharedArrayBuffer')
}

fn array_buffer_constructor_static_property_value(value Value, key string) Value {
	name := array_buffer_native_constructor_name(value.text)
	if key == 'prototype' {
		return match name {
			'ArrayBuffer' { builtin_array_buffer_prototype_reference() }
			'SharedArrayBuffer' { builtin_shared_array_buffer_prototype_reference() }
			'DataView' { builtin_data_view_prototype_reference() }
			else { undefined_value() }
		}
	}
	if name == 'ArrayBuffer' && key == 'isView' {
		return static_native_function('ArrayBuffer', 'isView')
	}
	return undefined_value()
}

fn array_buffer_constructor_static_has_property(value Value, key string) bool {
	name := array_buffer_native_constructor_name(value.text)
	return key == 'prototype' || (name == 'ArrayBuffer' && key == 'isView')
}

fn array_buffer_constructor_static_property_names(value Value) []string {
	name := array_buffer_native_constructor_name(value.text)
	if name == 'ArrayBuffer' {
		return ['isView', 'prototype']
	}
	if name == 'SharedArrayBuffer' || name == 'DataView' {
		return ['prototype']
	}
	return []
}

fn builtin_array_buffer_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor':                     global_native_function('ArrayBuffer')
		'resize':                          array_buffer_prototype_method('resize', 1)
		'slice':                           array_buffer_prototype_method('slice', 2)
		'sliceToImmutable':                array_buffer_prototype_method('sliceToImmutable', 2)
		'transfer':                        array_buffer_prototype_method('transfer', 0)
		'transferToImmutable':             array_buffer_prototype_method('transferToImmutable', 0)
		'transferToFixedLength':           array_buffer_prototype_method('transferToFixedLength', 0)
		accessor_get_key('byteLength'):    array_buffer_prototype_getter('byteLength')
		accessor_get_key('detached'):      array_buffer_prototype_getter('detached')
		accessor_get_key('immutable'):     array_buffer_prototype_getter('immutable')
		accessor_get_key('maxByteLength'): array_buffer_prototype_getter('maxByteLength')
		accessor_get_key('resizable'):     array_buffer_prototype_getter('resizable')
	}
	hidden[tag_key] = string_value('ArrayBuffer')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_identity({}, hidden, 'ArrayBuffer.prototype',
		'ArrayBuffer.prototype')
}

fn builtin_array_buffer_prototype_reference() Value {
	return array_buffer_prototype_reference_literal('ArrayBuffer.prototype',
		'object:ArrayBuffer.prototype')
}

fn builtin_shared_array_buffer_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor':                     global_native_function('SharedArrayBuffer')
		'grow':                            shared_array_buffer_prototype_method('grow', 1)
		'slice':                           shared_array_buffer_prototype_method('slice', 2)
		accessor_get_key('byteLength'):    shared_array_buffer_prototype_getter('byteLength')
		accessor_get_key('growable'):      shared_array_buffer_prototype_getter('growable')
		accessor_get_key('maxByteLength'): shared_array_buffer_prototype_getter('maxByteLength')
	}
	hidden[tag_key] = string_value('SharedArrayBuffer')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_identity({}, hidden, 'SharedArrayBuffer.prototype',
		'SharedArrayBuffer.prototype')
}

fn builtin_shared_array_buffer_prototype_reference() Value {
	return array_buffer_prototype_reference_literal('SharedArrayBuffer.prototype',
		'object:SharedArrayBuffer.prototype')
}

fn array_buffer_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'ArrayBuffer.prototype' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:ArrayBuffer.prototype'
}

fn shared_array_buffer_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'SharedArrayBuffer.prototype' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:SharedArrayBuffer.prototype'
}

fn array_buffer_reference_has_own_property(value Value, key string) bool {
	if lazy_own_property_deleted(value, key) {
		return false
	}
	return array_buffer_prototype_reference_has_property(value, key)
		|| shared_array_buffer_prototype_reference_has_property(value, key)
		|| data_view_prototype_reference_has_property(value, key)
}

fn array_buffer_prototype_method_names() []string {
	return ['resize', 'slice', 'sliceToImmutable', 'transfer', 'transferToImmutable',
		'transferToFixedLength']
}

fn is_array_buffer_prototype_method_name(name string) bool {
	return match name {
		'resize', 'slice', 'sliceToImmutable', 'transfer', 'transferToImmutable',
		'transferToFixedLength' {
			true
		}
		else {
			false
		}
	}
}

fn array_buffer_prototype_accessor_names() []string {
	return ['byteLength', 'detached', 'immutable', 'maxByteLength', 'resizable']
}

fn is_array_buffer_prototype_accessor_name(name string) bool {
	return match name {
		'byteLength', 'detached', 'immutable', 'maxByteLength', 'resizable' { true }
		else { false }
	}
}

fn is_array_buffer_prototype_accessor_get_key(key string) bool {
	return key.starts_with(accessor_get_prefix)
		&& is_array_buffer_prototype_accessor_name(accessor_visible_key(key))
}

fn array_buffer_prototype_method_length(name string) int {
	return match name {
		'resize' { 1 }
		'slice', 'sliceToImmutable' { 2 }
		else { 0 }
	}
}

fn array_buffer_prototype_reference_property_value(value Value, key string) Value {
	if !array_buffer_prototype_is_reference(value) {
		return undefined_value()
	}
	if lazy_own_property_deleted(value, key) {
		return undefined_value()
	}
	if key == 'constructor' {
		return global_native_function('ArrayBuffer')
	}
	if is_array_buffer_prototype_method_name(key) {
		return array_buffer_prototype_method(key, array_buffer_prototype_method_length(key))
	}
	if is_array_buffer_prototype_accessor_get_key(key) {
		return array_buffer_prototype_getter(accessor_visible_key(key))
	}
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value('ArrayBuffer')
	}
	return undefined_value()
}

fn array_buffer_prototype_reference_has_property(value Value, key string) bool {
	if lazy_own_property_deleted(value, key) {
		return false
	}
	return is_array_buffer_prototype_accessor_name(key)
		|| array_buffer_prototype_reference_property_value(value, key).kind != .undefined
}

fn shared_array_buffer_prototype_method_names() []string {
	return ['grow', 'slice']
}

fn is_shared_array_buffer_prototype_method_name(name string) bool {
	return name == 'grow' || name == 'slice'
}

fn shared_array_buffer_prototype_accessor_names() []string {
	return ['byteLength', 'growable', 'maxByteLength']
}

fn is_shared_array_buffer_prototype_accessor_name(name string) bool {
	return match name {
		'byteLength', 'growable', 'maxByteLength' { true }
		else { false }
	}
}

fn is_shared_array_buffer_prototype_accessor_get_key(key string) bool {
	return key.starts_with(accessor_get_prefix)
		&& is_shared_array_buffer_prototype_accessor_name(accessor_visible_key(key))
}

fn shared_array_buffer_prototype_method_length(name string) int {
	return if name == 'slice' { 2 } else { 1 }
}

fn shared_array_buffer_prototype_reference_property_value(value Value, key string) Value {
	if !shared_array_buffer_prototype_is_reference(value) {
		return undefined_value()
	}
	if lazy_own_property_deleted(value, key) {
		return undefined_value()
	}
	if key == 'constructor' {
		return global_native_function('SharedArrayBuffer')
	}
	if is_shared_array_buffer_prototype_method_name(key) {
		return shared_array_buffer_prototype_method(key,
			shared_array_buffer_prototype_method_length(key))
	}
	if is_shared_array_buffer_prototype_accessor_get_key(key) {
		return shared_array_buffer_prototype_getter(accessor_visible_key(key))
	}
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value('SharedArrayBuffer')
	}
	return undefined_value()
}

fn shared_array_buffer_prototype_reference_has_property(value Value, key string) bool {
	if lazy_own_property_deleted(value, key) {
		return false
	}
	return is_shared_array_buffer_prototype_accessor_name(key)
		|| shared_array_buffer_prototype_reference_property_value(value, key).kind != .undefined
}

fn array_buffer_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('${array_buffer_prototype_prefix}${name}',
		0), name, length)
}

fn array_buffer_species_getter() Value {
	return function_with_metadata(native_function_value(array_buffer_species_getter_native, 0),
		'get [Symbol.species]', 0)
}

fn array_buffer_constructor_species_key(value Value, key string) bool {
	return array_buffer_constructor_virtual_species_key(value, key)
		&& !stored_own_property_exists(value, key) && !lazy_own_property_deleted(value, key)
}

fn array_buffer_constructor_virtual_species_key(value Value, key string) bool {
	if value.kind != .native_func {
		return false
	}
	constructor_name := array_buffer_native_constructor_name(value.text)
	if constructor_name != 'ArrayBuffer' && constructor_name != 'SharedArrayBuffer' {
		return false
	}
	return key == symbol_species_property_key
}

fn is_array_buffer_native_constructor_name(name string) bool {
	return name == 'ArrayBuffer' || name == 'SharedArrayBuffer' || name == 'DataView'
}

fn array_buffer_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${array_buffer_prototype_prefix}get.${name}',
		0), 'get ${name}', 0)
}

fn is_array_buffer_prototype_native(name string) bool {
	return name.starts_with(array_buffer_prototype_prefix)
}

fn array_buffer_prototype_native_name(name string) string {
	return name.all_after(array_buffer_prototype_prefix)
}

fn shared_array_buffer_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('SharedArrayBuffer.prototype.${name}', 0),
		name, length)
}

fn shared_array_buffer_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('SharedArrayBuffer.prototype.get.${name}',
		0), 'get ${name}', 0)
}

fn is_shared_array_buffer_prototype_native(name string) bool {
	return name.starts_with('SharedArrayBuffer.prototype.')
}

fn shared_array_buffer_prototype_native_name(name string) string {
	return name.all_after('SharedArrayBuffer.prototype.')
}

fn builtin_data_view_constructor() Value {
	return global_native_function('DataView')
}

fn builtin_data_view_prototype_object() Value {
	mut hidden := {
		'constructor': global_native_function('DataView')
	}
	hidden[property_key(symbol_to_string_tag_value())] = string_value('DataView')
	return builtin_object_with_identity({}, hidden, 'DataView.prototype', 'DataView.prototype')
}

fn builtin_data_view_prototype_reference() Value {
	return array_buffer_prototype_reference_literal('DataView.prototype',
		'object:DataView.prototype')
}

fn array_buffer_prototype_reference_literal(text string, id string) Value {
	return Value{
		kind:   .object
		text:   text
		hidden: {
			object_identity_key: Value{
				kind: .str
				text: id
			}
		}
	}
}

fn data_view_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'DataView.prototype' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:DataView.prototype'
}

fn data_view_method_names() []string {
	mut names := data_view_getter_method_names()
	names << data_view_setter_method_names()
	return names
}

fn is_data_view_method_name(name string) bool {
	return is_data_view_getter_method_name(name) || is_data_view_setter_method_name(name)
}

fn data_view_accessor_names() []string {
	return ['buffer', 'byteLength', 'byteOffset']
}

fn is_data_view_accessor_name(name string) bool {
	return match name {
		'buffer', 'byteLength', 'byteOffset' { true }
		else { false }
	}
}

fn is_data_view_accessor_get_key(key string) bool {
	return key.starts_with(accessor_get_prefix)
		&& is_data_view_accessor_name(accessor_visible_key(key))
}

fn data_view_getter_method_names() []string {
	return ['getBigInt64', 'getBigUint64', 'getFloat16', 'getFloat32', 'getFloat64', 'getInt8',
		'getInt16', 'getInt32', 'getUint8', 'getUint16', 'getUint32']
}

fn is_data_view_getter_method_name(name string) bool {
	return match name {
		'getBigInt64', 'getBigUint64', 'getFloat16', 'getFloat32', 'getFloat64', 'getInt8',
		'getInt16', 'getInt32', 'getUint8', 'getUint16', 'getUint32' {
			true
		}
		else {
			false
		}
	}
}

fn data_view_setter_method_names() []string {
	return ['setBigInt64', 'setBigUint64', 'setFloat16', 'setFloat32', 'setFloat64', 'setInt8',
		'setInt16', 'setInt32', 'setUint8', 'setUint16', 'setUint32']
}

fn is_data_view_setter_method_name(name string) bool {
	return match name {
		'setBigInt64', 'setBigUint64', 'setFloat16', 'setFloat32', 'setFloat64', 'setInt8',
		'setInt16', 'setInt32', 'setUint8', 'setUint16', 'setUint32' {
			true
		}
		else {
			false
		}
	}
}

fn data_view_method_length(name string) int {
	return if name == 'getInt8' || name == 'getUint8' { 1 } else { 2 }
}

fn data_view_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('${data_view_prototype_prefix}${name}', 0),
		name, length)
}

fn data_view_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${data_view_prototype_prefix}get.${name}',
		0), 'get ${name}', 0)
}

fn data_view_prototype_reference_property_value(value Value, key string) Value {
	if !data_view_prototype_is_reference(value) {
		return undefined_value()
	}
	if lazy_own_property_deleted(value, key) {
		return undefined_value()
	}
	if key == 'constructor' {
		return global_native_function('DataView')
	}
	if is_data_view_method_name(key) {
		return data_view_prototype_method(key, data_view_method_length(key))
	}
	if is_data_view_accessor_get_key(key) {
		return data_view_prototype_getter(accessor_visible_key(key))
	}
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value('DataView')
	}
	return undefined_value()
}

fn data_view_prototype_reference_has_property(value Value, key string) bool {
	if lazy_own_property_deleted(value, key) {
		return false
	}
	return is_data_view_accessor_name(key)
		|| data_view_prototype_reference_property_value(value, key).kind != .undefined
}

fn is_data_view_prototype_native(name string) bool {
	return name.starts_with(data_view_prototype_prefix)
}

fn data_view_prototype_native_name(name string) string {
	return name.all_after(data_view_prototype_prefix)
}
