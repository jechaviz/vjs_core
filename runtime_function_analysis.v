module veloscript_core

fn function_uses_arguments(defaults []Expr, body []Stmt) bool {
	for default_expr in defaults {
		if expr_uses_identifier(default_expr, 'arguments') {
			return true
		}
	}
	return stmts_use_identifier(body, 'arguments')
}

fn function_requires_full_closure(defaults []Expr, body []Stmt) bool {
	for default_expr in defaults {
		if expr_uses_identifier(default_expr, 'eval') {
			return true
		}
	}
	return stmts_use_identifier(body, 'eval')
}

fn function_capture_names(params []string, defaults []Expr, rest string, body []Stmt) []string {
	mut used := map[string]bool{}
	for default_expr in defaults {
		collect_expr_capture_names(mut used, default_expr)
	}
	collect_stmt_capture_names(mut used, body)
	local := function_local_names(params, rest, body)
	mut names := []string{}
	for name, _ in used {
		if name in local {
			continue
		}
		names << name
	}
	return names
}

fn function_local_names(params []string, rest string, body []Stmt) map[string]bool {
	mut names := map[string]bool{}
	for param in params {
		names[param] = true
	}
	if rest != '' {
		names[rest] = true
	}
	names['arguments'] = true
	names['this'] = true
	names[new_target_binding_name] = true
	for name in var_declared_names(body) {
		names[name] = true
	}
	for name in lexical_declared_names(body) {
		names[name] = true
	}
	for name in direct_function_declared_names(body) {
		names[name] = true
	}
	return names
}

fn collect_stmt_capture_names(mut used map[string]bool, body []Stmt) {
	for stmt in body {
		collect_single_stmt_capture_names(mut used, stmt)
	}
}

fn collect_single_stmt_capture_names(mut used map[string]bool, stmt Stmt) {
	if stmt.value.kind != .empty {
		collect_expr_capture_names(mut used, stmt.value)
	}
	if stmt.target.kind != .empty {
		collect_expr_capture_names(mut used, stmt.target)
	}
	for init in stmt.init {
		collect_single_stmt_capture_names(mut used, init)
	}
	for post in stmt.post {
		collect_single_stmt_capture_names(mut used, post)
	}
	match stmt.kind {
		.func_decl {
			for name in function_capture_names(stmt.params, stmt.defaults, stmt.rest, stmt.body) {
				used[name] = true
			}
		}
		else {
			collect_stmt_capture_names(mut used, stmt.body)
		}
	}

	collect_stmt_capture_names(mut used, stmt.else_body)
	for case in stmt.cases {
		if case.test.kind != .empty {
			collect_expr_capture_names(mut used, case.test)
		}
		collect_stmt_capture_names(mut used, case.body)
	}
}

fn collect_expr_capture_names(mut used map[string]bool, expr Expr) {
	if expr.kind == .identifier {
		used[expr.value] = true
	}
	if expr.kind == .template || expr.kind == .tagged_template {
		collect_template_capture_names(mut used, expr.value)
	}
	if expr.kind == .literal
		&& expr.value in ['__function__', '__arrow_function__', '__generator__', '__async_function__', '__async_arrow_function__', '__async_generator__'] {
		for name in function_capture_names(expr.params, expr.defaults, expr.rest, expr.body) {
			used[name] = true
		}
		return
	}
	for arg in expr.args {
		collect_expr_capture_names(mut used, arg)
	}
	for key_expr in expr.key_exprs {
		collect_expr_capture_names(mut used, key_expr)
	}
	for default_expr in expr.defaults {
		collect_expr_capture_names(mut used, default_expr)
	}
	for item in expr.body {
		collect_single_stmt_capture_names(mut used, item)
	}
	for method in expr.methods {
		if method.name_expr.kind != .empty {
			collect_expr_capture_names(mut used, method.name_expr)
		}
		for name in function_capture_names(method.params, method.defaults, method.rest, method.body) {
			used[name] = true
		}
	}
	for field in expr.fields {
		if field.name_expr.kind != .empty {
			collect_expr_capture_names(mut used, field.name_expr)
		}
		if field.value.kind != .empty {
			collect_expr_capture_names(mut used, field.value)
		}
	}
}

fn collect_template_capture_names(mut used map[string]bool, raw string) {
	parts := template_parts(raw) or { return }
	for source in parts.expressions {
		collect_template_expression_capture_names(mut used, source)
	}
}

fn collect_template_expression_capture_names(mut used map[string]bool, source string) {
	tokens := lex(source) or { return }
	for index, tok in tokens {
		if tok.kind != .name {
			continue
		}
		if template_capture_ignored_name(tok.lit) || template_capture_property_name(tokens, index) {
			continue
		}
		used[tok.lit] = true
	}
}

fn template_capture_ignored_name(name string) bool {
	return name in ['await', 'break', 'case', 'catch', 'class', 'const', 'continue', 'debugger',
		'default', 'delete', 'do', 'else', 'export', 'extends', 'finally', 'for', 'function', 'if',
		'import', 'in', 'instanceof', 'let', 'new', 'return', 'static', 'super', 'switch', 'throw',
		'try', 'typeof', 'var', 'void', 'while', 'with', 'yield', 'true', 'false', 'null',
		'undefined']
}

fn template_capture_property_name(tokens []Token, index int) bool {
	prev := template_capture_previous_token(tokens, index)
	next := template_capture_next_token(tokens, index)
	if prev.kind in [.dot, .question_dot, .hash] {
		return true
	}
	if next.kind == .colon && prev.kind in [.lbrace, .comma] {
		return true
	}
	return false
}

fn template_capture_previous_token(tokens []Token, index int) Token {
	if index <= 0 {
		return token(.eof, '', 0)
	}
	return tokens[index - 1]
}

fn template_capture_next_token(tokens []Token, index int) Token {
	next := index + 1
	if next >= tokens.len {
		return token(.eof, '', 0)
	}
	return tokens[next]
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
	if (expr.kind == .template || expr.kind == .tagged_template)
		&& template_uses_identifier(expr.value, name) {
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

fn template_uses_identifier(raw string, name string) bool {
	parts := template_parts(raw) or { return false }
	for source in parts.expressions {
		mut used := map[string]bool{}
		collect_template_expression_capture_names(mut used, source)
		if name in used {
			return true
		}
	}
	return false
}
