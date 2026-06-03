module veloscript_core

fn static_native_function_length(owner string, method string) int {
	return match owner {
		'Array' { array_static_function_length(method) }
		'ArrayBuffer' { array_buffer_static_function_length(method) }
		'Atomics' { atomics_static_function_length(method) }
		'BigInt' { bigint_static_function_length(method) }
		'Date' { date_static_function_length(method) }
		'Error' { error_static_function_length(method) }
		'Iterator' { iterator_static_function_length(method) }
		'JSON' { json_static_function_length(method) }
		'Map' { map_static_function_length(method) }
		'Math' { math_static_function_length(method) }
		'Number' { number_static_function_length(method) }
		'Object' { object_static_function_length(method) }
		'Promise' { promise_static_function_length(method) }
		'Proxy' { proxy_static_function_length(method) }
		'Reflect' { reflect_static_function_length(method) }
		'RegExp' { regexp_static_function_length(method) }
		'String' { string_static_function_length(method) }
		'Symbol' { symbol_static_function_length(method) }
		temporal_duration_name { temporal_duration_static_length(method) }
		temporal_instant_name { temporal_instant_static_length(method) }
		temporal_plain_date_name { temporal_plain_date_static_length(method) }
		temporal_plain_time_name { temporal_plain_time_static_length(method) }
		temporal_plain_date_time_name { temporal_plain_date_time_static_length(method) }
		temporal_zoned_date_time_name { temporal_zoned_date_time_static_length(method) }
		else { typed_array_static_function_length(method) }
	}
}

fn array_static_function_length(method string) int {
	return match method {
		'from', 'fromAsync', 'isArray' { 1 }
		else { 0 }
	}
}

fn array_buffer_static_function_length(method string) int {
	return match method {
		'isView' { 1 }
		else { 0 }
	}
}

fn atomics_static_function_length(method string) int {
	return match method {
		'compareExchange', 'wait', 'waitAsync' { 4 }
		'notify' { 3 }
		'add', 'and', 'exchange', 'or', 'store', 'sub', 'xor' { 3 }
		'load' { 2 }
		'isLockFree' { 1 }
		else { 0 }
	}
}

fn bigint_static_function_length(method string) int {
	return match method {
		'asIntN', 'asUintN' { 2 }
		else { 0 }
	}
}

fn date_static_function_length(method string) int {
	return match method {
		'UTC' { 7 }
		'parse' { 1 }
		else { 0 }
	}
}

fn error_static_function_length(method string) int {
	return match method {
		'isError' { 1 }
		else { 0 }
	}
}

fn iterator_static_function_length(method string) int {
	return match method {
		'from', 'zip', 'zipKeyed' { 1 }
		else { 0 }
	}
}

fn json_static_function_length(method string) int {
	return match method {
		'parse' { 2 }
		'stringify' { 3 }
		'isRawJSON', 'rawJSON' { 1 }
		else { 0 }
	}
}

fn map_static_function_length(method string) int {
	return match method {
		'groupBy' { 2 }
		else { 0 }
	}
}

fn math_static_function_length(method string) int {
	return match method {
		'atan2', 'hypot', 'imul', 'max', 'min', 'pow' {
			2
		}
		'abs', 'acos', 'acosh', 'asin', 'asinh', 'atan', 'atanh', 'cbrt', 'ceil', 'clz32', 'cos',
		'cosh', 'exp', 'expm1', 'f16round', 'floor', 'fround', 'log', 'log1p', 'log2', 'log10',
		'round', 'sign', 'sin', 'sinh', 'sqrt', 'sumPrecise', 'tan', 'tanh', 'trunc' {
			1
		}
		else {
			0
		}
	}
}

fn number_static_function_length(method string) int {
	return match method {
		'parseInt' { 2 }
		'isFinite', 'isInteger', 'isNaN', 'isSafeInteger', 'parseFloat' { 1 }
		else { 0 }
	}
}

fn object_static_function_length(method string) int {
	return match method {
		'assign', 'create', 'defineProperties', 'getOwnPropertyDescriptor', 'groupBy', 'hasOwn',
		'is', 'setPrototypeOf' {
			2
		}
		'defineProperty' {
			3
		}
		'entries', 'freeze', 'fromEntries', 'getOwnPropertyDescriptors', 'getOwnPropertyNames',
		'getOwnPropertySymbols', 'getPrototypeOf', 'isExtensible', 'isFrozen', 'isSealed', 'keys',
		'preventExtensions', 'seal', 'values' {
			1
		}
		else {
			0
		}
	}
}

fn promise_static_function_length(method string) int {
	return match method {
		'all', 'allSettled', 'any', 'race', 'reject', 'resolve', 'try' { 1 }
		else { 0 }
	}
}

fn proxy_static_function_length(method string) int {
	return match method {
		'revocable' { 2 }
		else { 0 }
	}
}

fn reflect_static_function_length(method string) int {
	return match method {
		'apply', 'defineProperty', 'set' {
			3
		}
		'construct', 'deleteProperty', 'get', 'getOwnPropertyDescriptor', 'has', 'setPrototypeOf' {
			2
		}
		'getPrototypeOf', 'isExtensible', 'ownKeys', 'preventExtensions' {
			1
		}
		else {
			0
		}
	}
}

fn regexp_static_function_length(method string) int {
	return match method {
		'escape' { 1 }
		else { 0 }
	}
}

fn string_static_function_length(method string) int {
	return match method {
		'fromCharCode', 'fromCodePoint', 'raw' { 1 }
		else { 0 }
	}
}

fn symbol_static_function_length(method string) int {
	return match method {
		'for', 'keyFor' { 1 }
		else { 0 }
	}
}

fn typed_array_static_function_length(method string) int {
	return match method {
		'from', 'fromAsync', 'fromBase64', 'fromHex' { 1 }
		else { 0 }
	}
}
