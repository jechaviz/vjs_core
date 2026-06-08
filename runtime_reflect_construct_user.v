module veloscript_core

fn (mut runtime Runtime) reflect_construct_user_function(raw_func Value, arg_values []Value, new_target Value) !Value {
	func := runtime.function_with_current_live_closure(runtime.registered_function_value(raw_func))
	this_value := runtime.reflect_object_with_constructor(object_value({}), new_target)!
	if runtime.throwing {
		return this_value
	}
	mut values := runtime.function_call_bindings(func, arg_values, this_value)
	values[new_target_binding_name] = new_target
	if class_constructor_is_derived(func) {
		values[super_constructor_called_key] = bool_value(false)
	}
	saved_returning := runtime.returning
	saved_return_value := runtime.return_value
	saved_breaking := runtime.breaking
	saved_continuing := runtime.continuing
	saved_throwing := runtime.throwing
	saved_throw_value := runtime.throw_value
	saved_loop_depth := runtime.loop_depth
	saved_strict_mode := runtime.strict_mode
	saved_annex_b_param_blocked := runtime.annex_b_param_blocked.clone()
	runtime.returning = false
	runtime.breaking = false
	runtime.continuing = false
	runtime.throwing = false
	runtime.return_value = undefined_value()
	runtime.throw_value = undefined_value()
	runtime.loop_depth = 0
	runtime.strict_mode = runtime.strict_mode || func.body_strict
	runtime.annex_b_param_blocked = annex_b_param_blockers(func)
	runtime.call_depth++
	registered_closure := runtime.registered_function_closure(func)
	has_closure := func.closure.len > 0 || registered_closure.len > 0
	active_closure := if has_closure {
		runtime.hydrated_closure(merged_function_closure(func.closure, registered_closure))
	} else {
		map[string]Value{}
	}
	if has_closure {
		runtime.scopes << Scope{
			values:           active_closure.clone()
			is_closure:       true
			disposable_start: runtime.using_disposables.len
		}
	}
	runtime.scopes << Scope{
		values:           values
		disposable_start: runtime.using_disposables.len
	}
	if func.has_defaults {
		runtime.apply_default_params(func, arg_values.len)!
	}
	runtime.predeclare_var_declarations(func.body)
	if func.has_func_decls {
		runtime.predeclare_annex_b_functions(func.body)
		runtime.hoist_functions(func.body)
	}
	runtime.eval_function_body(func.body)!
	scope_index := runtime.scopes.len - 1
	constructed := runtime.scopes[scope_index].values['this'] or { this_value }
	result := if runtime.returning && is_constructor_return_object(runtime.return_value) {
		runtime.return_value
	} else if runtime.returning && class_constructor_is_derived(func)
		&& runtime.return_value.kind != .undefined {
		runtime.throw_type_error('Derived constructor returned non-object')
	} else if derived_constructor_this_uninitialized(func, runtime.scopes[scope_index].values) {
		runtime.throw_js_error('ReferenceError', 'derived constructor this is uninitialized')
	} else {
		constructed
	}
	updated_closure := if has_closure {
		runtime.scopes[runtime.scopes.len - 2].values.clone()
	} else {
		map[string]Value{}
	}
	closure_changed := if has_closure {
		closure_bindings_changed(active_closure, updated_closure)
	} else {
		false
	}
	mut compact_updated_closure := map[string]Value{}
	if closure_changed {
		compact_updated_closure = runtime.closure_env_snapshot(updated_closure)
	}
	if func.has_func_decls {
		final_scope_values := runtime.scopes[scope_index].values.clone()
		runtime.register_named_function_closure_envs(direct_function_declared_names(func.body),
			final_scope_values)
	}
	runtime.scopes.delete(runtime.scopes.len - 1)
	if has_closure {
		if closure_changed {
			runtime.update_registered_function_closure_snapshot(func, compact_updated_closure)
		}
		runtime.scopes.delete(runtime.scopes.len - 1)
		if closure_changed {
			runtime.last_call_function_updated = true
			runtime.last_call_function_value = Value{
				...func
				closure: compact_updated_closure.clone()
			}
		}
		if closure_changed
			&& runtime.closure_alias_sync_required(active_closure, compact_updated_closure) {
			runtime.sync_function_closure_aliases(func, compact_updated_closure)
		}
		if closure_changed {
			runtime.sync_closure_to_live_bindings(compact_updated_closure)
		}
	}
	runtime.call_depth--
	if runtime.throwing {
		runtime.returning = saved_returning
		runtime.breaking = saved_breaking
		runtime.continuing = saved_continuing
		runtime.loop_depth = saved_loop_depth
		runtime.strict_mode = saved_strict_mode
		runtime.annex_b_param_blocked = saved_annex_b_param_blocked.clone()
		return result
	}
	runtime.returning = saved_returning
	runtime.breaking = saved_breaking
	runtime.continuing = saved_continuing
	runtime.throwing = saved_throwing
	runtime.return_value = saved_return_value
	runtime.throw_value = saved_throw_value
	runtime.loop_depth = saved_loop_depth
	runtime.strict_mode = saved_strict_mode
	runtime.annex_b_param_blocked = saved_annex_b_param_blocked.clone()
	return result
}
