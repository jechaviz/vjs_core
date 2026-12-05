module vjs_core

fn test_runtime_date_prototype_methods_are_exposed_and_detachable() {
	source := 'var d = new Date(Date.UTC(2020, 1, 3, 4, 5, 6, 7)); var p = Date.prototype; var names = ["getTime", "getUTCFullYear", "getUTCMonth", "getUTCDate", "getUTCHours", "getUTCMinutes", "getUTCSeconds", "getUTCMilliseconds", "toISOString", "toJSON", "valueOf"]; var readable = names.every(n => typeof p[n] === "function"); readable + ":" + p.getUTCFullYear.call(d) + ":" + p.getUTCMonth.call(d) + ":" + p.getUTCDate.call(d) + ":" + p.getUTCHours.call(d) + ":" + p.getUTCMinutes.call(d) + ":" + p.getUTCSeconds.call(d) + ":" + p.getUTCMilliseconds.call(d) + ":" + p.toISOString.call(d) + ":" + (p.valueOf.call(d) === p.getTime.call(d));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2020:1:3:4:5:6:7:2020-02-03T04:05:06.007Z:true'
}

fn test_runtime_date_annex_b_methods_are_own_lazy_properties() {
	source := 'var has = Function.prototype.call.bind(Object.prototype.hasOwnProperty); var g = Object.getOwnPropertyDescriptor(Date.prototype, "getYear"); var s = Object.getOwnPropertyDescriptor(Date.prototype, "setYear"); [has(Date.prototype, "getYear"), has(Date.prototype, "setYear"), g.enumerable, g.writable, g.configurable, s.enumerable, s.writable, s.configurable].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:true:true:false:true:true'
}

fn test_runtime_date_prototype_set_full_year_is_detachable() {
	source := 'var d = new Date(Date.UTC(2020, 1, 3, 4, 5, 6, 7)); var same = d; var p = Date.prototype; var readable = typeof p.setFullYear === "function" && typeof p.setUTCFullYear === "function"; var result = p.setUTCFullYear.call(d, 2022, 11, 31); readable + ":" + result + ":" + same.toISOString() + ":" + (d === same) + ":" + p.setFullYear.length + ":" + p.setUTCFullYear.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1672459506007:2022-12-31T04:05:06.007Z:true:3:3'
}

fn test_runtime_date_prototype_component_setters_are_detachable() {
	source := 'var d = new Date(Date.UTC(2020, 1, 3, 4, 5, 6, 7)); var same = d; var p = Date.prototype; var r = p.setUTCMinutes.call(d, 10, 11, 12); (r === Date.UTC(2020,1,3,4,10,11,12)) + ":" + same.toISOString() + ":" + (d === same) + ":" + p.setHours.length + ":" + p.setMinutes.length + ":" + p.setSeconds.length + ":" + p.setMilliseconds.length + ":" + p.setMonth.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:2020-02-03T04:10:11.012Z:true:4:3:2:1:2'
}

fn test_runtime_date_symbol_to_primitive() {
	source := 'var p = Date.prototype; var fn = p[Symbol.toPrimitive]; var d = new Date(0); var names = []; try { fn.call(d, "bad"); } catch (e) { names.push(e.name); } try { fn.call(1, "number"); } catch (e) { names.push(e.name); } Object.getOwnPropertySymbols(p).includes(Symbol.toPrimitive) + ":" + typeof fn + ":" + fn.name + ":" + fn.length + ":" + fn.call(d, "number") + ":" + fn.call(d, "string") + ":" + fn.call(d, "default") + ":" + names.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:function:[Symbol.toPrimitive]:1:0:Thu Jan 01 1970 00:00:00 GMT+0000:Thu Jan 01 1970 00:00:00 GMT+0000:TypeError,TypeError'
}

fn test_runtime_date_prototype_invalid_date_edges_are_detachable() {
	source := 'var p = Date.prototype; var bad = new Date(Number("x")); String(p.getUTCFullYear.call(bad)) + ":" + p.toString.call(bad) + ":" + p.toJSON.call(bad);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'NaN:Invalid Date:null'
}
