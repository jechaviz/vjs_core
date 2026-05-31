module veloscript_core

fn (mut runtime Runtime) predeclare_var_declarations(body []Stmt) {
	for name in var_declared_names(body) {
		runtime.declare_var_if_missing(name, undefined_value())
	}
}

fn var_declared_names(body []Stmt) []string {
	mut names := []string{}
	append_var_declared_names(mut names, body)
	return names
}

fn append_var_declared_names(mut names []string, body []Stmt) {
	for stmt in body {
		match stmt.kind {
			.var_decl {
				if stmt.mode == 'var' && stmt.name !in names {
					names << stmt.name
				}
			}
			.destructuring_decl {
				if stmt.mode == 'var' {
					append_unique_names(mut names, binding_pattern_bound_names(stmt.target))
				}
			}
			.block, .while_stmt, .with_stmt, .do_while_stmt, .for_each_stmt {
				append_var_declared_names(mut names, stmt.body)
			}
			.if_stmt {
				append_var_declared_names(mut names, stmt.body)
				append_var_declared_names(mut names, stmt.else_body)
			}
			.for_stmt {
				append_var_declared_names(mut names, stmt.init)
				append_var_declared_names(mut names, stmt.body)
				append_var_declared_names(mut names, stmt.post)
			}
			.switch_stmt {
				for item in stmt.cases {
					append_var_declared_names(mut names, item.body)
				}
			}
			.try_stmt {
				append_var_declared_names(mut names, stmt.body)
				append_var_declared_names(mut names, stmt.else_body)
				append_var_declared_names(mut names, stmt.post)
			}
			else {}
		}
	}
}

fn append_unique_names(mut names []string, values []string) {
	for name in values {
		if name !in names {
			names << name
		}
	}
}
