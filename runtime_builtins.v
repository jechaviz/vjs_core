module veloscript_core

fn (mut runtime Runtime) call_object_static(name string, args []Expr) !Value {
	match name {
		'assign' {
			return runtime.object_assign(args)
		}
		'keys' {
			if args.len == 0 {
				return error('Object.keys requires an argument')
			}
			return object_keys(runtime.eval_expr(args[0])!)!
		}
		'values' {
			if args.len == 0 {
				return error('Object.values requires an argument')
			}
			return object_values(runtime.eval_expr(args[0])!)!
		}
		'entries' {
			if args.len == 0 {
				return error('Object.entries requires an argument')
			}
			return object_entries(runtime.eval_expr(args[0])!)!
		}
		'hasOwn' {
			return runtime.object_has_own_static(args)
		}
		'getOwnPropertyDescriptor' {
			return runtime.object_get_own_property_descriptor(args)
		}
		'getOwnPropertyNames' {
			return runtime.object_get_own_property_names(args)
		}
		'defineProperty' {
			return runtime.object_define_property(args)
		}
		'create' {
			return runtime.object_create(args)
		}
		'getPrototypeOf' {
			return runtime.object_get_prototype_of(args)
		}
		'setPrototypeOf' {
			return runtime.object_set_prototype_of(args)
		}
		else {
			return error('unsupported Object.${name}')
		}
	}
}

fn (mut runtime Runtime) object_assign(args []Expr) !Value {
	if args.len == 0 {
		return error('Object.assign requires a target')
	}
	mut target := runtime.eval_expr(args[0])!
	if target.kind != .object {
		return error('Object.assign target is not object coercible')
	}
	mut fields := target.fields.clone()
	for source_expr in args[1..] {
		source := runtime.eval_expr(source_expr)!
		if source.kind == .undefined || source.kind == .null {
			continue
		}
		if source.kind != .object && source.kind != .array && source.kind != .str {
			return error('Object.assign source is not object coercible')
		}
		for key in object_key_names(source)! {
			fields[key] = object_property_value(source, key)
		}
	}
	target = object_value_preserve_prototype(fields, target.hidden, target)
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, target)
	}
	return target
}

fn (mut runtime Runtime) call_object_member(name string, base Value, args []Expr) !Value {
	match name {
		'hasOwnProperty' {
			if args.len == 0 {
				return bool_value(false)
			}
			key := runtime.eval_expr(args[0])!.display()
			return bool_value(has_own_property(base, key))
		}
		'toString' {
			if base.text == 'Error' {
				return error_to_string(base)
			}
			return string_value(base.display())
		}
		else {
			return error('unsupported Object.prototype.${name}')
		}
	}
}

fn object_keys(base Value) !Value {
	mut items := []Value{}
	for key in object_key_names(base)! {
		items << string_value(key)
	}

	return array_value(items)
}

fn object_values(base Value) !Value {
	mut items := []Value{}
	for key in object_key_names(base)! {
		items << object_property_value(base, key)
	}
	return array_value(items)
}

fn object_entries(base Value) !Value {
	mut items := []Value{}
	for key in object_key_names(base)! {
		items << array_value([string_value(key), object_property_value(base, key)])
	}
	return array_value(items)
}

fn object_key_names(base Value) ![]string {
	match base.kind {
		.object {
			mut keys := base.fields.keys()
			keys.sort()
			return keys
		}
		.array {
			mut keys := []string{cap: base.items.len}
			for index in 0 .. base.items.len {
				keys << index.str()
			}
			return keys
		}
		.str {
			mut keys := []string{cap: base.text.len}
			for index in 0 .. base.text.len {
				keys << index.str()
			}
			return keys
		}
		.set, .map {
			return []
		}
		else {
			return error('Object target is not object coercible')
		}
	}
}

fn object_property_value(base Value, key string) Value {
	match base.kind {
		.object {
			return base.fields[key] or { base.hidden[key] or { undefined_value() } }
		}
		.array {
			index := key.int()
			if index >= 0 && index < base.items.len {
				return base.items[index]
			}
		}
		.str {
			index := key.int()
			if index >= 0 && index < base.text.len {
				return string_value(base.text[index].ascii_str())
			}
		}
		else {}
	}

	return undefined_value()
}

fn iteration_values(base Value, mode string) ![]Value {
	if mode == 'in' {
		return object_keys(base)!.items
	}
	if mode == 'of' {
		return iterable_items(base)!
	}
	return error('unsupported iteration mode ${mode}')
}

fn iterable_items(base Value) ![]Value {
	match base.kind {
		.array {
			return base.items.clone()
		}
		.set, .map {
			return base.items.clone()
		}
		.str {
			mut items := []Value{cap: base.text.len}
			for index in 0 .. base.text.len {
				items << string_value(base.text[index].ascii_str())
			}
			return items
		}
		else {
			return error('value is not iterable')
		}
	}
}

fn (mut runtime Runtime) call_math(name string, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	first := if values.len > 0 { values[0].number } else { 0.0 }
	second := if values.len > 1 { values[1].number } else { first }
	return match name {
		'abs' { number_value(abs_number(first)) }
		'max' { number_value(max_number(first, second)) }
		'min' { number_value(min_number(first, second)) }
		'floor' { number_value(int(first)) }
		else { error('unsupported Math.${name}') }
	}
}

fn has_own_property(base Value, key string) bool {
	match base.kind {
		.object {
			if _ := base.fields[key] {
				return true
			}
			_ := base.hidden[key] or { return false }
			return true
		}
		.array {
			return key == 'length' || array_index_exists(base, key)
		}
		.str {
			return key == 'length' || string_index_exists(base, key)
		}
		else {
			return false
		}
	}
}

fn array_index_exists(base Value, key string) bool {
	index := key.int()
	return index.str() == key && index >= 0 && index < base.items.len
}

fn string_index_exists(base Value, key string) bool {
	index := key.int()
	return index.str() == key && index >= 0 && index < base.text.len
}

fn clamp_index(value int, length int) int {
	if value < 0 {
		adjusted := length + value
		if adjusted < 0 {
			return 0
		}
		return adjusted
	}
	if value > length {
		return length
	}
	return value
}

fn abs_number(value f64) f64 {
	if value < 0 {
		return -value
	}
	return value
}

fn max_number(left f64, right f64) f64 {
	if left > right {
		return left
	}
	return right
}

fn min_number(left f64, right f64) f64 {
	if left < right {
		return left
	}
	return right
}
