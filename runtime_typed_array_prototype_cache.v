module veloscript_core

fn typed_array_prototype_reference_cached(name string) Value {
	return match name {
		'Int8Array' {
			typed_array_prototype_reference_literal('Int8Array.prototype',
				'object:Int8Array.prototype')
		}
		'Uint8Array' {
			typed_array_prototype_reference_literal('Uint8Array.prototype',
				'object:Uint8Array.prototype')
		}
		'Int16Array' {
			typed_array_prototype_reference_literal('Int16Array.prototype',
				'object:Int16Array.prototype')
		}
		'Uint16Array' {
			typed_array_prototype_reference_literal('Uint16Array.prototype',
				'object:Uint16Array.prototype')
		}
		'Int32Array' {
			typed_array_prototype_reference_literal('Int32Array.prototype',
				'object:Int32Array.prototype')
		}
		'Uint32Array' {
			typed_array_prototype_reference_literal('Uint32Array.prototype',
				'object:Uint32Array.prototype')
		}
		'Uint8ClampedArray' {
			typed_array_prototype_reference_literal('Uint8ClampedArray.prototype',
				'object:Uint8ClampedArray.prototype')
		}
		'BigInt64Array' {
			typed_array_prototype_reference_literal('BigInt64Array.prototype',
				'object:BigInt64Array.prototype')
		}
		'BigUint64Array' {
			typed_array_prototype_reference_literal('BigUint64Array.prototype',
				'object:BigUint64Array.prototype')
		}
		'Float16Array' {
			typed_array_prototype_reference_literal('Float16Array.prototype',
				'object:Float16Array.prototype')
		}
		'Float32Array' {
			typed_array_prototype_reference_literal('Float32Array.prototype',
				'object:Float32Array.prototype')
		}
		'Float64Array' {
			typed_array_prototype_reference_literal('Float64Array.prototype',
				'object:Float64Array.prototype')
		}
		else {
			builtin_object_with_identity({}, {}, '${name}.prototype', '${name}.prototype')
		}
	}
}

fn typed_array_prototype_reference_literal(text string, id string) Value {
	return Value{
		kind:   .object
		text:   text
		hidden: {
			object_identity_key: Value{
				kind: .str
				text: id
			}
		}
	}
}
