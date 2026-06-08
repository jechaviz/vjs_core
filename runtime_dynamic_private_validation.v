module veloscript_core

fn validate_dynamic_function_private_identifiers(stmt Stmt) ! {
	private_names := map[string]bool{}
	for default_expr in stmt.defaults {
		if dynamic_expr_has_invalid_private_identifier(default_expr, private_names) {
			return error('invalid private identifier')
		}
	}
	if stmt.rest != '' && is_private_name(stmt.rest) {
		return error('invalid private identifier')
	}
	if dynamic_stmts_have_invalid_private_identifier(stmt.body, private_names) {
		return error('invalid private identifier')
	}
}

fn dynamic_stmts_have_invalid_private_identifier(stmts []Stmt, private_names map[string]bool) bool {
	for stmt in stmts {
		if dynamic_stmt_has_invalid_private_identifier(stmt, private_names) {
			return true
		}
	}
	return false
}

fn dynamic_stmt_has_invalid_private_identifier(stmt Stmt, private_names map[string]bool) bool {
	if stmt.kind == .class_decl {
		return dynamic_class_stmt_has_invalid_private_identifier(stmt, private_names)
	}
	if stmt.value.kind != .empty
		&& dynamic_expr_has_invalid_private_identifier(stmt.value, private_names) {
		return true
	}
	if stmt.target.kind != .empty
		&& dynamic_expr_has_invalid_private_identifier(stmt.target, private_names) {
		return true
	}
	for init in stmt.init {
		if dynamic_stmt_has_invalid_private_identifier(init, private_names) {
			return true
		}
	}
	for post in stmt.post {
		if dynamic_stmt_has_invalid_private_identifier(post, private_names) {
			return true
		}
	}
	if dynamic_stmts_have_invalid_private_identifier(stmt.body, private_names) {
		return true
	}
	if dynamic_stmts_have_invalid_private_identifier(stmt.else_body, private_names) {
		return true
	}
	for case in stmt.cases {
		if case.test.kind != .empty
			&& dynamic_expr_has_invalid_private_identifier(case.test, private_names) {
			return true
		}
		if dynamic_stmts_have_invalid_private_identifier(case.body, private_names) {
			return true
		}
	}
	return false
}

fn dynamic_expr_has_invalid_private_identifier(expr Expr, private_names map[string]bool) bool {
	if (expr.kind == .member || expr.kind == .optional_member) && is_private_name(expr.value) {
		return expr.value !in private_names
	}
	if expr.kind == .literal {
		private_name := dynamic_private_literal_name(expr)
		if private_name != '' && private_name !in private_names {
			return true
		}
	}
	if expr.kind == .class_expr {
		return dynamic_class_expr_has_invalid_private_identifier(expr, private_names)
	}
	if dynamic_function_expr_has_invalid_private_identifier(expr, private_names) {
		return true
	}
	for arg in expr.args {
		if dynamic_expr_has_invalid_private_identifier(arg, private_names) {
			return true
		}
	}
	for key_expr in expr.key_exprs {
		if dynamic_expr_has_invalid_private_identifier(key_expr, private_names) {
			return true
		}
	}
	for default_expr in expr.defaults {
		if dynamic_expr_has_invalid_private_identifier(default_expr, private_names) {
			return true
		}
	}
	if dynamic_stmts_have_invalid_private_identifier(expr.body, private_names) {
		return true
	}
	for method in expr.methods {
		if dynamic_class_method_has_invalid_private_identifier(method, private_names) {
			return true
		}
	}
	for field in expr.fields {
		if dynamic_class_field_has_invalid_private_identifier(field, private_names) {
			return true
		}
	}
	return false
}

fn dynamic_private_literal_name(expr Expr) string {
	if expr.value.starts_with('__str__:#') {
		return expr.value.all_after('__str__:')
	}
	return ''
}

fn dynamic_function_expr_has_invalid_private_identifier(expr Expr, private_names map[string]bool) bool {
	if expr.kind != .literal
		|| expr.value !in ['__function__', '__arrow_function__', '__generator__', '__async_function__', '__async_arrow_function__', '__async_generator__'] {
		return false
	}
	for default_expr in expr.defaults {
		if dynamic_expr_has_invalid_private_identifier(default_expr, private_names) {
			return true
		}
	}
	return dynamic_stmts_have_invalid_private_identifier(expr.body, private_names)
}

fn dynamic_class_expr_has_invalid_private_identifier(expr Expr, outer_names map[string]bool) bool {
	if expr.args.len > 0 && dynamic_expr_has_invalid_private_identifier(expr.args[0], outer_names) {
		return true
	}
	class_names := dynamic_class_private_names(expr.methods, expr.fields, outer_names)
	for default_expr in expr.defaults {
		if dynamic_expr_has_invalid_private_identifier(default_expr, class_names) {
			return true
		}
	}
	if dynamic_stmts_have_invalid_private_identifier(expr.body, class_names) {
		return true
	}
	return dynamic_class_members_have_invalid_private_identifier(expr.methods, expr.fields,
		class_names)
}

fn dynamic_class_stmt_has_invalid_private_identifier(stmt Stmt, outer_names map[string]bool) bool {
	if stmt.target.kind != .empty
		&& dynamic_expr_has_invalid_private_identifier(stmt.target, outer_names) {
		return true
	}
	class_names := dynamic_class_private_names(stmt.methods, stmt.fields, outer_names)
	for default_expr in stmt.defaults {
		if dynamic_expr_has_invalid_private_identifier(default_expr, class_names) {
			return true
		}
	}
	if dynamic_stmts_have_invalid_private_identifier(stmt.body, class_names) {
		return true
	}
	if dynamic_stmts_have_invalid_private_identifier(stmt.post, class_names) {
		return true
	}
	return dynamic_class_members_have_invalid_private_identifier(stmt.methods, stmt.fields,
		class_names)
}

fn dynamic_class_private_names(methods []ClassMethod, fields []ClassField, outer_names map[string]bool) map[string]bool {
	mut names := outer_names.clone()
	for method in methods {
		if is_private_name(method.name) {
			names[method.name] = true
		}
	}
	for field in fields {
		if is_private_name(field.name) {
			names[field.name] = true
		}
	}
	return names
}

fn dynamic_class_members_have_invalid_private_identifier(methods []ClassMethod, fields []ClassField, private_names map[string]bool) bool {
	for method in methods {
		if dynamic_class_method_has_invalid_private_identifier(method, private_names) {
			return true
		}
	}
	for field in fields {
		if dynamic_class_field_has_invalid_private_identifier(field, private_names) {
			return true
		}
	}
	return false
}

fn dynamic_class_method_has_invalid_private_identifier(method ClassMethod, private_names map[string]bool) bool {
	if method.name_expr.kind != .empty
		&& dynamic_expr_has_invalid_private_identifier(method.name_expr, private_names) {
		return true
	}
	for default_expr in method.defaults {
		if dynamic_expr_has_invalid_private_identifier(default_expr, private_names) {
			return true
		}
	}
	return dynamic_stmts_have_invalid_private_identifier(method.body, private_names)
}

fn dynamic_class_field_has_invalid_private_identifier(field ClassField, private_names map[string]bool) bool {
	if field.name_expr.kind != .empty
		&& dynamic_expr_has_invalid_private_identifier(field.name_expr, private_names) {
		return true
	}
	return field.value.kind != .empty
		&& dynamic_expr_has_invalid_private_identifier(field.value, private_names)
}
