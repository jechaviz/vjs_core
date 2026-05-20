module veloscript_core

fn (mut runtime Runtime) eval_block(body []Stmt) !Value {
	mut last := undefined_value()
	for child in body {
		runtime.tick()!
		last = runtime.eval_stmt(child)!
		if runtime.returning {
			break
		}
	}
	return last
}

fn (mut runtime Runtime) eval_if(stmt Stmt) !Value {
	if runtime.eval_expr(stmt.value)!.truthy() {
		return runtime.eval_block(stmt.body)
	}
	if stmt.else_body.len > 0 {
		return runtime.eval_block(stmt.else_body)
	}
	return undefined_value()
}

fn (mut runtime Runtime) eval_while(stmt Stmt) !Value {
	mut last := undefined_value()
	for runtime.eval_expr(stmt.value)!.truthy() {
		last = runtime.eval_block(stmt.body)!
		if runtime.returning {
			break
		}
	}
	return last
}

fn (mut runtime Runtime) eval_for(stmt Stmt) !Value {
	mut last := undefined_value()
	for init in stmt.init {
		runtime.tick()!
		last = runtime.eval_stmt(init)!
	}
	for stmt.value.kind == .empty || runtime.eval_expr(stmt.value)!.truthy() {
		last = runtime.eval_block(stmt.body)!
		if runtime.returning {
			break
		}
		for post in stmt.post {
			runtime.tick()!
			last = runtime.eval_stmt(post)!
		}
	}
	return last
}

fn (mut runtime Runtime) eval_return(stmt Stmt) !Value {
	if runtime.call_depth == 0 {
		return error('return outside function')
	}
	value := if stmt.value.kind == .empty {
		undefined_value()
	} else {
		runtime.eval_expr(stmt.value)!
	}
	runtime.returning = true
	runtime.return_value = value
	return value
}
