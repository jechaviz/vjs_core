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
		return runtime.date_value_with_identity(date_value(time_clip(ms)))
	}
	ms := runtime.date_ms_from_value(runtime.eval_expr(args[0])!)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.date_value_with_identity(date_value(time_clip(ms)))
}

fn (mut runtime Runtime) call_date_static(name string, args []Expr) !Value {
	return runtime.call_date_static_values(name, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) date_function_call_value() !Value {
	now := date_value(f64(time.now().unix_milli()))
	return runtime.call_date_member('toString', now, []Expr{})!
}

fn detached_date_function_call_value() !Value {
	now := date_value(f64(time.now().unix_milli()))
	return string_value(date_utc_string(now.number))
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
			return number_value(time_clip(ms))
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
		'getUTCDay', 'getDay' { number_value(date_weekday_index(t.day_of_week())) }
		'getUTCHours', 'getHours' { number_value(t.hour) }
		'getUTCMinutes', 'getMinutes' { number_value(t.minute) }
		'getUTCSeconds', 'getSeconds' { number_value(t.second) }
		'getUTCMilliseconds', 'getMilliseconds' { number_value(t.nanosecond / 1_000_000) }
		'getTimezoneOffset' { number_value(0) }
		else { error('unsupported Date.prototype.${name}') }
	}
}

fn (mut runtime Runtime) call_date_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if name == 'toJSON' {
		return runtime.date_to_json_value(receiver)
	}
	if receiver.kind != .date {
		runtime.throwing = true
		runtime.throw_value = error_object_value('TypeError',
			string_value('Date.prototype.${name} receiver is not a Date'))
		return undefined_value()
	}
	if name == date_symbol_to_primitive_native_name {
		return runtime.date_to_primitive_value(receiver, values)
	}
	if name == 'toISOString' && is_nan_number(receiver.number) {
		return runtime.throw_js_error('RangeError', 'Invalid Date')
	}
	if is_date_setter_method(name) {
		return runtime.date_setter_value(name, receiver, values)!
	}
	return match name {
		'getYear' {
			date_get_year_value(receiver)
		}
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

fn (mut runtime Runtime) date_to_json_value(receiver Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Date.prototype.toJSON receiver is not object coercible')
	}
	object_receiver := runtime.object_constructor_value(receiver)
	primitive := runtime.to_primitive_value(object_receiver, 'number')!
	if runtime.throwing {
		return undefined_value()
	}
	if primitive.kind == .number && !is_finite_number(primitive.number) {
		return null_value()
	}
	method := runtime.object_get_property_value(object_receiver, 'toISOString')!
	if runtime.throwing {
		return undefined_value()
	}
	if !is_callable(method) {
		return runtime.throw_type_error('Date.prototype.toJSON toISOString is not callable')
	}
	return runtime.call_callable_value(method, []Value{}, object_receiver)
}

fn date_get_year_value(base Value) Value {
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	return number_value(utc_year_from_ms(base.number) - 1900)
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
			date_ms_from_string(value.text)
		}
		.date {
			value.number
		}
		else {
			math.nan()
		}
	}
}

fn date_ms_from_string(text string) f64 {
	if date_string_has_negative_zero_expanded_year(text) {
		return math.nan()
	}
	if date_string_is_four_digit_year(text) {
		return date_utc_ms_from_parts(text.f64(), 0.0, 1.0, 0.0, 0.0, 0.0, 0.0)
	}
	if ms := date_parse_iso_utc_string(text) {
		return time_clip(ms)
	}
	if ms := date_parse_utc_display_string(text) {
		return time_clip(ms)
	}
	parsed := time.parse_iso8601(text) or { return math.nan() }
	return time_clip(f64(parsed.unix_milli()))
}

fn date_string_is_four_digit_year(text string) bool {
	if text.len != 4 {
		return false
	}
	for ch in text.bytes() {
		if ch < `0` || ch > `9` {
			return false
		}
	}
	return true
}

fn date_string_has_negative_zero_expanded_year(text string) bool {
	return text.len > 7 && text.starts_with('-000000') && text[7] == `-`
}

fn date_parse_iso_utc_string(text string) ?f64 {
	mut offset := 0
	mut sign := 1
	mut year_digits := 4
	if text.len > 0 && (text[0] == `+` || text[0] == `-`) {
		sign = if text[0] == `-` { -1 } else { 1 }
		year_digits = 6
		offset = 1
	}
	if text.len < offset + year_digits + 11 {
		return none
	}
	year_text := text[offset..offset + year_digits]
	if !date_ascii_digits(year_text) || text[offset + year_digits] != `-` {
		return none
	}
	mut pos := offset + year_digits + 1
	month := date_parse_fixed_digits(text, pos, 2) or { return none }
	pos += 2
	if text[pos] != `-` {
		return none
	}
	pos++
	day := date_parse_fixed_digits(text, pos, 2) or { return none }
	pos += 2
	if text[pos] != `T` {
		return none
	}
	pos++
	hour := date_parse_fixed_digits(text, pos, 2) or { return none }
	pos += 2
	if text[pos] != `:` {
		return none
	}
	pos++
	minute := date_parse_fixed_digits(text, pos, 2) or { return none }
	pos += 2
	mut second := 0
	mut milli := 0
	if pos == text.len - 1 && text[pos] == `Z` {
		year := sign * year_text.int()
		return date_utc_ms_from_parts(f64(year), f64(month - 1), f64(day), f64(hour), f64(minute),
			f64(second), f64(milli))
	}
	if pos >= text.len || text[pos] != `:` {
		return none
	}
	pos++
	second = date_parse_fixed_digits(text, pos, 2) or { return none }
	pos += 2
	if pos == text.len - 1 && text[pos] == `Z` {
		year := sign * year_text.int()
		return date_utc_ms_from_parts(f64(year), f64(month - 1), f64(day), f64(hour), f64(minute),
			f64(second), f64(milli))
	}
	if pos >= text.len || text[pos] != `.` {
		return none
	}
	pos++
	milli = date_parse_fixed_digits(text, pos, 3) or { return none }
	pos += 3
	if pos != text.len - 1 || text[pos] != `Z` {
		return none
	}
	year := sign * year_text.int()
	return date_utc_ms_from_parts(f64(year), f64(month - 1), f64(day), f64(hour), f64(minute),
		f64(second), f64(milli))
}

