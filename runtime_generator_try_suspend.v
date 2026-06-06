module veloscript_core

struct GeneratorFrame {
mut:
	body                []Stmt
	index               int
	phase               string
	catch_name          string
	catch_target        Expr
	catch_body          []Stmt
	finally_body        []Stmt
	pending_throw       bool
	pending_throw_value Value
	has_catch           bool
	catch_scope         bool
	catch_had_previous  bool
	catch_previous      Value
}

fn start_generator_try_frame(mut slot GeneratorSlot, stmt Stmt) {
	slot.frames = [generator_try_frame(stmt)]
	slot.frame_active = true
}

fn generator_try_frame(stmt Stmt) GeneratorFrame {
	return GeneratorFrame{
		body:         stmt.body.clone()
		phase:        'try'
		catch_name:   stmt.name
		catch_target: stmt.target
		catch_body:   stmt.else_body.clone()
		finally_body: stmt.post.clone()
		has_catch:    stmt.mode == 'catch'
	}
}

fn prepare_generator_abrupt_return(mut slot GeneratorSlot, value Value) {
	slot.abrupt_return = true
	slot.abrupt_return_value = value
	if generator_top_frame_is_finally(slot) {
		last := slot.frames.len - 1
		mut frame := slot.frames[last]
		frame.index = frame.body.len
		slot.frames[last] = frame
	}
}

fn prepare_generator_abrupt_throw(mut slot GeneratorSlot, value Value) {
	slot.abrupt_throw = true
	slot.abrupt_throw_value = value
	if slot.pending_yield_stmt {
		clear_generator_pending_yield_stmt(mut slot)
	}
	if generator_top_frame_is_finally(slot) {
		last := slot.frames.len - 1
		mut frame := slot.frames[last]
		frame.index = frame.body.len
		slot.frames[last] = frame
	}
}

fn (mut runtime Runtime) resume_generator_frames(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl) !GeneratorResumeResult {
	for slot.frames.len > 0 {
		if runtime.throwing {
			runtime.route_generator_frame_throw(mut slot)!
			if runtime.throwing {
				if completion := runtime.generator_completion_value(mut slot, has_closure, saved) {
					return GeneratorResumeResult{
						has_value: true
						value:     completion
					}
				}
			}
			continue
		}
		if slot.pending_yield_stmt {
			if slot.abrupt_return {
				clear_generator_pending_yield_stmt(mut slot)
				continue
			}
			runtime.complete_generator_pending_yield_stmt(mut slot)!
			runtime.normalize_generator_frame_completion(mut slot)!
			continue
		}
		if slot.abrupt_return && !generator_top_frame_is_finally(slot) {
			result := runtime.unwind_generator_return(mut slot, has_closure, saved)!
			if result.has_value {
				return result
			}
			continue
		}
		last := slot.frames.len - 1
		mut frame := slot.frames[last]
		if frame.index >= frame.body.len {
			runtime.complete_generator_frame(mut slot, mut frame)!
			continue
		}
		stmt := frame.body[frame.index]
		frame.index++
		slot.frames[last] = frame
		if generator_stmt_is_suspendable_try(stmt) {
			slot.frames << generator_try_frame(stmt)
			continue
		}
		if generator_stmt_has_suspendable_yield_expr(stmt) {
			return GeneratorResumeResult{
				has_value: true
				value:     runtime.yield_generator_expr_stmt(mut slot, has_closure, saved, stmt)!
			}
		}
		if stmt.kind == .yield_stmt {
			if stmt.mode == 'delegate' {
				runtime.start_generator_delegate(mut slot, runtime.eval_expr(stmt.value)!)!
				return GeneratorResumeResult{}
			}
			value := if stmt.value.kind == .empty {
				undefined_value()
			} else {
				runtime.eval_expr(stmt.value)!
			}
			return GeneratorResumeResult{
				has_value: true
				value:     runtime.yield_generator_value(mut slot, has_closure, saved, value)
			}
		}
		runtime.eval_stmt(stmt)!
		runtime.normalize_generator_frame_completion(mut slot)!
		if slot.done || (runtime.throwing && slot.frames.len == 0) {
			if completion := runtime.generator_completion_value(mut slot, has_closure, saved) {
				return GeneratorResumeResult{
					has_value: true
					value:     completion
				}
			}
		}
	}
	slot.frame_active = false
	if runtime.throwing {
		if completion := runtime.generator_completion_value(mut slot, has_closure, saved) {
			return GeneratorResumeResult{
				has_value: true
				value:     completion
			}
		}
	}
	if slot.abrupt_return {
		return GeneratorResumeResult{
			has_value: true
			value:     runtime.complete_generator_abrupt_return(mut slot, has_closure, saved)
		}
	}
	return GeneratorResumeResult{}
}

