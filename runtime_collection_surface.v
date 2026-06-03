module veloscript_core

fn collection_method_length(method string) int {
	return match method {
		'set', 'getOrInsert', 'getOrInsertComputed' {
			2
		}
		'union', 'intersection', 'difference', 'symmetricDifference', 'isSubsetOf', 'isSupersetOf',
		'isDisjointFrom' {
			1
		}
		'add', 'delete', 'forEach', 'get', 'has' {
			1
		}
		else {
			0
		}
	}
}

fn collection_prototype_native_function(owner string, method string, length int) Value {
	return function_with_metadata(native_function_value('${owner}.prototype.${method}', 0), if method == 'get.size' {
		'get size'
	} else {
		method
	}, length)
}

fn collection_prototype_member_value(owner string, method string) Value {
	if method == 'constructor' {
		return collection_constructor_property(owner)
	}
	if method == accessor_get_key('size') {
		return collection_prototype_native_function(owner, 'get.size', 0)
	}
	if method == property_key(symbol_iterator_value()) {
		return if owner == 'Set' {
			collection_prototype_native_function(owner, 'values',
				collection_method_length('values'))
		} else {
			collection_prototype_native_function(owner, 'entries', 0)
		}
	}
	if owner == 'Set' && method == 'keys' {
		return collection_prototype_native_function(owner, 'values',
			collection_method_length('values'))
	}
	if collection_owner_has_prototype_method(owner, method) {
		return collection_prototype_native_function(owner, method, collection_method_length(method))
	}
	return undefined_value()
}

fn collection_owner_has_prototype_method(owner string, method string) bool {
	return match owner {
		'Set' { collection_set_prototype_method_name(method) }
		'Map' { collection_map_prototype_method_name(method) }
		'WeakSet' { collection_weak_set_prototype_method_name(method) }
		'WeakMap' { collection_weak_map_prototype_method_name(method) }
		else { false }
	}
}

fn collection_set_prototype_method_name(method string) bool {
	return match method {
		'add', 'clear', 'delete', 'entries', 'forEach', 'has', 'keys', 'values', 'union',
		'intersection', 'difference', 'symmetricDifference', 'isSubsetOf', 'isSupersetOf',
		'isDisjointFrom' {
			true
		}
		else {
			false
		}
	}
}

fn collection_map_prototype_method_name(method string) bool {
	return match method {
		'clear', 'delete', 'entries', 'forEach', 'get', 'getOrInsert', 'getOrInsertComputed',
		'has', 'keys', 'set', 'values' {
			true
		}
		else {
			false
		}
	}
}

fn collection_weak_set_prototype_method_name(method string) bool {
	return match method {
		'add', 'delete', 'has' { true }
		else { false }
	}
}

fn collection_weak_map_prototype_method_name(method string) bool {
	return match method {
		'delete', 'get', 'getOrInsert', 'getOrInsertComputed', 'has', 'set' { true }
		else { false }
	}
}

fn collection_prototype_method_names(owner string) []string {
	return match owner {
		'Map' {
			['constructor', 'size', 'clear', 'delete', 'entries', 'forEach', 'get', 'getOrInsert',
				'getOrInsertComputed', 'has', 'keys', 'set', 'values']
		}
		'Set' {
			['constructor', 'size', 'add', 'clear', 'delete', 'entries', 'forEach', 'has', 'keys',
				'values', 'union', 'intersection', 'difference', 'symmetricDifference', 'isSubsetOf',
				'isSupersetOf', 'isDisjointFrom']
		}
		else {
			[]string{}
		}
	}
}
