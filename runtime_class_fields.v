module veloscript_core

fn is_private_name(name string) bool {
	return name.starts_with('#')
}

fn (mut runtime Runtime) resolved_class_fields(fields []ClassField) ![]ClassField {
	mut resolved := []ClassField{cap: fields.len}
	for field in fields {
		resolved << ClassField{
			name:      runtime.class_element_name(field.name, field.name_expr)!
			is_static: field.is_static
			value:     field.value
		}
	}
	return resolved
}

fn add_instance_field_initializers(body []Stmt, fields []ClassField, derived bool) []Stmt {
	initializers := instance_field_statements(fields)
	if initializers.len == 0 {
		return body
	}
	if derived && body.len > 0 && is_super_call_stmt(body[0]) {
		mut merged := [body[0]]
		merged << initializers
		merged << body[1..]
		return merged
	}
	mut merged := initializers.clone()
	merged << body
	return merged
}

fn instance_field_statements(fields []ClassField) []Stmt {
	mut stmts := []Stmt{}
	for field in fields {
		if field.is_static {
			continue
		}
		stmts << Stmt{
			kind:   .assign
			target: class_field_target(field)
			value:  field.value
		}
	}
	return stmts
}

fn class_field_target(field ClassField) Expr {
	if field.name_expr.kind != .empty {
		return Expr{
			kind: .index
			args: [identifier('this'), field.name_expr]
		}
	}
	return Expr{
		kind:  .member
		value: field.name
		args:  [identifier('this')]
	}
}

fn is_super_call_stmt(stmt Stmt) bool {
	return stmt.kind == .expr && stmt.value.kind == .call && stmt.value.args.len > 0
		&& stmt.value.args[0].kind == .identifier && stmt.value.args[0].value == 'super'
}

fn (mut runtime Runtime) class_static_fields(fields []ClassField) !map[string]Value {
	mut values := map[string]Value{}
	for field in fields {
		if !field.is_static {
			continue
		}
		name := runtime.class_element_name(field.name, field.name_expr)!
		values[name] = if field.value.kind == .empty {
			undefined_value()
		} else {
			runtime.eval_expr(field.value)!
		}
	}
	return values
}

fn (mut runtime Runtime) class_element_name(name string, name_expr Expr) !string {
	if name != '__computed__' {
		return name
	}
	return property_key(runtime.eval_expr(name_expr)!)
}

fn (mut runtime Runtime) apply_class_static_blocks(class_name string, ctor Value, body []Stmt) !Value {
	if body.len == 0 {
		return ctor
	}
	runtime.scopes << Scope{
		values:           {
			'this':     ctor
			class_name: ctor
		}
		disposable_start: runtime.using_disposables.len
	}
	runtime.eval_block(body) or {
		runtime.scopes.delete(runtime.scopes.len - 1)
		return err
	}
	if runtime.returning || runtime.breaking || runtime.continuing {
		runtime.scopes.delete(runtime.scopes.len - 1)
		return error('invalid control flow in class static block')
	}
	result := runtime.lookup('this') or { ctor }
	runtime.scopes.delete(runtime.scopes.len - 1)
	return result
}