fn (mut runtime Runtime) normalize_generator_frame_completion(mut slot GeneratorSlot) ! {
	if runtime.returning {
		slot.abrupt_return = true
		slot.abrupt_return_value = runtime.return_value
		runtime.returning = false
		runtime.return_value = undefined_value()
		if slot.frames.len > 0 {
			last := slot.frames.len - 1
			mut frame := slot.frames[last]
			frame.index = frame.body.len
			slot.frames[last] = frame
		}
		return
	}
	if runtime.throwing {
		runtime.route_generator_frame_throw(mut slot)!
	}
}

fn (mut runtime Runtime) complete_generator_frame(mut slot GeneratorSlot, mut frame GeneratorFrame) ! {
	pending_throw := frame.phase == 'finally' && frame.pending_throw && !slot.abrupt_return
	pending_throw_value := frame.pending_throw_value
	runtime.leave_generator_frame_catch(mut frame)!
	if frame.phase != 'finally' && frame.finally_body.len > 0 {
		frame.phase = 'finally'
		frame.body = frame.finally_body.clone()
		frame.index = 0
		slot.frames[slot.frames.len - 1] = frame
		return
	}
	slot.frames.delete(slot.frames.len - 1)
	if slot.frames.len == 0 {
		slot.frame_active = false
	}
	if pending_throw {
		runtime.throwing = true
		runtime.throw_value = pending_throw_value
	}
}

fn (mut runtime Runtime) route_generator_frame_throw(mut slot GeneratorSlot) ! {
	for slot.frames.len > 0 && runtime.throwing {
		last := slot.frames.len - 1
		mut frame := slot.frames[last]
		if frame.phase == 'try' && frame.has_catch {
			thrown := runtime.throw_value
			runtime.throwing = false
			runtime.throw_value = undefined_value()
			runtime.enter_generator_frame_catch(mut frame, thrown)!
			slot.frames[last] = frame
			return
		}
		if frame.phase != 'finally' && frame.finally_body.len > 0 {
			thrown := runtime.throw_value
			runtime.throwing = false
			runtime.throw_value = undefined_value()
			runtime.leave_generator_frame_catch(mut frame)!
			frame.phase = 'finally'
			frame.body = frame.finally_body.clone()
			frame.index = 0
			frame.pending_throw = true
			frame.pending_throw_value = thrown
			slot.frames[last] = frame
			return
		}
		runtime.leave_generator_frame_catch(mut frame)!
		slot.frames.delete(last)
	}
	if slot.frames.len == 0 {
		slot.frame_active = false
	}
}

fn (mut runtime Runtime) enter_generator_frame_catch(mut frame GeneratorFrame, thrown Value) ! {
	if frame.catch_target.kind != .empty {
		for name in binding_pattern_bound_names(frame.catch_target) {
			runtime.scopes[runtime.scopes.len - 1].annex_b_blocked[name] = true
		}
		runtime.bind_pattern(frame.catch_target, thrown, true)!
	} else if frame.catch_name != '' {
		catch_scope := runtime.scopes.len - 1
		if previous := runtime.scopes[catch_scope].values[frame.catch_name] {
			frame.catch_had_previous = true
			frame.catch_previous = previous
		} else {
			frame.catch_had_previous = false
			frame.catch_previous = undefined_value()
		}
		runtime.scopes[catch_scope].values[frame.catch_name] = thrown
		runtime.scopes[catch_scope].annex_b_catch_var[frame.catch_name] = true
	}
	frame.phase = 'catch'
	frame.body = frame.catch_body.clone()
	frame.index = 0
	frame.catch_scope = true
}

