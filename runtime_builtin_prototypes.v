module veloscript_core

fn builtin_function_object() Value {
	return global_native_function('Function').with_hidden_static_methods({
		'prototype': builtin_function_prototype_reference()
	})
}

fn builtin_function_prototype_object() Value {
	return builtin_object_with_identity({}, {
		'call':     function_member_value('call')
		'apply':    function_member_value('apply')
		'bind':     function_member_value('bind')
		'toString': function_member_value('toString')
	}, 'Function', 'Function.prototype')
}

fn builtin_function_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'Function', 'Function.prototype')
}

fn builtin_array_prototype_object() Value {
	object_prototype := builtin_object_prototype_object()
	return Value{
		kind:         .array
		text:         'Array'
		hidden:       {
			array_prototype_identity_key:             string_value('Array.prototype')
			'at':                                     array_prototype_native_function('at', 1)
			'constructor':                            global_native_function('Array')
			'copyWithin':                             array_prototype_native_function('copyWithin',
				2)
			'concat':                                 array_prototype_native_function('concat', 1)
			'entries':                                array_prototype_native_function('entries', 0)
			'every':                                  array_prototype_native_function('every', 1)
			'fill':                                   array_prototype_native_function('fill', 1)
			'filter':                                 array_prototype_native_function('filter', 1)
			'find':                                   array_prototype_native_function('find', 1)
			'findIndex':                              array_prototype_native_function('findIndex',
				1)
			'findLast':                               array_prototype_native_function('findLast', 1)
			'findLastIndex':                          array_prototype_native_function('findLastIndex',
				1)
			'forEach':                                array_prototype_native_function('forEach', 1)
			'includes':                               array_prototype_native_function('includes', 1)
			'indexOf':                                array_prototype_native_function('indexOf', 1)
			'join':                                   array_prototype_native_function('join', 1)
			'keys':                                   array_prototype_native_function('keys', 0)
			'lastIndexOf':                            array_prototype_native_function('lastIndexOf',
				1)
			'map':                                    array_prototype_native_function('map', 1)
			'pop':                                    array_prototype_native_function('pop', 0)
			'push':                                   array_prototype_native_function('push', 1)
			'reduce':                                 array_prototype_native_function('reduce', 1)
			'reduceRight':                            array_prototype_native_function('reduceRight',
				1)
			'reverse':                                array_prototype_native_function('reverse', 0)
			'shift':                                  array_prototype_native_function('shift', 0)
			'slice':                                  array_prototype_native_function('slice', 2)
			'some':                                   array_prototype_native_function('some', 1)
			'sort':                                   array_prototype_native_function('sort', 1)
			'splice':                                 array_prototype_native_function('splice', 2)
			'flat':                                   array_prototype_native_function('flat', 0)
			'flatMap':                                array_prototype_native_function('flatMap', 1)
			'toLocaleString':                         array_prototype_native_function('toLocaleString',
				0)
			'toReversed':                             array_prototype_native_function('toReversed',
				0)
			'toSorted':                               array_prototype_native_function('toSorted', 1)
			'toSpliced':                              array_prototype_native_function('toSpliced',
				2)
			'toString':                               array_prototype_native_function('toString', 0)
			'unshift':                                array_prototype_native_function('unshift', 1)
			'values':                                 array_prototype_native_function('values', 0)
			'with':                                   array_prototype_native_function('with', 2)
			property_key(symbol_iterator_value()):    array_prototype_native_function('values', 0)
			property_key(symbol_unscopables_value()): array_unscopables_object()
		}
		has_proto:    true
		proto_fields: inherited_fields(object_prototype)
		proto_hidden: inherited_hidden(object_prototype)
		items:        []Value{}
	}
}

fn builtin_array_prototype_reference() Value {
	object_prototype := builtin_object_prototype_reference()
	return Value{
		kind:         .array
		text:         'Array'
		hidden:       {
			array_prototype_identity_key: string_value('Array.prototype')
			'constructor':                global_native_function('Array')
			object_prototype_storage_key: object_prototype
		}
		has_proto:    true
		proto_hidden: inherited_hidden(object_prototype)
		items:        []Value{}
	}
}

