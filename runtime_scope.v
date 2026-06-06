module veloscript_core

fn (runtime Runtime) lookup(name string) !Value {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if value := runtime.scopes[offset].values[name] {
			return value
		}
	}
	return error('undefined name ${name}')
}

fn (runtime Runtime) has_binding(name string) bool {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if _ := runtime.scopes[offset].values[name] {
			return true
		}
	}
	return false
}

fn (runtime Runtime) binding_is_const(name string) bool {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if _ := runtime.scopes[offset].values[name] {
			return runtime.scopes[offset].consts[name] or { false }
		}
	}
	return false
}

fn (mut runtime Runtime) declare(name string, value Value) {
	if runtime.scopes.len == 0 {
		runtime.scopes << Scope{
			disposable_start: runtime.using_disposables.len
		}
	}
	bound := runtime.bound_value_for_name(name, value)
	last := runtime.scopes.len - 1
	runtime.scopes[last].values[name] = bound
	runtime.scopes[last].consts.delete(name)
	if last == 0 && is_runtime_global_object(bound) {
		runtime.track_global_object_alias(name)
	}
}

fn (mut runtime Runtime) declare_const(name string, value Value) {
	runtime.declare(name, value)
	last := runtime.scopes.len - 1
	runtime.scopes[last].consts[name] = true
}

fn (mut runtime Runtime) declare_var(name string, value Value) {
	bound := runtime.bound_value_for_name(name, value)
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if runtime.scopes[offset].annex_b_catch_var[name] or { false } {
			runtime.scopes[offset].values[name] = bound
			return
		}
		if !runtime.scopes[offset].is_block {
			runtime.scopes[offset].values[name] = bound
			runtime.scopes[offset].consts.delete(name)
			if offset == 0 {
				runtime.sync_global_binding_property(name, bound)
			}
			return
		}
	}
	runtime.declare(name, bound)
}

fn (mut runtime Runtime) declare_var_if_missing(name string, value Value) {
	bound := runtime.bound_value_for_name(name, value)
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if !runtime.scopes[offset].is_block {
			if _ := runtime.scopes[offset].values[name] {
				return
			}
			runtime.scopes[offset].values[name] = bound
			runtime.scopes[offset].consts.delete(name)
			if offset == 0 {
				runtime.sync_global_binding_property(name, bound)
			}
			return
		}
	}
	if !runtime.has_binding(name) {
		runtime.declare(name, bound)
	}
}

fn (mut runtime Runtime) declare_undefined_var_names_if_missing(names []string) {
	if names.len == 0 {
		return
	}
	value := undefined_value()
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if runtime.scopes[offset].is_block {
			continue
		}
		mut declared := []string{}
		for name in names {
			if _ := runtime.scopes[offset].values[name] {
				continue
			}
			runtime.scopes[offset].values[name] = value
			runtime.scopes[offset].consts.delete(name)
			declared << name
		}
		if offset == 0 {
			runtime.sync_global_binding_properties(declared, value)
		}
		return
	}
	for name in names {
		if !runtime.has_binding(name) {
			runtime.declare(name, value)
		}
	}
}

fn (mut runtime Runtime) declare_annex_b_function_var(name string, value Value) {
	bound := runtime.bound_value_for_name(name, value)
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if !runtime.scopes[offset].is_block {
			runtime.scopes[offset].values[name] = bound
			runtime.scopes[offset].consts.delete(name)
			if offset == 0 {
				runtime.sync_global_binding_property(name, bound)
			}
			return
		}
	}
	runtime.declare(name, bound)
}

fn (mut runtime Runtime) declare_mode(mode string, name string, value Value) {
	if mode == 'const' {
		runtime.declare_const(name, value)
		return
	}
	if mode == 'let' {
		runtime.declare(name, value)
		return
	}
	runtime.declare_var(name, value)
}

fn (mut runtime Runtime) assign_identifier(name string, value Value) !Value {
	if runtime.is_readonly_global_constant_binding(name) {
		if runtime.strict_mode {
			return runtime.throw_type_error('Cannot assign to read-only global ${name}')
		}
		return value
	}
	if runtime.binding_is_const(name) {
		return error('assignment to const name ${name}')
	}
	if runtime.strict_mode && !runtime.has_binding(name) {
		return error('strict mode assignment to undeclared name ${name}')
	}
	return runtime.assign_name(name, value)
}

fn (runtime Runtime) is_readonly_global_constant_binding(name string) bool {
	return is_readonly_global_constant_property_name(name) && runtime.scopes.len > 0
		&& name in runtime.scopes[0].values
}

fn (mut runtime Runtime) assign_name(name string, value Value) Value {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if previous := runtime.scopes[offset].values[name] {
			bound := runtime.bound_value_for_existing_name(name, value, previous)
			runtime.scopes[offset].values[name] = bound
			runtime.sync_scope_closure_binding(offset, name, bound)
			if runtime.scopes[offset].is_closure {
				runtime.propagate_closure_assignment(name, bound, offset - 1)
			}
			if offset == 0 {
				runtime.sync_global_binding_property(name, bound)
			}
			if same_value_identity(previous, bound) {
				runtime.sync_identity_aliases(previous, bound)
			}
			return bound
		}
	}
	bound := runtime.bound_value_for_name(name, value)
	runtime.declare_var(name, bound)
	return bound
}

fn (mut runtime Runtime) sync_scope_closure_binding(offset int, name string, bound Value) {
	if offset <= 0 || runtime.scopes[offset].is_closure {
		return
	}
	mut updates := map[string]Value{}
	for key, value in runtime.scopes[offset].values {
		if key == name || key in ['this', 'arguments', new_target_binding_name] {
			continue
		}
		updates[key] = runtime.value_with_closure_binding(value, name, bound)
	}
	for key, value in updates {
		runtime.scopes[offset].values[key] = value
	}
}

fn (mut runtime Runtime) propagate_closure_assignment(name string, value Value, start int) {
	for offset := start; offset >= 0; offset-- {
		if current := runtime.scopes[offset].values[name] {
			if !binding_identity_matches_or_untracked(current, value) {
				continue
			}
			runtime.scopes[offset].values[name] = value
			if runtime.scopes[offset].is_closure {
				continue
			}
			runtime.sync_scope_closure_binding(offset, name, value)
			if offset == 0 {
				runtime.sync_global_binding_property(name, value)
			}
			return
		}
		if !runtime.scopes[offset].is_closure {
			continue
		}
	}
}
