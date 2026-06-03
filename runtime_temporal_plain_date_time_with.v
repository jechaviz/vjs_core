module veloscript_core

struct TemporalPlainDateTimeWithFields {
	fields  TemporalZonedDateTimeBagFields
	has_any bool
}

fn (mut runtime Runtime) temporal_plain_date_time_with_value(receiver Value, args []Value) !Value {
	fields_value := if args.len > 0 { args[0] } else { undefined_value() }
	if !is_ecmascript_object_value(fields_value) {
		return runtime.throw_type_error('Temporal.PlainDateTime.prototype.with argument must be an object')
	}
	if temporal_zoned_date_time_with_rejects_temporal_object(fields_value) {
		return runtime.throw_type_error('Temporal.PlainDateTime.prototype.with cannot accept a Temporal object')
	}
	if !runtime.temporal_plain_date_time_with_reject_calendar_time_zone(fields_value)! {
		return undefined_value()
	}
	base := temporal_plain_date_time_base_fields(receiver)
	merged := runtime.temporal_plain_date_time_with_partial_fields(fields_value, base)!
	if runtime.throwing {
		return undefined_value()
	}
	if !merged.has_any {
		return runtime.throw_type_error('Temporal.PlainDateTime.prototype.with requires at least one field')
	}
	options_value := if args.len > 1 { args[1] } else { undefined_value() }
	options := runtime.temporal_plain_time_options_from_value(options_value,
		'Temporal.PlainDateTime.prototype.with')!
	if runtime.throwing {
		return undefined_value()
	}
	resolved := runtime.temporal_plain_date_time_fields_with_overflow(merged.fields,
		options.overflow)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_plain_date_time_object_from_fields(resolved,
		temporal_calendar_id_value(receiver))
}

fn (mut runtime Runtime) temporal_plain_date_time_with_reject_calendar_time_zone(value Value) !bool {
	calendar := runtime.object_get_property_value(value, 'calendar')!
	if runtime.throwing {
		return false
	}
	time_zone := runtime.object_get_property_value(value, 'timeZone')!
	if runtime.throwing {
		return false
	}
	if calendar.kind != .undefined || time_zone.kind != .undefined {
		runtime.throw_type_error('Temporal.PlainDateTime.prototype.with fields cannot include calendar or timeZone')
		return false
	}
	return true
}

