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

fn (mut runtime Runtime) declare(name string, value Value) {
	if runtime.scopes.len == 0 {
		runtime.scopes << Scope{}
	}
	last := runtime.scopes.len - 1
	runtime.scopes[last].values[name] = value
}

fn (mut runtime Runtime) declare_var(name string, value Value) {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if !runtime.scopes[offset].is_block {
			runtime.scopes[offset].values[name] = value
			return
		}
	}
	runtime.declare(name, value)
}

fn (mut runtime Runtime) declare_mode(mode string, name string, value Value) {
	if mode == 'let' || mode == 'const' {
		runtime.declare(name, value)
		return
	}
	runtime.declare_var(name, value)
}

fn (mut runtime Runtime) assign_identifier(name string, value Value) !Value {
	if runtime.strict_mode && !runtime.has_binding(name) {
		return error('strict mode assignment to undeclared name ${name}')
	}
	return runtime.assign_name(name, value)
}

fn (mut runtime Runtime) assign_name(name string, value Value) Value {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if _ := runtime.scopes[offset].values[name] {
			runtime.scopes[offset].values[name] = value
			return value
		}
	}
	runtime.declare_var(name, value)
	return value
}
