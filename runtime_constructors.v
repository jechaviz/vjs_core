module vjs_core

fn (mut runtime Runtime) new_object(expr Expr) !Value {
	if expr.args.len == 0 {
		return error('new target missing')
	}
	target := expr.args[0]
	if target.kind == .call {
		return runtime.new_call_target(target)
	}
	if target.kind == .identifier {
		return runtime.new_identifier_target(target.value)
	}
	func := runtime.eval_expr(target)!
	if is_bound_function(func) {
		return runtime.bound_function_construct_values(func, []Value{}, func)
	}
	if func.kind == .proxy {
		return runtime.proxy_construct_value(func, []Value{}, func)
	}
	if func.kind == .native_func && is_constructible_global_native(func.text) {
		if func.text == 'Global.BigInt' {
			return runtime.throw_type_error('BigInt is not a constructor')
		}
		if is_temporal_native_constructor(func.text) {
			return runtime.temporal_construct_values(func.text, []Value{})!
		}
		if is_disposable_stack_constructor(func.text.all_after('Global.')) {
			return runtime.disposable_stack_construct_value(func.text.all_after('Global.'))
		}
		if is_weak_ref_native_constructor(func.text) {
			return runtime.new_weak_ref_like_values(func.text.all_after('.'), []Value{})!
		}
		if is_array_buffer_native(func.text) {
			return runtime.new_array_buffer_like_values(func.text, []Value{})!
		}
		if collection_constructor_is_lazy(func) {
			return runtime.new_collection_values_for_constructor(func, []Value{})!
		}
		if func.text == 'Global.Number' {
			return runtime.number_object_constructor_values_js([])!
		}
		return runtime.call_native_function(func, []Expr{})
	}
	if func.kind != .func {
		return runtime.throw_type_error('new target is not a constructor')
	}
	return runtime.call_user_function(func, []Expr{}, runtime.constructor_this_value(func), true)
}

