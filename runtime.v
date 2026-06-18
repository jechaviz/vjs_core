module vjs_core

import time

const class_native_super_key = '__veloscript_class_native_super__'
const class_constructor_kind_key = '__veloscript_class_constructor__'

struct Scope {
mut:
	values                map[string]Value
	consts                map[string]bool
	annex_b_blocked       map[string]bool
	annex_b_child_blocked map[string]bool
	annex_b_catch_var     map[string]bool
	is_block              bool
	is_closure            bool
	is_with               bool
	with_object           Value
	disposable_start      int
}

pub struct Runtime {
pub:
	policy RuntimePolicy
	dom    DomSnapshot
mut:
	steps                                 int
	allocated_bytes                       int
	peak_process_memory_bytes             u64
	process_memory_baseline_bytes         u64
	process_memory_checked_at_ms          i64
	process_memory_checked_alloc_bytes    int
	process_memory_next_alloc_check_bytes int
	process_memory_collected_at_ms        i64
	process_memory_gc_runs                int
	process_memory_reclaimed_bytes        u64
	process_memory_next_step              int
	started_at_ms                         i64
	ops                                   []DomOp
	scopes                                []Scope
	returning                             bool
	breaking                              bool
	continuing                            bool
	throwing                              bool
	return_value                          Value
	throw_value                           Value
	last_call_this_updated                bool
	last_call_this_value                  Value
	last_call_function_updated            bool
	last_call_function_value              Value
	last_property_receiver_updated        bool
	last_property_receiver_value          Value
	promise_slots                         []PromiseSlot
	promise_all_slots                     []PromiseAllSlot
	promise_any_slots                     []PromiseAnySlot
	promise_combinator_elements           []PromiseCombinatorElementSlot
	promise_capabilities                  []PromiseCapability
	promise_finally_callbacks             []PromiseFinallyCallbackSlot
	requested_fetches                     []string
	bound_functions                       []BoundFunctionSlot
	function_call_stack                   []FunctionActivation
	test262_agent_reports                 []Value
	test262_agent_report_head             int
	test262_agent_timers                  []Test262AgentTimer
	test262_agent_timer_head              int
	test262_agent_sources                 []string
	test262_agent_broadcast_value         Value
	test262_agent_has_broadcast           bool
	test262_agent_waiters                 []Test262AgentWaiter
	test262_agent_spinners                []Test262AgentSpinner
	test262_agent_time_ms                 int
	test262_agent_worker_depth            int
	function_closure_envs                 map[string]map[string]Value
	function_registry                     map[string]Value
	iterator_factory_slots                []IteratorFactorySlot
	iterator_slots                        []IteratorSlot
	iterator_side_table_mark              int
	active_iterator_roots                 []Value
	generator_slots                       []GeneratorSlot
	generator_collecting                  bool
	generator_collected                   []Value
	modules                               map[string]string
	fetches                               map[string]HostFetchResponse
	module_cache                          map[string]Value
	module_source_cache                   map[string]Value
	module_defer_cache                    map[string]Value
	current_module_url                    string
	strict_modules                        bool
	template_parts_cache                  map[string]TemplateParts
	template_parts_cache_order            []string
	template_parts_cache_head             int
	template_expr_cache                   map[string]Expr
	template_expr_cache_order             []string
	template_expr_cache_head              int
	symbol_counter                        int
	array_next_id                         int
	object_next_id                        int
	function_next_id                      int
	binding_next_id                       int
	collection_next_id                    int
	date_next_id                          int
	regexp_next_id                        int
	proxy_next_id                         int
	array_buffer_detach_epoch             int
	array_buffer_next_id                  int
	array_buffer_detached_ids             map[string]bool
	array_buffer_current_by_id            map[string]Value
	object_current_by_id                  map[string]Value
	collection_current_by_id              map[string]Value
	proxy_next_revocation_id              int
	proxy_revoked_ids                     map[string]bool
	eval_var_bindings                     map[string]bool
	global_object_aliases                 []string
	using_disposables                     []Value
	call_depth                            int
	async_depth                           int
	async_generator_depth                 int
	loop_depth                            int
	switch_depth                          int
	strict_mode                           bool
	annex_b_param_blocked                 map[string]bool
	test262_compare_array_calls           int
}

