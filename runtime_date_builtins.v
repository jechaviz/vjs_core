module veloscript_core

import math
import time

fn is_date_constructor(name string) bool {
	return name == 'Date'
}

fn (mut runtime Runtime) new_date(args []Expr) !Value {
	if args.len == 0 {
		return runtime.date_value_with_identity(date_value(f64(time.now().unix_milli())))
	}
	if args.len > 1 {
		ms := runtime.date_utc_ms_from_values(runtime.eval_argument_values(args)!)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.date_value_with_identity(date_value(ms))
	}
	ms := runtime.date_ms_from_value(runtime.eval_expr(args[0])!)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.date_value_with_identity(date_value(ms))
}

fn (mut runtime Runtime) call_date_static(name string, args []Expr) !Value {
	return runtime.call_date_static_values(name, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) call_date_static_values(name string, values []Value) !Value {
	match name {
		'now' {
			return number_value(f64(time.now().unix_milli()))
		}
		'parse' {
			if values.len == 0 {
				return number_value(math.nan())
			}
			text := runtime.to_js_string_value(values[0])!
			if runtime.throwing {
				return undefined_value()
			}
			return number_value(date_ms_from_primitive_value(string_value(text))!)
		}
		'UTC' {
			ms := runtime.date_utc_ms_from_values(values)!
			if runtime.throwing {
				return undefined_value()
			}
			return number_value(ms)
		}
		else {
			return error('unsupported Date.${name}')
		}
	}
}

fn (mut runtime Runtime) call_date_member(name string, base Value, _args []Expr) !Value {
	if name == 'getYear' {
		return date_get_year_value(base)
	}
	if name == 'getTime' || name == 'valueOf' {
		return number_value(base.number)
	}
	if is_nan_number(base.number) {
		return match name {
			'toString', 'toDateString', 'toTimeString', 'toUTCString', 'toGMTString',
			'toLocaleString', 'toLocaleDateString', 'toLocaleTimeString' {
				string_value('Invalid Date')
			}
			'toJSON' {
				null_value()
			}
			'toISOString' {
				error('Invalid Date')
			}
			'getUTCFullYear', 'getFullYear', 'getUTCMonth', 'getMonth', 'getUTCDate', 'getDate',
			'getUTCDay', 'getDay', 'getUTCHours', 'getHours', 'getUTCMinutes', 'getMinutes',
			'getUTCSeconds', 'getSeconds', 'getUTCMilliseconds', 'getMilliseconds',
			'getTimezoneOffset', 'getYear' {
				number_value(math.nan())
			}
			else {
				error('unsupported Date.prototype.${name}')
			}
		}
	}
	t := time.unix_milli(i64(base.number))
	return match name {
		'toString' { string_value(date_utc_string(base.number)) }
		'toDateString' { string_value(date_date_string(base.number)) }
		'toTimeString' { string_value(date_time_string(base.number)) }
		'toISOString' { string_value(date_iso_string(base.number)) }
		'toUTCString', 'toGMTString' { string_value(date_utc_string(base.number)) }
		'toLocaleString' { string_value(date_utc_string(base.number)) }
		'toLocaleDateString' { string_value(date_date_string(base.number)) }
		'toLocaleTimeString' { string_value(date_time_string(base.number)) }
		'toJSON' { string_value(date_iso_string(base.number)) }
		'getUTCFullYear', 'getFullYear' { number_value(t.year) }
		'getYear' { number_value(t.year - 1900) }
		'getUTCMonth', 'getMonth' { number_value(t.month - 1) }
		'getUTCDate', 'getDate' { number_value(t.day) }
		'getUTCDay', 'getDay' { number_value(t.day_of_week() % 7) }
		'getUTCHours', 'getHours' { number_value(t.hour) }
		'getUTCMinutes', 'getMinutes' { number_value(t.minute) }
		'getUTCSeconds', 'getSeconds' { number_value(t.second) }
		'getUTCMilliseconds', 'getMilliseconds' { number_value(t.nanosecond / 1_000_000) }
		'getTimezoneOffset' { number_value(0) }
		else { error('unsupported Date.prototype.${name}') }
	}
}

fn (mut runtime Runtime) call_date_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if receiver.kind != .date {
		runtime.throwing = true
		runtime.throw_value = error_object_value('TypeError',
			string_value('Date.prototype.${name} receiver is not a Date'))
		return undefined_value()
	}
	if name == date_symbol_to_primitive_native_name {
		return runtime.date_to_primitive_value(receiver, values)
	}
	if is_date_setter_method(name) {
		return runtime.date_setter_value(name, receiver, values)!
	}
	return match name {
		'getYear' { date_get_year_value(receiver) }
		'getDate', 'getDay', 'getFullYear', 'getHours', 'getMilliseconds', 'getMinutes',
		'getMonth', 'getSeconds', 'getTime', 'getTimezoneOffset', 'getUTCDate', 'getUTCDay',
		'getUTCFullYear', 'getUTCHours', 'getUTCMilliseconds', 'getUTCMinutes', 'getUTCMonth',
		'getUTCSeconds', 'toDateString', 'toGMTString', 'toISOString', 'toJSON',
		'toLocaleDateString', 'toLocaleString', 'toLocaleTimeString', 'toString', 'toTimeString',
		'toUTCString', 'valueOf' {
			runtime.call_date_member(name, receiver, []Expr{})
		}
		else {
			error('unsupported Date.prototype.${name}')
		}
	}
}