fn date_parse_utc_display_string(text string) ?f64 {
	parts := text.split(' ')
	if parts.len != 6 || !parts[0].ends_with(',') || parts[5] != 'GMT' {
		return none
	}
	if !date_ascii_digits(parts[1]) || !date_ascii_digits(parts[3]) {
		return none
	}
	month := date_month_index(parts[2]) or { return none }
	time_parts := parts[4].split(':')
	if time_parts.len != 3 {
		return none
	}
	for item in time_parts {
		if !date_ascii_digits(item) {
			return none
		}
	}
	return date_utc_ms_from_parts(parts[3].f64(), f64(month - 1), parts[1].f64(),
		time_parts[0].f64(), time_parts[1].f64(), time_parts[2].f64(), 0.0)
}

fn date_parse_fixed_digits(text string, offset int, count int) ?int {
	if offset < 0 || offset + count > text.len {
		return none
	}
	part := text[offset..offset + count]
	if !date_ascii_digits(part) {
		return none
	}
	return part.int()
}

fn date_ascii_digits(text string) bool {
	if text.len == 0 {
		return false
	}
	for ch in text.bytes() {
		if ch < `0` || ch > `9` {
			return false
		}
	}
	return true
}

fn time_clip(ms f64) f64 {
	if !is_finite_number(ms) || math.abs(ms) > 8_640_000_000_000_000.0 {
		return math.nan()
	}
	clipped := math.trunc(ms)
	if clipped == 0.0 {
		return 0.0
	}
	return clipped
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
	if !date_parts_are_finite(year_value, month_value, day_value, hour_value, minute_value,
		second_value, milli_value) {
		return math.nan()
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
	days := date_days_from_unix_epoch(utc_year, month, day)
	return f64(days) * 86_400_000.0 + f64(hour) * 3_600_000.0 + f64(minute) * 60_000.0 +
		f64(second) * 1_000.0 + f64(milli)
}

fn date_days_from_unix_epoch(year int, month int, day int) int {
	mut adjusted_year := year
	if month <= 2 {
		adjusted_year--
	}
	era := date_floor_div(adjusted_year, 400)
	year_of_era := adjusted_year - era * 400
	month_phase := if month > 2 { month - 3 } else { month + 9 }
	day_of_year := (153 * month_phase + 2) / 5 + day - 1
	day_of_era := year_of_era * 365 + year_of_era / 4 - year_of_era / 100 + day_of_year
	return era * 146097 + day_of_era - 719468
}

fn date_floor_div(a int, b int) int {
	mut quotient := a / b
	remainder := a % b
	if remainder != 0 && (remainder < 0) != (b < 0) {
		quotient--
	}
	return quotient
}

fn date_parts_are_finite(year_value f64, month_value f64, day_value f64, hour_value f64, minute_value f64, second_value f64, milli_value f64) bool {
	return is_finite_number(year_value) && is_finite_number(month_value)
		&& is_finite_number(day_value) && is_finite_number(hour_value)
		&& is_finite_number(minute_value) && is_finite_number(second_value)
		&& is_finite_number(milli_value)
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
	return '${date_iso_year_string(t.year)}-${pad_int(t.month, 2)}-${pad_int(t.day, 2)}T${pad_int(t.hour,
		2)}:${pad_int(t.minute, 2)}:${pad_int(t.second, 2)}.${pad_int(milli, 3)}Z'
}

fn date_utc_string(ms f64) string {
	t := time.unix_milli(i64(ms))
	weekday := date_weekday_name(date_weekday_index(t.day_of_week()))
	month := date_month_name(t.month)
	return '${weekday}, ${pad_int(t.day, 2)} ${month} ${date_display_year_string(t.year)} ${pad_int(t.hour,
		2)}:${pad_int(t.minute, 2)}:${pad_int(t.second, 2)} GMT'
}

fn date_date_string(ms f64) string {
	t := time.unix_milli(i64(ms))
	return '${date_weekday_name(date_weekday_index(t.day_of_week()))} ${date_month_name(t.month)} ${pad_int(t.day,
		2)} ${date_display_year_string(t.year)}'
}

fn date_time_string(ms f64) string {
	t := time.unix_milli(i64(ms))
	return '${pad_int(t.hour, 2)}:${pad_int(t.minute, 2)}:${pad_int(t.second, 2)} GMT+0000'
}

fn date_weekday_name(index int) string {
	return ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][index]
}

fn date_weekday_index(day int) int {
	mut index := day % 7
	if index < 0 {
		index += 7
	}
	return index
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

fn date_month_index(name string) ?int {
	months := ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec']
	for index, month in months {
		if month == name {
			return index + 1
		}
	}
	return none
}

fn date_iso_year_string(year int) string {
	if year < 0 {
		return '-' + pad_int(-year, 6)
	}
	if year > 9999 {
		return '+' + pad_int(year, 6)
	}
	return pad_int(year, 4)
}

fn date_display_year_string(year int) string {
	if year < 0 {
		return '-' + pad_int(-year, 4)
	}
	return pad_int(year, 4)
}

fn pad_int(value int, width int) string {
	mut text := value.str()
	for text.len < width {
		text = '0' + text
	}
	return text
}
