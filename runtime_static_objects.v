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
	if array_constructor_static_method_name(key) {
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
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := map[string]Value{}
	hidden[tag_key] = string_value('JSON')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_static_object({}, hidden, 'JSON')
}

fn json_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'JSON'
}

fn json_object_property_value(key string) Value {
	if json_static_method_name(key) {
		return static_native_function('JSON', key)
	}
	return undefined_value()
}

fn json_object_has_property(key string) bool {
	return json_static_method_name(key)
}

fn json_static_method_names() []string {
	return ['isRawJSON', 'parse', 'rawJSON', 'stringify']
}

fn builtin_reflect_object() Value {
	return builtin_static_object({}, {}, 'Reflect')
}

fn reflect_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'Reflect'
}

fn reflect_object_property_value(key string) Value {
	if reflect_static_method_name(key) {
		return static_native_function('Reflect', key)
	}
	return undefined_value()
}

fn reflect_object_has_property(key string) bool {
	return reflect_static_method_name(key)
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
	return builtin_static_object_with_shallow_prototype({}, hidden,
		builtin_object_prototype_reference(), 'Atomics')
}

fn atomics_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'Atomics'
}

fn atomics_object_property_value(key string) Value {
	if atomics_static_method_name(key) {
		return static_native_function('Atomics', key)
	}
	return undefined_value()
}

fn atomics_object_has_property(key string) bool {
	return atomics_static_method_name(key)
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
	mut hidden := function_with_metadata(global_native_function('Date'), 'Date', 7).hidden.clone()
	hidden['prototype'] = builtin_date_prototype_reference()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	for method in ['now', 'parse', 'UTC'] {
		hidden[method] = static_native_function('Date', method)
	}
	return global_native_function('Date').with_hidden_static_methods(hidden)
}

fn date_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Date'
}

fn date_constructor_static_property_value(key string) Value {
	if key == 'prototype' {
		return builtin_date_prototype_reference()
	}
	if date_constructor_static_property_name(key) {
		return static_native_function('Date', key)
	}
	return undefined_value()
}

fn date_constructor_static_property_name(key string) bool {
	return key == 'prototype' || date_constructor_static_method_name(key)
}

fn date_constructor_static_property_names() []string {
	return ['now', 'parse', 'UTC', 'prototype']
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
	if object_constructor_static_method_name(key) {
		return static_native_function('Object', key)
	}
	return undefined_value()
}

fn object_constructor_static_has_property(key string) bool {
	return object_constructor_static_method_name(key)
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
	return global_native_function('String')
}

fn string_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.String'
}

fn string_constructor_static_property_value(key string) Value {
	if key == 'prototype' {
		return builtin_string_prototype_reference()
	}
	if string_constructor_static_method_name(key) {
		return static_native_function('String', key)
	}
	return undefined_value()
}

fn string_constructor_static_has_property(key string) bool {
	return string_constructor_static_property_name(key)
}

fn string_constructor_static_property_name(key string) bool {
	return key == 'prototype' || string_constructor_static_method_name(key)
}

fn string_constructor_static_method_name(key string) bool {
	return match key {
		'fromCharCode', 'fromCodePoint', 'raw' { true }
		else { false }
	}
}

fn string_constructor_static_property_names() []string {
	return ['fromCharCode', 'fromCodePoint', 'raw', 'prototype']
}

fn builtin_symbol_object() Value {
	return global_native_function('Symbol')
}

fn symbol_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Symbol'
}

fn symbol_constructor_static_property_value(key string) Value {
	return match key {
		'asyncIterator' { symbol_async_iterator_value() }
		'asyncDispose' { symbol_async_dispose_value() }
		'dispose' { symbol_dispose_value() }
		'for' { static_native_function('Symbol', 'for') }
		'hasInstance' { symbol_has_instance_value() }
		'isConcatSpreadable' { symbol_is_concat_spreadable_value() }
		'iterator' { symbol_iterator_value() }
		'keyFor' { static_native_function('Symbol', 'keyFor') }
		'match' { symbol_match_value() }
		'matchAll' { symbol_match_all_value() }
		'prototype' { builtin_symbol_prototype_reference() }
		'replace' { symbol_replace_value() }
		'search' { symbol_search_value() }
		'species' { symbol_species_value() }
		'split' { symbol_split_value() }
		'toPrimitive' { symbol_to_primitive_value() }
		'toStringTag' { symbol_to_string_tag_value() }
		'unscopables' { symbol_unscopables_value() }
		else { undefined_value() }
	}
}

fn symbol_constructor_static_has_property(key string) bool {
	return symbol_constructor_static_property_name(key)
}

fn symbol_constructor_static_property_name(key string) bool {
	return match key {
		'asyncIterator', 'asyncDispose', 'dispose', 'for', 'hasInstance', 'isConcatSpreadable',
		'iterator', 'keyFor', 'match', 'matchAll', 'prototype', 'replace', 'search', 'species',
		'split', 'toPrimitive', 'toStringTag', 'unscopables' {
			true
		}
		else {
			false
		}
	}
}

