module veloscript_core

fn (mut runtime Runtime) temporal_plain_date_time_to_plain_date_value(receiver Value) !Value {
	parts := TemporalPlainDateParts{
		year:  temporal_plain_date_time_hidden_int(receiver, 'year')
		month: temporal_plain_date_time_hidden_int(receiver, 'month')
		day:   temporal_plain_date_time_hidden_int(receiver, 'day')
	}
	return runtime.temporal_plain_date_object(parts,
		runtime.current_temporal_plain_date_prototype())
}

fn (mut runtime Runtime) temporal_plain_date_time_to_plain_time_value(receiver Value) !Value {
	parts := TemporalPlainTimeParts{
		hour:        temporal_plain_date_time_hidden_int(receiver, 'hour')
		minute:      temporal_plain_date_time_hidden_int(receiver, 'minute')
		second:      temporal_plain_date_time_hidden_int(receiver, 'second')
		millisecond: temporal_plain_date_time_hidden_int(receiver, 'millisecond')
		microsecond: temporal_plain_date_time_hidden_int(receiver, 'microsecond')
		nanosecond:  temporal_plain_date_time_hidden_int(receiver, 'nanosecond')
	}
	return runtime.temporal_plain_time_object(parts,
		runtime.current_temporal_plain_time_prototype())
}

fn (mut runtime Runtime) temporal_plain_date_time_to_plain_year_month_value(receiver Value) !Value {
	return runtime.temporal_calendar_carrier_object({
		'year':     number_value(temporal_plain_date_time_hidden_int(receiver, 'year'))
		'month':    number_value(temporal_plain_date_time_hidden_int(receiver, 'month'))
		'calendar': temporal_calendar_id_value(receiver)
	}, temporal_plain_year_month_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_year_month_name))
}

fn (mut runtime Runtime) temporal_plain_date_time_to_plain_month_day_value(receiver Value) !Value {
	return runtime.temporal_calendar_carrier_object({
		'month':    number_value(temporal_plain_date_time_hidden_int(receiver, 'month'))
		'day':      number_value(temporal_plain_date_time_hidden_int(receiver, 'day'))
		'calendar': temporal_calendar_id_value(receiver)
	}, temporal_plain_month_day_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_month_day_name))
}

fn (mut runtime Runtime) temporal_plain_date_time_with_plain_time_value(receiver Value, args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	time := if value.kind == .undefined {
		TemporalPlainTimeParts{}
	} else {
		runtime.to_temporal_plain_time_parts(value, TemporalPlainTimeFromOptions{})!
	}
	if runtime.throwing {
		return undefined_value()
	}
	mut hidden := receiver.hidden.clone()
	hidden['hour'] = number_value(time.hour)
	hidden['minute'] = number_value(time.minute)
	hidden['second'] = number_value(time.second)
	hidden['millisecond'] = number_value(time.millisecond)
	hidden['microsecond'] = number_value(time.microsecond)
	hidden['nanosecond'] = number_value(time.nanosecond)
	return runtime.temporal_calendar_carrier_object(hidden, temporal_plain_date_time_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_date_time_name))
}

fn (mut runtime Runtime) temporal_plain_date_time_with_calendar_value(receiver Value, args []Value) !Value {
	raw_calendar := if args.len > 0 { args[0] } else { undefined_value() }
	calendar := runtime.temporal_zoned_date_time_calendar_from_value(raw_calendar)!
	if runtime.throwing {
		return undefined_value()
	}
	mut hidden := receiver.hidden.clone()
	hidden['calendar'] = string_value(calendar)
	return runtime.temporal_calendar_carrier_object(hidden, temporal_plain_date_time_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_date_time_name))
}
