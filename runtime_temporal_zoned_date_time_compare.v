module veloscript_core

struct TemporalZonedDateTimeBagFields {
	year           int
	month          int
	month_code     int
	day            int
	hour           int
	minute         int
	second         int
	millisecond    int
	microsecond    int
	nanosecond     int
	offset         string
	time_zone      string
	offset_minutes int
}

struct TemporalZonedDateTimeResolvedBag {
	epoch_nanoseconds string
	time_zone         string
	calendar          string
}

struct TemporalZonedDateTimeRawBag {
	fields   TemporalZonedDateTimeBagFields
	calendar string
}

struct TemporalZonedDateTimeComparable {
	epoch_nanoseconds string
	time_zone         string
	calendar          string
}

struct TemporalZonedDateTimeFromOptions {
	disambiguation string = 'compatible'
	offset         string = 'reject'
	overflow       string = 'constrain'
}

fn (mut runtime Runtime) temporal_zoned_date_time_compare_values(args []Value) !Value {
	left := if args.len > 0 { args[0] } else { undefined_value() }
	right := if args.len > 1 { args[1] } else { undefined_value() }
	left_epoch := runtime.temporal_zoned_date_time_epoch_nanoseconds_from_value(left)!
	if runtime.throwing {
		return undefined_value()
	}
	right_epoch := runtime.temporal_zoned_date_time_epoch_nanoseconds_from_value(right)!
	if runtime.throwing {
		return undefined_value()
	}
	comparison := bigint_decimal_compare_text(left_epoch, right_epoch)
	if comparison < 0 {
		return number_value(-1)
	}
	if comparison > 0 {
		return number_value(1)
	}
	return number_value(0)
}

fn (mut runtime Runtime) temporal_zoned_date_time_epoch_nanoseconds_from_value(value Value) !string {
	if epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(value) {
		return epoch.text
	}
	if value.kind == .str {
		return runtime.temporal_zoned_date_time_epoch_nanoseconds_from_string(value.text, 'reject')!
	}
	if is_ecmascript_object_value(value) {
		return runtime.temporal_zoned_date_time_epoch_nanoseconds_from_bag(value)!
	}
	runtime.throw_type_error('Temporal.ZonedDateTime value expected')
	return ''
}

fn (mut runtime Runtime) temporal_zoned_date_time_comparable_from_value(value Value) !TemporalZonedDateTimeComparable {
	if epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(value) {
		return TemporalZonedDateTimeComparable{
			epoch_nanoseconds: epoch.text
			time_zone:         temporal_zoned_date_time_zone_id_value(value).text
			calendar:          temporal_calendar_id_value(value).text
		}
	}
	if value.kind == .str {
		epoch := runtime.temporal_zoned_date_time_epoch_nanoseconds_from_string(value.text,
			'reject')!
		if runtime.throwing {
			return TemporalZonedDateTimeComparable{}
		}
		time_zone := temporal_zoned_date_time_string_time_zone_id(value.text) or { 'UTC' }
		return TemporalZonedDateTimeComparable{
			epoch_nanoseconds: epoch
			time_zone:         time_zone
			calendar:          'iso8601'
		}
	}
	if is_ecmascript_object_value(value) {
		resolved := runtime.temporal_zoned_date_time_resolved_bag(value)!
		if runtime.throwing {
			return TemporalZonedDateTimeComparable{}
		}
		return TemporalZonedDateTimeComparable{
			epoch_nanoseconds: resolved.epoch_nanoseconds
			time_zone:         resolved.time_zone
			calendar:          resolved.calendar
		}
	}
	runtime.throw_type_error('Temporal.ZonedDateTime value expected')
	return TemporalZonedDateTimeComparable{}
}

fn temporal_zoned_date_time_epoch_nanoseconds_bigint(value Value) ?Value {
	if value.kind != .object {
		return none
	}
	epoch := value.hidden['epochNanoseconds'] or { return none }
	if epoch.kind != .bigint {
		return none
	}
	return epoch
}

