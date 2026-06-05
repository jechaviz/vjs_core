module veloscript_core

fn (mut runtime Runtime) eval_block(body []Stmt) !Value {
	needs_scope := block_needs_scope(body)
	if needs_scope {
		runtime.scopes << Scope{
			is_block:         true
			disposable_start: runtime.using_disposables.len
		}
		for name in lexical_declared_names(body) {
			runtime.scopes[runtime.scopes.len - 1].annex_b_blocked[name] = true
		}
		for name in direct_function_declared_names(body) {
			runtime.scopes[runtime.scopes.len - 1].annex_b_child_blocked[name] = true
		}
		runtime.hoist_functions(body)
	}
	result := runtime.eval_stmt_list(body) or {
		if needs_scope {
			runtime.scopes.delete(runtime.scopes.len - 1)
		}
		return err
	}
	if needs_scope {
		runtime.dispose_scope_resources(runtime.scopes.len - 1)!
		runtime.scopes.delete(runtime.scopes.len - 1)
	}
	return result
}

fn (mut runtime Runtime) eval_function_body(body []Stmt) !Value {
	scope_index := runtime.scopes.len - 1
	result := runtime.eval_stmt_list(body)!
	runtime.dispose_scope_resources(scope_index)!
	return result
}

fn (mut runtime Runtime) eval_stmt_list(body []Stmt) !Value {
	mut last := undefined_value()
	for child in body {
		runtime.compact_iterator_side_tables_if_needed()
		runtime.tick()!
		last = runtime.eval_stmt(child)!
		if runtime.returning || runtime.breaking || runtime.continuing || runtime.throwing {
			break
		}
	}
	return last
}

