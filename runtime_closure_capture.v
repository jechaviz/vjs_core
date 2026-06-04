module veloscript_core

fn (runtime Runtime) capture_closure() map[string]Value {
	mut values := map[string]Value{}
	for index, scope in runtime.scopes {
		if index == 0 {
			continue
		}
		if !scope.is_closure {
			continue
		}
		for name, value in scope.values {
			values[name] = value
		}
	}
	for index, scope in runtime.scopes {
		if index == 0 {
			continue
		}
		if scope.is_closure {
			continue
		}
		for name, value in scope.values {
			values[name] = value
		}
	}
	return values
}

fn (runtime Runtime) capture_function_closure(params []string, defaults []Expr, rest string, body []Stmt) map[string]Value {
	if function_requires_full_closure(defaults, body) {
		return runtime.capture_closure()
	}
	names := function_capture_names(params, defaults, rest, body)
	if runtime.policy.test262_harness_accelerators && runtime.call_depth == 0
		&& runtime.capture_names_resolve_in_active_scope(names) {
		return map[string]Value{}
	}
	return runtime.capture_closure_names(names)
}

fn (runtime Runtime) capture_names_resolve_in_active_scope(names []string) bool {
	if names.len == 0 || runtime.scopes.len <= 1 {
		return true
	}
	active_index := runtime.scopes.len - 1
	if runtime.scopes[active_index].is_closure {
		return false
	}
	for name in names {
		if _ := runtime.scopes[active_index].values[name] {
			return false
		}
		if _ := runtime.scopes[0].values[name] {
			continue
		}
		return false
	}
	return true
}

fn (runtime Runtime) capture_closure_names(names []string) map[string]Value {
	mut values := map[string]Value{}
	for name in names {
		if value := runtime.current_live_binding(name) {
			values[name] = value
			continue
		}
		for offset := runtime.scopes.len - 1; offset > 0; offset-- {
			if !runtime.scopes[offset].is_closure {
				continue
			}
			if value := runtime.scopes[offset].values[name] {
				values[name] = value
				break
			}
		}
	}
	return values
}