fn (mut runtime Runtime) temporal_zoned_date_time_epoch_nanoseconds_from_string(text string, offset_mode string) !string {
	parts := parse_temporal_zoned_date_time_string_parts(text, offset_mode) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime string')
		return ''
	}
	return runtime.temporal_zoned_date_time_epoch_nanoseconds_from_string_parts(text, parts,
		offset_mode)!
}

fn (mut runtime Runtime) temporal_zoned_date_time_epoch_nanoseconds_from_string_parts(text string, parts TemporalRelativeToStringParts, offset_mode string) !string {
	if !temporal_zoned_date_time_string_has_time_zone_annotation(text) {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime string')
		return ''
	}
	if offset_mode == 'reject' && !temporal_zoned_date_time_string_offset_matches_annotation(text) {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
		return ''
	}
	if !temporal_plain_date_parts_valid(parts.date) || !temporal_plain_date_in_range(parts.date)
		|| temporal_zoned_date_time_offset_mode_rejects_min_wall_time(parts, offset_mode) {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
		return ''
	}
	id := temporal_zoned_date_time_string_time_zone_id(text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
		return ''
	}
	zone_offset_minutes := temporal_instant_string_time_zone_offset(id) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
		return ''
	}
	if !parts.has_instant {
		epoch := temporal_zoned_date_time_epoch_nanoseconds_from_fields(TemporalZonedDateTimeBagFields{
			year:           parts.date.year
			month:          parts.date.month
			day:            parts.date.day
			hour:           parts.hour
			minute:         parts.minute
			second:         parts.second
			nanosecond:     parts.nanosecond
			offset_minutes: zone_offset_minutes
		})
		if !bigint_decimal_integer_abs_lte(epoch, temporal_instant_limit_nanoseconds_text) {
			runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
			return ''
		}
		return epoch
	}
	effective_offset := if offset_mode == 'ignore' {
		zone_offset_minutes
	} else {
		parts.offset_minutes
	}
	epoch := temporal_zoned_date_time_epoch_nanoseconds_text(TemporalRelativeToStringParts{
		date:           parts.date
		hour:           parts.hour
		minute:         parts.minute
		second:         parts.second
		nanosecond:     parts.nanosecond
		offset_minutes: effective_offset
		has_instant:    true
	})
	if !bigint_decimal_integer_abs_lte(epoch, temporal_instant_limit_nanoseconds_text) {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
		return ''
	}
	return epoch
}

fn temporal_zoned_date_time_string_has_time_zone_annotation(text string) bool {
	time_separator := temporal_relative_to_date_time_separator_index(text)
	if time_separator < 0 {
		bracket_index := text.index('[') or { return false }
		_ := temporal_time_zone_annotation_id(text[bracket_index..]) or { return false }
		return true
	}
	suffix := text[time_separator + 1..]
	zone_index := temporal_zone_designator_index(suffix)
	if zone_index < 0 {
		return false
	}
	zone_part := suffix[zone_index..]
	if zone_part[0] == `[` {
		_ := temporal_time_zone_annotation_id(zone_part) or { return false }
		return true
	}
	bracket_index := zone_part.index('[') or { return false }
	_ := temporal_time_zone_annotation_id(zone_part[bracket_index..]) or { return false }
	return true
}

fn (mut runtime Runtime) temporal_zoned_date_time_string_preflight_parts(text string) !TemporalRelativeToStringParts {
	parts := parse_temporal_zoned_date_time_string_parts(text, 'ignore') or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime string')
		return TemporalRelativeToStringParts{}
	}
	if !temporal_zoned_date_time_string_has_time_zone_annotation(text) {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime string')
		return TemporalRelativeToStringParts{}
	}
	if !temporal_plain_date_parts_valid(parts.date) || !temporal_plain_date_in_range(parts.date) {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime string')
		return TemporalRelativeToStringParts{}
	}
	return parts
}

fn temporal_zoned_date_time_string_offset_matches_annotation(text string) bool {
	time_separator := temporal_relative_to_date_time_separator_index(text)
	if time_separator < 0 {
		return true
	}
	suffix := text[time_separator + 1..]
	zone_index := temporal_zone_designator_index(suffix)
	if zone_index < 0 {
		return true
	}
	zone_part := suffix[zone_index..]
	if zone_part.len == 0 || (zone_part[0] != `+` && zone_part[0] != `-`) {
		return true
	}
	bracket_index := zone_part.index('[') or { return true }
	return temporal_utc_offset_matches_annotation(zone_part[..bracket_index],
		zone_part[bracket_index..])
}