fn block_needs_scope(body []Stmt) bool {
	for stmt in body {
		if stmt.kind == .func_decl || stmt.kind == .class_decl || stmt.kind == .destructuring_decl {
			return true
		}
		if stmt.kind == .var_decl && (stmt.mode == 'let' || stmt.mode == 'const'
			|| stmt.mode == 'using' || stmt.mode == 'await_using') {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) hoist_functions(body []Stmt) {
	for stmt in body {
		if stmt.kind == .func_decl {
			if runtime.policy.test262_harness_accelerators && stmt.name == 'assert' {
				value := test262_native_assert_object()
				runtime.declare(stmt.name, value)
				if runtime.scopes.len == 1 {
					runtime.sync_global_binding_property(stmt.name, value)
				}
				continue
			}
			value := runtime.function_declaration_value(stmt)
			runtime.declare(stmt.name, value)
			if runtime.scopes.len == 1 {
				runtime.sync_global_binding_property(stmt.name, value)
			}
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

fn (mut runtime Runtime) eval_with(stmt Stmt) !Value {
	if runtime.strict_mode {
		return error('with statement is not allowed in strict mode')
	}
	object := runtime.eval_expr(stmt.value)!
	if object.kind == .undefined || object.kind == .null {
		return runtime.throw_type_error('with target is not object coercible')
	}
	runtime.scopes << Scope{
		is_with:          true
		with_object:      runtime.object_constructor_value(object)
		disposable_start: runtime.using_disposables.len
	}
	result := runtime.eval_block(stmt.body) or {
		runtime.scopes.delete(runtime.scopes.len - 1)
		return err
	}
	runtime.scopes.delete(runtime.scopes.len - 1)
	return result
}

fn (mut runtime Runtime) eval_for(stmt Stmt) !Value {
	lexical_names := lexical_declared_names(stmt.init)
	if lexical_names.len > 0 {
		runtime.scopes << Scope{
			is_block:         true
			disposable_start: runtime.using_disposables.len
		}
		for name in lexical_names {
			runtime.scopes[runtime.scopes.len - 1].annex_b_blocked[name] = true
		}
		result := runtime.eval_for_body(stmt) or {
			runtime.dispose_scope_resources(runtime.scopes.len - 1)!
			runtime.scopes.delete(runtime.scopes.len - 1)
			return err
		}
		runtime.dispose_scope_resources(runtime.scopes.len - 1)!
		runtime.scopes.delete(runtime.scopes.len - 1)
		return result
	}
	return runtime.eval_for_body(stmt)
}

fn (mut runtime Runtime) eval_for_body(stmt Stmt) !Value {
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
	lexical_names := lexical_declared_names([stmt])
	if lexical_names.len > 0 {
		runtime.scopes << Scope{
			is_block:         true
			disposable_start: runtime.using_disposables.len
		}
		for name in lexical_names {
			runtime.scopes[runtime.scopes.len - 1].annex_b_blocked[name] = true
		}
		result := runtime.eval_for_each_body(stmt) or {
			runtime.dispose_scope_resources(runtime.scopes.len - 1)!
			runtime.scopes.delete(runtime.scopes.len - 1)
			return err
		}
		runtime.dispose_scope_resources(runtime.scopes.len - 1)!
		runtime.scopes.delete(runtime.scopes.len - 1)
		return result
	}
	return runtime.eval_for_each_body(stmt)
}

fn (mut runtime Runtime) eval_for_each_body(stmt Stmt) !Value {
	iterable := runtime.eval_expr(stmt.value)!
	if stmt.mode == 'await_of' {
		return runtime.eval_for_await_each_body(stmt, iterable)
	}
	if stmt.mode == 'of' && is_lazy_for_of_iterator(iterable) {
		return runtime.eval_for_each_iterator_body(stmt, iterable)
	}
	values := runtime.iteration_values(iterable, stmt.mode)!
	if runtime.throwing {
		return undefined_value()
	}
	mut last := undefined_value()
	runtime.loop_depth++
	for value in values {
		runtime.bind_for_each_value(stmt, value)!
		if runtime.throwing {
			break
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

fn is_lazy_for_of_iterator(value Value) bool {
	return value.kind == .object && is_callable(object_property_lookup(value, 'next'))
}

fn (mut runtime Runtime) eval_for_each_iterator_body(stmt Stmt, iterator Value) !Value {
	if slot := iterator_object_slot(iterator) {
		return runtime.eval_for_each_iterator_slot_body(stmt, iterator, slot)
	}
	runtime.active_iterator_roots << iterator
	defer {
		runtime.active_iterator_roots.delete(runtime.active_iterator_roots.len - 1)
	}
	mut last := undefined_value()
	next := object_property_lookup(iterator, 'next')
	detach_epoch := runtime.array_buffer_detach_epoch
	detachment_sensitive := iterator_detachment_sensitive(iterator)
	mut yielded := false
	runtime.loop_depth++
	for {
		if yielded && detachment_sensitive && runtime.array_buffer_detach_epoch > detach_epoch {
			runtime.throw_type_error('ArrayBuffer is detached')
			break
		}
		result := runtime.call_callable_value(next, [], iterator)!
		if runtime.throwing {
			break
		}
		if result.kind != .object {
			runtime.throw_type_error('iterator next result is not an object')
			break
		}
		if object_property_lookup(result, 'done').truthy() {
			break
		}
		yielded = true
		runtime.bind_for_each_value(stmt, object_property_lookup(result, 'value'))!
		if runtime.throwing {
			runtime.close_iterator(iterator)!
			break
		}
		last = runtime.eval_block(stmt.body)!
		if runtime.returning || runtime.throwing {
			runtime.close_iterator(iterator)!
			break
		}
		if runtime.breaking {
			runtime.close_iterator(iterator)!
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

fn (mut runtime Runtime) eval_for_each_iterator_slot_body(stmt Stmt, iterator Value, slot int) !Value {
	runtime.active_iterator_roots << iterator
	defer {
		runtime.active_iterator_roots.delete(runtime.active_iterator_roots.len - 1)
	}
	mut last := undefined_value()
	detach_epoch := runtime.array_buffer_detach_epoch
	detachment_sensitive := iterator_detachment_sensitive(iterator)
	mut yielded := false
	runtime.loop_depth++
	for {
		if yielded && detachment_sensitive && runtime.array_buffer_detach_epoch > detach_epoch {
			runtime.throw_type_error('ArrayBuffer is detached')
			break
		}
		step := runtime.iterator_next_step_slot(slot)!
		if step.done {
			break
		}
		yielded = true
		runtime.bind_for_each_value(stmt, step.value)!
		if runtime.throwing {
			runtime.close_iterator(iterator)!
			break
		}
		last = runtime.eval_block(stmt.body)!
		if runtime.returning || runtime.throwing {
			runtime.close_iterator(iterator)!
			break
		}
		if runtime.breaking {
			runtime.close_iterator(iterator)!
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

fn (mut runtime Runtime) close_iterator(iterator Value) ! {
	return_method := object_property_lookup(iterator, 'return')
	if return_method.kind == .undefined {
		return
	}
	if !is_callable(return_method) {
		runtime.throw_type_error('iterator return method is not callable')
		return
	}
	result := runtime.call_callable_value(return_method, [], iterator)!
	if runtime.throwing {
		return
	}
	if result.kind != .object {
		runtime.throw_type_error('iterator return result is not an object')
	}
}

fn (mut runtime Runtime) bind_for_each_value(stmt Stmt, value Value) ! {
	if stmt.target.kind == .empty {
		if stmt.declare {
			runtime.declare(stmt.name, value)
		} else {
			runtime.assign_name(stmt.name, value)
		}
		return
	}
	if stmt.declare {
		runtime.bind_pattern(stmt.target, value, true)!
		return
	}
	runtime.assign_for_each_target(stmt.target, value)!
}

fn (mut runtime Runtime) assign_for_each_target(target Expr, value Value) !Value {
	if is_call_assignment_target(target) {
		runtime.eval_expr(target)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.throw_js_error('ReferenceError', 'invalid assignment target')
	}
	return runtime.assign(target, value)!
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
		runtime.scopes << Scope{
			is_block:         true
			disposable_start: runtime.using_disposables.len
		}
		if stmt.target.kind != .empty {
			for name in binding_pattern_bound_names(stmt.target) {
				runtime.scopes[runtime.scopes.len - 1].annex_b_blocked[name] = true
			}
			runtime.bind_pattern(stmt.target, thrown, true)!
		} else if stmt.name != '' {
			catch_scope := runtime.scopes.len - 1
			runtime.scopes[catch_scope].values[stmt.name] = thrown
			runtime.scopes[catch_scope].annex_b_catch_var[stmt.name] = true
		}
		last = runtime.eval_block(stmt.else_body)!
		runtime.dispose_scope_resources(runtime.scopes.len - 1)!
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
