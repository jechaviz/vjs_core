module veloscript_core

struct TemporalPlainDateTimeCompareParts {
	date       TemporalPlainDateParts
	hour       int
	minute     int
	second     int
	nanosecond int
}

fn (mut runtime Runtime) temporal_plain_date_time_compare_values(args []Value) !Value {
	left := if args.len > 0 { args[0] } else { undefined_value() }
	right := if args.len > 1 { args[1] } else { undefined_value() }
	left_parts := runtime.temporal_plain_date_time_compare_parts_from_value(left)!
	if runtime.throwing {
		return undefined_value()
	}
	right_parts := runtime.temporal_plain_date_time_compare_parts_from_value(right)!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(f64(temporal_plain_date_time_compare_parts(left_parts, right_parts)))
}

fn (mut runtime Runtime) temporal_plain_date_time_compare_parts_from_value(value Value) !TemporalPlainDateTimeCompareParts {
	if value.kind == .object && value.text == temporal_plain_date_time_name {
		return temporal_plain_date_time_compare_parts_from_object(value)
	}
	if value.kind == .str {
		parts := parse_temporal_relative_to_string(value.text) or {
			runtime.throw_js_error('RangeError', 'invalid Temporal.PlainDateTime string')
			return TemporalPlainDateTimeCompareParts{}
		}
		return TemporalPlainDateTimeCompareParts{
			date:       parts.date
			hour:       parts.hour
			minute:     parts.minute
			second:     parts.second
			nanosecond: parts.nanosecond
		}
	}
	runtime.throw_type_error('Temporal.PlainDateTime.compare value must be a PlainDateTime')
	return TemporalPlainDateTimeCompareParts{}
}

fn temporal_plain_date_time_compare_parts_from_object(value Value) TemporalPlainDateTimeCompareParts {
	millisecond := temporal_plain_date_time_hidden_int(value, 'millisecond')
	microsecond := temporal_plain_date_time_hidden_int(value, 'microsecond')
	nanosecond := temporal_plain_date_time_hidden_int(value, 'nanosecond')
	return TemporalPlainDateTimeCompareParts{
		date:       TemporalPlainDateParts{
			year:  temporal_plain_date_time_hidden_int(value, 'year')
			month: temporal_plain_date_time_hidden_int(value, 'month')
			day:   temporal_plain_date_time_hidden_int(value, 'day')
		}
		hour:       temporal_plain_date_time_hidden_int(value, 'hour')
		minute:     temporal_plain_date_time_hidden_int(value, 'minute')
		second:     temporal_plain_date_time_hidden_int(value, 'second')
		nanosecond: millisecond * 1000000 + microsecond * 1000 + nanosecond
	}
}

fn temporal_plain_date_time_hidden_int(value Value, name string) int {
	field := value.hidden[name] or { return 0 }
	if field.kind == .number {
		return int(field.number)
	}
	return 0
}

fn temporal_plain_date_time_compare_parts(left TemporalPlainDateTimeCompareParts, right TemporalPlainDateTimeCompareParts) int {
	left_day := temporal_plain_date_epoch_day(left.date)
	right_day := temporal_plain_date_epoch_day(right.date)
	if left_day < right_day {
		return -1
	}
	if left_day > right_day {
		return 1
	}
	left_time := temporal_plain_date_time_day_nanoseconds(left)
	right_time := temporal_plain_date_time_day_nanoseconds(right)
	if left_time < right_time {
		return -1
	}
	if left_time > right_time {
		return 1
	}
	return 0
}

fn temporal_plain_date_time_day_nanoseconds(parts TemporalPlainDateTimeCompareParts) i64 {
	return i64(parts.hour) * temporal_nanoseconds_per_hour +
		i64(parts.minute) * temporal_nanoseconds_per_minute +
		i64(parts.second) * temporal_nanoseconds_per_second + i64(parts.nanosecond)
}

fn (mut runtime Runtime) temporal_plain_date_time_object_from_instant_parts(parts TemporalInstantDateTimeParts, calendar Value) Value {
	return runtime.temporal_calendar_carrier_object({
		'year':        number_value(parts.date.year)
		'month':       number_value(parts.date.month)
		'day':         number_value(parts.date.day)
		'hour':        number_value(parts.hour)
		'minute':      number_value(parts.minute)
		'second':      number_value(parts.second)
		'millisecond': number_value(parts.nanosecond / 1000000)
		'microsecond': number_value((parts.nanosecond / 1000) % 1000)
		'nanosecond':  number_value(parts.nanosecond % 1000)
		'calendar':    calendar
	}, temporal_plain_date_time_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_date_time_name))
}
