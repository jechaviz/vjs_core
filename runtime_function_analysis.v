module veloscript_core

fn function_uses_arguments(defaults []Expr, body []Stmt) bool {
	for default_expr in defaults {
		if expr_uses_identifier(default_expr, 'arguments') {
			return true
		}
	}
	return stmts_use_identifier(body, 'arguments')
}

fn stmts_use_identifier(stmts []Stmt, name string) bool {
	for stmt in stmts {
		if stmt_uses_identifier(stmt, name) {
			return true
		}
	}
	return false
}

fn stmt_uses_identifier(stmt Stmt, name string) bool {
	if stmt.value.kind != .empty && expr_uses_identifier(stmt.value, name) {
		return true
	}
	if stmt.target.kind != .empty && expr_uses_identifier(stmt.target, name) {
		return true
	}
	for init in stmt.init {
		if stmt_uses_identifier(init, name) {
			return true
		}
	}
	for post in stmt.post {
		if stmt_uses_identifier(post, name) {
			return true
		}
	}
	for item in stmt.body {
		if stmt_uses_identifier(item, name) {
			return true
		}
	}
	for item in stmt.else_body {
		if stmt_uses_identifier(item, name) {
			return true
		}
	}
	for case in stmt.cases {
		if case.test.kind != .empty && expr_uses_identifier(case.test, name) {
			return true
		}
		if stmts_use_identifier(case.body, name) {
			return true
		}
	}
	return false
}

fn expr_uses_identifier(expr Expr, name string) bool {
	if expr.kind == .identifier && expr.value == name {
		return true
	}
	for arg in expr.args {
		if expr_uses_identifier(arg, name) {
			return true
		}
	}
	for key_expr in expr.key_exprs {
		if expr_uses_identifier(key_expr, name) {
			return true
		}
	}
	for default_expr in expr.defaults {
		if expr_uses_identifier(default_expr, name) {
			return true
		}
	}
	for stmt in expr.body {
		if stmt_uses_identifier(stmt, name) {
			return true
		}
	}
	return false
}
