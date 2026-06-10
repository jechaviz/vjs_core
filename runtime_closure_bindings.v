module veloscript_core

fn (mut runtime Runtime) bound_value_for_name(name string, value Value) Value {
	binding_id := binding_identity(value) or { runtime.next_binding_identity() }
	return runtime.bound_value_for_name_with_binding(name, value, binding_id)
}

fn (mut runtime Runtime) refresh_bound_root_identity(value Value) {
	if id := object_identity(value) {
		runtime.track_object_identity_current(id, value, 0)
	}
}

fn (mut runtime Runtime) binding_reference_value(value Value) Value {
	return match value.kind {
		.array {
			runtime.array_value_with_identity(value)
		}
		.object {
			runtime.object_value_with_identity(value)
		}
		.func {
			runtime.function_value_with_identity(value)
		}
		.set, .map {
			runtime.collection_value_with_identity(value)
		}
		else {
			value
		}
	}
}

fn (mut runtime Runtime) value_with_closure_binding(value Value, name string, bound Value) Value {
	if !value_needs_closure_binding(value) {
		return value
	}
	return match value.kind {
		.func {
			runtime.function_with_closure_binding(value, name, bound)
		}
		.object {
			runtime.object_with_closure_binding(value, name, bound)
		}
		.array {
			runtime.array_with_closure_binding(value, name, bound)
		}
		.set, .map {
			runtime.collection_with_closure_binding(value, name, bound)
		}
		else {
			value
		}
	}
}

fn value_needs_closure_binding(value Value) bool {
	return match value.kind {
		.func {
			true
		}
		.object {
			value_map_needs_closure_binding(value.fields, false)
				|| value_map_needs_closure_binding(value.hidden, true)
				|| value_map_needs_closure_binding(value.methods, false)
		}
		.array, .set, .map {
			value_items_need_closure_binding(value.items)
				|| value_map_needs_closure_binding(value.fields, false)
				|| value_map_needs_closure_binding(value.hidden, true)
		}
		else {
			false
		}
	}
}

fn value_items_need_closure_binding(items []Value) bool {
	for item in items {
		if value_needs_closure_binding(item) {
			return true
		}
	}
	return false
}

fn value_map_needs_closure_binding(values map[string]Value, skip_internal bool) bool {
	for key, item in values {
		if skip_internal && is_internal_storage_key(key) {
			continue
		}
		if value_needs_closure_binding(item) {
			return true
		}
	}
	return false
}

fn (mut runtime Runtime) function_with_closure_binding(value Value, name string, bound Value) Value {
	mut closure := value.closure.clone()
	if bound.kind == .func {
		if _ := closure[name] {
			closure[name] = bound
		}
	} else {
		closure[name] = bound
	}
	mut fields := map[string]Value{}
	for key, field in value.fields {
		fields[key] = runtime.value_with_closure_binding(field, name, bound)
	}
	mut hidden := map[string]Value{}
	for key, item in value.hidden {
		if is_internal_storage_key(key) {
			hidden[key] = item
			continue
		}
		hidden[key] = runtime.value_with_closure_binding(item, name, bound)
	}
	mut methods := map[string]Value{}
	for key, method in value.methods {
		methods[key] = runtime.value_with_closure_binding(method, name, bound)
	}
	return Value{
		...value
		closure: closure
		fields:  fields
		hidden:  hidden
		methods: methods
	}
}

fn (mut runtime Runtime) object_with_closure_binding(value Value, name string, bound Value) Value {
	mut fields := map[string]Value{}
	for key, field in value.fields {
		fields[key] = runtime.value_with_closure_binding(field, name, bound)
	}
	mut hidden := map[string]Value{}
	for key, item in value.hidden {
		if is_internal_storage_key(key) {
			hidden[key] = item
			continue
		}
		hidden[key] = runtime.value_with_closure_binding(item, name, bound)
	}
	return value_with_own_properties_owned(value, fields, hidden)
}

