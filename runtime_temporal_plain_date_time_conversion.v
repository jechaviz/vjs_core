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
