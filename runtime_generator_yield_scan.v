module veloscript_core

fn generator_has_nested_yield(body []Stmt) bool {
	for stmt in body {
		if stmt_contains_yield(stmt, false) {
			return true
		}
	}
	return false
}

fn stmt_contains_yield(stmt Stmt, nested bool) bool {
	if stmt.kind == .yield_stmt {
		return nested
	}
	for child in stmt.body {
		if stmt_contains_yield(child, true) {
			return true
		}
	}
	for child in stmt.else_body {
		if stmt_contains_yield(child, true) {
			return true
		}
	}
	for child in stmt.init {
		if stmt_contains_yield(child, true) {
			return true
		}
	}
	for child in stmt.post {
		if stmt_contains_yield(child, true) {
			return true
		}
	}
	for item in stmt.cases {
		for child in item.body {
			if stmt_contains_yield(child, true) {
				return true
			}
		}
	}
	return false
}
