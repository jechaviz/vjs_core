module veloscript_core

import strings

fn (mut runtime Runtime) temporal_plain_date_time_equals_value(receiver Value, args []Value) !Value {
	other := if args.len > 0 { args[0] } else { undefined_value() }
	left := temporal_plain_date_time_compare_parts_from_object(receiver)
	right := runtime.temporal_plain_date_time_compare_parts_from_value(other)!
	if runtime.throwing {
		return undefined_value()
	}
	other_calendar := if other.kind == .object && other.text == temporal_plain_date_time_name {
		temporal_calendar_id_text(other)
	} else {
		'iso8601'
	}
	return bool_value(temporal_plain_date_time_compare_parts(left, right) == 0
		&& temporal_calendar_id_text(receiver) == other_calendar)
}

fn (mut runtime Runtime) temporal_plain_date_time_to_string_value(receiver Value, args []Value) !Value {
	runtime.temporal_plain_date_time_to_string_options_guard(args)!
	if runtime.throwing {
		return undefined_value()
	}
	return string_value(temporal_plain_date_time_iso_string(receiver))
}

fn (mut runtime Runtime) temporal_plain_date_time_to_string_options_guard(args []Value) ! {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .undefined || is_ecmascript_object_value(value) {
		return
	}
	runtime.throw_type_error('Temporal.PlainDateTime.prototype.toString options must be an object')
}

fn temporal_plain_date_time_iso_string(value Value) string {
	date := TemporalPlainDateParts{
		year:  temporal_plain_date_time_hidden_int(value, 'year')
		month: temporal_plain_date_time_hidden_int(value, 'month')
		day:   temporal_plain_date_time_hidden_int(value, 'day')
	}
	time := TemporalPlainTimeParts{
		hour:        temporal_plain_date_time_hidden_int(value, 'hour')
		minute:      temporal_plain_date_time_hidden_int(value, 'minute')
		second:      temporal_plain_date_time_hidden_int(value, 'second')
		millisecond: temporal_plain_date_time_hidden_int(value, 'millisecond')
		microsecond: temporal_plain_date_time_hidden_int(value, 'microsecond')
		nanosecond:  temporal_plain_date_time_hidden_int(value, 'nanosecond')
	}
	mut out := strings.new_builder(48)
	out.write_string(temporal_plain_date_iso_string(date))
	out.write_u8(`T`)
	out.write_string(temporal_plain_time_iso_string(time))
	calendar := temporal_calendar_id_text(value)
	if calendar != 'iso8601' {
		out.write_string('[u-ca=${calendar}]')
	}
	return out.str()
}

fn temporal_plain_date_iso_string(parts TemporalPlainDateParts) string {
	return '${temporal_plain_date_iso_year_string(parts.year)}-${pad_int(parts.month, 2)}-${pad_int(parts.day,
		2)}'
}

fn temporal_plain_date_iso_year_string(year int) string {
	if year >= 0 && year <= 9999 {
		return pad_int(year, 4)
	}
	if year < 0 {
		return '-' + pad_int(-year, 6)
	}
	return '+' + pad_int(year, 6)
}

fn temporal_calendar_id_text(value Value) string {
	calendar := temporal_calendar_id_value(value)
	if calendar.kind == .str {
		return calendar.text
	}
	return 'iso8601'
}
