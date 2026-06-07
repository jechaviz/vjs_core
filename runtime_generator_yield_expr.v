module veloscript_core

fn prepare_generator_next(mut slot GeneratorSlot, args []Value) {
	if !slot.started {
		slot.started = true
		slot.has_resume_value = false
		slot.resume_value = undefined_value()
		return
	}
	slot.resume_value = if args.len > 0 { args[0] } else { undefined_value() }
	slot.has_resume_value = true
}

fn take_generator_resume_value(mut slot GeneratorSlot) Value {
	value := if slot.has_resume_value { slot.resume_value } else { undefined_value() }
	slot.has_resume_value = false
	slot.resume_value = undefined_value()
	return value
}

fn (mut runtime Runtime) yield_generator_return_expr(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl, expr Expr) !Value {
	if expr.value == 'delegate' {
		return runtime.yield_generator_return_delegate_expr(mut slot, has_closure, saved, expr)!
	}
	value := runtime.generator_yield_expr_operand(expr)!
	slot.pending_return_yield = true
	return runtime.yield_generator_value(mut slot, has_closure, saved, value)
}

fn (mut runtime Runtime) complete_generator_return_yield(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl) Value {
	value := take_generator_resume_value(mut slot)
	slot.pending_return_yield = false
	slot.done = true
	slot.loop_active = false
	runtime.persist_generator_scopes(mut slot)
	runtime.leave_generator_scopes(has_closure)
	runtime.restore_generator_control(saved, false)
	return iterator_result(value, true)
}

fn generator_stmt_has_suspendable_yield_expr(stmt Stmt) bool {
	return stmt.kind == .expr && stmt.value.kind == .assignment && stmt.value.args.len >= 2
		&& stmt.value.args[1].kind == .yield_expr
}

fn (mut runtime Runtime) yield_generator_expr_stmt(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl, stmt Stmt) !Value {
	value := runtime.generator_yield_expr_operand(stmt.value.args[1])!
	slot.pending_yield_stmt = true
	slot.pending_yield_stmt_value = stmt
	return runtime.yield_generator_value(mut slot, has_closure, saved, value)
}

fn (mut runtime Runtime) complete_generator_pending_yield_stmt(mut slot GeneratorSlot) ! {
	if !slot.pending_yield_stmt {
		return
	}
	stmt := slot.pending_yield_stmt_value
	slot.pending_yield_stmt = false
	slot.pending_yield_stmt_value = Stmt{}
	if generator_stmt_has_suspendable_yield_expr(stmt) {
		runtime.assign(stmt.value.args[0], take_generator_resume_value(mut slot))!
	}
}

fn clear_generator_pending_yield_stmt(mut slot GeneratorSlot) {
	slot.pending_yield_stmt = false
	slot.pending_yield_stmt_value = Stmt{}
	slot.has_resume_value = false
	slot.resume_value = undefined_value()
}

fn (mut runtime Runtime) generator_yield_expr_operand(expr Expr) !Value {
	if expr.value == 'delegate' {
		return error('yield* expression continuation is not implemented')
	}
	if expr.args.len == 0 {
		return undefined_value()
	}
	return runtime.eval_expr(expr.args[0])
}
