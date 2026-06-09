module veloscript_core

fn array_constructor_static_method_name(key string) bool {
	return match key {
		'from', 'fromAsync', 'isArray', 'of' { true }
		else { false }
	}
}

fn json_static_method_name(key string) bool {
	return match key {
		'isRawJSON', 'parse', 'rawJSON', 'stringify' { true }
		else { false }
	}
}

fn reflect_static_method_name(key string) bool {
	return match key {
		'apply', 'construct', 'defineProperty', 'deleteProperty', 'get',
		'getOwnPropertyDescriptor', 'getPrototypeOf', 'has', 'isExtensible', 'ownKeys',
		'preventExtensions', 'set', 'setPrototypeOf' {
			true
		}
		else {
			false
		}
	}
}

fn atomics_static_method_name(key string) bool {
	return match key {
		'add', 'and', 'compareExchange', 'exchange', 'isLockFree', 'load', 'notify', 'or', 'pause',
		'store', 'sub', 'wait', 'waitAsync', 'xor' {
			true
		}
		else {
			false
		}
	}
}

fn object_constructor_static_method_name(key string) bool {
	return match key {
		'assign', 'create', 'defineProperties', 'defineProperty', 'entries', 'freeze',
		'fromEntries', 'getOwnPropertyDescriptor', 'getOwnPropertyDescriptors',
		'getOwnPropertyNames', 'getOwnPropertySymbols', 'getPrototypeOf', 'groupBy', 'hasOwn',
		'isExtensible', 'isFrozen', 'isSealed', 'is', 'keys', 'preventExtensions', 'seal',
		'setPrototypeOf', 'values' {
			true
		}
		else {
			false
		}
	}
}

fn symbol_constructor_static_method_name(key string) bool {
	return match key {
		'for', 'keyFor' { true }
		else { false }
	}
}

fn promise_constructor_static_method_name(key string) bool {
	return match key {
		'all', 'allSettled', 'any', 'race', 'reject', 'resolve', 'try', 'withResolvers' {
			true
		}
		else {
			false
		}
	}
}

fn promise_prototype_method_name(key string) bool {
	return match key {
		'then', 'catch', 'finally' { true }
		else { false }
	}
}

fn math_static_method_name(key string) bool {
	return match key {
		'abs', 'acos', 'acosh', 'asin', 'asinh', 'atan', 'atan2', 'atanh', 'ceil', 'cbrt', 'clz32',
		'cos', 'cosh', 'exp', 'expm1', 'floor', 'f16round', 'fround', 'hypot', 'imul', 'log',
		'log1p', 'log2', 'log10', 'max', 'min', 'pow', 'random', 'round', 'sign', 'sin', 'sinh',
		'sqrt', 'sumPrecise', 'tan', 'tanh', 'trunc' {
			true
		}
		else {
			false
		}
	}
}

fn number_constructor_static_method_name(key string) bool {
	return match key {
		'isFinite', 'isInteger', 'isNaN', 'isSafeInteger', 'parseFloat', 'parseInt' {
			true
		}
		else {
			false
		}
	}
}

fn date_constructor_static_method_name(key string) bool {
	return match key {
		'now', 'parse', 'UTC' { true }
		else { false }
	}
}
