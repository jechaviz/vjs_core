module veloscript_core

import math

const math_sum_precise_count_limit = 9007199254740992.0

struct MathSumPreciseAccumulator {
mut:
	partials     []f64
	finite       bool
	plus_inf     bool
	minus_inf    bool
	not_a_number bool
}

fn (mut runtime Runtime) math_sum_precise_values(values []Value) !Value {
	if values.len == 0 || values[0].kind in [.undefined, .null] {
		return runtime.throw_type_error('Math.sumPrecise items is not object coercible')
	}
	mut record := runtime.iterator_get_iterator(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	mut acc := MathSumPreciseAccumulator{}
	mut count := 0
	for {
		step := runtime.iterator_step_value(record)!
		record = IteratorDirectRecord{
			iterator: record.iterator
			next:     step.next
		}
		if runtime.throwing {
			return undefined_value()
		}
		if step.done {
			return acc.value()
		}
		count++
		if f64(count) >= math_sum_precise_count_limit {
			runtime.throw_js_error('RangeError', 'Math.sumPrecise item count exceeds limit')
			runtime.iterator_close_record_preserving_throw(record)
			return undefined_value()
		}
		if step.value.kind != .number {
			runtime.throw_type_error('Math.sumPrecise items must be numbers')
			runtime.iterator_close_record_preserving_throw(record)
			return undefined_value()
		}
		acc.add(step.value.number)
	}
	return acc.value()
}

fn (mut acc MathSumPreciseAccumulator) add(number f64) {
	if acc.not_a_number {
		return
	}
	if is_nan_number(number) {
		acc.not_a_number = true
		return
	}
	if number == math.inf(1) {
		if acc.minus_inf {
			acc.not_a_number = true
			return
		}
		acc.plus_inf = true
		return
	}
	if number == math.inf(-1) {
		if acc.plus_inf {
			acc.not_a_number = true
			return
		}
		acc.minus_inf = true
		return
	}
	if acc.plus_inf || acc.minus_inf {
		return
	}
	if is_negative_zero_number(number) {
		return
	}
	acc.finite = true
	if number != 0 {
		acc.add_partial(number)
	}
}

fn (mut acc MathSumPreciseAccumulator) add_partial(number f64) {
	mut x := number
	mut write := 0
	for index in 0 .. acc.partials.len {
		mut y := acc.partials[index]
		if abs_number(x) < abs_number(y) {
			tmp := x
			x = y
			y = tmp
		}
		hi := x + y
		lo := y - (hi - x)
		if lo != 0 {
			acc.partials[write] = lo
			write++
		}
		x = hi
	}
	acc.partials.trim(write)
	if x != 0 {
		acc.partials << x
	}
}

fn (acc MathSumPreciseAccumulator) value() Value {
	if acc.not_a_number {
		return nan_value()
	}
	if acc.plus_inf {
		return positive_infinity_value()
	}
	if acc.minus_inf {
		return negative_infinity_value()
	}
	if !acc.finite {
		return number_value(-0.0)
	}
	return number_value(acc.rounded_sum())
}

fn (acc MathSumPreciseAccumulator) rounded_sum() f64 {
	if acc.partials.len == 0 {
		return 0.0
	}
	mut sum := 0.0
	for partial in acc.partials {
		sum += partial
	}
	return sum
}
