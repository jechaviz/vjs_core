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
	target = object_value(fields)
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
		else {
			return error('Object target is not object coercible')
		}
	}
}

fn object_property_value(base Value, key string) Value {
	match base.kind {
		.object {
			return base.fields[key] or { undefined_value() }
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

fn (mut runtime Runtime) call_array_static(name string, args []Expr) !Value {
	match name {
		'from' {
			if args.len == 0 {
				return array_value([])
			}
			return array_value(iterable_items(runtime.eval_expr(args[0])!)!)
		}
		'of' {
			return array_value(runtime.eval_argument_values(args)!)
		}
		'isArray' {
			if args.len == 0 {
				return bool_value(false)
			}
			return bool_value(runtime.eval_expr(args[0])!.kind == .array)
		}
		else {
			return error('unsupported Array.${name}')
		}
	}
}

fn (mut runtime Runtime) call_array_member(target Expr, base Value, args []Expr) !Value {
	match target.value {
		'push' {
			if target.args[0].kind != .identifier {
				return error('array push requires assignable receiver')
			}
			mut items := base.items.clone()
			items << runtime.eval_argument_values(args)!
			runtime.assign_name(target.args[0].value, array_value(items))
			return number_value(items.len)
		}
		'pop' {
			if target.args[0].kind != .identifier {
				return error('array pop requires assignable receiver')
			}
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[items.len - 1] }
			if items.len > 0 {
				items.delete(items.len - 1)
			}
			runtime.assign_name(target.args[0].value, array_value(items))
			return value
		}
		'shift' {
			if target.args[0].kind != .identifier {
				return error('array shift requires assignable receiver')
			}
			mut items := base.items.clone()
			value := if items.len == 0 { undefined_value() } else { items[0] }
			if items.len > 0 {
				items.delete(0)
			}
			runtime.assign_name(target.args[0].value, array_value(items))
			return value
		}
		'unshift' {
			if target.args[0].kind != .identifier {
				return error('array unshift requires assignable receiver')
			}
			mut items := runtime.eval_argument_values(args)!
			items << base.items
			runtime.assign_name(target.args[0].value, array_value(items))
			return number_value(items.len)
		}
		'join' {
			sep := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { ',' }
			return string_value(base.items.map(it.display()).join(sep))
		}
		'slice' {
			start := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			end := if args.len > 1 {
				int(runtime.eval_expr(args[1])!.number)
			} else {
				base.items.len
			}
			from := clamp_index(start, base.items.len)
			to := clamp_index(end, base.items.len)
			if to < from {
				return array_value([])
			}
			return array_value(base.items[from..to])
		}
		'map' {
			callback := runtime.array_callback(args)!
			mut mapped := []Value{cap: base.items.len}
			for index, item in base.items {
				mapped << runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!
			}
			return array_value(mapped)
		}
		'filter' {
			callback := runtime.array_callback(args)!
			mut filtered := []Value{}
			for index, item in base.items {
				keep := runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!
				if keep.truthy() {
					filtered << item
				}
			}
			return array_value(filtered)
		}
		'forEach' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!
			}
			return undefined_value()
		}
		'some' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				if runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!.truthy()
				{
					return bool_value(true)
				}
			}
			return bool_value(false)
		}
		'every' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				if !runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!.truthy() {
					return bool_value(false)
				}
			}
			return bool_value(true)
		}
		'find' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				if runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!.truthy()
				{
					return item
				}
			}
			return undefined_value()
		}
		'findIndex' {
			callback := runtime.array_callback(args)!
			for index, item in base.items {
				if runtime.call_user_function_values(callback, [
					item,
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!.truthy()
				{
					return number_value(index)
				}
			}
			return number_value(-1)
		}
		'flat' {
			mut flattened := []Value{}
			for item in base.items {
				if item.kind == .array {
					flattened << item.items
				} else {
					flattened << item
				}
			}
			return array_value(flattened)
		}
		'reduce' {
			callback := runtime.array_callback(args)!
			if base.items.len == 0 && args.len < 2 {
				return error('reduce of empty array with no initial value')
			}
			mut index := 0
			mut acc := if args.len > 1 {
				runtime.eval_expr(args[1])!
			} else {
				index = 1
				base.items[0]
			}
			for index < base.items.len {
				acc = runtime.call_user_function_values(callback, [
					acc,
					base.items[index],
					number_value(index),
					array_value(base.items),
				], undefined_value(), false)!
				index++
			}
			return acc
		}
		'includes' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			for item in base.items {
				if strict_equal(item, needle) {
					return bool_value(true)
				}
			}
			return bool_value(false)
		}
		'indexOf' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			for index, item in base.items {
				if strict_equal(item, needle) {
					return number_value(index)
				}
			}
			return number_value(-1)
		}
		else {
			return error('unsupported Array.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) array_callback(args []Expr) !Value {
	if args.len == 0 {
		return error('array callback required')
	}
	callback := runtime.eval_expr(args[0])!
	if callback.kind != .func {
		return error('array callback must be a function')
	}
	return callback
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
			_ := base.fields[key] or { return false }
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
