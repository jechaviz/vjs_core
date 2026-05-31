module veloscript_core

import math

fn builtin_array_object() Value {
	mut hidden := function_with_metadata(global_native_function('Array'), 'Array', 1).hidden.clone()
	hidden['from'] = static_native_function('Array', 'from')
	hidden['fromAsync'] = static_native_function('Array', 'fromAsync')
	hidden['isArray'] = static_native_function('Array', 'isArray')
	hidden['of'] = static_native_function('Array', 'of')
	hidden['prototype'] = builtin_array_prototype_object()
	hidden[accessor_get_key(property_key(symbol_species_value()))] = array_species_getter()
	return global_native_function('Array').with_hidden_static_methods(hidden)
}

fn builtin_json_object() Value {
	return object_value_with_hidden({}, {
		'isRawJSON': static_native_function('JSON', 'isRawJSON')
		'parse':     static_native_function('JSON', 'parse')
		'rawJSON':   static_native_function('JSON', 'rawJSON')
		'stringify': static_native_function('JSON', 'stringify')
	}, 'JSON')
}

fn builtin_reflect_object() Value {
	return object_value_with_hidden({}, {
		'apply':                    static_native_function('Reflect', 'apply')
		'construct':                static_native_function('Reflect', 'construct')
		'defineProperty':           static_native_function('Reflect', 'defineProperty')
		'deleteProperty':           static_native_function('Reflect', 'deleteProperty')
		'get':                      static_native_function('Reflect', 'get')
		'getOwnPropertyDescriptor': static_native_function('Reflect', 'getOwnPropertyDescriptor')
		'getPrototypeOf':           static_native_function('Reflect', 'getPrototypeOf')
		'has':                      static_native_function('Reflect', 'has')
		'isExtensible':             static_native_function('Reflect', 'isExtensible')
		'ownKeys':                  static_native_function('Reflect', 'ownKeys')
		'preventExtensions':        static_native_function('Reflect', 'preventExtensions')
		'set':                      static_native_function('Reflect', 'set')
		'setPrototypeOf':           static_native_function('Reflect', 'setPrototypeOf')
	}, 'Reflect')
}

fn builtin_atomics_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'add':             static_native_function('Atomics', 'add')
		'and':             static_native_function('Atomics', 'and')
		'compareExchange': static_native_function('Atomics', 'compareExchange')
		'exchange':        static_native_function('Atomics', 'exchange')
		'isLockFree':      static_native_function('Atomics', 'isLockFree')
		'load':            static_native_function('Atomics', 'load')
		'notify':          static_native_function('Atomics', 'notify')
		'or':              static_native_function('Atomics', 'or')
		'pause':           static_native_function('Atomics', 'pause')
		'store':           static_native_function('Atomics', 'store')
		'sub':             static_native_function('Atomics', 'sub')
		'wait':            static_native_function('Atomics', 'wait')
		'waitAsync':       static_native_function('Atomics', 'waitAsync')
		'xor':             static_native_function('Atomics', 'xor')
	}
	hidden[tag_key] = string_value('Atomics')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return object_value_with_prototype({}, hidden, builtin_object_prototype_object(), 'Atomics')
}

fn builtin_date_constructor() Value {
	return function_value_with_name(function_value([], []), 'Date').with_hidden_static_methods({
		'now':       static_native_function('Date', 'now')
		'parse':     static_native_function('Date', 'parse')
		'UTC':       static_native_function('Date', 'UTC')
		'prototype': builtin_date_prototype_object()
	})
}

fn builtin_object_object() Value {
	return global_native_function('Object').with_hidden_static_methods({
		'assign':                    static_native_function('Object', 'assign')
		'create':                    static_native_function('Object', 'create')
		'defineProperties':          static_native_function('Object', 'defineProperties')
		'defineProperty':            static_native_function('Object', 'defineProperty')
		'entries':                   static_native_function('Object', 'entries')
		'freeze':                    static_native_function('Object', 'freeze')
		'fromEntries':               static_native_function('Object', 'fromEntries')
		'getOwnPropertyDescriptor':  static_native_function('Object', 'getOwnPropertyDescriptor')
		'getOwnPropertyDescriptors': static_native_function('Object', 'getOwnPropertyDescriptors')
		'getOwnPropertyNames':       static_native_function('Object', 'getOwnPropertyNames')
		'getOwnPropertySymbols':     static_native_function('Object', 'getOwnPropertySymbols')
		'getPrototypeOf':            static_native_function('Object', 'getPrototypeOf')
		'groupBy':                   static_native_function('Object', 'groupBy')
		'hasOwn':                    static_native_function('Object', 'hasOwn')
		'isExtensible':              static_native_function('Object', 'isExtensible')
		'isFrozen':                  static_native_function('Object', 'isFrozen')
		'isSealed':                  static_native_function('Object', 'isSealed')
		'is':                        static_native_function('Object', 'is')
		'keys':                      static_native_function('Object', 'keys')
		'preventExtensions':         static_native_function('Object', 'preventExtensions')
		'seal':                      static_native_function('Object', 'seal')
		'setPrototypeOf':            static_native_function('Object', 'setPrototypeOf')
		'values':                    static_native_function('Object', 'values')
		'prototype':                 builtin_object_prototype_object()
	})
}

fn builtin_string_object() Value {
	return global_native_function('String').with_hidden_static_methods({
		'fromCharCode':  static_native_function('String', 'fromCharCode')
		'fromCodePoint': static_native_function('String', 'fromCodePoint')
		'raw':           static_native_function('String', 'raw')
		'prototype':     builtin_string_prototype_object()
	})
}

