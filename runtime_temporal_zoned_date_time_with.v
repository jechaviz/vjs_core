module veloscript_core

struct TemporalZonedDateTimeWithFields {
	fields  TemporalZonedDateTimeBagFields
	has_any bool
}

struct TemporalZonedDateTimeOptionalInt {
	defined bool
	value   int
}

struct TemporalZonedDateTimeOptionalString {
	defined bool
	value   string
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_value(receiver Value, args []Value) !Value {
	fields_value := if args.len > 0 { args[0] } else { undefined_value() }
	if !is_ecmascript_object_value(fields_value) {
		return runtime.throw_type_error('Temporal.ZonedDateTime.prototype.with argument must be an object')
	}
	if temporal_zoned_date_time_with_rejects_temporal_object(fields_value) {
		return runtime.throw_type_error('Temporal.ZonedDateTime.prototype.with cannot accept a Temporal object')
	}
	if !runtime.temporal_zoned_date_time_with_reject_calendar_time_zone(fields_value)! {
		return undefined_value()
	}
	base := runtime.temporal_zoned_date_time_with_base_fields(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	merged := runtime.temporal_zoned_date_time_with_partial_fields(fields_value, base)!
	if runtime.throwing {
		return undefined_value()
	}
	if !merged.has_any {
		return runtime.throw_type_error('Temporal.ZonedDateTime.prototype.with requires at least one field')
	}
	options_value := if args.len > 1 { args[1] } else { undefined_value() }
	if options_value.kind != .undefined && !is_ecmascript_object_value(options_value) {
		runtime.temporal_zoned_date_time_validate_with_fields_pre_options(merged.fields)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	options := runtime.temporal_zoned_date_time_with_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.temporal_zoned_date_time_validate_with_fields_pre_options(merged.fields)!
	if runtime.throwing {
		return undefined_value()
	}
	calendar := temporal_calendar_id_value(receiver).text
	resolved := runtime.temporal_zoned_date_time_resolved_bag_from_raw(TemporalZonedDateTimeRawBag{
		fields:   merged.fields
		calendar: calendar
	}, options)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_zoned_date_time_object(bigint_value(resolved.epoch_nanoseconds),
		string_value(resolved.time_zone), string_value(resolved.calendar),
		runtime.current_temporal_zoned_date_time_prototype())
}

fn temporal_zoned_date_time_with_rejects_temporal_object(value Value) bool {
	return value.kind == .object
		&& value.text in [temporal_plain_date_name, temporal_plain_date_time_name, temporal_plain_time_name, temporal_plain_month_day_name, temporal_plain_year_month_name, temporal_zoned_date_time_name]
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_reject_calendar_time_zone(value Value) !bool {
	calendar := runtime.object_get_property_value(value, 'calendar')!
	if runtime.throwing {
		return false
	}
	time_zone := runtime.object_get_property_value(value, 'timeZone')!
	if runtime.throwing {
		return false
	}
	if calendar.kind != .undefined || time_zone.kind != .undefined {
		runtime.throw_type_error('Temporal.ZonedDateTime.prototype.with fields cannot include calendar or timeZone')
		return false
	}
	return true
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_base_fields(receiver Value) !TemporalZonedDateTimeBagFields {
	parts := temporal_zoned_date_time_local_parts(receiver) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return TemporalZonedDateTimeBagFields{}
	}
	time_zone := temporal_zoned_date_time_zone_id_value(receiver)
	if time_zone.kind != .str {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return TemporalZonedDateTimeBagFields{}
	}
	offset := temporal_zoned_date_time_offset_value(receiver)
	return TemporalZonedDateTimeBagFields{
		year:        parts.date.year
		month:       parts.date.month
		day:         parts.date.day
		hour:        parts.hour
		minute:      parts.minute
		second:      parts.second
		millisecond: parts.nanosecond / 1000000
		microsecond: (parts.nanosecond / 1000) % 1000
		nanosecond:  parts.nanosecond % 1000
		offset:      if offset.kind == .str { offset.text } else { '' }
		time_zone:   time_zone.text
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_partial_fields(value Value, base TemporalZonedDateTimeBagFields) !TemporalZonedDateTimeWithFields {
	mut year_value := base.year
	mut month_value := base.month
	mut month_code_value := 0
	mut day_value := base.day
	mut hour_value := base.hour
	mut minute_value := base.minute
	mut second_value := base.second
	mut millisecond_value := base.millisecond
	mut microsecond_value := base.microsecond
	mut nanosecond_value := base.nanosecond
	mut offset_value := base.offset
	mut has_any := false
	day := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'day')!
	if day.defined {
		day_value = day.value
		has_any = true
	}
	hour := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'hour')!
	if hour.defined {
		hour_value = hour.value
		has_any = true
	}
	microsecond := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'microsecond')!
	if microsecond.defined {
		microsecond_value = microsecond.value
		has_any = true
	}
	millisecond := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'millisecond')!
	if millisecond.defined {
		millisecond_value = millisecond.value
		has_any = true
	}
	minute := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'minute')!
	if minute.defined {
		minute_value = minute.value
		has_any = true
	}
	month := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'month')!
	if month.defined {
		month_value = month.value
		month_code_value = 0
		has_any = true
	}
	month_code := runtime.temporal_zoned_date_time_with_optional_month_code_field(value)!
	if month_code.defined {
		month_code_value = month_code.value
		if !month.defined {
			month_value = 0
		}
		has_any = true
	}
	nanosecond := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'nanosecond')!
	if nanosecond.defined {
		nanosecond_value = nanosecond.value
		has_any = true
	}
	offset := runtime.temporal_zoned_date_time_with_optional_offset_field(value)!
	if offset.defined {
		offset_value = offset.value
		has_any = true
	}
	second := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'second')!
	if second.defined {
		second_value = second.value
		has_any = true
	}
	year := runtime.temporal_zoned_date_time_with_optional_int_field(value, 'year')!
	if year.defined {
		year_value = year.value
		has_any = true
	}
	return TemporalZonedDateTimeWithFields{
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
			offset:      offset_value
			time_zone:   base.time_zone
		}
		has_any: has_any
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_optional_int_field(value Value, name string) !TemporalZonedDateTimeOptionalInt {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing || field.kind == .undefined {
		return TemporalZonedDateTimeOptionalInt{}
	}
	return TemporalZonedDateTimeOptionalInt{
		defined: true
		value:   runtime.temporal_zoned_date_time_with_int_value(field, name)!
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_int_value(value Value, name string) !int {
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime ${name} must be finite')
		return 0
	}
	return int(number)
}

fn (mut runtime Runtime) temporal_plain_date_time_to_zoned_date_time_value(receiver Value, args []Value) !Value {
	raw_time_zone := if args.len > 0 { args[0] } else { undefined_value() }
	time_zone := runtime.temporal_zoned_date_time_constructor_time_zone(raw_time_zone)!
	if runtime.throwing {
		return undefined_value()
	}
	offset_minutes := temporal_instant_string_time_zone_offset(time_zone.text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	fields := TemporalZonedDateTimeBagFields{
		year:           temporal_plain_date_time_hidden_int(receiver, 'year')
		month:          temporal_plain_date_time_hidden_int(receiver, 'month')
		day:            temporal_plain_date_time_hidden_int(receiver, 'day')
		hour:           temporal_plain_date_time_hidden_int(receiver, 'hour')
		minute:         temporal_plain_date_time_hidden_int(receiver, 'minute')
		second:         temporal_plain_date_time_hidden_int(receiver, 'second')
		millisecond:    temporal_plain_date_time_hidden_int(receiver, 'millisecond')
		microsecond:    temporal_plain_date_time_hidden_int(receiver, 'microsecond')
		nanosecond:     temporal_plain_date_time_hidden_int(receiver, 'nanosecond')
		time_zone:      time_zone.text
		offset_minutes: offset_minutes
	}
	epoch_nanoseconds := temporal_zoned_date_time_epoch_nanoseconds_from_fields(fields)
	if !bigint_decimal_integer_abs_lte(epoch_nanoseconds, temporal_instant_limit_nanoseconds_text) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime instant is invalid')
		return undefined_value()
	}
	calendar := temporal_calendar_id_value(receiver)
	return runtime.temporal_zoned_date_time_object(bigint_value(epoch_nanoseconds), time_zone,
		calendar, runtime.current_temporal_zoned_date_time_prototype())
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_optional_month_code_field(value Value) !TemporalZonedDateTimeOptionalInt {
	field := runtime.object_get_property_value(value, 'monthCode')!
	if runtime.throwing || field.kind == .undefined {
		return TemporalZonedDateTimeOptionalInt{}
	}
	return TemporalZonedDateTimeOptionalInt{
		defined: true
		value:   runtime.temporal_zoned_date_time_month_code_field(field)!
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_optional_offset_field(value Value) !TemporalZonedDateTimeOptionalString {
	field := runtime.object_get_property_value(value, 'offset')!
	if runtime.throwing || field.kind == .undefined {
		return TemporalZonedDateTimeOptionalString{}
	}
	if field.kind != .str && !is_ecmascript_object_value(field) {
		runtime.throw_type_error('Temporal.ZonedDateTime offset must be a string')
		return TemporalZonedDateTimeOptionalString{}
	}
	text := runtime.to_js_string_value(field)!
	if runtime.throwing {
		return TemporalZonedDateTimeOptionalString{}
	}
	_ := temporal_utc_offset_whole_minute_total(text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime offset is invalid')
		return TemporalZonedDateTimeOptionalString{}
	}
	return TemporalZonedDateTimeOptionalString{
		defined: true
		value:   text
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_validate_with_fields_pre_options(fields TemporalZonedDateTimeBagFields) ! {
	resolved_month := runtime.temporal_zoned_date_time_resolve_month(fields.month,
		fields.month_code)!
	if runtime.throwing {
		return
	}
	if resolved_month < 1 || fields.day < 1 {
		runtime.throw_js_error('RangeError',
			'Temporal.ZonedDateTime month and day must be positive')
		return
	}
	if fields.hour < 0 || fields.minute < 0 || fields.second < 0 || fields.millisecond < 0
		|| fields.microsecond < 0 || fields.nanosecond < 0 {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime time field is invalid')
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_with_options(args []Value) !TemporalZonedDateTimeFromOptions {
	value := if args.len > 1 { args[1] } else { undefined_value() }
	if value.kind == .undefined {
		return TemporalZonedDateTimeFromOptions{
			offset: 'prefer'
		}
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.ZonedDateTime.prototype.with options must be an object')
		return TemporalZonedDateTimeFromOptions{}
	}
	disambiguation := runtime.temporal_zoned_date_time_string_option(value, 'disambiguation', [
		'compatible',
		'earlier',
		'later',
		'reject',
	], 'compatible')!
	offset := runtime.temporal_zoned_date_time_string_option(value, 'offset', ['use', 'ignore',
		'prefer', 'reject'], 'prefer')!
	overflow := runtime.temporal_zoned_date_time_string_option(value, 'overflow', [
		'constrain',
		'reject',
	], 'constrain')!
	if runtime.throwing {
		return TemporalZonedDateTimeFromOptions{}
	}
	return TemporalZonedDateTimeFromOptions{
		disambiguation: disambiguation
		offset:         offset
		overflow:       overflow
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_time_fields_with_overflow(fields TemporalZonedDateTimeBagFields, overflow string) !TemporalZonedDateTimeBagFields {
	hour := runtime.temporal_zoned_date_time_time_field_with_overflow('hour', fields.hour, 0, 23,
		overflow)!
	minute := runtime.temporal_zoned_date_time_time_field_with_overflow('minute', fields.minute, 0,
		59, overflow)!
	second := runtime.temporal_zoned_date_time_time_field_with_overflow('second', fields.second, 0,
		59, overflow)!
	millisecond := runtime.temporal_zoned_date_time_time_field_with_overflow('millisecond',
		fields.millisecond, 0, 999, overflow)!
	microsecond := runtime.temporal_zoned_date_time_time_field_with_overflow('microsecond',
		fields.microsecond, 0, 999, overflow)!
	nanosecond := runtime.temporal_zoned_date_time_time_field_with_overflow('nanosecond',
		fields.nanosecond, 0, 999, overflow)!
	return TemporalZonedDateTimeBagFields{
		year:        fields.year
		month:       fields.month
		month_code:  fields.month_code
		day:         fields.day
		hour:        hour
		minute:      minute
		second:      second
		millisecond: millisecond
		microsecond: microsecond
		nanosecond:  nanosecond
		offset:      fields.offset
		time_zone:   fields.time_zone
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_time_field_with_overflow(name string, value int, minimum int, maximum int, overflow string) !int {
	if value >= minimum && value <= maximum {
		return value
	}
	if overflow == 'constrain' {
		return temporal_zoned_date_time_constrain_int(value, minimum, maximum)
	}
	runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime ${name} is invalid')
	return 0
}
