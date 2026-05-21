module veloscript_core

import math

fn builtin_math_object() Value {
	return object_value({
		'E':       number_value(math.e)
		'LN2':     number_value(math.ln2)
		'LN10':    number_value(math.ln10)
		'LOG2E':   number_value(math.log2_e)
		'LOG10E':  number_value(math.log10_e)
		'PI':      number_value(math.pi)
		'SQRT1_2': number_value(1.0 / math.sqrt2)
		'SQRT2':   number_value(math.sqrt2)
	})
}

fn builtin_number_object() Value {
	return object_value({
		'EPSILON':           number_value(math.epsilon)
		'MAX_SAFE_INTEGER':  number_value(js_max_safe_integer)
		'MAX_VALUE':         number_value(math.max_f64)
		'MIN_SAFE_INTEGER':  number_value(-js_max_safe_integer)
		'MIN_VALUE':         number_value(number_min_value())
		'NEGATIVE_INFINITY': negative_infinity_value()
		'NaN':               nan_value()
		'POSITIVE_INFINITY': positive_infinity_value()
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
