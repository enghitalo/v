// A method that copies a pointer out of a field into a local name does not keep the address
// of its receiver. The local that it is called on can stay on the stack.
module main

@[heap]
struct Worker {
mut:
	n    int
	next &Worker = unsafe { nil }
}

struct Ctx {
	w   &Worker
	pad [64]u8
}

fn (c &Ctx) add() {
	mut w := unsafe { c.w }
	w.n++
}

fn (c &Ctx) read() int {
	w := c.w
	return w.n
}

fn (c &Ctx) read_next() int {
	w := c.w
	next := w.next
	return next.n
}

struct Link {
mut:
	itself &Link = unsafe { nil }
	pad    [16]int
	value  int
}

fn (l &Link) returned() &Link {
	p := l.itself
	return p
}

fn (l &Link) appended(mut out []&Link) {
	p := l.itself
	out << p
}

fn (l &Link) appended_copy(mut out []&Link) {
	p := l.itself
	q := p
	out << q
}

fn (l &Link) captured() fn () int {
	p := l.itself
	return fn [p] () int {
		return p.value
	}
}

fn (l Link) by_value() &Link {
	return l.itself
}

@[noinline]
fn (l &Link) returned_by_a_copy() &Link {
	p := l.itself
	return p.by_value()
}

@[noinline]
fn (mut l Link) point_to_itself() {
	l.itself = unsafe { l }
}

@[noinline]
fn new_link_from_a_copy(value int) &Link {
	mut link := Link{
		value: value
	}
	link.point_to_itself()
	return link.returned_by_a_copy()
}

@[noinline]
fn new_link(value int, mut out []&Link) &Link {
	mut link := Link{
		value: value
	}
	link.itself = unsafe { &link }
	link.appended(mut out)
	link.appended_copy(mut out)
	return link.returned()
}

@[noinline]
fn new_reader(value int) fn () int {
	mut link := Link{
		value: value
	}
	link.itself = unsafe { &link }
	return link.captured()
}

struct Ref {
	to &Link = unsafe { nil }
}

struct Outer {
mut:
	link Link
	ref  Ref
}

struct Kept {
mut:
	refs []Ref
}

@[noinline]
fn (mut k Kept) keep(ref Ref) {
	k.refs << ref
}

// The copy of `o.ref` takes the pointer along, before the load and after it.
@[noinline]
fn (o &Outer) keeps_a_copy_before(mut k Kept) int {
	k.keep(o.ref)
	p := o.ref.to
	return p.value
}

@[noinline]
fn (o &Outer) keeps_a_copy_after(mut k Kept) int {
	p := o.ref.to
	k.keep(o.ref)
	return p.value
}

@[noinline]
fn (l &Link) keeps_a_copy_of_itself(mut k Kept) {
	k.keep(Ref{ to: l.itself })
}

@[noinline]
fn (o &Outer) gives_it_to_a_call(mut k Kept) int {
	p := o.ref.to
	p.keeps_a_copy_of_itself(mut k)
	return p.value
}

@[noinline]
fn (mut o Outer) init() {
	o.link.itself = unsafe { &o.link }
	o.ref = Ref{
		to: unsafe { &o.link }
	}
}

@[noinline]
fn keep_refs(value int, mut k Kept) int {
	mut a := Outer{
		link: Link{
			value: value
		}
	}
	a.init()
	mut b := Outer{
		link: Link{
			value: value
		}
	}
	b.init()
	mut c := Outer{
		link: Link{
			value: value
		}
	}
	c.init()
	return a.keeps_a_copy_before(mut k) + b.keeps_a_copy_after(mut k) + c.gives_it_to_a_call(mut k)
}

@[noinline]
fn overwrite_stack(n int) int {
	mut data := [512]int{}
	for i in 0 .. data.len {
		data[i] = n + i
	}
	return data[n]
}

@[noinline]
fn use_ctx(w &Worker) int {
	c := Ctx{
		w: w
	}
	c.add()
	return c.read() + c.read_next()
}

const rounds = 1_000

fn test_a_pointer_loaded_from_the_receiver_does_not_move_it_to_the_heap() {
	next := &Worker{
		n: 1
	}
	w := &Worker{
		next: next
	}
	mut sum := 0
	before := gc_heap_usage().total_bytes
	for _ in 0 .. rounds {
		sum += use_ctx(w)
	}
	allocated := gc_heap_usage().total_bytes - before
	assert w.n == rounds
	assert sum == rounds * (rounds + 1) / 2 + rounds
	// One copy of a Ctx for each round would be 72 KB.
	assert allocated < 16 * 1024, 'allocated ${allocated} bytes'
}

fn test_a_loaded_pointer_that_is_kept_still_moves_the_local_to_the_heap() {
	mut kept := []&Link{}
	link := new_link(41, mut kept)
	reader := new_reader(42)
	copied := new_link_from_a_copy(43)
	assert overwrite_stack(7) == 14
	assert link.value == 41
	assert kept.len == 2
	for item in kept {
		assert item.value == 41
	}
	assert reader() == 42
	assert copied.value == 43
}

fn test_a_copy_that_takes_a_loaded_pointer_along_moves_the_local_to_the_heap() {
	mut k := Kept{}
	assert keep_refs(41, mut k) == 123
	assert overwrite_stack(7) == 14
	assert k.refs.len == 3
	for ref in k.refs {
		assert ref.to.value == 41
	}
}

union Raw {
mut:
	ptr  &Slots = unsafe { nil }
	bits u64
}

union GenericRaw[T] {
mut:
	ptr  &T = unsafe { nil }
	bits u64
}

struct Slot {
	Raw
}

struct Slots {
mut:
	itself  &Slots = unsafe { nil }
	slot    Slot
	generic GenericRaw[Slots]
	pad     [16]int
	value   int
}

@[noinline]
fn (mut s Slots) init() {
	s.itself = unsafe { s }
	s.slot.ptr = unsafe { s }
	s.generic.ptr = unsafe { s }
}

@[noinline]
fn (s &Slots) embedded_union_bits(mut out []u64) int {
	p := s.itself
	out << [unsafe { p.slot.bits }]
	return p.value
}

@[noinline]
fn (s &Slots) generic_union_bits(mut out []u64) int {
	p := s.itself
	bits := unsafe { p.generic.bits }
	out << bits
	return p.value
}

@[noinline]
fn addresses_as_numbers(value int, mut out []u64) int {
	mut a := Slots{
		value: value
	}
	a.init()
	mut b := Slots{
		value: value
	}
	b.init()
	return a.embedded_union_bits(mut out) + b.generic_union_bits(mut out)
}

fn test_an_address_read_from_a_union_moves_the_local_to_the_heap() {
	mut numbers := []u64{}
	assert addresses_as_numbers(41, mut numbers) == 82
	assert overwrite_stack(7) == 14
	assert numbers.len == 2
	for number in numbers {
		assert unsafe { &Slots(voidptr(number)) }.value == 41
	}
}