fn date_setter_method_names() []string {
	return [
		'setDate',
		'setFullYear',
		'setHours',
		'setMilliseconds',
		'setMinutes',
		'setMonth',
		'setSeconds',
		'setTime',
		'setUTCDate',
		'setUTCFullYear',
		'setUTCHours',
		'setUTCMilliseconds',
		'setUTCMinutes',
		'setUTCMonth',
		'setUTCSeconds',
		'setYear',
	]
}

fn is_date_setter_method(name string) bool {
	return name in date_setter_method_names()
}

fn (mut runtime Runtime) date_setter_value(name string, receiver Value, values []Value) !Value {
	runtime.clear_last_call_this_update()
	result := match name {
		'setDate', 'setUTCDate' { runtime.date_set_date_value(receiver, values)! }
		'setFullYear', 'setUTCFullYear' { runtime.date_set_full_year_value(receiver, values)! }
		'setHours', 'setUTCHours' { runtime.date_set_hours_value(receiver, values)! }
		'setMilliseconds', 'setUTCMilliseconds' {
			runtime.date_set_milliseconds_value(receiver, values)!
		}
		'setMinutes', 'setUTCMinutes' { runtime.date_set_minutes_value(receiver, values)! }
		'setMonth', 'setUTCMonth' { runtime.date_set_month_value(receiver, values)! }
		'setSeconds', 'setUTCSeconds' { runtime.date_set_seconds_value(receiver, values)! }
		'setTime' { runtime.date_set_time_value(values)! }
		'setYear' { runtime.date_set_year_value(receiver, values)! }
		else { return error('unsupported Date.prototype.${name}') }
	}
	if runtime.throwing {
		return result
	}
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = runtime.date_value_preserve_identity(receiver,
		date_value(result.number))
	return result
}

fn date_get_year_value(base Value) Value {
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	return number_value(utc_year_from_ms(base.number) - 1900)
}

fn (mut runtime Runtime) date_set_year_value(base Value, values []Value) !Value {
	year_number := if values.len > 0 { runtime.to_number_value(values[0])! } else { math.nan() }
	if runtime.throwing {
		return undefined_value()
	}
	if is_nan_number(year_number) {
		return number_value(math.nan())
	}
	mut year := int(math.trunc(year_number))
	if year >= 0 && year <= 99 {
		year += 1900
	}
	t := if is_nan_number(base.number) {
		time.unix_milli(0)
	} else {
		time.unix_milli(i64(base.number))
	}
	ms := date_utc_ms_from_number_values([
		number_value(year),
		number_value(t.month - 1),
		number_value(t.day),
		number_value(t.hour),
		number_value(t.minute),
		number_value(t.second),
		number_value(t.nanosecond / 1_000_000),
	])
	return number_value(time_clip(ms))
}

fn (mut runtime Runtime) date_set_full_year_value(base Value, values []Value) !Value {
	base_ms := if is_nan_number(base.number) { 0.0 } else { base.number }
	t := time.unix_milli(i64(base_ms))
	year := runtime.date_set_arg(values, 0, math.nan())!
	month := runtime.date_set_arg(values, 1, f64(t.month - 1))!
	day := runtime.date_set_arg(values, 2, f64(t.day))!
	if runtime.throwing {
		return undefined_value()
	}
	ms := date_ms_from_full_year_parts(year, month, day, f64(t.hour), f64(t.minute),
		f64(t.second), f64(t.nanosecond / 1_000_000))
	return number_value(time_clip(ms))
}

fn (mut runtime Runtime) date_set_month_value(base Value, values []Value) !Value {
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	month := runtime.date_set_arg(values, 0, math.nan())!
	day := runtime.date_set_arg(values, 1, f64(t.day))!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(time_clip(date_ms_from_full_year_parts(f64(t.year), month, day,
		f64(t.hour), f64(t.minute), f64(t.second), f64(t.nanosecond / 1_000_000))))
}

