module veloscript_core

import math

fn builtin_array_object() Value {
	mut hidden := function_with_metadata(global_native_function('Array'), 'Array', 1).hidden.clone()
	hidden['prototype'] = builtin_array_prototype_reference()
	hidden[accessor_get_key(property_key(symbol_species_value()))] = array_species_getter()
	return global_native_function('Array').with_hidden_static_methods(hidden)
}

fn array_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Array'
}

fn array_constructor_static_property_value(key string) Value {
	if key in array_constructor_static_method_names() {
		return static_native_function('Array', key)
	}
	return undefined_value()
}

fn array_constructor_static_has_property(key string) bool {
	return array_constructor_static_property_value(key).kind != .undefined
}

fn array_constructor_static_method_names() []string {
	return ['from', 'fromAsync', 'isArray', 'of']
}

fn builtin_json_object() Value {
	return object_value_with_hidden({}, {}, 'JSON')
}

fn json_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'JSON'
}

fn json_object_property_value(key string) Value {
	if key in json_static_method_names() {
		return static_native_function('JSON', key)
	}
	return undefined_value()
}

fn json_object_has_property(key string) bool {
	return key in json_static_method_names()
}

fn json_static_method_names() []string {
	return ['isRawJSON', 'parse', 'rawJSON', 'stringify']
}

fn builtin_reflect_object() Value {
	return object_value_with_hidden({}, {}, 'Reflect')
}

fn reflect_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'Reflect'
}

fn reflect_object_property_value(key string) Value {
	if key in reflect_static_method_names() {
		return static_native_function('Reflect', key)
	}
	return undefined_value()
}

fn reflect_object_has_property(key string) bool {
	return key in reflect_static_method_names()
}

fn reflect_static_method_names() []string {
	return [
		'apply',
		'construct',
		'defineProperty',
		'deleteProperty',
		'get',
		'getOwnPropertyDescriptor',
		'getPrototypeOf',
		'has',
		'isExtensible',
		'ownKeys',
		'preventExtensions',
		'set',
		'setPrototypeOf',
	]
}

fn builtin_atomics_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := map[string]Value{}
	hidden[tag_key] = string_value('Atomics')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return object_value_with_shallow_prototype({}, hidden, builtin_object_prototype_reference(),
		'Atomics')
}

fn atomics_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'Atomics'
}

fn atomics_object_property_value(key string) Value {
	if key in atomics_static_method_names() {
		return static_native_function('Atomics', key)
	}
	return undefined_value()
}

fn atomics_object_has_property(key string) bool {
	return key in atomics_static_method_names()
}

fn atomics_static_method_names() []string {
	return [
		'add',
		'and',
		'compareExchange',
		'exchange',
		'isLockFree',
		'load',
		'notify',
		'or',
		'pause',
		'store',
		'sub',
		'wait',
		'waitAsync',
		'xor',
	]
}

fn lazy_static_object_has_own_property(base Value, key string) bool {
	return (math_object_is_lazy(base) && math_object_has_property(key))
		|| (reflect_object_is_lazy(base) && reflect_object_has_property(key))
		|| (atomics_object_is_lazy(base) && atomics_object_has_property(key))
		|| (json_object_is_lazy(base) && json_object_has_property(key))
		|| (test262_object_is_lazy(base) && test262_object_has_property(key))
}

fn builtin_date_constructor() Value {
	return function_value_with_name(function_value([], []), 'Date').with_hidden_static_methods({
		'now':       static_native_function('Date', 'now')
		'parse':     static_native_function('Date', 'parse')
		'UTC':       static_native_function('Date', 'UTC')
		'prototype': builtin_date_prototype_reference()
	})
}

fn builtin_object_object() Value {
	return global_native_function('Object').with_hidden_static_methods({
		'prototype': builtin_object_prototype_reference()
	})
}

fn object_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Object'
}

fn object_constructor_static_property_value(key string) Value {
	if key in object_constructor_static_method_names() {
		return static_native_function('Object', key)
	}
	return undefined_value()
}

fn object_constructor_static_has_property(key string) bool {
	return key in object_constructor_static_method_names()
}

