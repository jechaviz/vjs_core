module veloscript_core

fn builtin_number_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, number_prototype_hidden(),
		builtin_object_prototype_reference(), 'Number', 'Number.prototype')
}

fn builtin_number_prototype_reference() Value {
	return builtin_object_with_shallow_prototype_identity({},
		primitive_wrapper_value_hidden(number_value(0.0)), builtin_object_prototype_reference(),
		'Number', 'Number.prototype')
}

fn number_prototype_hidden() map[string]Value {
	mut hidden := primitive_wrapper_value_hidden(number_value(0.0))
	hidden['constructor'] = global_native_function('Number')
	hidden['toExponential'] = number_prototype_native_function('toExponential', 1)
	hidden['toFixed'] = number_prototype_native_function('toFixed', 1)
	hidden['toLocaleString'] = number_prototype_native_function('toLocaleString', 0)
	hidden['toPrecision'] = number_prototype_native_function('toPrecision', 1)
	hidden['toString'] = number_prototype_native_function('toString', 1)
	hidden['valueOf'] = number_prototype_native_function('valueOf', 0)
	return hidden
}

fn number_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Number' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Number.prototype' || identity == 'object:other.Number.prototype'
}

fn number_prototype_reference_property_value(value Value, key string) Value {
	if !number_prototype_is_reference(value) {
		return undefined_value()
	}
	if lazy_own_property_deleted(value, key) {
		return undefined_value()
	}
	if key == 'constructor' {
		identity := object_identity(value) or { '' }
		if identity == 'object:other.Number.prototype' {
			return value_with_realm(global_native_function('Number'), other_realm_name)
		}
		return global_native_function('Number')
	}
	return number_prototype_member_value(key)
}

fn number_prototype_reference_has_property(value Value, key string) bool {
	return number_prototype_reference_property_value(value, key).kind != .undefined
}

fn number_prototype_method_names() []string {
	return ['constructor', 'toExponential', 'toFixed', 'toLocaleString', 'toPrecision', 'toString',
		'valueOf']
}

fn number_prototype_member_value(name string) Value {
	return match name {
		'toExponential' { number_prototype_native_function('toExponential', 1) }
		'toFixed' { number_prototype_native_function('toFixed', 1) }
		'toLocaleString' { number_prototype_native_function('toLocaleString', 0) }
		'toPrecision' { number_prototype_native_function('toPrecision', 1) }
		'toString' { number_prototype_native_function('toString', 1) }
		'valueOf' { number_prototype_native_function('valueOf', 0) }
		else { undefined_value() }
	}
}

fn number_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Number.prototype.${name}', 0), name,
		length)
}

fn builtin_boolean_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, {
		'constructor': global_native_function('Boolean')
		'toString':    boolean_prototype_native_function('toString', 0)
		'valueOf':     boolean_prototype_native_function('valueOf', 0)
	}, builtin_object_prototype_reference(), 'Boolean', 'Boolean.prototype')
}

fn builtin_boolean_prototype_reference() Value {
	return builtin_object_with_shallow_prototype_identity({}, {},
		builtin_object_prototype_reference(), 'Boolean', 'Boolean.prototype')
}

fn boolean_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Boolean' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Boolean.prototype'
}

fn boolean_prototype_method_names() []string {
	return ['constructor', 'toString', 'valueOf']
}

fn boolean_prototype_reference_has_property(value Value, key string) bool {
	return boolean_prototype_reference_property_value(value, key).kind != .undefined
}

fn boolean_prototype_reference_property_value(value Value, key string) Value {
	if !boolean_prototype_is_reference(value) || lazy_own_property_deleted(value, key) {
		return undefined_value()
	}
	return match key {
		'constructor' { global_native_function('Boolean') }
		else { boolean_prototype_member_value(key) }
	}
}

fn boolean_prototype_own_property(value Value, key string) OwnProperty {
	property := boolean_prototype_reference_property_value(value, key)
	if property.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        property
		writable:     true
		configurable: true
	}
}

fn boolean_prototype_member_value(name string) Value {
	return match name {
		'toString' { boolean_prototype_native_function('toString', 0) }
		'valueOf' { boolean_prototype_native_function('valueOf', 0) }
		else { undefined_value() }
	}
}

fn is_boolean_prototype_method_name(name string) bool {
	return match name {
		'constructor', 'toString', 'valueOf' { true }
		else { false }
	}
}

fn boolean_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Boolean.prototype.${name}', 0), name,
		length)
}

fn builtin_symbol_prototype_object() Value {
	return builtin_object_with_identity({}, {
		'description': symbol_description_getter_value()
		'toString':    symbol_prototype_native_function('toString', 0)
		'valueOf':     symbol_prototype_native_function('valueOf', 0)
	}, 'Symbol', 'Symbol.prototype')
}

fn builtin_symbol_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'Symbol', 'Symbol.prototype')
}

fn symbol_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Symbol' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Symbol.prototype'
}

fn symbol_prototype_reference_property_value(value Value, key string) Value {
	if !symbol_prototype_is_reference(value) || lazy_own_property_deleted(value, key) {
		return undefined_value()
	}
	return match key {
		'description' { symbol_description_getter_value() }
		'toString' { symbol_prototype_native_function('toString', 0) }
		'valueOf' { symbol_prototype_native_function('valueOf', 0) }
		else { undefined_value() }
	}
}

fn symbol_prototype_reference_has_property(value Value, key string) bool {
	return symbol_prototype_reference_property_value(value, key).kind != .undefined
}

fn symbol_prototype_method_names() []string {
	return ['description', 'toString', 'valueOf']
}

fn symbol_prototype_member_value(name string, receiver Value) Value {
	return match name {
		'description' { symbol_description_value(receiver) }
		'toString' { symbol_prototype_native_function('toString', 0) }
		'valueOf' { symbol_prototype_native_function('valueOf', 0) }
		else { undefined_value() }
	}
}

fn symbol_description_getter_value() Value {
	return string_value('')
}

fn symbol_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Symbol.prototype.${name}', 0), name,
		length)
}