fn (mut runtime Runtime) date_set_date_value(base Value, values []Value) !Value {
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	day := runtime.date_set_arg(values, 0, math.nan())!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(time_clip(date_ms_from_full_year_parts(f64(t.year), f64(t.month - 1),
		day, f64(t.hour), f64(t.minute), f64(t.second),
		f64(t.nanosecond / 1_000_000))))
}

fn (mut runtime Runtime) date_set_hours_value(base Value, values []Value) !Value {
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	hour := runtime.date_set_arg(values, 0, math.nan())!
	minute := runtime.date_set_arg(values, 1, f64(t.minute))!
	second := runtime.date_set_arg(values, 2, f64(t.second))!
	milli := runtime.date_set_arg(values, 3, f64(t.nanosecond / 1_000_000))!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.date_set_time_parts_value(t, hour, minute, second, milli)
}

fn (mut runtime Runtime) date_set_minutes_value(base Value, values []Value) !Value {
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	minute := runtime.date_set_arg(values, 0, math.nan())!
	second := runtime.date_set_arg(values, 1, f64(t.second))!
	milli := runtime.date_set_arg(values, 2, f64(t.nanosecond / 1_000_000))!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.date_set_time_parts_value(t, f64(t.hour), minute, second, milli)
}

fn (mut runtime Runtime) date_set_seconds_value(base Value, values []Value) !Value {
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	second := runtime.date_set_arg(values, 0, math.nan())!
	milli := runtime.date_set_arg(values, 1, f64(t.nanosecond / 1_000_000))!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.date_set_time_parts_value(t, f64(t.hour), f64(t.minute), second, milli)
}

fn (mut runtime Runtime) date_set_milliseconds_value(base Value, values []Value) !Value {
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	milli := runtime.date_set_arg(values, 0, math.nan())!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.date_set_time_parts_value(t, f64(t.hour), f64(t.minute), f64(t.second),
		milli)
}

fn (mut runtime Runtime) date_set_time_parts_value(t time.Time, hour f64, minute f64, second f64, milli f64) !Value {
	return number_value(time_clip(date_ms_from_full_year_parts(f64(t.year), f64(t.month - 1),
		f64(t.day), hour, minute, second, milli)))
}

fn (mut runtime Runtime) date_set_time_value(values []Value) !Value {
	ms := if values.len > 0 { runtime.to_number_value(values[0])! } else { math.nan() }
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(time_clip(ms))
}

fn (mut runtime Runtime) date_set_arg(values []Value, index int, fallback f64) !f64 {
	if index >= values.len {
		return fallback
	}
	return runtime.to_number_value(values[index])!
}

fn (mut runtime Runtime) date_ms_from_value(value Value) !f64 {
	if value.kind == .date {
		return value.number
	}
	primitive := runtime.to_primitive_value(value, 'default')!
	if runtime.throwing {
		return math.nan()
	}
	if primitive.kind == .str {
		return date_ms_from_primitive_value(primitive)!
	}
	number := runtime.to_number_value(primitive)!
	if runtime.throwing {
		return math.nan()
	}
	return number
}

fn date_ms_from_primitive_value(value Value) !f64 {
	return match value.kind {
		.number {
			value.number
		}
		.str {
			parsed := time.parse_iso8601(value.text) or { return math.nan() }
			f64(parsed.unix_milli())
		}
		.date {
			value.number
		}
		else {
			math.nan()
		}
	}
}

fn time_clip(ms f64) f64 {
	if !is_finite_number(ms) || math.abs(ms) > 8_640_000_000_000_000.0 {
		return math.nan()
	}
	return math.trunc(ms)
}

fn (mut runtime Runtime) date_utc_ms_from_values(values []Value) !f64 {
	year_value := runtime.date_utc_arg(values, 0, math.nan())!
	month_value := runtime.date_utc_arg(values, 1, 0.0)!
	day_value := runtime.date_utc_arg(values, 2, 1.0)!
	hour_value := runtime.date_utc_arg(values, 3, 0.0)!
	minute_value := runtime.date_utc_arg(values, 4, 0.0)!
	second_value := runtime.date_utc_arg(values, 5, 0.0)!
	milli_value := runtime.date_utc_arg(values, 6, 0.0)!
	if runtime.throwing {
		return math.nan()
	}
	return date_utc_ms_from_parts(year_value, month_value, day_value, hour_value, minute_value,
		second_value, milli_value)
}

fn date_ms_from_full_year_parts(year_value f64, month_value f64, day_value f64, hour_value f64, minute_value f64, second_value f64, milli_value f64) f64 {
	for value in [year_value, month_value, day_value, hour_value, minute_value, second_value,
		milli_value] {
		if !is_finite_number(value) {
			return math.nan()
		}
	}
	utc_year, month := normalized_utc_year_month(int(math.trunc(year_value)),
		int(math.trunc(month_value)))
	days := time.days_from_unix_epoch(utc_year, month, int(math.trunc(day_value)))
	return f64(days) * 86_400_000.0 + math.trunc(hour_value) * 3_600_000.0 +
		math.trunc(minute_value) * 60_000.0 + math.trunc(second_value) * 1_000.0 +
		math.trunc(milli_value)
}

