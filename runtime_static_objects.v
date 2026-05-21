module veloscript_core

import math

fn builtin_array_object() Value {
	return object_value_with_hidden({}, {
		'from':    static_native_function('Array', 'from')
		'isArray': static_native_function('Array', 'isArray')
		'of':      static_native_function('Array', 'of')
	}, 'Array')
}

fn builtin_json_object() Value {
	return object_value_with_hidden({}, {
		'parse':     static_native_function('JSON', 'parse')
		'stringify': static_native_function('JSON', 'stringify')
	}, 'JSON')
}

fn builtin_object_object() Value {
	return object_value_with_hidden({}, {
		'fromEntries': static_native_function('Object', 'fromEntries')
		'is':          static_native_function('Object', 'is')
	}, 'Object')
}

fn builtin_string_object() Value {
	return object_value_with_hidden({}, {
		'fromCharCode': static_native_function('String', 'fromCharCode')
	}, 'String')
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
		'abs':     static_native_function('Math', 'abs')
		'ceil':    static_native_function('Math', 'ceil')
		'floor':   static_native_function('Math', 'floor')
		'max':     static_native_function('Math', 'max')
		'min':     static_native_function('Math', 'min')
		'pow':     static_native_function('Math', 'pow')
		'round':   static_native_function('Math', 'round')
		'sign':    static_native_function('Math', 'sign')
		'sqrt':    static_native_function('Math', 'sqrt')
		'trunc':   static_native_function('Math', 'trunc')
	}, 'Math')
}

fn builtin_number_object() Value {
	return object_value_with_hidden({}, {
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
	}, 'Number')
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
	return native_function_value('${owner}.${method}', 0)
}
