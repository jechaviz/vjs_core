module vjs_core

fn expr_contains_optional(expr Expr) bool {
	if expr.kind == .optional_member || expr.kind == .optional_index || expr.kind == .optional_call {
		return true
	}
	for arg in expr.args {
		if expr_contains_optional(arg) {
			return true
		}
	}
	return false
}

fn args_match_plain_arity(args []Expr, arity int) bool {
	if args.len != arity {
		return false
	}
	for arg in args {
		if arg.kind == .spread {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) call_set_timeout(args []Expr) !Value {
	return runtime.call_global_set_timeout_values(runtime.eval_argument_values(args)!)
}

// call_queue_microtask implements queueMicrotask(cb): schedule the callback so it
// runs when the macro/microtask queue is drained (end of program / before the
// test262 done sentinel), reusing the timer queue. No-op if cb isn't callable.
fn (mut runtime Runtime) call_queue_microtask(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	cb := if values.len > 0 { values[0] } else { undefined_value() }
	if is_callable(cb) {
		runtime.test262_agent_push_timer(Test262AgentTimer{
			callback: cb
			delay_ms: 0
		})
	}
	return undefined_value()
}

// deep_clone_value recursively copies plain objects/arrays/primitives for
// structuredClone. Functions/symbols can't be cloned (return undefined,
// best-effort instead of throwing DataCloneError). Depth-capped against cycles.
fn deep_clone_value(v Value, depth int) Value {
	if depth > 64 {
		return undefined_value()
	}
	match v.kind {
		.object {
			mut f := map[string]Value{}
			for k, val in v.fields {
				f[k] = deep_clone_value(val, depth + 1)
			}
			return object_value(f)
		}
		.array {
			mut items := []Value{cap: v.items.len}
			for it in v.items {
				items << deep_clone_value(it, depth + 1)
			}
			return array_value(items)
		}
		.func, .native_func, .symbol {
			return undefined_value()
		}
		else {
			return v
		}
	}
}

// call_structured_clone implements structuredClone(value): a deep copy of plain
// data (objects, arrays, primitives).
fn (mut runtime Runtime) call_structured_clone(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if values.len == 0 {
		return undefined_value()
	}
	return deep_clone_value(values[0], 0)
}

// call_get_computed_style implements getComputedStyle(el): returns a style handle
// for the element so getPropertyValue / camelCase reads resolve against its
// snapshot inline style (best available approximation of computed values).
fn (mut runtime Runtime) call_get_computed_style(args []Expr) !Value {
	if args.len == 0 {
		return dom_style_value('')
	}
	el := runtime.eval_expr(args[0])!
	if el.kind == .dom_node {
		return dom_style_value(el.selector)
	}
	return dom_style_value('')
}

fn (mut runtime Runtime) call_super_constructor(args []Expr) !Value {
	parent := runtime.lookup('super')!
	this_value := runtime.live_identity_value(runtime.lookup('this')!)
	if parent.kind == .native_func && parent.text == 'Global.Iterator' {
		runtime.assign_super_constructed_this(this_value)
		return this_value
	}
	if parent.kind == .native_func && parent.text == 'Global.Object' {
		constructor := runtime.lookup(new_target_binding_name) or { parent }
		result := runtime.reflect_object_with_constructor(object_value({}), constructor)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if parent.kind == .native_func && parent.text == 'Global.Array' {
		constructor := runtime.lookup(new_target_binding_name) or { parent }
		base := runtime.array_constructor_values(runtime.eval_argument_values(args)!)!
		result := runtime.reflect_apply_new_target(base, parent, constructor)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if is_plain_promise_constructor_value(parent) {
		constructor := runtime.lookup(new_target_binding_name) or { parent }
		result := runtime.new_promise_values(runtime.eval_argument_values(args)!, constructor)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if is_plain_set_constructor_value(parent) {
		result := runtime.new_set_values(runtime.eval_argument_values(args)!, parent)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if parent.kind == .native_func && parent.text.starts_with('Global.')
		&& is_error_constructor(parent.text.all_after('Global.')) {
		constructor := runtime.lookup(new_target_binding_name) or { parent }
		base := runtime.error_object_value_from_constructor_values(parent,
			runtime.eval_argument_values(args)!)!
		result := runtime.reflect_apply_new_target(base, parent, constructor)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if is_temporal_native_constructor(parent.text) {
		constructor := runtime.lookup(new_target_binding_name) or { parent }
		result := runtime.temporal_construct_values_with_new_target(parent.text,
			runtime.eval_argument_values(args)!, parent, constructor)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if is_typed_array_native(parent.text) {
		constructor := runtime.lookup(new_target_binding_name) or { parent }
		base := runtime.typed_array_constructor_values(parent.text.all_after('Global.'),
			runtime.eval_argument_values(args)!)!
		result := runtime.reflect_apply_new_target(base, parent, constructor)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if parent.kind == .native_func && parent.text == 'Global.RegExp' {
		constructor := runtime.lookup(new_target_binding_name) or { parent }
		base :=
			regexp_with_subclass(runtime.regexp_constructor_runtime_values(runtime.eval_argument_values(args)!)!)
		result := runtime.reflect_apply_new_target(base, parent, constructor)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if is_array_buffer_native(parent.text) {
		constructor := runtime.lookup(new_target_binding_name) or { parent }
		base := runtime.new_array_buffer_like_values(parent.text,
			runtime.eval_argument_values(args)!)!
		result := runtime.reflect_apply_new_target(base, parent, constructor)!
		if !runtime.throwing {
			runtime.assign_super_constructed_this(result)
		}
		return result
	}
	if parent.kind != .func {
		return error('super constructor missing')
	}
	result := runtime.call_user_function(parent, args, this_value, true)!
	if !runtime.throwing {
		runtime.assign_super_constructed_this(result)
	}
	return result
}

fn (mut runtime Runtime) call_super_method(name string, args []Expr) !Value {
	base := runtime.lookup('super')!
	if base.kind != .object {
		return error('super method base missing')
	}
	this_value := runtime.live_identity_value(runtime.lookup('this')!)
	method := object_property_lookup(base, name)
	if method.kind == .func {
		return runtime.call_user_function(method, args, this_value, false)
	}
	if method.kind == .native_func {
		return runtime.call_native_function(method, args)
	}
	return error('unsupported super method ${name}')
}
