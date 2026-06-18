module vjs_core

fn (mut runtime Runtime) member(expr Expr) !Value {
	base_expr := expr.args[0]
	if base_expr.kind == .identifier && base_expr.value == 'document' {
		if el := runtime.document_element_value(expr.value) {
			return el
		}
	}
	base := runtime.eval_expr(base_expr)!
	runtime.last_property_receiver_updated = false
	runtime.last_property_receiver_value = undefined_value()
	value := runtime.read_member(base, expr.value)!
	if base_expr.kind == .identifier && runtime.last_property_receiver_updated {
		runtime.assign_name(base_expr.value, runtime.last_property_receiver_value)
	}
	runtime.last_property_receiver_updated = false
	runtime.last_property_receiver_value = undefined_value()
	return value
}

fn (mut runtime Runtime) optional_member(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	if base.is_nullish() {
		return undefined_value()
	}
	return runtime.read_member(base, expr.value)!
}

fn (mut runtime Runtime) read_member(base Value, name string) !Value {
	return match base.kind {
		.proxy {
			runtime.proxy_get(base, name)!
		}
		.object {
			if _ := deferred_module_namespace_source(base) {
				return runtime.deferred_module_namespace_property(base, name)
			}
			value := runtime.object_get_property_value(base, name)!
			if name == '__proto__' && value.kind == .undefined && !has_own_property(base, name) {
				object_prototype_value(base)
			} else {
				value
			}
		}
		.func, .native_func {
			if runtime.policy.test262_harness_accelerators && base.text == 'Test262.assert.assert' {
				if native := test262_native_assert_member(name) {
					return native
				}
			}
			if base.text == 'Global.import' && name == 'meta' {
				return object_value({
					'url': string_value(runtime.current_module_url)
				})
			}
			if base.text == 'Global.import' && name == 'source' {
				return function_with_metadata(native_function_value('Global.import.source', 0),
					'source', 1)
			}
			if base.text == 'Global.import' && name == 'defer' {
				return function_with_metadata(native_function_value('Global.import.defer', 0),
					'defer', 1)
			}
			value := runtime.object_get_property_value(base, name)!
			if value.kind == .undefined {
				prototype_value := runtime.current_function_prototype_member(name)
				if prototype_value.kind != .undefined {
					return prototype_value
				}
				function_member_value(name)
			} else {
				value
			}
		}
		.array {
			if is_typed_array_value(base) {
				runtime.typed_array_get_property(base, name, base)!
			} else if name == 'length' {
				number_value(array_logical_length_number(base))
			} else if base.text != '' && name == 'BYTES_PER_ELEMENT' {
				number_value(typed_array_bytes(base.text))
			} else if base.text == 'Arguments' {
				runtime.object_get_property_value(base, name)!
			} else {
				value := object_property_lookup(base, name)
				if value.kind == .undefined {
					array_prototype_member_value(name)
				} else {
					value
				}
			}
		}
		.set, .map {
			if name == 'size' && base.text != 'WeakSet' && base.text != 'WeakMap' {
				number_value(base.items.len)
			} else if base.text == '' || base.text == 'WeakSet' || base.text == 'WeakMap' {
				collection_instance_member_value(base, name)
			} else {
				undefined_value()
			}
		}
		.promise {
			value := runtime.object_get_property_value(base, name)!
			if value.kind != .undefined || stored_own_property_exists(base, name) {
				value
			} else {
				promise_prototype_member_value(name)
			}
		}
		.str {
			value := runtime.current_primitive_prototype_property_value(base, name)!
			if value.kind != .undefined || runtime.primitive_prototype_has_property(base, name) {
				value
			} else if name == 'length' {
				number_value(string_utf16_len_fast(base.text))
			} else {
				string_prototype_member_value(name)
			}
		}
		.number {
			value := runtime.current_primitive_prototype_property_value(base, name)!
			if value.kind != .undefined || runtime.primitive_prototype_has_property(base, name) {
				value
			} else {
				number_prototype_member_value(name)
			}
		}
		.boolean {
			value := runtime.current_primitive_prototype_property_value(base, name)!
			if value.kind != .undefined || runtime.primitive_prototype_has_property(base, name) {
				value
			} else {
				boolean_prototype_member_value(name)
			}
		}
		.bigint {
			value := runtime.current_primitive_prototype_property_value(base, name)!
			if value.kind != .undefined || runtime.primitive_prototype_has_property(base, name) {
				value
			} else {
				bigint_prototype_member_value(name)
			}
		}
		.date {
			value := runtime.object_get_property_value(base, name)!
			if value.kind != .undefined || stored_own_property_exists(base, name) {
				return value
			}
			date_prototype_member_value(name)
		}
		.symbol {
			if name == 'description' {
				symbol_prototype_member_value(name, base)
			} else {
				value := runtime.current_primitive_prototype_property_value(base, name)!
				if value.kind != .undefined || runtime.primitive_prototype_has_property(base, name) {
					value
				} else {
					symbol_prototype_member_value(name, base)
				}
			}
		}
		.regexp {
			value := runtime.object_get_property_value(base, name)!
			if value.kind != .undefined || stored_own_property_exists(base, name)
				|| name == 'lastIndex' {
				return value
			}
			match name {
				'global' { bool_value(base.flags.contains('g')) }
				'ignoreCase' { bool_value(base.flags.contains('i')) }
				'multiline' { bool_value(base.flags.contains('m')) }
				'dotAll' { bool_value(base.flags.contains('s')) }
				'hasIndices' { bool_value(base.flags.contains('d')) }
				'unicode' { bool_value(base.flags.contains('u')) }
				'unicodeSets' { bool_value(base.flags.contains('v')) }
				'sticky' { bool_value(base.flags.contains('y')) }
				'source' { string_value(regexp_source_pattern(base.text)) }
				'flags' { string_value(base.flags) }
				'lastIndex' { number_value(base.number) }
				else { regexp_prototype_member_value(name) }
			}
		}
		.dom_node {
			runtime.read_dom_node_member(base.selector, name)
		}
		.dom_style {
			string_value(runtime.dom_style_property(base.selector, name))
		}
		.dom_dataset {
			string_value(runtime.dom_dataset_property(base.selector, name))
		}
		else {
			undefined_value()
		}
	}
}

