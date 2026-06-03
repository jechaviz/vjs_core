module veloscript_core

fn test_runtime_temporal_plain_year_month_and_month_day_string_methods() {
	source := 'var ym = new Temporal.PlainYearMonth(2020, 2); var ym2 = new Temporal.PlainYearMonth(2020, 2); var md = new Temporal.PlainMonthDay(2, 29); var md2 = new Temporal.PlainMonthDay(2, 28); var caught = []; for (var action of [function () { ym.valueOf(); }, function () { md.toString(null); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [ym.toString(), ym.toJSON(), ym.toLocaleString(), ym.equals(ym2), ym.equals(md), md.toString(), md.toJSON(), md.equals(md2), md.equals(new Temporal.PlainMonthDay(2, 29)), caught.join(","), Temporal.PlainYearMonth.prototype.equals.length, Temporal.PlainMonthDay.prototype.toString.length].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '2020-02|2020-02|2020-02|true|false|02-29|02-29|false|true|TypeError,TypeError|1|0'
}