fn temporal_plain_date_time_base_fields(receiver Value) TemporalZonedDateTimeBagFields {
	return TemporalZonedDateTimeBagFields{
		year:        temporal_plain_date_time_hidden_int(receiver, 'year')
		month:       temporal_plain_date_time_hidden_int(receiver, 'month')
		day:         temporal_plain_date_time_hidden_int(receiver, 'day')
		hour:        temporal_plain_date_time_hidden_int(receiver, 'hour')
		minute:      temporal_plain_date_time_hidden_int(receiver, 'minute')
		second:      temporal_plain_date_time_hidden_int(receiver, 'second')
		millisecond: temporal_plain_date_time_hidden_int(receiver, 'millisecond')
		microsecond: temporal_plain_date_time_hidden_int(receiver, 'microsecond')
		nanosecond:  temporal_plain_date_time_hidden_int(receiver, 'nanosecond')
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_with_partial_fields(value Value, base TemporalZonedDateTimeBagFields) !TemporalPlainDateTimeWithFields {
	mut year_value := base.year
	mut month_value := base.month
	mut month_code_value := base.month_code
	mut day_value := base.day
	mut hour_value := base.hour
	mut minute_value := base.minute
	mut second_value := base.second
	mut millisecond_value := base.millisecond
	mut microsecond_value := base.microsecond
	mut nanosecond_value := base.nanosecond
	mut has_any := false
	day := runtime.temporal_plain_date_time_with_optional_int_field(value, 'day')!
	if day.defined {
		day_value = day.value
		has_any = true
	}
	hour := runtime.temporal_plain_date_time_with_optional_int_field(value, 'hour')!
	if hour.defined {
		hour_value = hour.value
		has_any = true
	}
	microsecond := runtime.temporal_plain_date_time_with_optional_int_field(value, 'microsecond')!
	if microsecond.defined {
		microsecond_value = microsecond.value
		has_any = true
	}
	millisecond := runtime.temporal_plain_date_time_with_optional_int_field(value, 'millisecond')!
	if millisecond.defined {
		millisecond_value = millisecond.value
		has_any = true
	}
	minute := runtime.temporal_plain_date_time_with_optional_int_field(value, 'minute')!
	if minute.defined {
		minute_value = minute.value
		has_any = true
	}
	month := runtime.temporal_plain_date_time_with_optional_int_field(value, 'month')!
	if month.defined {
		month_value = month.value
		month_code_value = 0
		has_any = true
	}
	month_code := runtime.temporal_plain_date_time_with_optional_month_code_field(value)!
	if month_code.defined {
		month_code_value = month_code.value
		if !month.defined {
			month_value = 0
		}
		has_any = true
	}
	nanosecond := runtime.temporal_plain_date_time_with_optional_int_field(value, 'nanosecond')!
	if nanosecond.defined {
		nanosecond_value = nanosecond.value
		has_any = true
	}
	second := runtime.temporal_plain_date_time_with_optional_int_field(value, 'second')!
	if second.defined {
		second_value = second.value
		has_any = true
	}
	year := runtime.temporal_plain_date_time_with_optional_int_field(value, 'year')!
	if year.defined {
		year_value = year.value
		has_any = true
	}
	return TemporalPlainDateTimeWithFields{
		fields:  TemporalZonedDateTimeBagFields{
			year:        year_value
			month:       month_value
			month_code:  month_code_value
			day:         day_value
			hour:        hour_value
			minute:      minute_value
			second:      second_value
			millisecond: millisecond_value
			microsecond: microsecond_value
			nanosecond:  nanosecond_value
		}
		has_any: has_any
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_with_optional_int_field(value Value, name string) !TemporalZonedDateTimeOptionalInt {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing || field.kind == .undefined {
		return TemporalZonedDateTimeOptionalInt{}
	}
	return TemporalZonedDateTimeOptionalInt{
		defined: true
		value:   runtime.temporal_zoned_date_time_with_int_value(field, name)!
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_with_optional_month_code_field(value Value) !TemporalZonedDateTimeOptionalInt {
	field := runtime.object_get_property_value(value, 'monthCode')!
	if runtime.throwing || field.kind == .undefined {
		return TemporalZonedDateTimeOptionalInt{}
	}
	return TemporalZonedDateTimeOptionalInt{
		defined: true
		value:   runtime.temporal_plain_date_time_month_code_field(field)!
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_month_code_field(value Value) !int {
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return 0
	}
	month := temporal_zoned_date_time_month_from_code(text) or { return -1 }
	return month
}

fn (mut runtime Runtime) temporal_plain_date_time_fields_with_overflow(fields TemporalZonedDateTimeBagFields, overflow string) !TemporalZonedDateTimeBagFields {
	resolved_month := runtime.temporal_plain_date_time_resolve_month(fields.month,
		fields.month_code)!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	if resolved_month < 1 || fields.day < 1 {
		runtime.throw_js_error('RangeError',
			'Temporal.PlainDateTime month and day must be positive')
		return TemporalZonedDateTimeBagFields{}
	}
	month := if overflow == 'constrain' {
		temporal_zoned_date_time_constrain_int(resolved_month, 1, 12)
	} else {
		resolved_month
	}
	day := if overflow == 'constrain' {
		temporal_zoned_date_time_constrain_int(fields.day, 1, temporal_plain_date_days_in_month(fields.year,
			month))
	} else {
		fields.day
	}
	date := runtime.temporal_plain_date_checked_parts(fields.year, month, day)!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	time := runtime.temporal_plain_time_parts_with_overflow(TemporalPlainTimeParts{
		hour:        fields.hour
		minute:      fields.minute
		second:      fields.second
		millisecond: fields.millisecond
		microsecond: fields.microsecond
		nanosecond:  fields.nanosecond
	}, overflow)!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	return TemporalZonedDateTimeBagFields{
		year:        date.year
		month:       date.month
		day:         date.day
		hour:        time.hour
		minute:      time.minute
		second:      time.second
		millisecond: time.millisecond
		microsecond: time.microsecond
		nanosecond:  time.nanosecond
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_resolve_month(month int, month_code int) !int {
	if month_code < 0 {
		runtime.throw_js_error('RangeError', 'Temporal.PlainDateTime monthCode is invalid')
		return 0
	}
	if month != 0 && month_code != 0 && month != month_code {
		runtime.throw_js_error('RangeError', 'Temporal.PlainDateTime month and monthCode mismatch')
		return 0
	}
	return if month != 0 { month } else { month_code }
}

fn (mut runtime Runtime) temporal_plain_date_time_object_from_fields(fields TemporalZonedDateTimeBagFields, calendar Value) Value {
	return runtime.temporal_calendar_carrier_object({
		'year':        number_value(fields.year)
		'month':       number_value(fields.month)
		'day':         number_value(fields.day)
		'hour':        number_value(fields.hour)
		'minute':      number_value(fields.minute)
		'second':      number_value(fields.second)
		'millisecond': number_value(fields.millisecond)
		'microsecond': number_value(fields.microsecond)
		'nanosecond':  number_value(fields.nanosecond)
		'calendar':    calendar
	}, temporal_plain_date_time_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_date_time_name))
}
