module veloscript_core

fn (mut runtime Runtime) call_number_member(name string, base Value, args []Expr) !Value {
	return match name {
		'toString' {
			mut radix := 10
			if args.len > 0 {
				arg := runtime.eval_expr(args[0])!
				radix = int(arg.number)
			}
			string_value(number_to_radix_text(base, radix))
		}
		'valueOf' {
			base
		}
		else {
			error('unsupported Number.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) call_boolean_member(name string, base Value, _ []Expr) !Value {
	return match name {
		'toString' {
			string_value(base.display())
		}
		'valueOf' {
			base
		}
		else {
			error('unsupported Boolean.prototype.${name}')
		}
	}
}

fn number_to_radix_text(value Value, radix int) string {
	if radix == 10 || !is_integer_number(value.number) {
		return value.display()
	}
	if radix < 2 || radix > 36 {
		return value.display()
	}
	mut n := i64(value.number)
	if n == 0 {
		return '0'
	}
	negative := n < 0
	if negative {
		n = -n
	}
	digits := '0123456789abcdefghijklmnopqrstuvwxyz'
	mut out := ''
	for n > 0 {
		digit := int(n % i64(radix))
		out = digits[digit].ascii_str() + out
		n /= i64(radix)
	}
	if negative {
		return '-' + out
	}
	return out
}
