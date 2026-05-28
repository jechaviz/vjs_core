module veloscript_core

struct GeneratorResumeResult {
	has_value bool
	value     Value
}

fn (mut runtime Runtime) resume_generator_while_loop(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl) !GeneratorResumeResult {
	if slot.loop_stmt_index < 0 || slot.loop_stmt_index >= slot.body.len {
		slot.loop_active = false
		return GeneratorResumeResult{}
	}
	stmt := slot.body[slot.loop_stmt_index]
	if stmt.kind != .while_stmt {
		slot.loop_active = false
		return GeneratorResumeResult{}
	}
	for {
		if slot.loop_body_index == 0 {
			runtime.loop_depth++
			condition := runtime.eval_expr(stmt.value) or {
				runtime.loop_depth--
				return err
			}
			runtime.loop_depth--
			if !condition.truthy() {
				slot.loop_active = false
				slot.index = slot.loop_stmt_index + 1
				return GeneratorResumeResult{}
			}
		}
		for slot.loop_body_index < stmt.body.len {
			runtime.tick()!
			child := stmt.body[slot.loop_body_index]
			slot.loop_body_index++
			if child.kind == .yield_stmt {
				if child.mode == 'delegate' {
					runtime.start_generator_delegate(mut slot, runtime.eval_expr(child.value)!)!
					return GeneratorResumeResult{}
				}
				value := if child.value.kind == .empty {
					undefined_value()
				} else {
					runtime.eval_expr(child.value)!
				}
				return GeneratorResumeResult{
					has_value: true
					value:     runtime.yield_generator_value(mut slot, has_closure, saved, value)
				}
			}
			runtime.loop_depth++
			runtime.eval_stmt(child) or {
				runtime.loop_depth--
				return err
			}
			runtime.loop_depth--
			if completion := runtime.generator_completion_value(mut slot, has_closure, saved) {
				return GeneratorResumeResult{
					has_value: true
					value:     completion
				}
			}
			if runtime.breaking {
				runtime.breaking = false
				slot.loop_active = false
				slot.loop_body_index = 0
				slot.index = slot.loop_stmt_index + 1
				return GeneratorResumeResult{}
			}
			if runtime.continuing {
				runtime.continuing = false
				slot.loop_body_index = 0
				break
			}
		}
		slot.loop_body_index = 0
	}
	return GeneratorResumeResult{}
}

fn (mut runtime Runtime) generator_completion_value(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl) ?Value {
	if runtime.returning {
		value := runtime.return_value
		slot.done = true
		slot.loop_active = false
		runtime.persist_generator_scopes(mut slot)
		runtime.leave_generator_scopes(has_closure)
		runtime.restore_generator_control(saved, false)
		return iterator_result(value, true)
	}
	if runtime.throwing {
		slot.done = true
		slot.loop_active = false
		runtime.persist_generator_scopes(mut slot)
		runtime.leave_generator_scopes(has_closure)
		runtime.restore_generator_control(saved, true)
		return undefined_value()
	}
	return none
}

fn generator_body_has_suspendable_while(body []Stmt) bool {
	for stmt in body {
		if generator_stmt_is_suspendable_while(stmt) {
			return true
		}
	}
	return false
}

fn generator_stmt_is_suspendable_while(stmt Stmt) bool {
	return stmt.kind == .while_stmt && generator_stmt_list_has_direct_yield(stmt.body)
}

fn generator_stmt_list_has_direct_yield(body []Stmt) bool {
	for stmt in body {
		if stmt.kind == .yield_stmt {
			return true
		}
	}
	return false
}