pub fn new_runtime(policy RuntimePolicy, dom DomSnapshot) !Runtime {
	return new_runtime_with_modules(policy, dom, {})
}

pub fn new_runtime_with_modules(policy RuntimePolicy, dom DomSnapshot, modules map[string]string) !Runtime {
	return new_runtime_with_module_config(policy, dom, modules, 'about:veloscript-module', false)
}

pub fn new_runtime_with_module_config(policy RuntimePolicy, dom DomSnapshot, modules map[string]string, current_module_url string, strict_modules bool) !Runtime {
	return new_runtime_with_module_host_config(policy, dom, modules, {}, current_module_url,
		strict_modules)
}

pub fn new_runtime_with_module_host_config(policy RuntimePolicy, dom DomSnapshot, modules map[string]string, fetches map[string]HostFetchResponse, current_module_url string, strict_modules bool) !Runtime {
	if dom.nodes.len > policy.max_dom_nodes {
		return error('dom exceeds policy max_dom_nodes=${policy.max_dom_nodes}')
	}
	mut global_values := builtin_global_scope_values(dom)
	if policy.test262_harness_accelerators {
		global_values['assert'] = test262_native_assert_object()
	}
	return Runtime{
		policy:                        policy
		dom:                           dom
		started_at_ms:                 time.now().unix_milli()
		process_memory_next_step:      runtime_memory_guard_interval
		modules:                       modules.clone()
		fetches:                       fetches.clone()
		module_cache:                  map[string]Value{}
		module_source_cache:           map[string]Value{}
		module_defer_cache:            map[string]Value{}
		template_parts_cache:          map[string]TemplateParts{}
		template_parts_cache_order:    []string{cap: runtime_template_cache_limit}
		template_expr_cache:           map[string]Expr{}
		template_expr_cache_order:     []string{cap: runtime_template_cache_limit}
		array_buffer_detached_ids:     map[string]bool{}
		array_buffer_current_by_id:    map[string]Value{}
		object_current_by_id:          map[string]Value{}
		collection_current_by_id:      map[string]Value{}
		proxy_revoked_ids:             map[string]bool{}
		function_closure_envs:         map[string]map[string]Value{}
		function_registry:             map[string]Value{}
		function_call_stack:           []FunctionActivation{}
		eval_var_bindings:             map[string]bool{}
		annex_b_param_blocked:         map[string]bool{}
		global_object_aliases:         ['this', 'globalThis', 'window']
		current_module_url:            current_module_url
		strict_modules:                strict_modules
		return_value:                  undefined_value()
		throw_value:                   undefined_value()
		last_call_function_value:      undefined_value()
		test262_agent_broadcast_value: undefined_value()
		scopes:                        [
			Scope{
				values: global_values
			},
		]
	}
}

pub fn run(source string, dom DomSnapshot, policy RuntimePolicy) RunResult {
	return run_with_modules(source, {}, dom, policy)
}

pub fn run_with_modules(source string, modules map[string]string, dom DomSnapshot, policy RuntimePolicy) RunResult {
	return run_module_source(source, 'about:veloscript-module', modules, false, dom, policy)
}

pub fn run_module_source(source string, url string, modules map[string]string, strict_modules bool, dom DomSnapshot, policy RuntimePolicy) RunResult {
	return run_module_source_with_host_fetches(source, url, modules, {}, strict_modules, dom,
		policy)
}

pub fn run_module_source_with_host_fetches(source string, url string, modules map[string]string, fetches map[string]HostFetchResponse, strict_modules bool, dom DomSnapshot, policy RuntimePolicy) RunResult {
	defer {
		gc_collect()
	}
	policy.validate_source(source) or {
		return error_result(err.msg(), ['veloscript.phase=policy'])
	}
	if fast := runtime_fast_path_result(source, policy) {
		return fast
	}
	program := parse(source) or { return error_result(err.msg(), ['veloscript.phase=parse']) }
	mut runtime := new_runtime_with_module_host_config(policy, dom, modules, fetches, url,
		strict_modules) or {
		return error_result(err.msg(), ['veloscript.phase=runtime'])
	}
	value := runtime.eval_program(program) or {
		return RunResult{
			error:             err.msg()
			diagnostics:       runtime.diagnostics('runtime')
			requested_fetches: runtime.requested_fetches.clone()
		}
	}
	return RunResult{
		ok:                true
		value:             value
		ops:               runtime.ops.clone()
		diagnostics:       runtime.diagnostics('ok')
		requested_fetches: runtime.requested_fetches.clone()
	}
}