fn (runtime Runtime) current_function_prototype_member(name string) Value {
	function_ctor := runtime.lookup('Function') or { return undefined_value() }
	prototype := runtime.live_identity_value(object_property_lookup(function_ctor, 'prototype'))
	if prototype.kind != .object {
		return undefined_value()
	}
	return object_property_lookup(prototype, name)
}

fn (mut runtime Runtime) index(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	key := runtime.eval_expr(expr.args[1])!
	return runtime.read_index(base, key)!
}

fn (mut runtime Runtime) optional_index(expr Expr) !Value {
	base := runtime.eval_expr(expr.args[0])!
	if base.is_nullish() {
		return undefined_value()
	}
	key := runtime.eval_expr(expr.args[1])!
	return runtime.read_index(base, key)!
}

fn (mut runtime Runtime) read_index(base Value, key Value) !Value {
	return match base.kind {
		.array {
			if is_typed_array_value(base) {
				key_text := runtime.property_key_value(key)!
				if runtime.throwing {
					return undefined_value()
				}
				return runtime.typed_array_get_property(base, key_text, base)
			}
			if key.kind != .number {
				key_text := runtime.property_key_value(key)!
				if runtime.throwing {
					return undefined_value()
				}
				if is_array_index_property_key(key_text) {
					return runtime.object_get_property_value(base, key_text)
				}
				return object_property_lookup(base, key_text)
			}
			key_text := property_key(key)
			if is_array_index_property_key(key_text) {
				if key_text.i64() > i64(max_host_index_integer) {
					return runtime.object_get_property_value(base, key_text)
				}
			}
			index := int(key.number)
			if index >= 0 {
				runtime.object_get_property_value(base, index.str())!
			} else {
				object_property_lookup(base, property_key(key))
			}
		}
		.object {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.object_get_property_value(base, key_text)!
		}
		.proxy {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.proxy_get(base, key_text)!
		}
		.func, .native_func {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.object_get_property_value(base, key_text)!
		}
		.regexp {
			if is_symbol_split_key(key) {
				regexp_prototype_native_function_for_realm(regexp_realm(base), 'split', 2)
			} else {
				key_text := runtime.property_key_value(key)!
				if runtime.throwing {
					return undefined_value()
				}
				runtime.object_get_property_value(base, key_text)!
			}
		}
		.date {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.object_get_property_value(base, key_text)!
		}
		.promise {
			key_text := runtime.property_key_value(key)!
			if runtime.throwing {
				return undefined_value()
			}
			runtime.object_get_property_value(base, key_text)!
		}
		.set, .map {
			if is_symbol_iterator_key(key) && base.text != 'WeakSet' && base.text != 'WeakMap' {
				if base.kind == .set {
					return collection_prototype_member_value('Set', 'values')
				}
				return collection_prototype_member_value('Map', 'entries')
			}
			undefined_value()
		}
		.str {
			if is_symbol_iterator_key(key) {
				return runtime.iterator_factory_value(string_iterator_items(base.text))
			}
			if key.kind != .number {
				return undefined_value()
			}
			index := int(key.number)
			unit := string_utf16_unit_at(base.text, index) or { return undefined_value() }
			string_value(string_from_utf16_unit(unit))
		}
		else {
			undefined_value()
		}
	}
}