fn (mut runtime Runtime) new_call_target(target Expr) !Value {
	if target.args.len == 0 {
		return error('new call target missing')
	}
	if target.args[0].kind == .identifier {
		name := target.args[0].value
		if name == 'BigInt' {
			return runtime.throw_type_error('BigInt is not a constructor')
		}
		if is_observer_constructor(name) {
			runtime.eval_argument_values(target.args[1..])! // run arg side effects, ignore
			return runtime.observer_value(name)
		}
		if is_event_constructor(name) {
			return runtime.new_event_value(name, runtime.eval_argument_values(target.args[1..])!)
		}
		if is_abort_constructor(name) {
			runtime.eval_argument_values(target.args[1..])! // run arg side effects, ignore
			return abort_controller_value()
		}
		if is_text_codec_constructor(name) {
			runtime.eval_argument_values(target.args[1..])! // run arg side effects, ignore
			return text_codec_value(name)
		}
		if is_url_constructor(name) {
			return runtime.new_url_like(name, runtime.eval_argument_values(target.args[1..])!)!
		}
		if is_global_object_array_constructor(name) {
			return runtime.call_global_builtin(name, target.args[1..])
		}
		if is_date_constructor(name) {
			return runtime.new_date(target.args[1..])!
		}
		if name == 'RegExp' {
			values := runtime.eval_argument_values(target.args[1..])!
			return runtime.regexp_constructor_runtime_values(values)
		}
		if name == 'Boolean' {
			return runtime.boolean_object_constructor_values(runtime.eval_argument_values(target.args[1..])!)
		}
		if name == 'Number' {
			return runtime.number_object_constructor_values_js(runtime.eval_argument_values(target.args[1..])!)!
		}
		if name == 'String' {
			return runtime.string_object_constructor_values(runtime.eval_argument_values(target.args[1..])!)
		}
		if is_error_constructor(name) {
			return runtime.new_error(name, target.args[1..])!
		}
		if is_collection_constructor(name) {
			return runtime.new_collection(name, target.args[1..])!
		}
		if is_weak_ref_constructor(name) {
			return runtime.new_weak_ref_like(name, target.args[1..])!
		}
		if is_typed_array_constructor(name) {
			return runtime.new_typed_array(name, target.args[1..])!
		}
		if is_array_buffer_constructor(name) {
			return runtime.new_array_buffer_like(name, target.args[1..])!
		}
		if is_promise_constructor(name) {
			return runtime.new_promise(target.args[1..])!
		}
		if is_proxy_constructor(name) {
			return runtime.new_proxy(target.args[1..])!
		}
		if is_disposable_stack_constructor(name) {
			return runtime.new_disposable_stack(name, target.args[1..])!
		}
	}
	func := runtime.eval_expr(target.args[0])!
	if is_bound_function(func) {
		return runtime.bound_function_construct_values(func,
			runtime.eval_argument_values(target.args[1..])!, func)
	}
	if func.kind == .proxy {
		return runtime.proxy_construct_value(func, runtime.eval_argument_values(target.args[1..])!,
			func)
	}
	if func.kind == .native_func && is_typed_array_native(func.text) {
		return runtime.new_typed_array(func.text.all_after('Global.'), target.args[1..])!
	}
	if func.kind == .native_func && is_constructible_global_native(func.text) {
		if is_temporal_native_constructor(func.text) {
			return runtime.temporal_construct_exprs(func.text, target.args[1..])!
		}
		if func.text == 'Global.Date' {
			return runtime.new_date(target.args[1..])!
		}
		if is_disposable_stack_constructor(func.text.all_after('Global.')) {
			return runtime.disposable_stack_construct_value(func.text.all_after('Global.'))
		}
		if is_weak_ref_native_constructor(func.text) {
			return runtime.new_weak_ref_like_values(func.text.all_after('.'),
				runtime.eval_argument_values(target.args[1..])!)!
		}
		if is_array_buffer_native(func.text) {
			return runtime.new_array_buffer_like_values(func.text,
				runtime.eval_argument_values(target.args[1..])!)!
		}
		if collection_constructor_is_lazy(func) {
			return runtime.new_collection_values_for_constructor(func,
				runtime.eval_argument_values(target.args[1..])!)!
		}
		if func.text == 'Global.Number' {
			return runtime.number_object_constructor_values_js(runtime.eval_argument_values(target.args[1..])!)!
		}
		return runtime.call_native_function(func, target.args[1..])
	}
	if func.kind != .func {
		return runtime.throw_type_error('new target is not a constructor')
	}
	return runtime.call_user_function(func, target.args[1..], runtime.constructor_this_value(func),
		true)
}