fn (mut runtime Runtime) eval_program(program Program) !Value {
	runtime.strict_mode = has_strict_directive(program.stmts)
	runtime.bind_static_imports(program.stmts)!
	runtime.predeclare_var_declarations(program.stmts)
	runtime.predeclare_annex_b_functions(program.stmts)
	runtime.hoist_functions(program.stmts)
	mut last := undefined_value()
	for stmt in program.stmts {
		if should_drain_test262_agent_timers_before_stmt(stmt) {
			runtime.drain_test262_agent_timers()!
			if runtime.throwing {
				return error('uncaught ${runtime.throw_value.display()}')
			}
		}
		runtime.compact_iterator_side_tables_if_needed()
		runtime.tick()!
		last = runtime.eval_stmt(stmt)!
		if runtime.returning {
			runtime.dispose_scope_resources(0)!
			return error('return outside function')
		}
		if runtime.breaking {
			runtime.dispose_scope_resources(0)!
			return error('break outside loop')
		}
		if runtime.continuing {
			runtime.dispose_scope_resources(0)!
			return error('continue outside loop')
		}
		if runtime.throwing {
			runtime.dispose_scope_resources(0)!
			return error('uncaught ${runtime.throw_value.display()}')
		}
	}
	// Drain pending macrotasks (setTimeout/setInterval callbacks) the script queued
	// so their DOM effects apply. Normal page scripts have no test262 "done"
	// sentinel that would otherwise trigger this; the jobs<1024 bound in the drain
	// keeps re-arming intervals from looping forever.
	runtime.drain_test262_agent_timers()!
	runtime.dispose_scope_resources(0)!
	if runtime.throwing {
		return error('uncaught ${runtime.throw_value.display()}')
	}
	return last
}

fn (mut runtime Runtime) eval_stmt(stmt Stmt) !Value {
	return match stmt.kind {
		.expr {
			runtime.eval_expr(stmt.value)!
		}
		.var_decl {
			raw_value := runtime.eval_expr(stmt.value)!
			value := inferred_binding_initializer_value(stmt.name, stmt.value, raw_value)
			if stmt.mode == 'using' {
				return runtime.declare_using(stmt.name, value)
			}
			if stmt.mode == 'await_using' {
				return runtime.declare_await_using(stmt.name, value)
			}
			runtime.declare_mode(stmt.mode, stmt.name, value)
			value
		}
		.destructuring_decl {
			value := runtime.eval_expr(stmt.value)!
			runtime.bind_pattern(stmt.target, value, true)!
			value
		}
		.assign {
			runtime.assign(stmt.target, runtime.eval_expr(stmt.value)!)!
		}
		.if_stmt {
			runtime.eval_if(stmt)!
		}
		.while_stmt {
			runtime.eval_while(stmt)!
		}
		.with_stmt {
			runtime.eval_with(stmt)!
		}
		.for_stmt {
			runtime.eval_for(stmt)!
		}
		.for_each_stmt {
			runtime.eval_for_each(stmt)!
		}
		.do_while_stmt {
			runtime.eval_do_while(stmt)!
		}
		.switch_stmt {
			runtime.eval_switch(stmt)!
		}
		.return_stmt {
			runtime.eval_return(stmt)!
		}
		.yield_stmt {
			if runtime.generator_collecting {
				runtime.collect_generator_yield(stmt)!
			} else {
				error('yield outside generator')
			}
		}
		.break_stmt {
			runtime.eval_break()!
		}
		.continue_stmt {
			runtime.eval_continue()!
		}
		.throw_stmt {
			runtime.eval_throw(stmt)!
		}
		.try_stmt {
			runtime.eval_try(stmt)!
		}
		.func_decl {
			if runtime.policy.test262_harness_accelerators && stmt.name == 'assert' {
				return undefined_value()
			}
			if !runtime.strict_mode && runtime.annex_b_function_var_binding_allowed(stmt.name) {
				if runtime.scopes.len > 0 && runtime.scopes[runtime.scopes.len - 1].is_block {
					runtime.declare_annex_b_function_var(stmt.name,
						runtime.function_declaration_value(stmt))
				} else {
					runtime.declare_var_if_missing(stmt.name,
						runtime.function_declaration_value(stmt))
				}
			}
			undefined_value()
		}
		.class_decl {
			value := function_value_with_name(runtime.scoped_class_value(stmt)!, stmt.name)
			runtime.declare(stmt.name, function_with_parsed_source(value, stmt.source))
			undefined_value()
		}
		.block {
			if stmt.mode == 'decl_list' {
				runtime.eval_stmt_list(stmt.body)!
			} else {
				runtime.eval_block(stmt.body)!
			}
		}
	}
}

