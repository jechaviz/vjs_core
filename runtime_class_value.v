module vjs_core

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
