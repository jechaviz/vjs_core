module veloscript_core

struct FunctionActivation {
	func   Value
	strict bool
}

fn (mut runtime Runtime) function_caller_property_value(target Value) !Value {
	if target.kind !in [.func, .native_func] {
		return undefined_value()
	}
	for index := runtime.function_call_stack.len - 1; index >= 0; index-- {
		activation := runtime.function_call_stack[index]
		if !function_activation_matches(activation.func, target) {
			continue
		}
		if activation.strict {
			return runtime.throw_type_error('Function caller is restricted for strict functions')
		}
		if index == 0 {
			return null_value()
		}
		caller := runtime.function_call_stack[index - 1]
		if caller.strict {
			return runtime.throw_type_error('Function caller is restricted for strict callers')
		}
		return caller.func
	}
	return null_value()
}

fn function_activation_matches(left Value, right Value) bool {
	if same_function_identity(left, right) {
		return true
	}
	return function_identity(left) == none && function_identity(right) == none
		&& left.display() == right.display()
}