fn has_strict_directive(stmts []Stmt) bool {
	for stmt in stmts {
		if stmt.kind != .expr || stmt.value.kind != .literal
			|| !stmt.value.value.starts_with('__str__:') {
			return false
		}
		if stmt.value.value == '__str__:use strict' {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) eval_expr(expr Expr) !Value {
	runtime.tick()!
	return match expr.kind {
		.empty {
			undefined_value()
		}
		.literal {
			if expr.value == '__function__' {
				function_with_parsed_source(runtime.scoped_named_function_value(expr.name,
					expr.params, expr.defaults, expr.rest, expr.body), expr.source)
			} else if expr.value == '__arrow_function__' {
				function_with_parsed_source(runtime.scoped_arrow_function_value(expr.params,
					expr.defaults, expr.rest, expr.body), expr.source)
			} else if expr.value == '__generator__' {
				function_with_parsed_source(runtime.scoped_named_generator_function_value(expr.name,
					expr.params, expr.defaults, expr.rest, expr.body), expr.source)
			} else if expr.value == '__async_function__' {
				function_with_parsed_source(runtime.scoped_named_async_function_value(expr.name,
					expr.params, expr.defaults, expr.rest, expr.body), expr.source)
			} else if expr.value == '__async_arrow_function__' {
				function_with_parsed_source(runtime.scoped_async_arrow_function_value(expr.params,
					expr.defaults, expr.rest, expr.body), expr.source)
			} else if expr.value == '__async_generator__' {
				function_with_parsed_source(runtime.scoped_named_async_generator_function_value(expr.name,
					expr.params, expr.defaults, expr.rest, expr.body), expr.source)
			} else {
				literal_value(expr.value)
			}
		}
		.class_expr {
			mut parent := Expr{}
			if expr.args.len > 0 {
				parent = expr.args[0]
			}
			stmt := Stmt{
				kind:     .class_decl
				name:     expr.value
				mode:     expr.name
				target:   parent
				params:   expr.params
				defaults: expr.defaults
				rest:     expr.rest
				body:     expr.body
				methods:  expr.methods
				fields:   expr.fields
				post:     expr.post
				source:   expr.source
			}
			function_with_parsed_source(runtime.scoped_class_value(stmt)!, expr.source)
		}
		.template {
			runtime.template(expr)!
		}
		.tagged_template {
			runtime.tagged_template(expr)!
		}
		.regexp {
			runtime.regexp_value_with_identity(regexp_literal_value(expr.value)!)
		}
		.identifier {
			runtime.resolve_identifier(expr.value) or {
				runtime.throw_js_error('ReferenceError', err.msg())
			}
		}
		.group {
			mut last := undefined_value()
			for arg in expr.args {
				last = runtime.eval_expr(arg)!
				if runtime.throwing {
					break
				}
			}
			last
		}
		.member {
			runtime.member(expr)!
		}
		.optional_member {
			runtime.optional_member(expr)!
		}
		.index {
			runtime.index(expr)!
		}
		.optional_index {
			runtime.optional_index(expr)!
		}
		.call {
			runtime.call(expr)!
		}
		.optional_call {
			runtime.optional_call(expr)!
		}
		.new_expr {
			runtime.new_object(expr)!
		}
		.spread {
			error('spread cannot be evaluated outside a spread context')
		}
		.object {
			runtime.object(expr)!
		}
		.array {
			runtime.array(expr)!
		}
		.assignment {
			if expr.value != '' {
				runtime.compound_assign(expr.args[0], expr.value, expr.args[1])!
			} else {
				if expr.args.len >= 2 && is_call_assignment_target(expr.args[0]) {
					runtime.eval_expr(expr.args[0])!
					if runtime.throwing {
						return undefined_value()
					}
					return runtime.throw_js_error('ReferenceError', 'invalid assignment target')
				}
				runtime.assign_expr(expr.args[0], expr.args[1])!
			}
		}
		.unary {
			return runtime.unary(expr)!
		}
		.yield_expr {
			error('yield expression outside generator')
		}
		.binary {
			return runtime.binary(expr)!
		}
		.conditional {
			if runtime.eval_expr(expr.args[0])!.truthy() {
				runtime.eval_expr(expr.args[1])!
			} else {
				runtime.eval_expr(expr.args[2])!
			}
		}
	}
}

fn (mut runtime Runtime) scoped_class_value(stmt Stmt) !Value {
	mut params := stmt.params.clone()
	mut defaults := stmt.defaults.clone()
	mut rest := stmt.rest
	mut body := stmt.body.clone()
	mut methods := map[string]Value{}
	mut static_methods := map[string]Value{}
	mut static_fields := map[string]Value{}
	mut class_prototype := object_value({})
	mut super_constructor := Value{}
	mut instance_super := Value{}
	mut static_super := Value{}
	if stmt.target.kind != .empty {
		parent := runtime.eval_expr(stmt.target)!
		if parent.kind != .func && !(parent.kind == .native_func
			&& is_constructible_global_native(parent.text)) {
			return runtime.throw_type_error('parent class is not a constructor')
		}
		super_constructor = parent
		instance_super = class_instance_super(parent)
		static_super = object_value(parent.hidden)
		class_prototype = runtime.class_derived_prototype(parent)!
		for name, method in parent.methods {
			methods[name] = method
		}
		for name, value in parent.fields {
			static_fields[name] = value
		}
		if !class_has_explicit_constructor(stmt) && body.len == 0 && params.len == 0 && rest == '' {
			params = parent.params.clone()
			defaults = parent.defaults.clone()
			rest = parent.rest
			body = parent.body.clone()
		}
	}
	resolved_fields := runtime.resolved_class_fields(stmt.fields)!
	body = add_instance_field_initializers(body, resolved_fields,
		super_constructor.kind != .undefined)
	mut closure := runtime.capture_closure()
	if super_constructor.kind != .undefined {
		closure['super'] = super_constructor
		if super_constructor.kind == .native_func {
			closure[class_native_super_key] = super_constructor
		}
	}
	mut own_methods := map[string]Value{}
	mut own_static_methods := map[string]Value{}
	runtime.add_scoped_class_methods(mut own_methods, mut own_static_methods, stmt.methods,
		instance_super, static_super)!
	for name, method in own_methods {
		methods[name] = method
	}
	for name, method in own_static_methods {
		static_methods[name] = method
	}
	class_prototype = class_prototype_with_methods(class_prototype, own_methods)
	base := function_value_with_class_prototype(function_value_with_closure(params, defaults, rest,
		body, closure), class_prototype)
	for name, value in runtime.class_static_fields(resolved_fields)! {
		if is_private_name(name) {
			static_methods[name] = value
		} else {
			static_fields[name] = value
		}
	}
	mut ctor := function_value_with_methods(base, methods)
	if super_constructor.kind != .undefined {
		ctor = function_value_with_static_super(ctor, super_constructor)
	}
	if static_methods.len > 0 {
		mut hidden := ctor.hidden.clone()
		for name, method in static_methods {
			hidden[name] = method
		}
		ctor = ctor.with_hidden_static_methods(hidden)
	}
	if static_fields.len > 0 {
		ctor = value_with_fields(ctor, static_fields)
	}
	mut class_hidden := ctor.hidden.clone()
	class_hidden[class_constructor_kind_key] = bool_value(true)
	if class_has_explicit_constructor(stmt) {
		class_hidden[class_explicit_constructor_key] = bool_value(true)
	}
	ctor = value_with_own_properties(ctor, ctor.fields, class_hidden)
	ctor = runtime.apply_class_static_blocks(stmt.name, ctor, stmt.post)!
	return runtime.function_value_with_identity(ctor)
}
