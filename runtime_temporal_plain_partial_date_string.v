module veloscript_core

import strings

fn temporal_plain_partial_date_method_native(name string) bool {
	return !name.contains('.prototype.get.')
		&& (name.starts_with('${temporal_plain_month_day_name}.prototype.')
		|| name.starts_with('${temporal_plain_year_month_name}.prototype.'))
}

fn (mut runtime Runtime) temporal_plain_partial_date_method_value(func Value, receiver Value, args []Value) !Value {
	method := func.text.all_after('.prototype.')
	return match method {
		'equals' {
			runtime.temporal_plain_partial_date_equals_value(receiver, args)!
		}
		'toJSON', 'toLocaleString', 'toString' {
			runtime.temporal_plain_partial_date_to_string_value(receiver, args)!
		}
		'valueOf' {
			runtime.throw_type_error('${receiver.text} cannot be converted to a primitive')
		}
		else {
			error('unsupported ${func.text}')
		}
	}
}

fn (mut runtime Runtime) temporal_plain_partial_date_equals_value(receiver Value, args []Value) !Value {
	other := if args.len > 0 { args[0] } else { undefined_value() }
	if other.kind != .object || other.text != receiver.text {
		return bool_value(false)
	}
	return bool_value(temporal_plain_partial_date_same_value(receiver, other))
}

fn temporal_plain_partial_date_same_value(left Value, right Value) bool {
	if temporal_calendar_id_text(left) != temporal_calendar_id_text(right) {
		return false
	}
	if left.text == temporal_plain_year_month_name {
		return
			temporal_plain_date_time_hidden_int(left, 'year') == temporal_plain_date_time_hidden_int(right, 'year')
			&& temporal_plain_date_time_hidden_int(left, 'month') == temporal_plain_date_time_hidden_int(right, 'month')
	}
	return
		temporal_calendar_carrier_month_code_month(left) == temporal_calendar_carrier_month_code_month(right)
		&& temporal_plain_date_time_hidden_int(left, 'day') == temporal_plain_date_time_hidden_int(right, 'day')
}

fn (mut runtime Runtime) temporal_plain_partial_date_to_string_value(receiver Value, args []Value) !Value {
	runtime.temporal_plain_partial_date_to_string_options_guard(receiver.text, args)!
	if runtime.throwing {
		return undefined_value()
	}
	return string_value(temporal_plain_partial_date_iso_string(receiver))
}

fn (mut runtime Runtime) temporal_plain_partial_date_to_string_options_guard(name string, args []Value) ! {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .undefined || is_ecmascript_object_value(value) {
		return
	}
	runtime.throw_type_error('${name}.prototype.toString options must be an object')
}

fn temporal_plain_partial_date_iso_string(value Value) string {
	if value.text == temporal_plain_year_month_name {
		return temporal_plain_year_month_iso_string(value)
	}
	return temporal_plain_month_day_iso_string(value)
}

fn temporal_plain_year_month_iso_string(value Value) string {
	mut out := strings.new_builder(32)
	out.write_string(temporal_plain_date_iso_year_string(temporal_plain_date_time_hidden_int(value,
		'year')))
	out.write_u8(`-`)
	out.write_string(pad_int(temporal_plain_date_time_hidden_int(value, 'month'), 2))
	temporal_plain_partial_date_write_calendar(mut out, value)
	return out.str()
}

fn temporal_plain_month_day_iso_string(value Value) string {
	mut out := strings.new_builder(24)
	out.write_string(pad_int(temporal_calendar_carrier_month_code_month(value), 2))
	out.write_u8(`-`)
	out.write_string(pad_int(temporal_plain_date_time_hidden_int(value, 'day'), 2))
	temporal_plain_partial_date_write_calendar(mut out, value)
	return out.str()
}

fn temporal_plain_partial_date_write_calendar(mut out strings.Builder, value Value) {
	calendar := temporal_calendar_id_text(value)
	if calendar != 'iso8601' {
		out.write_string('[u-ca=${calendar}]')
	}
}