fn object_constructor_static_method_names() []string {
	return [
		'assign',
		'create',
		'defineProperties',
		'defineProperty',
		'entries',
		'freeze',
		'fromEntries',
		'getOwnPropertyDescriptor',
		'getOwnPropertyDescriptors',
		'getOwnPropertyNames',
		'getOwnPropertySymbols',
		'getPrototypeOf',
		'groupBy',
		'hasOwn',
		'isExtensible',
		'isFrozen',
		'isSealed',
		'is',
		'keys',
		'preventExtensions',
		'seal',
		'setPrototypeOf',
		'values',
	]
}

fn builtin_string_object() Value {
	return global_native_function('String').with_hidden_static_methods({
		'fromCharCode':  static_native_function('String', 'fromCharCode')
		'fromCodePoint': static_native_function('String', 'fromCodePoint')
		'raw':           static_native_function('String', 'raw')
		'prototype':     builtin_string_prototype_reference()
	})
}

fn builtin_symbol_object() Value {
	return global_native_function('Symbol').with_hidden_static_methods({
		'asyncIterator':      symbol_async_iterator_value()
		'asyncDispose':       symbol_async_dispose_value()
		'dispose':            symbol_dispose_value()
		'hasInstance':        symbol_has_instance_value()
		'isConcatSpreadable': symbol_is_concat_spreadable_value()
		'iterator':           symbol_iterator_value()
		'match':              symbol_match_value()
		'matchAll':           symbol_match_all_value()
		'replace':            symbol_replace_value()
		'search':             symbol_search_value()
		'split':              symbol_split_value()
		'species':            symbol_species_value()
		'prototype':          builtin_symbol_prototype_object()
		'toPrimitive':        symbol_to_primitive_value()
		'toStringTag':        symbol_to_string_tag_value()
		'unscopables':        symbol_unscopables_value()
	})
}

fn symbol_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Symbol'
}

fn symbol_constructor_static_property_value(key string) Value {
	if key in symbol_constructor_static_method_names() {
		return static_native_function('Symbol', key)
	}
	return undefined_value()
}

fn symbol_constructor_static_has_property(key string) bool {
	return symbol_constructor_static_property_value(key).kind != .undefined
}

fn symbol_constructor_static_method_names() []string {
	return ['for', 'keyFor']
}

fn builtin_promise_constructor() Value {
	mut hidden := {
		'prototype': builtin_promise_prototype_reference()
	}
	hidden[accessor_get_key(property_key(symbol_species_value()))] = promise_species_getter()
	return function_value_with_name(function_value([], []), 'Promise').with_hidden_static_methods(hidden)
}

fn promise_constructor_is_lazy(value Value) bool {
	return value.kind == .func && value.text == 'Promise'
}

fn promise_constructor_static_property_value(key string) Value {
	if key in promise_constructor_static_method_names() {
		return static_native_function('Promise', key)
	}
	return undefined_value()
}

fn promise_constructor_static_has_property(key string) bool {
	return promise_constructor_static_property_value(key).kind != .undefined
}

fn promise_constructor_static_method_names() []string {
	return ['all', 'allSettled', 'any', 'race', 'reject', 'resolve', 'try', 'withResolvers']
}

fn promise_constructor_reference() Value {
	return function_value_with_name(function_value([], []), 'Promise')
}

fn builtin_promise_prototype_reference() Value {
	return builtin_object_with_prototype_identity({}, {}, builtin_object_prototype_reference(),
		'Promise.prototype', 'Promise.prototype')
}

fn promise_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Promise.prototype' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Promise.prototype'
}

fn promise_prototype_method_names() []string {
	return ['then', 'catch', 'finally']
}

fn promise_prototype_string_property_names() []string {
	mut names := promise_prototype_method_names()
	names << 'constructor'
	return names
}

fn promise_prototype_reference_property_value(value Value, key string) Value {
	if !promise_prototype_is_reference(value) {
		return undefined_value()
	}
	if key == 'constructor' {
		return builtin_promise_constructor()
	}
	if key in promise_prototype_method_names() {
		return promise_prototype_member_value(key)
	}
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value('Promise')
	}
	return undefined_value()
}

fn promise_prototype_reference_has_property(value Value, key string) bool {
	return promise_prototype_reference_property_value(value, key).kind != .undefined
}

fn builtin_promise_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, {
		'catch':                                    promise_prototype_native_function('catch', 1)
		'constructor':                              promise_constructor_reference()
		'finally':                                  promise_prototype_native_function('finally', 1)
		'then':                                     promise_prototype_native_function('then', 2)
		property_key(symbol_to_string_tag_value()): string_value('Promise')
	}, builtin_object_prototype_reference(), 'Promise.prototype', 'Promise.prototype')
}