fn symbol_constructor_static_method_names() []string {
	return ['for', 'keyFor']
}

fn symbol_constructor_static_property_names() []string {
	return [
		'asyncIterator',
		'asyncDispose',
		'dispose',
		'for',
		'hasInstance',
		'isConcatSpreadable',
		'iterator',
		'keyFor',
		'match',
		'matchAll',
		'prototype',
		'replace',
		'search',
		'species',
		'split',
		'toPrimitive',
		'toStringTag',
		'unscopables',
	]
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
	if promise_constructor_static_method_name(key) {
		return static_native_function('Promise', key)
	}
	return undefined_value()
}

fn promise_constructor_static_has_property(key string) bool {
	return promise_constructor_static_method_name(key)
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
	if promise_prototype_method_name(key) {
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
	return builtin_static_object_with_shallow_prototype({}, math_object_hidden(),
		builtin_object_prototype_reference(), 'Math')
}

fn math_object_hidden() map[string]Value {
	mut hidden := {
		'E':       number_value(math.e)
		'LN2':     number_value(math.ln2)
		'LN10':    number_value(math.ln10)
		'LOG2E':   number_value(math.log2_e)
		'LOG10E':  number_value(math.log10_e)
		'PI':      number_value(math.pi)
		'SQRT1_2': number_value(1.0 / math.sqrt2)
		'SQRT2':   number_value(math.sqrt2)
	}
	for key in ['E', 'LN2', 'LN10', 'LOG2E', 'LOG10E', 'PI', 'SQRT1_2', 'SQRT2'] {
		hidden[descriptor_writable_key(key)] = bool_value(false)
		hidden[descriptor_configurable_key(key)] = bool_value(false)
	}
	tag_key := property_key(symbol_to_string_tag_value())
	hidden[tag_key] = string_value('Math')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn builtin_static_object(fields map[string]Value, hidden map[string]Value, text string) Value {
	return builtin_object_with_identity(fields, hidden, text, text)
}

fn builtin_static_object_with_shallow_prototype(fields map[string]Value, hidden map[string]Value, prototype Value, text string) Value {
	return builtin_object_with_shallow_prototype_identity(fields, hidden, prototype, text, text)
}

fn math_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'Math'
}

fn math_object_property_value(key string) Value {
	if math_static_method_name(key) {
		return static_native_function('Math', key)
	}
	return undefined_value()
}

fn math_object_has_property(key string) bool {
	return math_static_method_name(key)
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
		'random',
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
	return global_native_function('Number')
}

fn number_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Number'
}

fn number_constructor_static_property_value(key string) Value {
	match key {
		'EPSILON' { return number_value(math.epsilon) }
		'MAX_SAFE_INTEGER' { return number_value(js_max_safe_integer) }
		'MAX_VALUE' { return number_value(math.max_f64) }
		'MIN_SAFE_INTEGER' { return number_value(-js_max_safe_integer) }
		'MIN_VALUE' { return number_value(number_min_value()) }
		'NEGATIVE_INFINITY' { return negative_infinity_value() }
		'NaN' { return nan_value() }
		'POSITIVE_INFINITY' { return positive_infinity_value() }
		'prototype' { return builtin_number_prototype_reference() }
		else {}
	}

	if number_constructor_static_method_name(key) {
		return static_native_function('Number', key)
	}
	return undefined_value()
}

fn number_constructor_static_has_property(key string) bool {
	return number_constructor_static_property_name(key)
}

fn number_constructor_static_property_name(key string) bool {
	return match key {
		'EPSILON', 'MAX_SAFE_INTEGER', 'MAX_VALUE', 'MIN_SAFE_INTEGER', 'MIN_VALUE',
		'NEGATIVE_INFINITY', 'NaN', 'POSITIVE_INFINITY', 'prototype' {
			true
		}
		else {
			number_constructor_static_method_name(key)
		}
	}
}

fn number_constructor_static_method_names() []string {
	return ['isFinite', 'isInteger', 'isNaN', 'isSafeInteger', 'parseFloat', 'parseInt']
}

fn number_constructor_static_property_names() []string {
	return [
		'EPSILON',
		'MAX_SAFE_INTEGER',
		'MAX_VALUE',
		'MIN_SAFE_INTEGER',
		'MIN_VALUE',
		'NEGATIVE_INFINITY',
		'NaN',
		'POSITIVE_INFINITY',
		'prototype',
		'isFinite',
		'isInteger',
		'isNaN',
		'isSafeInteger',
		'parseFloat',
		'parseInt',
	]
}

fn builtin_boolean_object() Value {
	mut hidden :=
		function_with_metadata(global_native_function('Boolean'), 'Boolean', 1).hidden.clone()
	hidden['prototype'] = builtin_boolean_prototype_reference()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return global_native_function('Boolean').with_hidden_static_methods(hidden)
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
