module veloscript_core

import math
import time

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
	return match name {
		'setDate', 'setFullYear', 'setHours', 'setMilliseconds', 'setMinutes', 'setMonth',
		'setSeconds', 'setTime', 'setUTCDate', 'setUTCFullYear', 'setUTCHours',
		'setUTCMilliseconds', 'setUTCMinutes', 'setUTCMonth', 'setUTCSeconds', 'setYear' {
			true
		}
		else {
			false
		}
	}
}

fn (mut runtime Runtime) date_setter_value(name string, receiver Value, values []Value) !Value {
	runtime.clear_last_call_this_update()
	invalid_receiver := is_nan_number(receiver.number)
	result := match name {
		'setDate', 'setUTCDate' {
			runtime.date_set_date_value(receiver, values)!
		}
		'setFullYear', 'setUTCFullYear' {
			runtime.date_set_full_year_value(receiver, values)!
		}
		'setHours', 'setUTCHours' {
			runtime.date_set_hours_value(receiver, values)!
		}
		'setMilliseconds', 'setUTCMilliseconds' {
			runtime.date_set_milliseconds_value(receiver, values)!
		}
		'setMinutes', 'setUTCMinutes' {
			runtime.date_set_minutes_value(receiver, values)!
		}
		'setMonth', 'setUTCMonth' {
			runtime.date_set_month_value(receiver, values)!
		}
		'setSeconds', 'setUTCSeconds' {
			runtime.date_set_seconds_value(receiver, values)!
		}
		'setTime' {
			runtime.date_set_time_value(values)!
		}
		'setYear' {
			runtime.date_set_year_value(receiver, values)!
		}
		else {
			return error('unsupported Date.prototype.${name}')
		}
	}

	if runtime.throwing {
		return result
	}
	if invalid_receiver && date_setter_returns_without_update_on_invalid_receiver(name) {
		return result
	}
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = runtime.date_value_preserve_identity(receiver,
		date_value(result.number))
	return result
}

fn date_setter_returns_without_update_on_invalid_receiver(name string) bool {
	return match name {
		'setDate', 'setUTCDate', 'setHours', 'setUTCHours', 'setMilliseconds',
		'setUTCMilliseconds', 'setMinutes', 'setUTCMinutes', 'setMonth', 'setUTCMonth',
		'setSeconds', 'setUTCSeconds' {
			true
		}
		else {
			false
		}
	}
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
	ms := date_ms_from_full_year_parts(f64(year), f64(t.month - 1), f64(t.day), f64(t.hour),
		f64(t.minute), f64(t.second), f64(t.nanosecond / 1_000_000))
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
	ms := date_ms_from_full_year_parts(year, month, day, f64(t.hour), f64(t.minute), f64(t.second),
		f64(t.nanosecond / 1_000_000))
	return number_value(time_clip(ms))
}

fn (mut runtime Runtime) date_set_month_value(base Value, values []Value) !Value {
	month := runtime.date_set_arg(values, 0, math.nan())!
	day_arg := if values.len > 1 { runtime.date_set_arg(values, 1, math.nan())! } else { math.nan() }
	if runtime.throwing {
		return undefined_value()
	}
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	day := if values.len > 1 { day_arg } else { f64(t.day) }
	return number_value(time_clip(date_ms_from_full_year_parts(f64(t.year), month, day,
		f64(t.hour), f64(t.minute), f64(t.second), f64(t.nanosecond / 1_000_000))))
}

fn (mut runtime Runtime) date_set_date_value(base Value, values []Value) !Value {
	day := runtime.date_set_arg(values, 0, math.nan())!
	if runtime.throwing {
		return undefined_value()
	}
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	return number_value(time_clip(date_ms_from_full_year_parts(f64(t.year), f64(t.month - 1), day,
		f64(t.hour), f64(t.minute), f64(t.second), f64(t.nanosecond / 1_000_000))))
}

fn (mut runtime Runtime) date_set_hours_value(base Value, values []Value) !Value {
	hour := runtime.date_set_arg(values, 0, math.nan())!
	minute_arg := if values.len > 1 {
		runtime.date_set_arg(values, 1, math.nan())!
	} else {
		math.nan()
	}
	second_arg := if values.len > 2 {
		runtime.date_set_arg(values, 2, math.nan())!
	} else {
		math.nan()
	}
	milli_arg := if values.len > 3 {
		runtime.date_set_arg(values, 3, math.nan())!
	} else {
		math.nan()
	}
	if runtime.throwing {
		return undefined_value()
	}
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	minute := if values.len > 1 { minute_arg } else { f64(t.minute) }
	second := if values.len > 2 { second_arg } else { f64(t.second) }
	milli := if values.len > 3 { milli_arg } else { f64(t.nanosecond / 1_000_000) }
	return runtime.date_set_time_parts_value(t, hour, minute, second, milli)
}

fn (mut runtime Runtime) date_set_minutes_value(base Value, values []Value) !Value {
	minute := runtime.date_set_arg(values, 0, math.nan())!
	second_arg := if values.len > 1 {
		runtime.date_set_arg(values, 1, math.nan())!
	} else {
		math.nan()
	}
	milli_arg := if values.len > 2 {
		runtime.date_set_arg(values, 2, math.nan())!
	} else {
		math.nan()
	}
	if runtime.throwing {
		return undefined_value()
	}
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	second := if values.len > 1 { second_arg } else { f64(t.second) }
	milli := if values.len > 2 { milli_arg } else { f64(t.nanosecond / 1_000_000) }
	return runtime.date_set_time_parts_value(t, f64(t.hour), minute, second, milli)
}

fn (mut runtime Runtime) date_set_seconds_value(base Value, values []Value) !Value {
	second := runtime.date_set_arg(values, 0, math.nan())!
	milli_arg := if values.len > 1 {
		runtime.date_set_arg(values, 1, math.nan())!
	} else {
		math.nan()
	}
	if runtime.throwing {
		return undefined_value()
	}
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	milli := if values.len > 1 { milli_arg } else { f64(t.nanosecond / 1_000_000) }
	return runtime.date_set_time_parts_value(t, f64(t.hour), f64(t.minute), second, milli)
}

fn (mut runtime Runtime) date_set_milliseconds_value(base Value, values []Value) !Value {
	milli := runtime.date_set_arg(values, 0, math.nan())!
	if runtime.throwing {
		return undefined_value()
	}
	if is_nan_number(base.number) {
		return number_value(math.nan())
	}
	t := time.unix_milli(i64(base.number))
	return runtime.date_set_time_parts_value(t, f64(t.hour), f64(t.minute), f64(t.second), milli)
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

fn date_ms_from_full_year_parts(year_value f64, month_value f64, day_value f64, hour_value f64, minute_value f64, second_value f64, milli_value f64) f64 {
	if !date_parts_are_finite(year_value, month_value, day_value, hour_value, minute_value,
		second_value, milli_value) {
		return math.nan()
	}
	utc_year, month := normalized_utc_year_month(int(math.trunc(year_value)),
		int(math.trunc(month_value)))
	days := date_days_from_unix_epoch(utc_year, month, int(math.trunc(day_value)))
	return f64(days) * 86_400_000.0 + math.trunc(hour_value) * 3_600_000.0 +
		math.trunc(minute_value) * 60_000.0 + math.trunc(second_value) * 1_000.0 +
		math.trunc(milli_value)
}