fn array_prototype_reference_property_value(key string) Value {
	if key == 'constructor' {
		return global_native_function('Array')
	}
	if key == property_key(symbol_iterator_value()) {
		return array_prototype_native_function('values', 0)
	}
	if key == property_key(symbol_unscopables_value()) {
		return array_unscopables_object()
	}
	return array_prototype_member_value(key)
}

fn array_prototype_reference_has_property(key string) bool {
	return array_prototype_reference_property_value(key).kind != .undefined
}

fn array_unscopables_object() Value {
	mut fields := map[string]Value{}
	for name in ['copyWithin', 'entries', 'fill', 'find', 'findIndex', 'flat', 'flatMap', 'includes',
		'keys', 'values', 'findLast', 'findLastIndex', 'toReversed', 'toSorted', 'toSpliced'] {
		fields[name] = bool_value(true)
	}
	return object_value(fields)
}

fn array_prototype_member_value(name string) Value {
	return match name {
		'at' { array_prototype_native_function('at', 1) }
		'copyWithin' { array_prototype_native_function('copyWithin', 2) }
		'concat' { array_prototype_native_function('concat', 1) }
		'entries' { array_prototype_native_function('entries', 0) }
		'every' { array_prototype_native_function('every', 1) }
		'fill' { array_prototype_native_function('fill', 1) }
		'filter' { array_prototype_native_function('filter', 1) }
		'find' { array_prototype_native_function('find', 1) }
		'findIndex' { array_prototype_native_function('findIndex', 1) }
		'findLast' { array_prototype_native_function('findLast', 1) }
		'findLastIndex' { array_prototype_native_function('findLastIndex', 1) }
		'forEach' { array_prototype_native_function('forEach', 1) }
		'includes' { array_prototype_native_function('includes', 1) }
		'indexOf' { array_prototype_native_function('indexOf', 1) }
		'join' { array_prototype_native_function('join', 1) }
		'keys' { array_prototype_native_function('keys', 0) }
		'lastIndexOf' { array_prototype_native_function('lastIndexOf', 1) }
		'map' { array_prototype_native_function('map', 1) }
		'pop' { array_prototype_native_function('pop', 0) }
		'push' { array_prototype_native_function('push', 1) }
		'reduce' { array_prototype_native_function('reduce', 1) }
		'reduceRight' { array_prototype_native_function('reduceRight', 1) }
		'reverse' { array_prototype_native_function('reverse', 0) }
		'shift' { array_prototype_native_function('shift', 0) }
		'slice' { array_prototype_native_function('slice', 2) }
		'some' { array_prototype_native_function('some', 1) }
		'sort' { array_prototype_native_function('sort', 1) }
		'splice' { array_prototype_native_function('splice', 2) }
		'flat' { array_prototype_native_function('flat', 0) }
		'flatMap' { array_prototype_native_function('flatMap', 1) }
		'toLocaleString' { array_prototype_native_function('toLocaleString', 0) }
		'toReversed' { array_prototype_native_function('toReversed', 0) }
		'toSorted' { array_prototype_native_function('toSorted', 1) }
		'toSpliced' { array_prototype_native_function('toSpliced', 2) }
		'toString' { array_prototype_native_function('toString', 0) }
		'unshift' { array_prototype_native_function('unshift', 1) }
		'values' { array_prototype_native_function('values', 0) }
		'with' { array_prototype_native_function('with', 2) }
		else { undefined_value() }
	}
}

fn array_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Array.prototype.${name}', 0), name, length)
}

fn builtin_object_prototype_object() Value {
	return builtin_object_with_identity({}, {
		'constructor':          global_native_function('Object')
		'hasOwnProperty':       object_prototype_native_function('hasOwnProperty', 1)
		'isPrototypeOf':        object_prototype_native_function('isPrototypeOf', 1)
		'propertyIsEnumerable': object_prototype_native_function('propertyIsEnumerable', 1)
		'toLocaleString':       object_prototype_native_function('toLocaleString', 0)
		'toString':             object_prototype_native_function('toString', 0)
		'valueOf':              object_prototype_native_function('valueOf', 0)
	}, 'Object', 'Object.prototype')
}

