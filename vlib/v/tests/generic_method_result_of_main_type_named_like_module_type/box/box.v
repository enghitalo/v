module box

// Loop has the name of a type of the program that imports this module.
pub struct Loop {
pub:
	n int
}

pub struct Prop[T] {
	read fn () T = unsafe { nil }
}

pub fn bound[T](read fn () T) Prop[T] {
	return Prop[T]{
		read: read
	}
}

pub fn (p &Prop[T]) get() T {
	return p.read()
}

pub fn (p &Prop[T]) local() T {
	x := p.read()
	return x
}

pub fn (p &Prop[T]) option() ?T {
	return p.read()
}

pub fn (p &Prop[T]) list() []T {
	mut items := []T{}
	items << p.read()
	return items
}

// own uses the type of this module next to the type of the program.
pub fn (p &Prop[T]) own() (T, []Loop) {
	loops := [Loop{1}, Loop{2}]
	return p.read(), loops
}

pub fn loops() []Loop {
	return [Loop{5}, Loop{6}]
}