fn (mut runtime Runtime) array_with_closure_binding(value Value, name string, bound Value) Value {
	mut items := []Value{cap: value.items.len}
	for item in value.items {
		items << runtime.value_with_closure_binding(item, name, bound)
	}
	mut result := array_value_preserve_metadata(value, items)
	mut fields := map[string]Value{}
	for key, field in result.fields {
		fields[key] = runtime.value_with_closure_binding(field, name, bound)
	}
	mut hidden := map[string]Value{}
	for key, item in result.hidden {
		if is_internal_storage_key(key) {
			hidden[key] = item
			continue
		}
		hidden[key] = runtime.value_with_closure_binding(item, name, bound)
	}
	result.fields = fields.clone()
	result.hidden = hidden.clone()
	return result
}

fn (runtime Runtime) hydrated_closure(closure map[string]Value) map[string]Value {
	mut values := closure.clone()
	for name, default_value in closure {
		values[name] = runtime.current_live_identity_binding(default_value) or { default_value }
	}
	return values
}

fn (runtime Runtime) registered_function_closure(func Value) map[string]Value {
	id := function_identity(func) or { return map[string]Value{} }
	return runtime.function_closure_envs[id] or {
		map[string]Value{}
	}
}

fn merged_function_closure(base map[string]Value, registered map[string]Value) map[string]Value {
	mut merged := base.clone()
	for name, value in registered {
		merged[name] = value
	}
	return merged
}

fn (mut runtime Runtime) update_registered_function_closure(func Value, closure map[string]Value) {
	id := function_identity(func) or { return }
	if _ := runtime.function_closure_envs[id] {
		runtime.function_closure_envs[id] = runtime.closure_env_snapshot(closure)
	}
}

fn (mut runtime Runtime) update_registered_function_closure_snapshot(func Value, closure map[string]Value) {
	id := function_identity(func) or { return }
	if _ := runtime.function_closure_envs[id] {
		runtime.function_closure_envs[id] = closure.clone()
	}
}

fn (mut runtime Runtime) sync_last_call_function_closure_to_live_bindings() {
	if !runtime.last_call_function_updated || runtime.last_call_function_value.kind != .func {
		return
	}
	runtime.sync_closure_to_live_bindings(runtime.last_call_function_value.closure)
}

fn (mut runtime Runtime) sync_closure_to_live_bindings(closure map[string]Value) {
	for name, value in closure {
		if name in ['this', 'arguments', new_target_binding_name] {
			continue
		}
		runtime.update_live_binding_if_present(name, value)
	}
	runtime.sync_realm_global_closure(closure)
}

fn (mut runtime Runtime) update_live_binding_if_present(name string, value Value) {
	bound := runtime.bound_value_for_name(name, value)
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if current := runtime.scopes[offset].values[name] {
			if !binding_identity_matches_or_untracked(current, bound) {
				continue
			}
			runtime.scopes[offset].values[name] = bound
			if runtime.scopes[offset].is_closure {
				continue
			}
			runtime.sync_scope_closure_binding(offset, name, bound)
			if offset == 0 {
				runtime.sync_global_binding_property(name, bound)
			}
			return
		}
		if !runtime.scopes[offset].is_closure {
			continue
		}
	}
}

fn (mut runtime Runtime) function_with_current_live_closure(value Value) Value {
	if value.kind != .func || value.closure.len == 0 {
		return value
	}
	mut result := value
	for name, _ in value.closure {
		if live := runtime.current_live_binding(name) {
			result = runtime.function_with_closure_binding(result, name, live)
		}
	}
	return result
}

fn (mut runtime Runtime) register_named_function_closure_envs(names []string, env map[string]Value) {
	if names.len == 0 {
		return
	}
	for name in names {
		value := env[name] or { continue }
		if value.kind == .func {
			snapshot := runtime.function_scope_closure_snapshot(value, env)
			runtime.register_function_closure_env(value, snapshot)
		}
	}
}

fn (mut runtime Runtime) function_scope_closure_snapshot(func Value, env map[string]Value) map[string]Value {
	if function_requires_full_closure(func.defaults, func.body) {
		return runtime.closure_env_snapshot(env)
	}
	mut scoped := map[string]Value{}
	for name in function_capture_names(func.params, func.defaults, func.rest, func.body) {
		if value := env[name] {
			scoped[name] = value
		}
	}
	return runtime.closure_env_snapshot(scoped)
}

