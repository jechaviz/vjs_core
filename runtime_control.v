module veloscript_core

fn (mut runtime Runtime) eval_block(body []Stmt) !Value {
	needs_scope := block_needs_scope(body)
	if needs_scope {
		runtime.scopes << Scope{
			is_block: true
		}
		runtime.hoist_functions(body)
	}
	mut last := undefined_value()
	for child in body {
		runtime.tick()!
		last = runtime.eval_stmt(child) or {
			if needs_scope {
				runtime.scopes.delete(runtime.scopes.len - 1)
			}
			return err
		}
		if runtime.returning || runtime.breaking || runtime.continuing || runtime.throwing {
			break
		}
	}
	if needs_scope {
		runtime.scopes.delete(runtime.scopes.len - 1)
	}
	return last
}

fn block_needs_scope(body []Stmt) bool {
	for stmt in body {
		if stmt.kind == .func_decl || stmt.kind == .class_decl || stmt.kind == .destructuring_decl {
			return true
		}
		if stmt.kind == .var_decl && (stmt.mode == 'let' || stmt.mode == 'const') {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) hoist_functions(body []Stmt) {
	for stmt in body {
		if stmt.kind == .func_decl {
			if runtime.policy.test262_harness_accelerators && stmt.name == 'assert' {
				runtime.declare(stmt.name, test262_native_assert_object())
				continue
			}
			value := match stmt.mode {
				'generator' {
					runtime.scoped_generator_function_value(stmt.params, stmt.defaults, stmt.rest,
						stmt.body)
				}
				'async' {
					runtime.scoped_async_function_value(stmt.params, stmt.defaults, stmt.rest,
						stmt.body)
				}
				'async_generator' {
					runtime.scoped_async_generator_function_value(stmt.params, stmt.defaults,
						stmt.rest, stmt.body)
				}
				else {
					runtime.scoped_function_value(stmt.params, stmt.defaults, stmt.rest, stmt.body)
				}
			}

			runtime.declare(stmt.name, function_value_with_name(value, stmt.name))
		}
	}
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
	runtime.loop_depth++
	for runtime.eval_expr(stmt.value)!.truthy() {
		last = runtime.eval_block(stmt.body)!
		if runtime.returning || runtime.throwing {
			break
		}
		if runtime.breaking {
			runtime.breaking = false
			break
		}
		if runtime.continuing {
			runtime.continuing = false
		}
	}
	runtime.loop_depth--
	return last
}

fn (mut runtime Runtime) eval_for(stmt Stmt) !Value {
	mut last := undefined_value()
	for init in stmt.init {
		runtime.tick()!
		last = runtime.eval_stmt(init)!
	}
	runtime.loop_depth++
	for stmt.value.kind == .empty || runtime.eval_expr(stmt.value)!.truthy() {
		last = runtime.eval_block(stmt.body)!
		if runtime.returning || runtime.throwing {
			break
		}
		if runtime.breaking {
			runtime.breaking = false
			break
		}
		if runtime.continuing {
			runtime.continuing = false
		}
		for post in stmt.post {
			runtime.tick()!
			last = runtime.eval_stmt(post)!
		}
	}
	runtime.loop_depth--
	return last
}

fn (mut runtime Runtime) eval_for_each(stmt Stmt) !Value {
	iterable := runtime.eval_expr(stmt.value)!
	values := if stmt.mode == 'await_of' {
		runtime.await_iteration_values(iterable)!
	} else {
		runtime.iteration_values(iterable, stmt.mode)!
	}
	if runtime.throwing {
		return undefined_value()
	}
	mut last := undefined_value()
	runtime.loop_depth++
	for value in values {
		if stmt.target.kind == .empty {
			runtime.assign_name(stmt.name, value)
		} else {
			runtime.bind_pattern(stmt.target, value, stmt.declare)!
		}
		last = runtime.eval_block(stmt.body)!
		if runtime.returning || runtime.throwing {
			break
		}
		if runtime.breaking {
			runtime.breaking = false
			break
		}
		if runtime.continuing {
			runtime.continuing = false
		}
	}
	runtime.loop_depth--
	return last
}

fn (mut runtime Runtime) eval_do_while(stmt Stmt) !Value {
	mut last := undefined_value()
	runtime.loop_depth++
	for {
		last = runtime.eval_block(stmt.body)!
		if runtime.returning || runtime.throwing {
			break
		}
		if runtime.breaking {
			runtime.breaking = false
			break
		}
		if runtime.continuing {
			runtime.continuing = false
		}
		if !runtime.eval_expr(stmt.value)!.truthy() {
			break
		}
	}
	runtime.loop_depth--
	return last
}

fn (mut runtime Runtime) eval_switch(stmt Stmt) !Value {
	value := runtime.eval_expr(stmt.value)!
	start := runtime.switch_start_index(value, stmt.cases)!
	if start < 0 {
		return undefined_value()
	}
	mut last := undefined_value()
	runtime.switch_depth++
	for index in start .. stmt.cases.len {
		last = runtime.eval_block(stmt.cases[index].body)!
		if runtime.returning || runtime.throwing || runtime.continuing {
			break
		}
		if runtime.breaking {
			runtime.breaking = false
			break
		}
	}
	runtime.switch_depth--
	return last
}

fn (mut runtime Runtime) switch_start_index(value Value, cases []SwitchCase) !int {
	mut default_index := -1
	for index, item in cases {
		if item.is_default {
			default_index = index
			continue
		}
		if strict_equal(value, runtime.eval_expr(item.test)!) {
			return index
		}
	}
	return default_index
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

fn (mut runtime Runtime) eval_throw(stmt Stmt) !Value {
	value := runtime.eval_expr(stmt.value)!
	runtime.throwing = true
	runtime.throw_value = value
	return value
}

fn (mut runtime Runtime) eval_try(stmt Stmt) !Value {
	mut last := runtime.eval_block(stmt.body)!
	if runtime.throwing && stmt.mode == 'catch' {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		mut catch_scope := Scope{}
		if stmt.name != '' {
			catch_scope.values[stmt.name] = thrown
		}
		runtime.scopes << catch_scope
		last = runtime.eval_block(stmt.else_body)!
		runtime.scopes.delete(runtime.scopes.len - 1)
	}
	if stmt.post.len > 0 {
		last = runtime.eval_block(stmt.post)!
	}
	return last
}

fn (mut runtime Runtime) eval_break() !Value {
	if runtime.loop_depth == 0 && runtime.switch_depth == 0 {
		return error('break outside loop or switch')
	}
	runtime.breaking = true
	return undefined_value()
}

fn (mut runtime Runtime) eval_continue() !Value {
	if runtime.loop_depth == 0 {
		return error('continue outside loop')
	}
	runtime.continuing = true
	return undefined_value()
}