fn temporal_zoned_date_time_offset_mode_rejects_min_wall_time(parts TemporalRelativeToStringParts, offset_mode string) bool {
	if offset_mode !in ['prefer', 'reject'] {
		return false
	}
	return temporal_plain_date_compare_to(parts.date, temporal_instant_min_year,
		temporal_instant_min_month, temporal_instant_min_day) < 0
}

fn (mut runtime Runtime) temporal_zoned_date_time_from_options(args []Value) !TemporalZonedDateTimeFromOptions {
	value := if args.len > 1 { args[1] } else { undefined_value() }
	if value.kind == .undefined {
		return TemporalZonedDateTimeFromOptions{}
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.ZonedDateTime.from options must be an object')
		return TemporalZonedDateTimeFromOptions{}
	}
	disambiguation := runtime.temporal_zoned_date_time_string_option(value, 'disambiguation', [
		'compatible',
		'earlier',
		'later',
		'reject',
	], 'compatible')!
	offset := runtime.temporal_zoned_date_time_string_option(value, 'offset', ['use', 'ignore',
		'prefer', 'reject'], 'reject')!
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

fn (mut runtime Runtime) temporal_zoned_date_time_string_option(options Value, name string, allowed []string, fallback string) !string {
	value := runtime.object_get_property_value(options, name)!
	if runtime.throwing || value.kind == .undefined {
		return fallback
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	if text !in allowed {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime.from ${name} is invalid')
		return ''
	}
	return text
}

fn temporal_zoned_date_time_string_time_zone_id(text string) ?string {
	if id := temporal_time_zone_string_id(text) {
		return id
	}
	bracket_index := text.index('[') or { return none }
	return temporal_time_zone_annotation_id(text[bracket_index..])
}

fn (mut runtime Runtime) temporal_zoned_date_time_epoch_nanoseconds_from_bag(value Value) !string {
	resolved := runtime.temporal_zoned_date_time_resolved_bag(value)!
	return resolved.epoch_nanoseconds
}

fn (mut runtime Runtime) temporal_zoned_date_time_resolved_bag(value Value) !TemporalZonedDateTimeResolvedBag {
	return runtime.temporal_zoned_date_time_resolved_bag_with_options(value, TemporalZonedDateTimeFromOptions{})!
}

fn (mut runtime Runtime) temporal_zoned_date_time_resolved_bag_with_options(value Value, options TemporalZonedDateTimeFromOptions) !TemporalZonedDateTimeResolvedBag {
	raw := runtime.temporal_zoned_date_time_raw_bag(value)!
	if runtime.throwing {
		return TemporalZonedDateTimeResolvedBag{}
	}
	return runtime.temporal_zoned_date_time_resolved_bag_from_raw(raw, options)!
}

fn (mut runtime Runtime) temporal_zoned_date_time_raw_bag(value Value) !TemporalZonedDateTimeRawBag {
	calendar := runtime.temporal_zoned_date_time_calendar_from_bag(value)!
	if runtime.throwing {
		return TemporalZonedDateTimeRawBag{}
	}
	fields := runtime.temporal_zoned_date_time_bag_fields(value)!
	if runtime.throwing {
		return TemporalZonedDateTimeRawBag{}
	}
	return TemporalZonedDateTimeRawBag{
		fields:   fields
		calendar: calendar
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_resolved_bag_from_raw(raw TemporalZonedDateTimeRawBag, options TemporalZonedDateTimeFromOptions) !TemporalZonedDateTimeResolvedBag {
	fields := runtime.temporal_zoned_date_time_fields_with_options(raw.fields, options)!
	if runtime.throwing {
		return TemporalZonedDateTimeResolvedBag{}
	}
	parts := TemporalPlainDateParts{
		year:  fields.year
		month: fields.month
		day:   fields.day
	}
	if !temporal_plain_date_parts_valid(parts) || !temporal_zoned_date_time_date_in_range(parts) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime date is invalid')
		return TemporalZonedDateTimeResolvedBag{}
	}
	epoch_nanoseconds := temporal_zoned_date_time_epoch_nanoseconds_from_fields(fields)
	if !bigint_decimal_integer_abs_lte(epoch_nanoseconds, temporal_instant_limit_nanoseconds_text) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime instant is invalid')
		return TemporalZonedDateTimeResolvedBag{}
	}
	return TemporalZonedDateTimeResolvedBag{
		epoch_nanoseconds: epoch_nanoseconds
		time_zone:         fields.time_zone
		calendar:          raw.calendar
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_calendar_from_bag(value Value) !string {
	calendar := runtime.object_get_property_value(value, 'calendar')!
	if runtime.throwing || calendar.kind == .undefined {
		return 'iso8601'
	}
	if calendar.kind == .str {
		if temporal_zoned_date_time_calendar_string_valid(calendar.text) {
			return 'iso8601'
		}
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime calendar is invalid')
		return ''
	}
	if temporal_zoned_date_time_calendar_object_like(calendar) {
		id := temporal_calendar_id_value(calendar)
		if id.kind == .str && temporal_ascii_equals_ignore_case(id.text, 'iso8601') {
			return 'iso8601'
		}
	}
	runtime.throw_type_error('Temporal.ZonedDateTime calendar must be a string')
	return ''
}

fn temporal_zoned_date_time_calendar_object_like(value Value) bool {
	return value.kind == .object
		&& value.text in [temporal_plain_date_name, temporal_plain_date_time_name, temporal_plain_month_day_name, temporal_plain_year_month_name, temporal_zoned_date_time_name]
}

fn (mut runtime Runtime) temporal_zoned_date_time_bag_fields(value Value) !TemporalZonedDateTimeBagFields {
	day := runtime.temporal_zoned_date_time_required_int_field(value, 'day')!
	hour := runtime.temporal_zoned_date_time_optional_int_field(value, 'hour')!
	microsecond := runtime.temporal_zoned_date_time_optional_int_field(value, 'microsecond')!
	millisecond := runtime.temporal_zoned_date_time_optional_int_field(value, 'millisecond')!
	minute := runtime.temporal_zoned_date_time_optional_int_field(value, 'minute')!
	month_value := runtime.object_get_property_value(value, 'month')!
	month := runtime.temporal_zoned_date_time_month_field(month_value)!
	month_code_value := runtime.object_get_property_value(value, 'monthCode')!
	month_code := runtime.temporal_zoned_date_time_month_code_field(month_code_value)!
	nanosecond := runtime.temporal_zoned_date_time_optional_int_field(value, 'nanosecond')!
	offset := runtime.temporal_zoned_date_time_offset_field(value)!
	second := runtime.temporal_zoned_date_time_optional_int_field(value, 'second')!
	time_zone := runtime.temporal_zoned_date_time_time_zone_field(value)!
	year := runtime.temporal_zoned_date_time_required_int_field(value, 'year')!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	return TemporalZonedDateTimeBagFields{
		year:        year
		month:       month
		month_code:  month_code
		day:         day
		hour:        hour
		minute:      minute
		second:      second
		millisecond: millisecond
		microsecond: microsecond
		nanosecond:  nanosecond
		offset:      offset
		time_zone:   time_zone
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_fields_with_options(fields TemporalZonedDateTimeBagFields, options TemporalZonedDateTimeFromOptions) !TemporalZonedDateTimeBagFields {
	mut resolved_month := runtime.temporal_zoned_date_time_resolve_month(fields.month,
		fields.month_code)!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	mut resolved_day := fields.day
	if resolved_month < 1 || resolved_day < 1 {
		runtime.throw_js_error('RangeError',
			'Temporal.ZonedDateTime month and day must be positive')
		return TemporalZonedDateTimeBagFields{}
	}
	if options.overflow == 'constrain' {
		resolved_month = temporal_zoned_date_time_constrain_int(resolved_month, 1, 12)
		resolved_day = temporal_zoned_date_time_constrain_int(resolved_day, 1, temporal_plain_date_days_in_month(fields.year,
			resolved_month))
	}
	time_fields := runtime.temporal_zoned_date_time_time_fields_with_overflow(fields,
		options.overflow)!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	offset_minutes := runtime.temporal_zoned_date_time_validate_offset_with_mode(fields.offset,
		fields.time_zone, options.offset)!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	return TemporalZonedDateTimeBagFields{
		year:           fields.year
		month:          resolved_month
		month_code:     fields.month_code
		day:            resolved_day
		hour:           time_fields.hour
		minute:         time_fields.minute
		second:         time_fields.second
		millisecond:    time_fields.millisecond
		microsecond:    time_fields.microsecond
		nanosecond:     time_fields.nanosecond
		offset:         fields.offset
		time_zone:      fields.time_zone
		offset_minutes: offset_minutes
	}
}

fn temporal_zoned_date_time_constrain_int(value int, minimum int, maximum int) int {
	if value < minimum {
		return minimum
	}
	if value > maximum {
		return maximum
	}
	return value
}

fn (mut runtime Runtime) temporal_zoned_date_time_required_int_field(value Value, name string) !int {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing {
		return 0
	}
	if field.kind == .undefined {
		runtime.throw_type_error('Temporal.ZonedDateTime ${name} is required')
		return 0
	}
	return runtime.temporal_zoned_date_time_int_value(field, name)!
}

fn (mut runtime Runtime) temporal_zoned_date_time_optional_int_field(value Value, name string) !int {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing || field.kind == .undefined {
		return 0
	}
	return runtime.temporal_zoned_date_time_int_value(field, name)!
}

fn (mut runtime Runtime) temporal_zoned_date_time_int_value(value Value, name string) !int {
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) || !is_integer_number(number) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime ${name} must be an integer')
		return 0
	}
	return int(number)
}

fn (mut runtime Runtime) temporal_zoned_date_time_month_field(value Value) !int {
	if runtime.throwing || value.kind == .undefined {
		return 0
	}
	return runtime.temporal_zoned_date_time_int_value(value, 'month')!
}

fn (mut runtime Runtime) temporal_zoned_date_time_month_code_field(value Value) !int {
	if runtime.throwing || value.kind == .undefined {
		return 0
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return 0
	}
	month := temporal_zoned_date_time_month_from_code(text) or { return -1 }
	return month
}

fn (mut runtime Runtime) temporal_zoned_date_time_resolve_month(month int, month_code int) !int {
	if month_code < 0 {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime monthCode is invalid')
		return 0
	}
	if month == 0 && month_code == 0 {
		runtime.throw_type_error('Temporal.ZonedDateTime month or monthCode is required')
		return 0
	}
	if month != 0 && month_code != 0 && month != month_code {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime month and monthCode mismatch')
		return 0
	}
	return if month != 0 { month } else { month_code }
}

fn temporal_zoned_date_time_month_from_code(text string) ?int {
	if text.len != 3 || text[0] != `M` || !temporal_two_digit_range(text, 1, 12) {
		return none
	}
	month := temporal_two_digit_value(text, 1)
	if month < 1 {
		return none
	}
	return month
}

fn (mut runtime Runtime) temporal_zoned_date_time_offset_field(value Value) !string {
	field := runtime.object_get_property_value(value, 'offset')!
	if runtime.throwing || field.kind == .undefined {
		return ''
	}
	text := runtime.to_js_string_value(field)!
	if runtime.throwing {
		return ''
	}
	_ := temporal_utc_offset_whole_minute_total(text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime offset is invalid')
		return ''
	}
	return text
}

fn (mut runtime Runtime) temporal_zoned_date_time_time_zone_field(value Value) !string {
	field := runtime.object_get_property_value(value, 'timeZone')!
	if runtime.throwing {
		return ''
	}
	if field.kind == .object && field.text == temporal_zoned_date_time_name {
		return temporal_zoned_date_time_zone_id_value(field).text
	}
	if field.kind != .str {
		runtime.throw_type_error('Temporal.ZonedDateTime timeZone is required')
		return ''
	}
	id := temporal_time_zone_string_id(field.text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return ''
	}
	return id
}
