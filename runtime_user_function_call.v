module veloscript_core

fn (mut runtime Runtime) call_user_function(func Value, arg_exprs []Expr, this_value Value, is_constructor bool) !Value {
	arg_values := runtime.eval_argument_values(arg_exprs)!
	return runtime.call_user_function_values(func, arg_values, this_value, is_constructor)
}

fn (mut runtime Runtime) call_user_function_values(raw_func Value, arg_values []Value, this_value Value, is_constructor bool) !Value {
	return runtime.call_user_function_values_with_this_mode(raw_func, arg_values, this_value,
		is_constructor, false)
}

fn (mut runtime Runtime) call_user_function_values_raw_this(raw_func Value, arg_values []Value, this_value Value) !Value {
	return runtime.call_user_function_values_with_this_mode(raw_func, arg_values, this_value,
		false, true)
}

fn (mut runtime Runtime) call_user_function_values_with_this_mode(raw_func Value, arg_values []Value, this_value Value, is_constructor bool, raw_this bool) !Value {
	func := runtime.registered_function_value(raw_func)
	if !is_constructor && is_class_constructor_function(func) {
		return runtime.throw_type_error('Class constructor cannot be invoked without new')
	}
	if is_constructor && func.body.len == 0 {
		native_super := func.closure[class_native_super_key] or { Value{} }
		if constructor_extends_promise(func) {
			return runtime.new_promise_values(arg_values, func)!
		}
		if constructor_extends_collection(func, 'Set') {
			return runtime.new_set_values(arg_values, func)!
		}
		if native_super.text.starts_with('Global.')
			&& is_error_constructor(native_super.text.all_after('Global.')) {
			base := runtime.error_object_value_from_constructor_values(native_super, arg_values)!
			return runtime.reflect_apply_new_target(base, native_super, func)!
		}
		if is_temporal_native_constructor(native_super.text) {
			result := runtime.temporal_construct_values(native_super.text, arg_values)!
			if runtime.throwing {
				return result
			}
			return runtime.reflect_object_with_constructor(result, func)!
		}
		if is_disposable_stack_constructor(native_super.text.all_after('Global.')) {
			return runtime.disposable_stack_construct_value(native_super.text.all_after('Global.'))
		}
		if native_super.text == 'Global.DataView' {
			base := runtime.data_view_constructor_values(arg_values)!
			return runtime.reflect_object_with_constructor(base, func)!
		}
		if native_super.text == 'Global.RegExp' {
			base := regexp_with_subclass(runtime.regexp_constructor_runtime_values(arg_values)!)
			return runtime.reflect_apply_new_target(base, native_super, func)!
		}
		if is_array_buffer_native(native_super.text) {
			base := runtime.new_array_buffer_like_values(native_super.text, arg_values)!
			return runtime.reflect_object_with_constructor(base, func)!
		}
		if is_typed_array_native(native_super.text) {
			base := runtime.typed_array_constructor_values(native_super.text.all_after('Global.'),
				arg_values)!
			return runtime.reflect_apply_new_target(base, native_super, func)!
		}
	}
	if !is_constructor && func.body.len == 0 {
		native_super := func.closure[class_native_super_key] or { Value{} }
		if is_typed_array_native(native_super.text) {
			return native_super
		}
	}
	if runtime.policy.test262_harness_accelerators {
		result := runtime.call_test262_user_function_fast_path(func, arg_values)!
		if result.handled {
			return result.value
		}
	}
	if is_generator_function(func) {
		if is_constructor {
			return runtime.throw_type_error('generator function is not a constructor')
		}
		return runtime.call_generator_function_values(func, arg_values, this_value)
	}
	if is_async_function(func) {
		if is_constructor {
			return runtime.throw_type_error('async function is not a constructor')
		}
		return runtime.call_async_function_values(func, arg_values, this_value)
	}
	if is_async_generator_function(func) {
		if is_constructor {
			return runtime.throw_type_error('async generator function is not a constructor')
		}
		return runtime.call_async_generator_function_values(func, arg_values, this_value)
	}
	runtime.guard_function_activation(arg_values.len, func.closure.len,
		'function call ${func.text}')!
	function_strict := func.body_strict
	effective_this := if is_arrow_function(func) {
		arrow_function_this(func)
	} else if raw_this && !is_constructor {
		this_value
	} else if !function_strict {
		runtime.non_strict_function_this_value_for_function(func, this_value)
	} else {
		this_value
	}
	mut values := runtime.function_call_bindings(func, arg_values, effective_this)
	values[new_target_binding_name] = if is_constructor { func } else { undefined_value() }
	if is_constructor && class_constructor_is_derived(func) {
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
	runtime.strict_mode = runtime.strict_mode || function_strict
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
	runtime.function_call_stack << FunctionActivation{
		func:   func
		strict: function_strict
	}
	runtime.eval_function_body(func.body)!
	if runtime.function_call_stack.len > 0 {
		runtime.function_call_stack.delete(runtime.function_call_stack.len - 1)
	}
	scope_index := runtime.scopes.len - 1
	constructed := runtime.scopes[scope_index].values['this'] or { this_value }
	updated_this := runtime.scopes[scope_index].values['this'] or { effective_this }
	result := if is_constructor {
		if runtime.returning && is_constructor_return_object(runtime.return_value) {
			runtime.return_value
		} else if runtime.returning && class_constructor_is_derived(func)
			&& runtime.return_value.kind != .undefined {
			runtime.throw_type_error('Derived constructor returned non-object')
		} else if derived_constructor_this_uninitialized(func, runtime.scopes[scope_index].values) {
			runtime.throw_js_error('ReferenceError', 'derived constructor this is uninitialized')
		} else {
			attach_constructed_instance(constructed, func)
		}
	} else if runtime.returning {
		runtime.return_value
	} else {
		undefined_value()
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
	if is_constructor {
		runtime.track_object_identity_tree(result)
	}
	if !is_constructor {
		runtime.last_call_this_updated = true
		runtime.last_call_this_value = updated_this
	}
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

fn (mut runtime Runtime) non_strict_function_this_value(value Value) Value {
	return runtime.non_strict_function_this_value_for_function(Value{}, value)
}

fn (mut runtime Runtime) non_strict_function_this_value_for_function(func Value, value Value) Value {
	if value.is_nullish() {
		if global := func.closure[realm_global_binding_key] {
			if global.kind == .object {
				return global_object_reference_value(runtime.live_identity_value(global))
			}
		}
		return global_object_reference_value(runtime.global_this_value())
	}
	return runtime.object_constructor_value_for_realm(value, value_realm(func))
}

fn is_class_constructor_function(func Value) bool {
	marker := func.hidden[class_constructor_kind_key] or { return false }
	return marker.truthy()
}

fn class_constructor_is_derived(func Value) bool {
	return is_class_constructor_function(func) && 'super' in func.closure
}

fn annex_b_param_blockers(func Value) map[string]bool {
	mut blockers := map[string]bool{}
	for param in func.params {
		blockers[param] = true
	}
	if func.uses_arguments {
		blockers['arguments'] = true
	}
	return blockers
}

fn (mut runtime Runtime) function_call_bindings(func Value, arg_values []Value, this_value Value) map[string]Value {
	mut values := map[string]Value{}
	values['this'] = runtime.binding_reference_value(this_value)
	if func.text != '' {
		if _ := func.closure[func.text] {
			values[func.text] = func
		}
	}
	if func.uses_arguments {
		values['arguments'] = runtime.binding_reference_value(arguments_value_with_strict(arg_values,
			func.body_strict))
	}
	for index, param in func.params {
		value := if index < arg_values.len {
			arg_values[index]
		} else {
			undefined_value()
		}
		values[param] = runtime.binding_reference_value(value)
	}
	if func.rest != '' {
		rest_value := if arg_values.len > func.params.len {
			array_value(arg_values[func.params.len..])
		} else {
			array_value([])
		}
		values[func.rest] = runtime.binding_reference_value(rest_value)
	}
	return values
}

fn attach_methods(value Value, methods map[string]Value, name string) Value {
	if value.kind != .object {
		return value
	}
	mut fields := value.fields.clone()
	mut hidden := value.hidden.clone()
	for method_name, method in methods {
		if is_private_name(method_name) || is_accessor_storage_key(method_name) {
			hidden[method_name] = method
		} else {
			fields[method_name] = method
		}
	}
	return value_with_own_properties(Value{
		...value
		text: name
	}, fields, hidden)
}

fn attach_constructed_instance(value Value, func Value) Value {
	if value.kind == .promise {
		return promise_with_constructor(value, func)
	}
	if value.kind == .set && value.text == '' {
		return set_value_with_constructor(value.items, func)
	}
	if is_typed_array_value(value) || is_array_buffer_value(value) || is_data_view_value(value) {
		return attach_constructed_exotic_instance(value, func)
	}
	instance := attach_methods(value, func.methods, func.text)
	mut hidden := instance.hidden.clone()
	hidden['constructor'] = func
	return value_with_own_properties(instance, instance.fields, hidden)
}

fn attach_constructed_exotic_instance(value Value, func Value) Value {
	instance := attach_methods(value, func.methods, value.text)
	mut hidden := instance.hidden.clone()
	hidden['constructor'] = func
	prototype := object_property_lookup(func, 'prototype')
	if is_object_like_prototype(prototype) {
		hidden[object_prototype_storage_key] = prototype
	}
	return value_with_own_properties(instance, instance.fields, hidden)
}

fn (mut runtime Runtime) apply_default_params(func Value, provided int) ! {
	scope_index := runtime.scopes.len - 1
	for index, param in func.params {
		if index >= func.defaults.len || func.defaults[index].kind == .empty {
			continue
		}
		current := runtime.scopes[scope_index].values[param] or { undefined_value() }
		if index >= provided || current.kind == .undefined {
			runtime.scopes[scope_index].values[param] = runtime.eval_expr(func.defaults[index])!
		}
	}
}