fn date_utc_ms_from_number_values(values []Value) f64 {
	year_value := date_utc_arg(values, 0, math.nan())
	month_value := date_utc_arg(values, 1, 0.0)
	day_value := date_utc_arg(values, 2, 1.0)
	hour_value := date_utc_arg(values, 3, 0.0)
	minute_value := date_utc_arg(values, 4, 0.0)
	second_value := date_utc_arg(values, 5, 0.0)
	milli_value := date_utc_arg(values, 6, 0.0)
	return date_utc_ms_from_parts(year_value, month_value, day_value, hour_value, minute_value,
		second_value, milli_value)
}

fn date_utc_ms_from_parts(year_value f64, month_value f64, day_value f64, hour_value f64, minute_value f64, second_value f64, milli_value f64) f64 {
	for value in [year_value, month_value, day_value, hour_value, minute_value, second_value,
		milli_value] {
		if !is_finite_number(value) {
			return math.nan()
		}
	}
	mut year := int(math.trunc(year_value))
	if year >= 0 && year <= 99 {
		year += 1900
	}
	utc_year, month := normalized_utc_year_month(year, int(math.trunc(month_value)))
	day := int(math.trunc(day_value))
	hour := int(math.trunc(hour_value))
	minute := int(math.trunc(minute_value))
	second := int(math.trunc(second_value))
	milli := int(math.trunc(milli_value))
	days := time.days_from_unix_epoch(utc_year, month, day)
	return f64(days) * 86_400_000.0 + f64(hour) * 3_600_000.0 + f64(minute) * 60_000.0 +
		f64(second) * 1_000.0 + f64(milli)
}

fn (mut runtime Runtime) date_utc_arg(values []Value, index int, fallback f64) !f64 {
	if index >= values.len {
		return fallback
	}
	number := runtime.to_number_value(values[index])!
	if runtime.throwing {
		return fallback
	}
	return number
}

fn date_utc_arg(values []Value, index int, fallback f64) f64 {
	if index >= values.len {
		return fallback
	}
	return to_number(values[index])
}

fn normalized_utc_year_month(year int, month_index int) (int, int) {
	mut normalized_year := year + month_index / 12
	mut normalized_month := month_index % 12
	if normalized_month < 0 {
		normalized_month += 12
		normalized_year--
	}
	return normalized_year, normalized_month + 1
}

fn date_iso_string(ms f64) string {
	t := time.unix_milli(i64(ms))
	milli := t.nanosecond / 1_000_000
	return '${pad_int(t.year, 4)}-${pad_int(t.month, 2)}-${pad_int(t.day, 2)}T${pad_int(t.hour, 2)}:${pad_int(t.minute,
		2)}:${pad_int(t.second, 2)}.${pad_int(milli, 3)}Z'
}

fn date_utc_string(ms f64) string {
	t := time.unix_milli(i64(ms))
	weekday := date_weekday_name(t.day_of_week() % 7)
	month := date_month_name(t.month)
	return '${weekday}, ${pad_int(t.day, 2)} ${month} ${pad_int(t.year, 4)} ${pad_int(t.hour, 2)}:${pad_int(t.minute,
		2)}:${pad_int(t.second, 2)} GMT'
}

fn date_date_string(ms f64) string {
	t := time.unix_milli(i64(ms))
	return '${date_weekday_name(t.day_of_week() % 7)} ${date_month_name(t.month)} ${pad_int(t.day,
		2)} ${pad_int(t.year, 4)}'
}

fn date_time_string(ms f64) string {
	t := time.unix_milli(i64(ms))
	return '${pad_int(t.hour, 2)}:${pad_int(t.minute, 2)}:${pad_int(t.second, 2)} GMT+0000'
}

fn date_weekday_name(index int) string {
	return ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][index]
}

fn utc_year_from_ms(ms f64) int {
	mut day := int(math.floor(ms / 86_400_000.0))
	mut year := 1970
	if day >= 0 {
		for day >= days_in_year(year) {
			day -= days_in_year(year)
			year++
		}
		return year
	}
	for day < 0 {
		year--
		day += days_in_year(year)
	}
	return year
}

fn days_in_year(year int) int {
	return if is_leap_year(year) { 366 } else { 365 }
}

fn is_leap_year(year int) bool {
	return (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}

fn date_month_name(index int) string {
	return ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][index - 1]
}

fn pad_int(value int, width int) string {
	mut text := value.str()
	for text.len < width {
		text = '0' + text
	}
	return text
}
