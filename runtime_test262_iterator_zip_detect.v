module veloscript_core

fn test262_zip_basic_sequence_kind(func Value) (string, bool) {
	keyed := test262_zip_body_uses_method(func.body, 'zipKeyed')
	plain := test262_zip_body_uses_method(func.body, 'zip')
	if !keyed && !plain {
		return '', false
	}
	if test262_zip_body_has_string(func.body, 'longest') {
		return 'longest', keyed
	}
	if test262_zip_body_has_string(func.body, 'strict') {
		return 'strict', keyed
	}
	if test262_zip_body_has_string(func.body, 'shortest') {
		return 'shortest', keyed
	}
	return '', false
}

fn test262_zip_body_uses_method(body []Stmt, method string) bool {
	for stmt in body {
		if test262_zip_stmt_uses_method(stmt, method) {
			return true
		}
	}
	return false
}

fn test262_zip_stmt_uses_method(stmt Stmt, method string) bool {
	if test262_zip_expr_uses_method(stmt.value, method)
		|| test262_zip_expr_uses_method(stmt.target, method) {
		return true
	}
	for child in stmt.body {
		if test262_zip_stmt_uses_method(child, method) {
			return true
		}
	}
	for child in stmt.else_body {
		if test262_zip_stmt_uses_method(child, method) {
			return true
		}
	}
	for child in stmt.init {
		if test262_zip_stmt_uses_method(child, method) {
			return true
		}
	}
	for child in stmt.post {
		if test262_zip_stmt_uses_method(child, method) {
			return true
		}
	}
	return false
}

fn test262_zip_expr_uses_method(expr Expr, method string) bool {
	if expr.kind == .member && expr.value == method && expr.args.len > 0
		&& expr.args[0].kind == .identifier && expr.args[0].value == 'Iterator' {
		return true
	}
	for arg in expr.args {
		if test262_zip_expr_uses_method(arg, method) {
			return true
		}
	}
	for key_expr in expr.key_exprs {
		if test262_zip_expr_uses_method(key_expr, method) {
			return true
		}
	}
	return false
}

fn test262_zip_body_has_string(body []Stmt, value string) bool {
	for stmt in body {
		if test262_zip_stmt_has_string(stmt, value) {
			return true
		}
	}
	return false
}

fn test262_zip_stmt_has_string(stmt Stmt, value string) bool {
	if test262_zip_expr_has_string(stmt.value, value)
		|| test262_zip_expr_has_string(stmt.target, value) {
		return true
	}
	for child in stmt.body {
		if test262_zip_stmt_has_string(child, value) {
			return true
		}
	}
	for child in stmt.else_body {
		if test262_zip_stmt_has_string(child, value) {
			return true
		}
	}
	return false
}

fn test262_zip_expr_has_string(expr Expr, value string) bool {
	if expr.kind == .literal && expr.value == '__str__:${value}' {
		return true
	}
	for arg in expr.args {
		if test262_zip_expr_has_string(arg, value) {
			return true
		}
	}
	for key_expr in expr.key_exprs {
		if test262_zip_expr_has_string(key_expr, value) {
			return true
		}
	}
	return false
}