fn builtin_math_object() Value {
	return object_value_with_hidden({}, {
		'E':       number_value(math.e)
		'LN2':     number_value(math.ln2)
		'LN10':    number_value(math.ln10)
		'LOG2E':   number_value(math.log2_e)
		'LOG10E':  number_value(math.log10_e)
		'PI':      number_value(math.pi)
		'SQRT1_2': number_value(1.0 / math.sqrt2)
		'SQRT2':   number_value(math.sqrt2)
	}, 'Math')
}

fn math_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'Math'
}

fn math_object_property_value(key string) Value {
	if key in math_static_method_names() {
		return static_native_function('Math', key)
	}
	return undefined_value()
}

fn math_object_has_property(key string) bool {
	return key in math_static_method_names()
}

fn math_static_method_names() []string {
	return [
		'abs',
		'acos',
		'acosh',
		'asin',
		'asinh',
		'atan',
		'atan2',
		'atanh',
		'ceil',
		'cbrt',
		'clz32',
		'cos',
		'cosh',
		'exp',
		'expm1',
		'floor',
		'f16round',
		'fround',
		'hypot',
		'imul',
		'log',
		'log1p',
		'log2',
		'log10',
		'max',
		'min',
		'pow',
		'round',
		'sign',
		'sin',
		'sinh',
		'sqrt',
		'sumPrecise',
		'tan',
		'tanh',
		'trunc',
	]
}

fn builtin_number_object() Value {
	return global_native_function('Number').with_hidden_static_methods({
		'EPSILON':           number_value(math.epsilon)
		'MAX_SAFE_INTEGER':  number_value(js_max_safe_integer)
		'MAX_VALUE':         number_value(math.max_f64)
		'MIN_SAFE_INTEGER':  number_value(-js_max_safe_integer)
		'MIN_VALUE':         number_value(number_min_value())
		'NEGATIVE_INFINITY': negative_infinity_value()
		'NaN':               nan_value()
		'POSITIVE_INFINITY': positive_infinity_value()
		'prototype':         builtin_number_prototype_reference()
	})
}

fn number_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Number'
}

fn number_constructor_static_property_value(key string) Value {
	if key in number_constructor_static_method_names() {
		return static_native_function('Number', key)
	}
	return undefined_value()
}

fn number_constructor_static_has_property(key string) bool {
	return number_constructor_static_property_value(key).kind != .undefined
}

fn number_constructor_static_method_names() []string {
	return ['isFinite', 'isInteger', 'isNaN', 'isSafeInteger', 'parseFloat', 'parseInt']
}

fn builtin_boolean_object() Value {
	return global_native_function('Boolean').with_hidden_static_methods({
		'prototype': builtin_boolean_prototype_reference()
	})
}

fn nan_value() Value {
	return number_value(math.nan())
}

fn positive_infinity_value() Value {
	return number_value(math.inf(1))
}

fn negative_infinity_value() Value {
	return number_value(math.inf(-1))
}

fn number_min_value() f64 {
	return math.f64_from_bits(u64(1))
}

fn static_native_function(owner string, method string) Value {
	return function_with_metadata(native_function_value('${owner}.${method}', 0), method, static_native_function_length(owner,
		method))
}

fn (value Value) with_hidden_static_methods(hidden map[string]Value) Value {
	return Value{
		kind:           value.kind
		text:           value.text
		number:         value.number
		boolean:        value.boolean
		fields:         value.fields.clone()
		hidden:         hidden.clone()
		has_proto:      value.has_proto
		proto_fields:   value.proto_fields.clone()
		proto_hidden:   value.proto_hidden.clone()
		extensible:     value.extensible
		sealed:         value.sealed
		frozen:         value.frozen
		items:          value.items.clone()
		params:         value.params.clone()
		defaults:       value.defaults.clone()
		rest:           value.rest
		body:           value.body.clone()
		closure:        value.closure.clone()
		methods:        value.methods.clone()
		selector:       value.selector
		flags:          value.flags
		uses_arguments: value.uses_arguments
		has_func_decls: value.has_func_decls
		body_strict:    value.body_strict
		has_defaults:   value.has_defaults
	}
}