fn builtin_object_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'Object', 'Object.prototype')
}

fn object_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Object' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Object.prototype'
}

fn object_prototype_reference_property_value(value Value, key string) Value {
	if !object_prototype_is_reference(value) {
		return undefined_value()
	}
	if key == 'constructor' {
		return global_native_function('Object')
	}
	if is_object_prototype_method_name(key) {
		return object_prototype_native_function(key, object_prototype_method_length(key))
	}
	return undefined_value()
}

fn object_prototype_reference_has_property(value Value, key string) bool {
	return object_prototype_reference_property_value(value, key).kind != .undefined
}

fn object_prototype_method_names() []string {
	return ['hasOwnProperty', 'isPrototypeOf', 'propertyIsEnumerable', 'toLocaleString', 'toString',
		'valueOf']
}

fn is_object_prototype_method_name(name string) bool {
	return match name {
		'hasOwnProperty', 'isPrototypeOf', 'propertyIsEnumerable', 'toLocaleString', 'toString',
		'valueOf' {
			true
		}
		else {
			false
		}
	}
}

fn object_prototype_method_length(name string) int {
	return match name {
		'hasOwnProperty', 'isPrototypeOf', 'propertyIsEnumerable' { 1 }
		else { 0 }
	}
}

fn object_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Object.prototype.${name}', 0), name,
		length)
}

fn builtin_date_prototype_object() Value {
	mut hidden := map[string]Value{}
	hidden['constructor'] = global_native_function('Date')
	hidden[descriptor_writable_key('constructor')] = bool_value(true)
	hidden[descriptor_configurable_key('constructor')] = bool_value(true)
	for method in date_prototype_method_names() {
		native_name := if method == 'toUTCString' { 'toGMTString' } else { method }
		hidden[method] = date_prototype_native_function(native_name,
			date_prototype_method_length(method))
	}
	hidden[date_symbol_to_primitive_key()] = date_symbol_to_primitive_member_value()
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_reference(),
		'Date', 'Date.prototype')
}

fn builtin_date_prototype_reference() Value {
	return builtin_object_with_shallow_prototype_identity({}, {},
		builtin_object_prototype_reference(), 'Date', 'Date.prototype')
}

fn date_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Date' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Date.prototype'
}

fn date_prototype_reference_property_value(base Value, key string) Value {
	if lazy_own_property_deleted(base, key) {
		return undefined_value()
	}
	if key == 'constructor' {
		return global_native_function('Date')
	}
	if key == date_symbol_to_primitive_key() {
		return date_symbol_to_primitive_member_value()
	}
	return date_prototype_member_value(key)
}

fn date_prototype_reference_has_property(base Value, key string) bool {
	return date_prototype_reference_property_value(base, key).kind != .undefined
}

fn date_prototype_member_value(name string) Value {
	if name == date_symbol_to_primitive_key() {
		return date_symbol_to_primitive_member_value()
	}
	if is_date_prototype_method_name(name) {
		native_name := if name == 'toUTCString' { 'toGMTString' } else { name }
		return date_prototype_native_function(native_name, date_prototype_method_length(name))
	}
	return undefined_value()
}

fn date_prototype_native_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Date.prototype.${name}', 0), name, length)
}

