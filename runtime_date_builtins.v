module veloscript_core

import time

fn is_date_constructor(name string) bool {
	return name == 'Date'
}

fn (mut runtime Runtime) new_date(args []Expr) !Value {
	if args.len == 0 {
		return date_value(f64(time.now().unix_milli()))
	}
	return date_value(date_ms_from_value(runtime.eval_expr(args[0])!)!)
}

fn (mut runtime Runtime) call_date_static(name string, args []Expr) !Value {
	return call_date_static_values(name, runtime.eval_argument_values(args)!)
}

fn call_date_static_values(name string, values []Value) !Value {
	match name {
		'now' {
			return number_value(f64(time.now().unix_milli()))
		}
		'parse' {
			if values.len == 0 {
				return number_value(0)
			}
			return number_value(date_ms_from_value(values[0])!)
		}
		else {
			return error('unsupported Date.${name}')
		}
	}
}

fn (mut runtime Runtime) call_date_member(name string, base Value, _args []Expr) !Value {
	t := time.unix_milli(i64(base.number))
	return match name {
		'getTime' { number_value(base.number) }
		'valueOf' { number_value(base.number) }
		'toISOString' { string_value(date_iso_string(base.number)) }
		'toJSON' { string_value(date_iso_string(base.number)) }
		'getUTCFullYear' { number_value(t.year) }
		'getUTCMonth' { number_value(t.month - 1) }
		'getUTCDate' { number_value(t.day) }
		'getUTCDay' { number_value(t.day_of_week() % 7) }
		'getUTCHours' { number_value(t.hour) }
		'getUTCMinutes' { number_value(t.minute) }
		'getUTCSeconds' { number_value(t.second) }
		'getUTCMilliseconds' { number_value(t.nanosecond / 1_000_000) }
		else { error('unsupported Date.prototype.${name}') }
	}
}

fn date_ms_from_value(value Value) !f64 {
	return match value.kind {
		.number {
			value.number
		}
		.str {
			parsed := time.parse_iso8601(value.text) or { return error('Date.parse ${err.msg()}') }
			f64(parsed.unix_milli())
		}
		.date {
			value.number
		}
		else {
			value.display().f64()
		}
	}
}

fn date_iso_string(ms f64) string {
	t := time.unix_milli(i64(ms))
	milli := t.nanosecond / 1_000_000
	return '${pad_int(t.year, 4)}-${pad_int(t.month, 2)}-${pad_int(t.day, 2)}T${pad_int(t.hour, 2)}:${pad_int(t.minute,
		2)}:${pad_int(t.second, 2)}.${pad_int(milli, 3)}Z'
}

fn pad_int(value int, width int) string {
	mut text := value.str()
	for text.len < width {
		text = '0' + text
	}
	return text
}
