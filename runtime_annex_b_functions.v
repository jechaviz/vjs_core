module veloscript_core

fn (mut runtime Runtime) predeclare_annex_b_functions(body []Stmt) {
	if runtime.strict_mode {
		return
	}
	for name in lexical_declared_names(body) {
		runtime.scopes[runtime.scopes.len - 1].annex_b_blocked[name] = true
	}
	mut names := []string{}
	append_annex_b_function_names(mut names, body, runtime.annex_b_parameter_blocked_names())
	for name in names {
		runtime.declare_var_if_missing(name, undefined_value())
		if runtime.annex_b_function_var_scope_is_global() {
			runtime.sync_global_nonconfigurable_binding_property(name, runtime.global_scope_binding_value(name) or {
				undefined_value()
			})
		}
	}
}

fn (runtime Runtime) annex_b_function_var_scope_is_global() bool {
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if !runtime.scopes[offset].is_block {
			return offset == 0
		}
	}
	return false
}

fn (runtime Runtime) annex_b_parameter_blocked_names() []string {
	mut names := []string{}
	for name, blocked in runtime.annex_b_param_blocked {
		if blocked {
			names << name
		}
	}
	return names
}

fn lexical_declared_names(body []Stmt) []string {
	mut names := []string{}
	for stmt in body {
		match stmt.kind {
			.var_decl {
				if stmt.mode == 'let' || stmt.mode == 'const' || stmt.mode == 'using'
					|| stmt.mode == 'await_using' {
					names << stmt.name
				}
			}
			.destructuring_decl {
				if stmt.mode == 'let' || stmt.mode == 'const' || stmt.mode == 'using'
					|| stmt.mode == 'await_using' {
					names << binding_pattern_bound_names(stmt.target)
				}
			}
			.class_decl {
				names << stmt.name
			}
			.for_stmt {
				names << lexical_declared_names(stmt.init)
			}
			.with_stmt {
				names << lexical_declared_names(stmt.body)
			}
			.for_each_stmt {
				if stmt.declare && stmt.mode != 'var' {
					if stmt.target.kind == .empty {
						names << stmt.name
					} else {
						names << binding_pattern_bound_names(stmt.target)
					}
				}
			}
			else {}
		}
	}
	return names
}

fn append_annex_b_function_names(mut names []string, body []Stmt, blocked []string) {
	append_annex_b_direct_function_names(mut names, body, blocked)
	nested_blocked := merged_names(merged_names(blocked, lexical_declared_names(body)),
		direct_function_declared_names(body))
	for stmt in body {
		match stmt.kind {
			.block, .with_stmt {
				append_annex_b_function_names(mut names, stmt.body, nested_blocked)
			}
			.if_stmt {
				append_annex_b_function_names(mut names, stmt.body, nested_blocked)
				append_annex_b_function_names(mut names, stmt.else_body, nested_blocked)
			}
			.switch_stmt {
				for item in stmt.cases {
					append_annex_b_function_names(mut names, item.body, merged_names(nested_blocked,
						lexical_declared_names(item.body)))
				}
			}
			.try_stmt {
				append_annex_b_function_names(mut names, stmt.body, nested_blocked)
				catch_blocked := if stmt.target.kind != .empty {
					merged_names(nested_blocked, binding_pattern_bound_names(stmt.target))
				} else {
					nested_blocked
				}
				append_annex_b_function_names(mut names, stmt.else_body, catch_blocked)
				append_annex_b_function_names(mut names, stmt.post, nested_blocked)
			}
			else {}
		}
	}
}

fn append_annex_b_direct_function_names(mut names []string, body []Stmt, blocked []string) {
	for stmt in body {
		if stmt.kind == .func_decl && stmt.name !in blocked {
			names << stmt.name
		}
	}
}

fn direct_function_declared_names(body []Stmt) []string {
	mut names := []string{}
	for stmt in body {
		if stmt.kind == .func_decl && stmt.name !in names {
			names << stmt.name
		}
	}
	return names
}

fn body_contains_function_declaration(body []Stmt) bool {
	for stmt in body {
		match stmt.kind {
			.func_decl {
				return true
			}
			.block, .while_stmt, .with_stmt, .do_while_stmt, .for_each_stmt {
				if body_contains_function_declaration(stmt.body) {
					return true
				}
			}
			.if_stmt {
				if body_contains_function_declaration(stmt.body)
					|| body_contains_function_declaration(stmt.else_body) {
					return true
				}
			}
			.for_stmt {
				if body_contains_function_declaration(stmt.init)
					|| body_contains_function_declaration(stmt.body)
					|| body_contains_function_declaration(stmt.post) {
					return true
				}
			}
			.switch_stmt {
				for item in stmt.cases {
					if body_contains_function_declaration(item.body) {
						return true
					}
				}
			}
			.try_stmt {
				if body_contains_function_declaration(stmt.body)
					|| body_contains_function_declaration(stmt.else_body)
					|| body_contains_function_declaration(stmt.post) {
					return true
				}
			}
			else {}
		}
	}
	return false
}

fn binding_pattern_bound_names(pattern Expr) []string {
	match pattern.kind {
		.identifier {
			return [pattern.value]
		}
		.object, .array {
			mut names := []string{}
			for arg in pattern.args {
				names << binding_pattern_bound_names(arg)
			}
			return names
		}
		.spread {
			if pattern.args.len == 0 {
				return []
			}
			return binding_pattern_bound_names(pattern.args[0])
		}
		else {
			return []
		}
	}
}

fn merged_names(left []string, right []string) []string {
	mut out := left.clone()
	for name in right {
		if name !in out {
			out << name
		}
	}
	return out
}

fn (runtime Runtime) annex_b_function_var_binding_allowed(name string) bool {
	if runtime.annex_b_param_blocked[name] or { false } {
		return false
	}
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if runtime.scopes[offset].annex_b_blocked[name] or { false } {
			return false
		}
		if offset != runtime.scopes.len - 1 && runtime.scopes[offset].annex_b_child_blocked[name] or {
			false
		} {
			return false
		}
		if !runtime.scopes[offset].is_block {
			return true
		}
	}
	return true
}

fn (mut runtime Runtime) function_declaration_value(stmt Stmt) Value {
	value := match stmt.mode {
		'generator' {
			runtime.scoped_generator_function_value(stmt.params, stmt.defaults, stmt.rest,
				stmt.body)
		}
		'async' {
			runtime.scoped_async_function_value(stmt.params, stmt.defaults, stmt.rest, stmt.body)
		}
		'async_generator' {
			runtime.scoped_async_generator_function_value(stmt.params, stmt.defaults, stmt.rest,
				stmt.body)
		}
		else {
			runtime.scoped_function_value(stmt.params, stmt.defaults, stmt.rest, stmt.body)
		}
	}

	return function_with_parsed_source(function_value_with_name_property(value, stmt.name),
		stmt.source)
}