fn date_prototype_method_names() []string {
	return [
		'getDate',
		'getDay',
		'getFullYear',
		'getHours',
		'getMilliseconds',
		'getMinutes',
		'getMonth',
		'getSeconds',
		'getTime',
		'getTimezoneOffset',
		'getUTCDate',
		'getUTCDay',
		'getUTCFullYear',
		'getUTCHours',
		'getUTCMilliseconds',
		'getUTCMinutes',
		'getUTCMonth',
		'getUTCSeconds',
		'getYear',
		'setDate',
		'setFullYear',
		'setHours',
		'setMilliseconds',
		'setMinutes',
		'setMonth',
		'setSeconds',
		'setTime',
		'setUTCDate',
		'setUTCFullYear',
		'setUTCHours',
		'setUTCMilliseconds',
		'setUTCMinutes',
		'setUTCMonth',
		'setUTCSeconds',
		'setYear',
		'toDateString',
		'toGMTString',
		'toISOString',
		'toJSON',
		'toLocaleDateString',
		'toLocaleString',
		'toLocaleTimeString',
		'toString',
		'toTimeString',
		'toUTCString',
		'valueOf',
	]
}

fn is_date_prototype_method_name(name string) bool {
	if is_date_setter_method(name) {
		return true
	}
	return match name {
		'getDate', 'getDay', 'getFullYear', 'getHours', 'getMilliseconds', 'getMinutes',
		'getMonth', 'getSeconds', 'getTime', 'getTimezoneOffset', 'getUTCDate', 'getUTCDay',
		'getUTCFullYear', 'getUTCHours', 'getUTCMilliseconds', 'getUTCMinutes', 'getUTCMonth',
		'getUTCSeconds', 'getYear', 'toDateString', 'toGMTString', 'toISOString', 'toJSON',
		'toLocaleDateString', 'toLocaleString', 'toLocaleTimeString', 'toString', 'toTimeString',
		'toUTCString', 'valueOf' {
			true
		}
		else {
			false
		}
	}
}

fn date_prototype_method_length(name string) int {
	return match name {
		'setDate', 'setMilliseconds', 'setTime', 'setUTCDate', 'setUTCMilliseconds', 'setYear' {
			1
		}
		'setMonth', 'setSeconds', 'setUTCMonth', 'setUTCSeconds' {
			2
		}
		'setFullYear', 'setUTCFullYear' {
			3
		}
		'setHours', 'setUTCHours' {
			4
		}
		'setMinutes', 'setUTCMinutes' {
			3
		}
		else {
			0
		}
	}
}

fn builtin_number_prototype_object() Value {
	return builtin_object_with_identity({}, {
		'toExponential':  number_prototype_native_function('toExponential', 1)
		'toFixed':        number_prototype_native_function('toFixed', 1)
		'toLocaleString': number_prototype_native_function('toLocaleString', 0)
		'toPrecision':    number_prototype_native_function('toPrecision', 1)
		'toString':       number_prototype_native_function('toString', 1)
		'valueOf':        number_prototype_native_function('valueOf', 0)
	}, 'Number', 'Number.prototype')
}

fn builtin_number_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'Number', 'Number.prototype')
}

fn number_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Number' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Number.prototype'
}

fn number_prototype_reference_property_value(value Value, key string) Value {
	if !number_prototype_is_reference(value) {
		return undefined_value()
	}
	return number_prototype_member_value(key)
}

fn number_prototype_reference_has_property(value Value, key string) bool {
	return number_prototype_reference_property_value(value, key).kind != .undefined
}

fn number_prototype_method_names() []string {
	return ['toExponential', 'toFixed', 'toLocaleString', 'toPrecision', 'toString', 'valueOf']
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

fn is_function_prototype_native(name string) bool {
	return name.starts_with('Function.prototype.')
}

fn is_array_prototype_native(name string) bool {
	return name.starts_with('Array.prototype.')
}

fn is_object_prototype_native(name string) bool {
	return name.starts_with('Object.prototype.')
}

fn is_date_prototype_native(name string) bool {
	return name.starts_with('Date.prototype.')
}

fn is_string_prototype_native(name string) bool {
	return name.starts_with('String.prototype.')
}

fn is_number_prototype_native(name string) bool {
	return name.starts_with('Number.prototype.')
}

fn is_boolean_prototype_native(name string) bool {
	return name.starts_with('Boolean.prototype.')
}

fn is_symbol_prototype_native(name string) bool {
	return name.starts_with('Symbol.prototype.')
}
