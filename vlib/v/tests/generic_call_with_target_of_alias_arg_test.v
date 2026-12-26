// In an instance that is made for an alias, a value of the type behind the alias still asks
// for the instance of that type.
type Id = int
type Name = string

struct Signal[T] {
	val T
}

fn signal[T](val T) &Signal[T] {
	return &Signal[T]{
		val: val
	}
}

fn (s &Signal[T]) get() T {
	return s.val
}

fn kind[T](_ T) string {
	return T.name
}

fn kinds[A, B](_ A, _ B) string {
	return '${A.name} ${B.name}'
}

fn kind_of_items[T](_ []T) string {
	return T.name
}

fn pair[T](item T) string {
	a := signal(item)
	mut b := &Signal[int](unsafe { nil })
	b = signal(1)
	return '${a.get()} ${b.get()}'
}

fn many[T](_ ...T) string {
	return T.name
}

fn calls[T](item T) []string {
	return [
		kind(item),
		kind(1),
		kind(-(1 + 2)),
		kind(int(3)),
		kind(T(item)),
		kind[int](1),
		kind[T](item),
		kind('a'),
		kinds(item, 1),
		kinds(1, item),
		kind_of_items([item]),
		kind_of_items([1]),
		many(1, 2),
		many(item, item),
	]
}

fn calls_in_closure[T](item T) []string {
	f := fn [item] () []string {
		return [kind(item), kind(1), kind(T(item))]
	}
	return f()
}

fn test_the_type_behind_an_alias_is_another_type_argument() {
	assert pair(Id(7)) == 'Id#7 1'
	assert pair(7) == '7 1'
	assert pair(Name('a')) == 'a 1'
	assert calls(Id(7)) == ['Id', 'int', 'int', 'int', 'Id', 'int', 'Id', 'string', 'Id int', 'int Id',
		'Id', 'int', 'int', 'Id']
	assert calls(Name('a')) == ['Name', 'int', 'int', 'int', 'Name', 'int', 'Name', 'string', 'Name int',
		'int Name', 'Name', 'int', 'int', 'Name']
	assert calls(7) == ['int', 'int', 'int', 'int', 'int', 'int', 'int', 'string', 'int int', 'int int',
		'int', 'int', 'int', 'int']
	assert calls_in_closure(Id(7)) == ['Id', 'int', 'Id']
}

fn (i Id) str() string {
	return 'Id#${int(i)}'
}

fn (i Id) name() string {
	return 'n${int(i)}'
}

type Meters = f64

fn (a Meters) + (b Meters) Meters {
	return Meters(f64(a) + f64(b) + 100)
}

struct Node[T] {
	val  T
	next &Node[T] = unsafe { nil }
}

struct Box[T] {
	v T
}

fn show[T](x T) string {
	return '${x}'
}

fn show_first[T](items []T) string {
	return show(items.first())
}

fn name_of[T](x T) string {
	return x.name()
}

fn name_of_first[T](items []T) string {
	return name_of(items.first())
}

fn add[T](a T, b T) T {
	return a + b
}

fn add_ends[T](items []T) T {
	return add(items.first(), items.last())
}

fn count[T](n &Node[T]) int {
	if n == unsafe { nil } { return 0 }
	return 1 + count(n.next)
}

fn wrap[T](v T) Box[T] {
	return Box[T]{
		v: v
	}
}

fn rewrap[T](b Box[T]) Box[T] {
	return wrap(b.v)
}

fn test_values_of_the_alias_keep_it() {
	assert show_first([Id(7)]) == 'Id#7'
	assert name_of_first([Id(3)]) == 'n3'
	assert f64(add_ends([Meters(1), Meters(2)])) == 103.0
	assert count(&Node[Id]{ val: 1 }) == 1
	assert int(rewrap(Box[Id]{ v: 7 }).v) == 7
}