fn (mut runtime Runtime) new_identifier_target(name string) !Value {
	// Web API constructors used without parens (`new URL`); mirror the
	// argument-bearing routing in new_call_target so they reach the stubs
	// instead of the generic "new target is not a constructor".
	if is_observer_constructor(name) {
		return runtime.observer_value(name)
	}
	if is_event_constructor(name) {
		return runtime.new_event_value(name, []Value{})
	}
	if is_abort_constructor(name) {
		return abort_controller_value()
	}
	if is_text_codec_constructor(name) {
		return text_codec_value(name)
	}
	if is_url_constructor(name) {
		return runtime.new_url_like(name, []Value{})!
	}
	if is_global_object_array_constructor(name) {
		return runtime.call_global_builtin(name, []Expr{})
	}
	if is_error_constructor(name) {
		return runtime.new_error(name, []Expr{})!
	}
	if name == 'Boolean' {
		return runtime.boolean_object_constructor_values([])
	}
	if name == 'Number' {
		return runtime.number_object_constructor_values_js([])!
	}
	if name == 'String' {
		return runtime.string_object_constructor_values([])
	}
	if is_date_constructor(name) {
		return runtime.new_date([]Expr{})!
	}
	if name == 'RegExp' {
		return runtime.regexp_constructor_runtime_values([]Value{})
	}
	if is_collection_constructor(name) {
		return runtime.new_collection(name, []Expr{})!
	}
	if is_weak_ref_constructor(name) {
		return runtime.new_weak_ref_like(name, []Expr{})!
	}
	if is_typed_array_constructor(name) {
		return runtime.new_typed_array(name, []Expr{})!
	}
	if is_array_buffer_constructor(name) {
		return runtime.new_array_buffer_like(name, []Expr{})!
	}
	if is_promise_constructor(name) {
		return runtime.new_promise([]Expr{})!
	}
	if is_proxy_constructor(name) {
		return error('Proxy requires target and handler')
	}
	if is_disposable_stack_constructor(name) {
		return runtime.new_disposable_stack(name, []Expr{})!
	}
	if name == 'BigInt' {
		return runtime.throw_type_error('BigInt is not a constructor')
	}
	func := runtime.lookup(name)!
	if func.kind == .native_func && is_constructible_global_native(func.text) {
		if func.text == 'Global.BigInt' {
			return runtime.throw_type_error('BigInt is not a constructor')
		}
		if is_temporal_native_constructor(func.text) {
			return runtime.temporal_construct_values(func.text, []Value{})!
		}
		if func.text == 'Global.Date' {
			return runtime.new_date([]Expr{})!
		}
		if is_disposable_stack_constructor(func.text.all_after('Global.')) {
			return runtime.disposable_stack_construct_value(func.text.all_after('Global.'))
		}
		if is_weak_ref_native_constructor(func.text) {
			return runtime.new_weak_ref_like_values(func.text.all_after('.'), []Value{})!
		}
		if is_array_buffer_native(func.text) {
			return runtime.new_array_buffer_like_values(func.text, []Value{})!
		}
		if collection_constructor_is_lazy(func) {
			return runtime.new_collection_values_for_constructor(func, []Value{})!
		}
		if func.text == 'Global.Number' {
			return runtime.number_object_constructor_values_js([])!
		}
		return runtime.call_native_function(func, []Expr{})
	}
	if is_bound_function(func) {
		return runtime.bound_function_construct_values(func, []Value{}, func)
	}
	if func.kind == .proxy {
		return runtime.proxy_construct_value(func, []Value{}, func)
	}
	if func.kind != .func {
		return runtime.throw_type_error('new target is not a constructor')
	}
	return runtime.call_user_function(func, []Expr{}, runtime.constructor_this_value(func), true)
}

fn (mut runtime Runtime) constructor_this_value(func Value) Value {
	prototype := object_property_lookup(func, 'prototype')
	if is_object_like_prototype(prototype) {
		return runtime.object_value_with_identity(object_value_with_prototype({}, {}, prototype,
			function_display_name(func)))
	}
	return runtime.object_value_with_identity(object_value_with_prototype({}, {}, default_realm_prototype(value_realm(func),
		'Object'), function_display_name(func)))
}

fn is_global_object_array_constructor(name string) bool {
	return name == 'Object' || name == 'Array'
}

fn is_constructible_global_native(name string) bool {
	return name == 'Global.Object' || name == 'Global.Array'
		|| name == 'Global.BigInt' || name == 'Global.Boolean'
		|| name == 'Global.Number' || name == 'Global.Error'
		|| name == 'Global.AggregateError' || name == 'Global.EvalError'
		|| name == 'Global.RangeError' || name == 'Global.ReferenceError'
		|| name == 'Global.SyntaxError' || name == 'Global.TypeError'
		|| name == 'Global.URIError' || name == 'Global.SuppressedError'
		|| name == 'Global.RegExp' || name == 'Global.Proxy'
		|| name == 'Global.Iterator' || name == 'Global.Date'
		|| name == 'OtherRealm.RegExp' || name == 'Velo.RegExpSubclass'
		|| name == 'Global.Function' || name == generator_function_constructor_native
		|| name == other_realm_generator_function_constructor_native
		|| name == async_function_constructor_native
		|| name == other_realm_async_function_constructor_native
		|| name == async_generator_function_constructor_native
		|| name == other_realm_async_generator_function_constructor_native
		|| name == 'OtherRealm.Function' || is_typed_array_native(name)
		|| is_array_buffer_native(name) || name == 'Global.DisposableStack'
		|| name == 'Global.AsyncDisposableStack'
		|| is_weak_ref_native_constructor(name)
		|| is_temporal_native_constructor(name)
		|| (name.starts_with('Global.') && is_collection_constructor(name.all_after('Global.')))
		|| (name.starts_with('OtherRealm.')
		&& is_collection_constructor(name.all_after('OtherRealm.')))
}