fn (mut runtime Runtime) call_member(target Expr, args []Expr) !Value {
	return runtime.call_member_with_mode(target, args, false)
}

fn (mut runtime Runtime) call_member_optional(target Expr, args []Expr) !Value {
	return runtime.call_member_with_mode(target, args, true)
}

fn (mut runtime Runtime) call_member_with_mode(target Expr, args []Expr, optional_method bool) !Value {
	if target.args.len == 0 {
		return error('member call target missing')
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'super' {
		return runtime.call_super_method(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Math' {
		return runtime.call_math(target.value, args)!
	}
	if target.args[0].kind == .identifier && has_function_member(target.value) {
		base := runtime.lookup(target.args[0].value)!
		if base.kind in [.func, .native_func] {
			return runtime.call_function_like_member(target, base, args, optional_method)
		}
		if base.kind in [.object, .array, .func, .native_func, .proxy] && !(base.kind == .array
			&& base.text == 'Arguments') && !has_property(base, target.value) {
			if optional_method {
				return undefined_value()
			}
			return runtime.throw_type_error('${target.value} is not callable')
		}
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Object'
		&& object_constructor_static_method_name(target.value) {
		return runtime.call_object_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'assert'
		&& runtime.policy.test262_harness_accelerators {
		if native := test262_native_assert_member(target.value) {
			return runtime.call_test262_assert_member_fast(native, args)
		}
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Array'
		&& is_array_static_name(target.value) {
		return runtime.call_array_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'JSON' {
		return runtime.call_json_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Number'
		&& number_constructor_static_method_name(target.value) {
		return runtime.call_number_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'String' {
		return runtime.call_string_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Date'
		&& date_constructor_static_method_name(target.value) {
		return runtime.call_date_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Promise' {
		return runtime.call_promise_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Reflect' {
		return runtime.call_reflect_static(target.value, args)!
	}
	if target.args[0].kind == .identifier && target.args[0].value == 'Atomics' {
		return runtime.call_atomics_static(target.value, args)!
	}
	mut base := runtime.eval_expr(target.args[0])!
	base = runtime.live_identity_value(base)
	if base.is_nullish() && (target.kind == .optional_member || optional_method
		|| expr_contains_optional(target.args[0])) {
		return undefined_value()
	}
	if base.kind == .object && target.args[0].kind == .identifier
		&& target.args[0].value == 'document' {
		result := runtime.call_document_member(target.value, args)!
		if result.handled {
			return result.value
		}
	}
	if base.kind == .class_list {
		name := runtime.eval_expr(args[0])!.display()
		present := if node := runtime.dom.find(base.selector) {
			name in node.classes
		} else {
			false
		}
		match target.value {
			'add' {
				runtime.ops << dom_op(.add_class, base.selector, 'class', name, 0)
			}
			'remove' {
				runtime.ops << dom_op(.remove_class, base.selector, 'class', name, 0)
			}
			'toggle' {
				// Alternate based on the element's current class set: remove if
				// present, add if absent. Returns whether the class is now present.
				if present {
					runtime.ops << dom_op(.remove_class, base.selector, 'class', name, 0)
					return bool_value(false)
				}
				runtime.ops << dom_op(.add_class, base.selector, 'class', name, 0)
				return bool_value(true)
			}
			'contains' {
				return bool_value(present)
			}
			'replace' {
				// classList.replace(old, new): swap old->new if present. Returns
				// whether the replacement happened (old token existed).
				new_name := runtime.eval_expr(args[1])!.display()
				if present {
					runtime.ops << dom_op(.remove_class, base.selector, 'class', name, 0)
					runtime.ops << dom_op(.add_class, base.selector, 'class', new_name, 0)
					return bool_value(true)
				}
				return bool_value(false)
			}
			else {
				return error('unsupported classList.${target.value}')
			}
		}

		return null_value()
	}
	if base.kind == .dom_style {
		match target.value {
			'setProperty' {
				prop := runtime.eval_expr(args[0])!.display()
				val := if args.len > 1 { runtime.eval_expr(args[1])!.display() } else { '' }
				runtime.ops << dom_op(.set_style, base.selector, css_property_name(prop),
					val, 0)
				return undefined_value()
			}
			'removeProperty' {
				prop := runtime.eval_expr(args[0])!.display()
				old := runtime.dom_style_property(base.selector, prop)
				runtime.ops << dom_op(.set_style, base.selector, css_property_name(prop),
					'', 0)
				return string_value(old)
			}
			'getPropertyValue' {
				prop := runtime.eval_expr(args[0])!.display()
				return string_value(runtime.dom_style_property(base.selector, prop))
			}
			else {
				return error('unsupported style.${target.value}')
			}
		}
	}
	if base.kind == .object {
		if is_created_element(base) {
			res := runtime.call_created_element_member(target, base, args)!
			if res.handled {
				return res.value
			}
		}
		if is_weak_ref_object(base) {
			return runtime.call_weak_ref_object_member(target, base, args)!
		}
		if is_disposable_stack_object(base) {
			return runtime.call_disposable_stack_member(target, base, args)!
		}
		if is_array_buffer_value(base) {
			return runtime.call_array_buffer_member(target, base, args)!
		}
		if is_data_view_value(base) {
			return runtime.call_data_view_member(target, base, args)!
		}
		method := runtime.object_get_property_value_with_receiver(base, target.value, base)!
		if runtime.throwing {
			return undefined_value()
		}
		if method.kind != .undefined {
			if optional_method && method.is_nullish() {
				return undefined_value()
			}
			if is_callable(method) {
				result, updated_this, updated := runtime.call_callable_value_with_this_update(method,
					runtime.eval_argument_values(args)!, base)!
				if updated && target.args[0].kind == .identifier {
					runtime.assign_name(target.args[0].value, updated_this)
				}
				return result
			}
			return runtime.throw_type_error('${target.value} is not callable')
		}
		if optional_method && !has_object_builtin(target.value) {
			return undefined_value()
		}
		return runtime.call_object_member(target.value, base, args)!
	}
	if base.kind == .proxy {
		return runtime.call_proxy_member(target, base, args, optional_method)!
	}
	if base.kind == .func || base.kind == .native_func {
		return runtime.call_function_like_member(target, base, args, optional_method)
	}
	if base.kind == .array {
		return runtime.call_array_member(target, base, args)!
	}
	if base.kind == .set {
		return runtime.call_set_member(target, base, args)!
	}
	if base.kind == .map {
		return runtime.call_map_member(target, base, args)!
	}
	if base.kind == .promise {
		method := runtime.object_get_property_value(base, target.value)!
		if runtime.throwing {
			return undefined_value()
		}
		if method.kind != .undefined || stored_own_property_exists(base, target.value) {
			if optional_method && method.is_nullish() {
				return undefined_value()
			}
			return runtime.call_callable_value(method, runtime.eval_argument_values(args)!, base)
		}
		return runtime.call_promise_member(target.value, base, args)!
	}
	if base.kind == .str {
		return runtime.call_primitive_value_member(target, base, args, optional_method)!
	}
	if base.kind == .number {
		return runtime.call_primitive_value_member(target, base, args, optional_method)!
	}
	if base.kind == .bigint {
		return runtime.call_primitive_value_member(target, base, args, optional_method)!
	}
	if base.kind == .boolean {
		return runtime.call_primitive_value_member(target, base, args, optional_method)!
	}
	if base.kind == .symbol {
		return runtime.call_primitive_value_member(target, base, args, optional_method)!
	}
	if base.kind == .regexp {
		return runtime.call_regexp_member(target.value, base, args, target.args[0])!
	}
	if base.kind == .date {
		method := runtime.object_get_property_value(base, target.value)!
		if runtime.throwing {
			return undefined_value()
		}
		if method.kind != .undefined || stored_own_property_exists(base, target.value) {
			if optional_method && method.is_nullish() {
				return undefined_value()
			}
			return runtime.call_callable_value(method, runtime.eval_argument_values(args)!, base)
		}
		prototype := runtime.current_constructor_prototype('Date', builtin_date_prototype_object())
		prototype_method := runtime.object_get_property_value_with_receiver(prototype,
			target.value, base)!
		if runtime.throwing {
			return undefined_value()
		}
		if prototype_method.kind != .undefined || has_property(prototype, target.value) {
			if optional_method && prototype_method.is_nullish() {
				return undefined_value()
			}
			result, updated_this, updated := runtime.call_callable_value_with_this_update(prototype_method,
				runtime.eval_argument_values(args)!, base)!
			if updated && target.args[0].kind == .identifier {
				runtime.assign_name(target.args[0].value, updated_this)
			}
			return result
		}
		if optional_method {
			return undefined_value()
		}
		return runtime.throw_type_error('${target.value} is not callable')
	}
	if base.kind == .dom_node {
		return runtime.call_dom_node_member(target.value, base, args)!
	}
	if optional_method {
		return undefined_value()
	}
	return runtime.throw_type_error('${target.value} is not callable')
}

fn has_object_builtin(name string) bool {
	return is_object_prototype_builtin(name)
}