fn builtin_symbol_object() Value {
	return global_native_function('Symbol').with_hidden_static_methods({
		'asyncIterator':      symbol_async_iterator_value()
		'asyncDispose':       symbol_async_dispose_value()
		'dispose':            symbol_dispose_value()
		'for':                static_native_function('Symbol', 'for')
		'hasInstance':        symbol_has_instance_value()
		'isConcatSpreadable': symbol_is_concat_spreadable_value()
		'iterator':           symbol_iterator_value()
		'match':              symbol_match_value()
		'matchAll':           symbol_match_all_value()
		'replace':            symbol_replace_value()
		'search':             symbol_search_value()
		'split':              symbol_split_value()
		'species':            symbol_species_value()
		'keyFor':             static_native_function('Symbol', 'keyFor')
		'prototype':          builtin_symbol_prototype_object()
		'toPrimitive':        symbol_to_primitive_value()
		'toStringTag':        symbol_to_string_tag_value()
		'unscopables':        symbol_unscopables_value()
	})
}

fn builtin_promise_constructor() Value {
	mut hidden := {
		'all':           static_native_function('Promise', 'all')
		'allSettled':    static_native_function('Promise', 'allSettled')
		'any':           static_native_function('Promise', 'any')
		'prototype':     builtin_promise_prototype_object()
		'race':          static_native_function('Promise', 'race')
		'reject':        static_native_function('Promise', 'reject')
		'resolve':       static_native_function('Promise', 'resolve')
		'try':           static_native_function('Promise', 'try')
		'withResolvers': static_native_function('Promise', 'withResolvers')
	}
	hidden[accessor_get_key(property_key(symbol_species_value()))] = promise_species_getter()
	return function_value_with_name(function_value([], []), 'Promise').with_hidden_static_methods(hidden)
}

fn promise_constructor_reference() Value {
	return function_value_with_name(function_value([], []), 'Promise')
}

fn builtin_promise_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, {
		'catch':                                    promise_prototype_native_function('catch', 1)
		'constructor':                              promise_constructor_reference()
		'finally':                                  promise_prototype_native_function('finally', 1)
		'then':                                     promise_prototype_native_function('then', 2)
		property_key(symbol_to_string_tag_value()): string_value('Promise')
	}, builtin_object_prototype_object(), 'Promise.prototype', 'Promise.prototype')
}

fn builtin_math_object() Value {
	return object_value_with_hidden({}, {
		'E':        number_value(math.e)
		'LN2':      number_value(math.ln2)
		'LN10':     number_value(math.ln10)
		'LOG2E':    number_value(math.log2_e)
		'LOG10E':   number_value(math.log10_e)
		'PI':       number_value(math.pi)
		'SQRT1_2':  number_value(1.0 / math.sqrt2)
		'SQRT2':    number_value(math.sqrt2)
		'abs':      static_native_function('Math', 'abs')
		'acos':     static_native_function('Math', 'acos')
		'acosh':    static_native_function('Math', 'acosh')
		'asin':     static_native_function('Math', 'asin')
		'asinh':    static_native_function('Math', 'asinh')
		'atan':     static_native_function('Math', 'atan')
		'atan2':    static_native_function('Math', 'atan2')
		'atanh':    static_native_function('Math', 'atanh')
		'ceil':     static_native_function('Math', 'ceil')
		'cbrt':     static_native_function('Math', 'cbrt')
		'clz32':    static_native_function('Math', 'clz32')
		'cos':      static_native_function('Math', 'cos')
		'cosh':     static_native_function('Math', 'cosh')
		'exp':      static_native_function('Math', 'exp')
		'expm1':    static_native_function('Math', 'expm1')
		'floor':    static_native_function('Math', 'floor')
		'f16round': static_native_function('Math', 'f16round')
		'fround':   static_native_function('Math', 'fround')
		'hypot':    static_native_function('Math', 'hypot')
		'imul':     static_native_function('Math', 'imul')
		'log':      static_native_function('Math', 'log')
		'log1p':    static_native_function('Math', 'log1p')
		'log2':     static_native_function('Math', 'log2')
		'log10':    static_native_function('Math', 'log10')
		'max':      static_native_function('Math', 'max')
		'min':      static_native_function('Math', 'min')
		'pow':      static_native_function('Math', 'pow')
		'round':    static_native_function('Math', 'round')
		'sign':     static_native_function('Math', 'sign')
		'sin':      static_native_function('Math', 'sin')
		'sinh':     static_native_function('Math', 'sinh')
		'sqrt':     static_native_function('Math', 'sqrt')
		'tan':      static_native_function('Math', 'tan')
		'tanh':     static_native_function('Math', 'tanh')
		'trunc':    static_native_function('Math', 'trunc')
	}, 'Math')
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
		'isFinite':          static_native_function('Number', 'isFinite')
		'isInteger':         static_native_function('Number', 'isInteger')
		'isNaN':             static_native_function('Number', 'isNaN')
		'isSafeInteger':     static_native_function('Number', 'isSafeInteger')
		'parseFloat':        static_native_function('Number', 'parseFloat')
		'parseInt':          static_native_function('Number', 'parseInt')
		'prototype':         builtin_number_prototype_object()
	})
}

fn builtin_boolean_object() Value {
	return global_native_function('Boolean').with_hidden_static_methods({
		'prototype': builtin_boolean_prototype_object()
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
