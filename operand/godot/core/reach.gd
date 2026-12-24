## Which digit tuples can hit which clue, and which hands they make (docs/02-design.md §4).
## For every line length 2–4 and every tuple of distinct digits, the table holds each positive
## value up to Grid.MAX_TARGET that some operator sequence reaches, with a mask of the operator
## sets that reach it (bit 1 << s for each set s of + − × ÷, as bits 1, 2, 4, 8). Built once per
## session and cached (about 0.1 s on desktop for length 4).
## Pattern rules here mirror core/hands.gd (a test checks they agree on every tuple).
extends RefCounted

const MAX_TARGET := 999
const PRIMES := [2, 3, 5, 7]
const OP_BIT := {"+": 1, "-": 2, "*": 4, "/": 8}
const PURE_SETS := {"sum": 1, "difference": 2, "product": 4, "quotient": 8}

static var _tables := {}   # length → {target → [[digits], mask]}


static var _all := {}       # length → [[digits], 0xFFFF]


## Every tuple of k distinct digits, with a mask allowing any operators.
static func all_tuples(k: int) -> Array:
	if not _all.has(k):
		var ts := []
		_tuples(k, [], ts)
		_all[k] = ts.map(func(d): return [d, 0xFFFF])
	return _all[k]


static var _prefixes := {}  # length → {prefix code → true}


## Codes (digits read as a base-10 number) of every start of a k-digit tuple that makes a Pattern.
## `digits`: only hands made of these (the run's allowed digits).
static func hand_prefixes(k: int, digits := [1, 2, 3, 4, 5, 6, 7, 8, 9]) -> Dictionary:
	var key := k
	for d in digits:
		key |= 1 << (int(d) + 3)
	if not _prefixes.has(key):
		var set := {}
		for t in all_tuples(k):
			if patterns(t[0]).is_empty() or not t[0].all(func(x): return digits.has(x)):
				continue
			var code := 0
			for x in t[0]:
				code = code * 10 + x
				set[code] = true
		_prefixes[key] = set
	return _prefixes[key]


static func table(k: int) -> Dictionary:
	if not _tables.has(k):
		_tables[k] = _build(k)
	return _tables[k]


## Tuples of length k that can hit `target`: [[digits], mask].
static func candidates(k: int, target: int) -> Array:
	return table(k).get(target, [])


## The operator-set mask bits allowed when some operators are banned.
static func allowed_mask(banned: Array) -> int:
	var ban := 0
	for o in banned:
		ban |= OP_BIT.get(o, 0)
	var m := 0
	for s in range(1, 16):
		if s & ban == 0:
			m |= 1 << s
	return m


## True when the mask allows a pure Form (one operator type) under the allowed mask.
static func has_pure(mask: int, allowed: int) -> bool:
	for f in PURE_SETS:
		var bit: int = 1 << PURE_SETS[f]
		if mask & allowed & bit:
			return true
	return false


## Digit Patterns a tuple makes (ids from catalog/hands.mjs), Scatter excluded.
static func patterns(d: Array) -> Array:
	var out := []
	if d.size() < 3:
		return out
	if d.all(func(x): return x % 2 == 0) or d.all(func(x): return x % 2 == 1):
		out.append("parity")
	if d.max() - d.min() == d.size() - 1:
		out.append("sequence")
	if _step(d):
		out.append("progression")
	if d.all(func(x): return x in PRIMES):
		out.append("prime_set")
	var r := d.duplicate()
	r.reverse()
	if _ratio(d) or _ratio(r):
		out.append("geometric")
	return out


static func _step(d: Array) -> bool:
	var s: int = d[1] - d[0]
	if abs(s) < 2:
		return false
	for i in range(2, d.size()):
		if d[i] - d[i - 1] != s:
			return false
	return true


static func _ratio(d: Array) -> bool:
	if d[1] % d[0] != 0:
		return false
	var r: int = d[1] / d[0]
	if r < 2:
		return false
	for i in range(2, d.size()):
		if d[i] != d[i - 1] * r:
			return false
	return true


static func _build(k: int) -> Dictionary:
	var out := {}
	var tuples := []
	_tuples(k, [], tuples)
	var seqs: int = 1 << (2 * (k - 1))
	for d in tuples:
		var hits := {}
		for s in seqs:
			var v := _eval(d, s)
			if v > 0 and v <= MAX_TARGET:
				var set_bits := 0
				for i in k - 1:
					set_bits |= 1 << ((s >> (2 * i)) & 3)
				hits[v] = hits.get(v, 0) | (1 << set_bits)
		for v in hits:
			if not out.has(v):
				out[v] = []
			out[v].append([d, hits[v]])
	return out


static func _tuples(k: int, d: Array, out: Array) -> void:
	if d.size() == k:
		out.append(d.duplicate())
		return
	for x in range(1, 10):
		if not d.has(x):
			d.append(x)
			_tuples(k, d, out)
			d.pop_back()


## Operator i of sequence s is (s >> 2i) & 3: 0 +, 1 −, 2 ×, 3 ÷. Precedence, exact division.
## Returns -1 when invalid.
static func _eval(d: Array, s: int) -> int:
	var cur: int = d[0]
	var acc := 0
	var sign := 1
	for i in d.size() - 1:
		var x: int = d[i + 1]
		var o := (s >> (2 * i)) & 3
		if o == 2:
			cur *= x
		elif o == 3:
			if cur % x != 0:
				return -1
			cur /= x
		else:
			acc += sign * cur
			sign = 1 if o == 0 else -1
			cur = x
	return acc + sign * cur