fn (mut runtime Runtime) register_function_closure_env(func Value, snapshot map[string]Value) {
	id := function_identity(func) or { return }
	mut captured := runtime.closure_env_snapshot(func.closure)
	for name, value in snapshot {
		captured[name] = value
	}
	runtime.function_closure_envs[id] = captured.clone()
}

fn (mut runtime Runtime) closure_env_snapshot(values map[string]Value) map[string]Value {
	mut snapshot := map[string]Value{}
	for name, value in values {
		if name in ['this', 'arguments', new_target_binding_name] {
			continue
		}
		snapshot[name] = runtime.closure_env_value(value)
	}
	return snapshot
}

fn (mut runtime Runtime) closure_env_value(value Value) Value {
	if value.kind != .func {
		if _ := value_identity(value) {
			return value
		}
	}
	return match value.kind {
		.func {
			function_closure_env_reference(runtime.register_function_identity_value(value))
		}
		.object, .native_func {
			if is_runtime_global_object(value) {
				return global_object_reference_value(value)
			}
			mut fields := map[string]Value{}
			for key, field in value.fields {
				fields[key] = runtime.closure_env_value(field)
			}
			mut hidden := map[string]Value{}
			for key, item in value.hidden {
				hidden[key] = if is_internal_storage_key(key) {
					item
				} else {
					runtime.closure_env_value(item)
				}
			}
			value_with_own_properties_owned(value, fields, hidden)
		}
		.array {
			mut items := []Value{cap: value.items.len}
			for item in value.items {
				items << runtime.closure_env_value(item)
			}
			array_value_preserve_metadata(value, items)
		}
		else {
			value
		}
	}
}

fn function_closure_env_reference(value Value) Value {
	return Value{
		kind:           .func
		text:           value.text
		hidden:         value.hidden.clone()
		flags:          value.flags
		uses_arguments: value.uses_arguments
		has_func_decls: value.has_func_decls
		body_strict:    value.body_strict
		has_defaults:   value.has_defaults
	}
}

fn (runtime Runtime) current_live_binding(name string) ?Value {
	for offset := runtime.scopes.len - 1; offset > 0; offset-- {
		if runtime.scopes[offset].is_closure {
			continue
		}
		if value := runtime.scopes[offset].values[name] {
			return value
		}
	}
	return none
}

fn (runtime Runtime) current_live_identity_binding(value Value) ?Value {
	identity := value_identity(value) or { return none }
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		for _, candidate in runtime.scopes[offset].values {
			candidate_id := value_identity(candidate) or { continue }
			if candidate_id == identity {
				return candidate
			}
		}
	}
	return none
}

fn (runtime Runtime) closure_alias_sync_required(before map[string]Value, after map[string]Value) bool {
	for name, value in after {
		previous := before[name] or { undefined_value() }
		if closure_value_changed(previous, value) {
			if _ := runtime.current_live_binding(name) {
				continue
			}
			if _ := runtime.current_live_identity_binding(value) {
				continue
			}
			return true
		}
	}
	return false
}

fn closure_bindings_changed(before map[string]Value, after map[string]Value) bool {
	for name, value in after {
		previous := before[name] or { undefined_value() }
		if closure_value_changed(previous, value) {
			return true
		}
	}
	return false
}

fn closure_value_changed(left Value, right Value) bool {
	if left.kind != right.kind {
		return true
	}
	if same_value_identity(left, right) {
		return left.kind == .array && left.display() != right.display()
	}
	if left.kind == .func && same_function_identity(left, right) {
		return false
	}
	if left.kind == .number {
		return left.number != right.number || left.text != right.text
	}
	if left.kind == .boolean {
		return left.boolean != right.boolean
	}
	return left.display() != right.display()
}

