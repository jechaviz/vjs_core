module veloscript_core

struct StringSymbolMethodResult {
	handled bool
	value   Value
}

fn unhandled_string_symbol_method() StringSymbolMethodResult {
	return StringSymbolMethodResult{}
}

fn handled_string_symbol_method(value Value) StringSymbolMethodResult {
	return StringSymbolMethodResult{
		handled: true
		value:   value
	}
}

fn (mut runtime Runtime) call_string_symbol_method(target Value, symbol Value, args []Value) !StringSymbolMethodResult {
	if target.is_nullish() {
		return unhandled_string_symbol_method()
	}
	method := runtime.object_get_property_value(target, property_key(symbol))!
	if method.kind == .undefined {
		return unhandled_string_symbol_method()
	}
	if !is_callable(method) {
		return handled_string_symbol_method(runtime.throw_type_error('string symbol method is not callable'))
	}
	return handled_string_symbol_method(runtime.call_callable_value(method, args, target)!)
}