fn (mut runtime Runtime) leave_generator_frame_catch(mut frame GeneratorFrame) ! {
	if !frame.catch_scope {
		return
	}
	if frame.catch_name != '' && runtime.scopes.len > 0 {
		scope := runtime.scopes.len - 1
		if frame.catch_had_previous {
			runtime.scopes[scope].values[frame.catch_name] = frame.catch_previous
		} else {
			runtime.scopes[scope].values.delete(frame.catch_name)
		}
		runtime.scopes[scope].annex_b_catch_var.delete(frame.catch_name)
	}
	frame.catch_scope = false
	frame.catch_had_previous = false
	frame.catch_previous = undefined_value()
}

fn (mut runtime Runtime) unwind_generator_return(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl) !GeneratorResumeResult {
	for slot.frames.len > 0 {
		last := slot.frames.len - 1
		mut frame := slot.frames[last]
		if frame.phase != 'finally' && frame.finally_body.len > 0 {
			runtime.leave_generator_frame_catch(mut frame)!
			frame.phase = 'finally'
			frame.body = frame.finally_body.clone()
			frame.index = 0
			slot.frames[last] = frame
			return GeneratorResumeResult{}
		}
		runtime.leave_generator_frame_catch(mut frame)!
		slot.frames.delete(last)
	}
	return GeneratorResumeResult{
		has_value: true
		value:     runtime.complete_generator_abrupt_return(mut slot, has_closure, saved)
	}
}

fn (mut runtime Runtime) complete_generator_abrupt_return(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl) Value {
	value := slot.abrupt_return_value
	slot.abrupt_return = false
	slot.abrupt_return_value = undefined_value()
	slot.frame_active = false
	slot.done = true
	runtime.persist_generator_scopes(mut slot)
	runtime.leave_generator_scopes(has_closure)
	runtime.restore_generator_control(saved, false)
	return iterator_result(value, true)
}

fn generator_top_frame_is_finally(slot GeneratorSlot) bool {
	return slot.frames.len > 0 && slot.frames[slot.frames.len - 1].phase == 'finally'
}

fn generator_body_has_suspendable_try(body []Stmt) bool {
	for stmt in body {
		if generator_stmt_is_suspendable_try(stmt) {
			return true
		}
	}
	return false
}

fn generator_stmt_is_suspendable_try(stmt Stmt) bool {
	return stmt.kind == .try_stmt && (stmt_contains_yield(stmt, true)
		|| stmt_contains_yield_expr(stmt))
}

fn stmt_contains_yield_expr(stmt Stmt) bool {
	if expr_contains_yield_expr(stmt.value) || expr_contains_yield_expr(stmt.target) {
		return true
	}
	for child in stmt.body {
		if stmt_contains_yield_expr(child) {
			return true
		}
	}
	for child in stmt.else_body {
		if stmt_contains_yield_expr(child) {
			return true
		}
	}
	for child in stmt.init {
		if stmt_contains_yield_expr(child) {
			return true
		}
	}
	for child in stmt.post {
		if stmt_contains_yield_expr(child) {
			return true
		}
	}
	for item in stmt.cases {
		for child in item.body {
			if stmt_contains_yield_expr(child) {
				return true
			}
		}
	}
	return false
}

fn expr_contains_yield_expr(expr Expr) bool {
	if expr.kind == .yield_expr {
		return true
	}
	for arg in expr.args {
		if expr_contains_yield_expr(arg) {
			return true
		}
	}
	for item in expr.key_exprs {
		if expr_contains_yield_expr(item) {
			return true
		}
	}
	for item in expr.defaults {
		if expr_contains_yield_expr(item) {
			return true
		}
	}
	return false
}
