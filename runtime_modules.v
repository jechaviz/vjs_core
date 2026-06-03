module veloscript_core

fn (mut runtime Runtime) bind_static_imports(stmts []Stmt) ! {
	for stmt in stmts {
		match stmt.mode {
			'import_side_effect' {
				runtime.module_namespace(stmt.name)!
			}
			'import_named' {
				namespace := runtime.module_namespace(stmt.name)!
				for spec in stmt.imports {
					runtime.bind_import_spec(namespace, spec)!
				}
			}
			'import_namespace' {
				namespace := runtime.module_namespace(stmt.name)!
				if stmt.imports.len > 0 {
					runtime.declare_const(stmt.imports[0].local, namespace)
				}
			}
			'import_source' {
				if stmt.imports.len > 0 {
					runtime.declare_const(stmt.imports[0].local,
						runtime.module_source_object(stmt.name)!)
				}
			}
			else {}
		}
	}
}

fn (mut runtime Runtime) bind_import_spec(namespace Value, spec ModuleImportSpec) ! {
	if spec.imported == '*' {
		runtime.declare_const(spec.local, namespace)
		return
	}
	if namespace.text == 'MissingModule' {
		if runtime.strict_modules {
			return error('module not found')
		}
		runtime.declare_const(spec.local, undefined_value())
		return
	}
	value := object_property_lookup(namespace, spec.imported)
	if value.kind == .undefined && !has_own_property(namespace, spec.imported) {
		return error('module export ${spec.imported} missing')
	}
	runtime.declare_const(spec.local, value)
}

fn (mut runtime Runtime) module_namespace(source string) !Value {
	if cached := runtime.module_cache[source] {
		return cached
	}
	module_source := runtime.modules[source] or {
		if runtime.strict_modules {
			return error('module not found ${source}')
		}
		return object_value_with_text({}, 'MissingModule')
	}
	runtime.policy.validate_source(module_source)!
	mut module_runtime := new_runtime_with_module_config(runtime.policy, runtime.dom,
		runtime.modules, source, runtime.strict_modules)!
	program := parse(module_source)!
	module_runtime.eval_program(program)!
	namespace := module_runtime.export_namespace(program.stmts)!
	runtime.module_cache[source] = namespace
	return namespace
}

fn (mut runtime Runtime) module_source_object(source string) !Value {
	if cached := runtime.module_source_cache[source] {
		return cached
	}
	module_source := runtime.modules[source] or {
		if runtime.strict_modules {
			return error('module not found ${source}')
		}
		object := runtime.module_source_object_value(source)
		runtime.module_source_cache[source] = object
		return object
	}
	runtime.policy.validate_source(module_source)!
	parse(module_source)!
	object := runtime.module_source_object_value(source)
	runtime.module_source_cache[source] = object
	return object
}

fn (mut runtime Runtime) export_namespace(stmts []Stmt) !Value {
	mut fields := map[string]Value{}
	for stmt in stmts {
		if stmt.export_as != '' {
			fields[stmt.export_as] = runtime.lookup(stmt.name)!
		}
		if stmt.mode == 'export_star' {
			namespace := runtime.module_namespace(stmt.name)!
			for key, value in namespace.fields {
				if key != 'default' {
					fields[key] = value
				}
			}
		}
		for spec in stmt.exports {
			if spec.source != '' {
				namespace := runtime.module_namespace(spec.source)!
				if spec.local == '*' {
					fields[spec.exported] = namespace
				} else {
					value := object_property_lookup(namespace, spec.local)
					if value.kind == .undefined && !has_own_property(namespace, spec.local) {
						return error('module export ${spec.local} missing')
					}
					fields[spec.exported] = value
				}
			} else {
				fields[spec.exported] = runtime.lookup(spec.local)!
			}
		}
	}
	return object_value_with_text(fields, 'Module')
}