fn (mut runtime Runtime) sync_function_closure_aliases(func Value, closure map[string]Value) {
	id := function_identity(func) or { return }
	for offset in 0 .. runtime.scopes.len {
		mut updates := map[string]Value{}
		for name, value in runtime.scopes[offset].values {
			updated, changed := value_with_function_closure(value, id, closure)
			if changed {
				updates[name] = updated
			}
		}
		for name, value in updates {
			runtime.scopes[offset].values[name] = value
			if offset == 0 {
				runtime.sync_global_binding_property(name, value)
			}
		}
	}
}

fn value_with_function_closure(value Value, id string, closure map[string]Value) (Value, bool) {
	return match value.kind {
		.func {
			if !value_contains_function_identity(value, id, 0) {
				return value, false
			}
			value_function_with_function_closure(value, id, closure)
		}
		.object {
			if !value_contains_function_identity(value, id, 0) {
				return value, false
			}
			object_with_function_closure(value, id, closure)
		}
		.array {
			if !value_contains_function_identity(value, id, 0) {
				return value, false
			}
			array_with_function_closure(value, id, closure)
		}
		else {
			value, false
		}
	}
}

fn value_function_with_function_closure(value Value, id string, closure map[string]Value) (Value, bool) {
	mut changed := false
	mut result := value
	if current_id := function_identity(value) {
		if current_id == id {
			result.closure = closure.clone()
			changed = true
		}
	}
	mut fields := map[string]Value{}
	for key, field in result.fields {
		updated, field_changed := value_with_function_closure(field, id, closure)
		fields[key] = updated
		changed = changed || field_changed
	}
	mut hidden := map[string]Value{}
	for key, item in result.hidden {
		if is_internal_storage_key(key) {
			hidden[key] = item
			continue
		}
		updated, item_changed := value_with_function_closure(item, id, closure)
		hidden[key] = updated
		changed = changed || item_changed
	}
	mut methods := map[string]Value{}
	for key, method in result.methods {
		updated, method_changed := value_with_function_closure(method, id, closure)
		methods[key] = updated
		changed = changed || method_changed
	}
	result.fields = fields.clone()
	result.hidden = hidden.clone()
	result.methods = methods.clone()
	return result, changed
}

fn object_with_function_closure(value Value, id string, closure map[string]Value) (Value, bool) {
	mut changed := false
	mut fields := map[string]Value{}
	for key, field in value.fields {
		updated, field_changed := value_with_function_closure(field, id, closure)
		fields[key] = updated
		changed = changed || field_changed
	}
	mut hidden := map[string]Value{}
	for key, item in value.hidden {
		if is_internal_storage_key(key) {
			hidden[key] = item
			continue
		}
		updated, item_changed := value_with_function_closure(item, id, closure)
		hidden[key] = updated
		changed = changed || item_changed
	}
	if !changed {
		return value, false
	}
	return value_with_own_properties_owned(value, fields, hidden), true
}

fn array_with_function_closure(value Value, id string, closure map[string]Value) (Value, bool) {
	mut changed := false
	mut items := []Value{cap: value.items.len}
	for item in value.items {
		updated, item_changed := value_with_function_closure(item, id, closure)
		items << updated
		changed = changed || item_changed
	}
	mut result := array_value_preserve_metadata(value, items)
	mut fields := map[string]Value{}
	for key, field in result.fields {
		updated, field_changed := value_with_function_closure(field, id, closure)
		fields[key] = updated
		changed = changed || field_changed
	}
	mut hidden := map[string]Value{}
	for key, item in result.hidden {
		if is_internal_storage_key(key) {
			hidden[key] = item
			continue
		}
		updated, item_changed := value_with_function_closure(item, id, closure)
		hidden[key] = updated
		changed = changed || item_changed
	}
	result.fields = fields.clone()
	result.hidden = hidden.clone()
	return result, changed
}

fn function_with_shared_closure_updates(func Value, updated Value) Value {
	if func.kind != .func || updated.kind != .func || func.closure.len == 0
		|| updated.closure.len == 0 {
		return func
	}
	mut closure := func.closure.clone()
	mut changed := false
	for name, value in updated.closure {
		if _ := closure[name] {
			closure[name] = value
			changed = true
		}
	}
	if !changed {
		return func
	}
	return Value{
		...func
		closure: closure
	}
}
