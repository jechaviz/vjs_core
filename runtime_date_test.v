module veloscript_core

fn test_runtime_date_numeric_constructor_and_iso() {
	result := run('var d = new Date(0); d.getTime() + ":" + d.valueOf() + ":" + d.toISOString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:0:1970-01-01T00:00:00.000Z'
}

fn test_runtime_date_identity_and_setters_preserve_aliases() {
	source := 'var a = new Date(0); var same = a; var b = new Date(0); var r = Reflect.construct(Date, [0]); var s = Reflect.construct(Date, [0]); var before = [a === same, a === b, Object.is(a, same), Object.is(a, b), r === s].join(":"); a.setTime(5); before + ":" + same.getTime() + ":" + (a === same);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:true:false:false:5:true'
}

fn test_runtime_date_set_full_year_preserves_time_and_aliases() {
	source := 'var d = new Date(Date.UTC(2020, 1, 29, 4, 5, 6, 7)); var same = d; var a = d.setFullYear(2021, 0, 2); var b = d.setUTCFullYear(1999); a + ":" + b + ":" + same.toISOString() + ":" + (d === same);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1609560306007:915249906007:1999-01-02T04:05:06.007Z:true'
}

fn test_runtime_date_set_full_year_recovers_invalid_date() {
	source := 'var d = new Date(Number("x")); var recovered = d.setFullYear(2024); var invalid = d.setFullYear(); recovered + ":" + new Date(recovered).toISOString() + ":" + String(invalid) + ":" + String(d.getTime());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1704067200000:2024-01-01T00:00:00.000Z:NaN:NaN'
}

fn test_runtime_date_component_setters_use_utc_model() {
	source := 'function same(r, d, p) { var e = Date.UTC.apply(Date, p); return r === e && d.getTime() === e; } var ok = true; var d; d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setMonth(5, 7), d, [2020,5,7,3,4,5,6]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setUTCMonth(6), d, [2020,6,2,3,4,5,6]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setDate(15), d, [2020,0,15,3,4,5,6]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setUTCDate(16), d, [2020,0,16,3,4,5,6]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setHours(8,9,10,11), d, [2020,0,2,8,9,10,11]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setUTCHours(12), d, [2020,0,2,12,4,5,6]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setMinutes(20,21,22), d, [2020,0,2,3,20,21,22]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setUTCMinutes(23), d, [2020,0,2,3,23,5,6]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setSeconds(30,31), d, [2020,0,2,3,4,30,31]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setUTCSeconds(32), d, [2020,0,2,3,4,32,6]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setMilliseconds(40), d, [2020,0,2,3,4,5,40]); d = new Date(Date.UTC(2020,0,2,3,4,5,6)); ok = ok && same(d.setUTCMilliseconds(41), d, [2020,0,2,3,4,5,41]); var bad = new Date(Number("x")); ok + ":" + String(bad.setMonth(0)) + ":" + String(bad.getTime());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:NaN:NaN'
}

fn test_runtime_new_expression_accepts_postfix_member_call() {
	result := run('new Date(0).toISOString();', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1970-01-01T00:00:00.000Z'
}

fn test_runtime_date_parse_and_string_constructor() {
	result := run('var d = new Date("1970-01-02T00:00:00.000Z"); Date.parse("1970-01-02T00:00:00.000Z") + ":" + d.getUTCFullYear() + ":" + d.getUTCMonth() + ":" + d.getUTCDate();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '86400000:1970:0:2'
}

fn test_runtime_date_utc_static_seed() {
	result := run('Date.UTC(1970) + ":" + new Date(Date.UTC(2024, 1, 29, 23, 58, 57, 123)).toISOString() + ":" + new Date(Date.UTC(70, 12, 1)).toISOString() + ":" + Date.UTC();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:2024-02-29T23:58:57.123Z:1971-01-01T00:00:00.000Z:NaN'
}

fn test_runtime_date_multi_arg_constructor_uses_utcish_seed() {
	result := run('var d = new Date(2024, 1, 29, 23, 58, 57, 123); d.toISOString() + ":" + new Date(70, 12, 1).toISOString() + ":" + new Date(2024, -1, 31).toISOString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2024-02-29T23:58:57.123Z:1971-01-01T00:00:00.000Z:2023-12-31T00:00:00.000Z'
}

fn test_runtime_date_to_utc_string_and_gmt_alias() {
	result := run('var d = new Date(Date.UTC(2024, 1, 29, 23, 58, 57)); d.toUTCString() + ":" + (d.toUTCString() === d.toGMTString());',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Thu, 29 Feb 2024 23:58:57 GMT:true'
}

fn test_runtime_date_to_date_string_seed() {
	result := run('var d = new Date(Date.UTC(2024, 1, 29, 23, 58, 57)); d.toDateString() + ":" + new Date("not a date").toDateString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Thu Feb 29 2024:Invalid Date'
}

fn test_runtime_date_string_method_aliases_seed() {
	result := run('var d = new Date(Date.UTC(2024, 1, 29, 23, 58, 57, 123)); d.toTimeString() + ":" + d.toLocaleString() + ":" + d.toLocaleDateString() + ":" + d.toLocaleTimeString() + ":" + new Date("bad").toTimeString() + ":" + new Date("bad").toLocaleString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '23:58:57 GMT+0000:Thu, 29 Feb 2024 23:58:57 GMT:Thu Feb 29 2024:23:58:57 GMT+0000:Invalid Date:Invalid Date'
}

fn test_runtime_date_parse_invalid_returns_nan() {
	result := run('var d = new Date("not a date"); String(Date.parse("not a date")) + ":" + String(Date.parse()) + ":" + d.toString() + ":" + String(d.getUTCFullYear()) + ":" + String(d.valueOf());',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'NaN:NaN:Invalid Date:NaN:NaN'
}

fn test_runtime_date_object_argument_and_gmt_prototype_alias() {
	result := run('var d = new Date({}); String(d.getYear()) + ":" + (Date.prototype.toGMTString === Date.prototype.toUTCString);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'NaN:true'
}

fn test_runtime_date_constructor_parse_and_utc_use_runtime_coercion() {
	source := 'var calls = []; var dateText = { [Symbol.toPrimitive]: function(hint) { calls.push("text:" + hint); return "1970-01-02T00:00:00.000Z"; } }; var numberValue = { valueOf: function() { calls.push("valueOf"); return 5; }, toString: function() { calls.push("toString"); return "bad"; } }; var parseValue = { toString: function() { calls.push("parseToString"); return "1970-01-03T00:00:00.000Z"; } }; var year = { valueOf: function() { calls.push("year"); return 70; } }; var month = { valueOf: function() { calls.push("month"); return 0; } }; var symbol = ""; try { new Date(Symbol("d")); } catch (e) { symbol = e.name; } var utcSymbol = ""; try { Date.UTC(Symbol("y")); } catch (e) { utcSymbol = e.name; } [new Date(dateText).getTime(), new Date(numberValue).getTime(), Date.parse(parseValue), Date.UTC(year, month, 1), calls.join(","), symbol, utcSymbol].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '86400000:5:172800000:0:text:default,valueOf,parseToString,year,month:TypeError:TypeError'
}

fn test_runtime_date_constructor_propagates_symbol_to_primitive_getter_errors() {
	source := 'function Test262Error() { this.name = "Test262Error"; } var poisoned = {}; Object.defineProperty(poisoned, Symbol.toPrimitive, { get: function() { throw new Test262Error(); } }); var date = new Date(); Object.defineProperty(date, Symbol.toPrimitive, { get: function() { throw new Test262Error(); } }); var objectError = ""; var dateError = ""; Date(poisoned); new Date(date); try { new Date(poisoned); } catch (e) { objectError = e.name; } try { new Date(date); } catch (e) { dateError = e.name; } objectError + ":" + dateError;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'Test262Error:'
}

fn test_runtime_date_utc_time_getters() {
	result := run('var d = new Date("2024-02-29T23:58:57.123Z"); d.getUTCDay() + ":" + d.getUTCHours() + ":" + d.getUTCMinutes() + ":" + d.getUTCSeconds() + ":" + d.getUTCMilliseconds();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:23:58:57:123'
}

fn test_runtime_date_local_getters_alias_utc_model() {
	result := run('var d = new Date("2024-02-29T23:58:57.123Z"); d.getFullYear() + ":" + d.getMonth() + ":" + d.getDate() + ":" + d.getDay() + ":" + d.getHours() + ":" + d.getMinutes() + ":" + d.getSeconds() + ":" + d.getMilliseconds();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2024:1:29:4:23:58:57:123'
}

fn test_runtime_date_local_getters_invalid_return_nan() {
	result := run('var d = new Date("not a date"); String(d.getFullYear()) + ":" + String(d.getMonth()) + ":" + String(d.getDate()) + ":" + String(d.getDay()) + ":" + String(d.getHours()) + ":" + String(d.getMinutes()) + ":" + String(d.getSeconds()) + ":" + String(d.getMilliseconds());',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'NaN:NaN:NaN:NaN:NaN:NaN:NaN:NaN'
}

fn test_runtime_date_timezone_offset_uses_utc_model_seed() {
	result := run('new Date("2024-02-29T23:58:57.123Z").getTimezoneOffset() + ":" + String(new Date("bad").getTimezoneOffset());',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:NaN'
}

fn test_runtime_date_now_returns_positive_number() {
	result := run('Date.now() > 0;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_date_function_call_and_constructor_descriptors() {
	source := 'var p = Object.getOwnPropertyDescriptor(Date, "prototype"); var c = Object.getOwnPropertyDescriptor(Date.prototype, "constructor"); typeof Date() + ":" + Date.length + ":" + p.writable + ":" + p.enumerable + ":" + p.configurable + ":" + (c.value === Date) + ":" + c.writable + ":" + c.enumerable + ":" + c.configurable + ":" + (Object.getPrototypeOf(Date.prototype) === Object.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'string:7:false:false:false:true:true:false:true:true'
}

fn test_runtime_date_prototype_delete_exposes_object_to_string() {
	source := 'var d = new Date(0); delete Date.prototype.toString; (typeof d.toString) + ":" + d.toString() + ":" + (Date.prototype.hasOwnProperty("toString"));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:[object Date]:false'
}

fn test_runtime_date_year_only_string_parses_to_utc_year_start() {
	result := run('new Date("1970").toISOString();', empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1970-01-01T00:00:00.000Z'
}

fn test_runtime_date_prototype_override_uses_live_method() {
	source := 'Date.prototype.toString = Object.prototype.toString; new Date(0).toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Date]'
}

fn test_runtime_date_instances_link_to_date_prototype() {
	source := 'var d = new Date(0); Date.prototype.isPrototypeOf(d) + ":" + (Object.getPrototypeOf(d) === Date.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_date_parse_own_formats_and_range_limits() {
	source := 'var zero = new Date(0); var min = "-271821-04-20T00:00:00.000Z"; var max = "+275760-09-13T00:00:00.000Z"; [Date.parse(zero.toString()), Date.parse(zero.toUTCString()), Date.parse(zero.toISOString()), Date.parse(min), Date.parse(max), String(Date.parse("-271821-04-19T23:59:59.999Z")), String(Date.parse("+275760-09-13T00:00:00.001Z")), new Date(8640000000000000).toISOString()].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:0:0:-8640000000000000:8640000000000000:NaN:NaN:+275760-09-13T00:00:00.000Z'
}

fn test_runtime_date_rejects_negative_zero_expanded_year() {
	source := '[
		String(+new Date("-000000-03-31T00:45Z")),
		String(+new Date("-000000-03-31T01:45")),
		String(+new Date("-000000-03-31T01:45:00+01:00")),
	].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'NaN:NaN:NaN'
}

fn test_runtime_date_reflect_construct_uses_other_realm_default_prototype() {
	source := 'var other = $262.createRealm().global; var C = new other.Function(); C.prototype = null; var o = Reflect.construct(Date, [0], C); Object.getPrototypeOf(o) === other.Date.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_date_time_clip_normalizes_negative_zero() {
	source := 'Object.is(new Date(-0).getTime(), 0) + ":" + Object.is(Date.UTC(1970, 0, 1, 0, 0, 0, -0), 0);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_date_set_date_coerces_before_invalid_receiver_return() {
	source := 'var d = new Date(NaN); var calls = 0; var arg = { valueOf: function() { calls++; return 0; } }; var r = d.setDate(arg); calls + ":" + String(r) + ":" + String(d.getTime());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:NaN:NaN'
}

fn test_runtime_date_set_date_keeps_valueof_receiver_mutation_when_invalid() {
	source := 'var d = new Date(NaN); var calls = 0; var arg = { valueOf: function() { calls++; d.setTime(0); return 1; } }; var r = d.setDate(arg); calls + ":" + String(r) + ":" + d.getTime();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:NaN:0'
}

fn test_runtime_date_invalid_setters_coerce_present_args_before_nan_return() {
	source := 'function arg(log, name) { return { valueOf: function() { log.push(name); return 0; } }; } var a = []; var b = []; var c = []; var dm = new Date(NaN); var ds = new Date(NaN); var dn = new Date(NaN); var rm = dm.setMonth(arg(a, "month"), arg(a, "date")); var rs = ds.setSeconds(arg(b, "sec"), arg(b, "ms")); var rn = dn.setMinutes({ valueOf: function() { c.push("min"); dn.setTime(0); return 1; } }); [a.join(","), String(rm), String(dm.getTime()), b.join(","), String(rs), String(ds.getTime()), c.join(","), String(rn), String(dn.getTime())].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'month,date:NaN:NaN:sec,ms:NaN:NaN:min:NaN:0'
}

fn test_runtime_date_stringifies_negative_years_with_required_padding() {
	source := 'new Date("-000001-07-01T00:00Z").toDateString().split(" ")[3] + ":" + new Date(-8640000000000001).toISOString();'
	result := run(source, empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('RangeError')
	padded := run('new Date("-000001-07-01T00:00Z").toDateString().split(" ")[3];', empty_dom(),
		strict_policy())
	assert padded.ok, padded.error
	assert padded.value.display() == '-0001'
}

fn test_runtime_date_to_json_is_generic() {
	source := 'var calls = 0; var ctx = ""; var obj = { valueOf: function() { return 1; }, toISOString: function() { calls++; ctx = this === obj ? "obj" : "bad"; return "json"; } }; var n = new Number(-Infinity); n.toISOString = function() { return "bad"; }; Number.prototype.toISOString = function() { return "num"; }; [Date.prototype.toJSON.call(obj), calls, ctx, String(Date.prototype.toJSON.call(n)), Date.prototype.toJSON.call(10)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'json:1:obj:null:num'
}
