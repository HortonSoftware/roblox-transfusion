# What the compiler does not print, and what is different in Luau

Without `--allow-gaps`, one of these stops the printer with the file, the line and what to write instead, and nothing is written.
With it, the rest is printed, and such a function stops with `not printed from Blood: NAME (file:line): why` when it is called.

## Not printed. What to write instead

- A root that `needs` a service nobody provides and that has no default layer. Write a small function that says `provide { .. }` and print that one.
- Whole numbers past 9007199254740992 (2^53), as a literal, a constant (`1 << 62`, `std.u64.MAX`) or a result. Use u32, two u32, or f64.
  For "none" use an `Option`, or the highest u32. Count time in f64 seconds or u32 milliseconds, not in nanoseconds since 1970.
- `wrapping_add`, `wrapping_sub` and `wrapping_mul` on u64: they go round at 2^64. For the step left of the first field write `x.checked_sub(1)`,
  for a hash work in u32.
- `|`, `&`, `^`, `~` and shifts on i64, and `~` on u64. Use u32 for sets of bits.
- `to_bits` and `from_bits` of an f64. Those of an f32 work.
- A list of `()`. Count instead.
- An `Option` whose type also stands in a list, among the parameters or as the answer of a root, or inside of something that an operation of the engine
  (`--host`) takes or gives. It is a table here (see below), and nobody outside knows that. Hand over a struct or an enum of your own that holds it:
  that is let through as it is, so whoever opens it from Luau finds the table in its field.
- `(try f()).ok()` where `f` can fail in more than one way, as `std.num.parse_u32` can. Write `let n: Option<u32> = try std.num.parse_u32(word)`.
- A part of a list lent `mut` (`f(mut xs[1..3])`). Lend the whole list and the two places. All of it (`xs.slice_mut(0, xs.len())`) prints.
- A part of an engine value (`--native`) lent `mut`: `lower(mut v.y)`, `std.mem.swap(mut a.x, mut b.x)`, `for Vector3 { x, .. } in mut all { x += 1.0 }`.
  Take it out, change it, put it back: `let y = v.y; lower(mut y); v.y = y`. A plain `v.y = 1.0` or `v.y += 1.0` prints, and so does `lower(mut b.vel)`.
- An engine value you `fail` with, where a handler has to tell it from other failures: it has no name to ask for. Put it in a struct of your own:
  `fail Blocked { at: v }`. As the only failure it prints.
- A map or set whose key has an `Eq` you wrote yourself. Derive `Eq` and `Hash`, and make the key what counts (`word.lower()`).
- A guard on a match arm that itself needs statements (a block, a loop, a call that can fail). Work it out before the `match`.
- A struct you `fail` with that has a field called `tag`, where the same function can fail with another type too. Name the field something else.
- A layer that can fail to be made, and `errdefer` among a layer's `let`s. Make the value first and hand it to the layer; use `defer`.
- A layer that keeps something (`let` or `mut`) given in a task that waits, given again inside its own reach, or given again and again by a function that takes a block. Give such a layer once, outside, before the tasks start.
- Waiting inside `with_mutex`, and `with_mutex` given a named function. Write the block in place, and wait outside of it.
- A `Tasks` layer of your own, `par_map`, `run_workers`, `Shared.try_unwrap_mutex`, and a `fork` outside of a `scope`.
- A closure that can fail, handed to a library function that Luau has its own version of (`xs.retain({ x => .. fail .. })`). Write the loop.
- Code that writes code (a `quote` function). What it writes is printed; the function itself is not.
- Reading files, the network, arguments. Put it behind a service of your own, and name the Luau for each operation with `--host SERVICE.op=symbol`.
- SIMD and raw memory, and the library functions made of them: `std.enc.*`, `std.json`, `std.hash`, dates (`std.time.days_from_civil` and
  its kind), `parse_hex`, `camel_case`, `is_alphabetic`, `is_alphanumeric`, `from_utf8_lossy`, `push_f64_sci`, `fma`, `reverse_bits` of a u64, `copy_from_slice`, `std.sync.Atomic`. The everyday functions of lists, maps, sets,
  texts and numbers are printed, and so are `std.bytes.Bytes`, `Writer`, `Reader`, `std.text.Builder`, and a `Vec<u8>` with `push_u16_le`, `push_str`, `push_bytes`.
- An enum as the id of a `std.arena.Arena` (a list that only its own ids open). A struct with one number in it prints.
- `min`, `max` and `clamp` of a struct, tuple or enum that holds a float. Compare what counts, or write the `if`.
- `sort_unstable_by`: Blood does not say how equal items end up. Write `sort_by`.
- `Box.set` and `Box.take`. Put the value in a struct, and change that.
- A few small functions of the library that lead to raw memory: `text.find_from(word, at)` (cut the text first), `parse_u64_radix`, `fmt_f64_sci`,
  `std.text.byte(text, i)` (write `text.byte(i)`), `text.words_views()` (write `split_whitespace()`), and `map.ensure_default(key)`
  (write `map.update_or_insert(key, { => first }, { mut v => .. })`).
- An enum taken apart by a loop that changes its items (`for Only { n } in mut all` prints when `Only` is a struct). Give the item a new value.
- A very long function. Luau allows a function 200 names at a time and does not load the file otherwise: cut it in two. `--allow-gaps` does not help here.
- The other containers: `BinaryHeap`, `OrderedMap`, `BTreeMap`, `BTreeSet`, `BitSet`, `BitMatrix`, `IdSet`, `Worklist`, and parts of `Flags`.
  Use `Vec`, `VecDeque`, `Map` and `Set` (the last two keep the order things went in), `sort_by`, and a u32 for flags.

## Stops when it runs

- A negative number turned into a u64. Luau has no such number.
- An engine value (`--native`) that is the only failure of a service's operation or of a trait's method, in a `catch` that asks for another failure and
  has `_` for the rest. The printer refuses this only where a function fails with one. Fail with a struct of your own.
- `std.num.parse_u64` and `parse_i64` of a number past 2^53 that Blood would still read. For what a player types use `parse_u32`: too big is an
  ordinary error there, in both.
- A float past 2^53 turned into a u64 or an i64, infinity too. Blood holds it at the last number of the type. `to_u32` and `to_i32` do that here as well.
- `u64_le`, `i64_le` and their kind when the eight bytes hold more than 2^53, and any negative number read with `i64_le` or `i64_be`. Use 32 bits.
- What stops in Blood stops here with the same word: `trap: integer_overflow`, `trap: bounds_check`, `trap: requires_violation` ..
  `--fast` leaves out the checks of whole numbers and of places in a list. A program that would have stopped then goes on with a wrong value.

- A list or table of whole numbers past 2^53 that a function works out for a constant (64-bit masks): its whole file stops when it is loaded.

## Runs, and answers a little differently

- `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `exp`, `ln`, `pow` are Luau's own: the last digit differs now and then (sin 2 of 100, atan2 4 of 100, `cosh` 17 of 100). Never compare, hash or save such a number whole; round it first.
- Two tasks that are due at the very same instant: Blood draws who goes first from a seed, Luau goes in the order they started. Never let the answer hang on that.
- `std.tasks.scope_cancelled()` is always `false` in `blood test`; here it says what a native build says.

## Waiting tasks (`std.tasks`: sleep, fork, scope, all, race, with_timeout, flags, channels)

- Each task is a coroutine. Nothing is ever killed: a cancel makes the waiting call fail with `Cancelled`, and `defer` and `catch` run as in Blood.
- Called plainly, a root runs to its end at once, on a clock that jumps from one wake to the next. That is for tests.
- In a game: `local task = rt.start(root)` once, and `rt.step(now)` every frame, with `now` in nanoseconds. `task.done` says whether it ended.

## Slower than you may expect

- `xs[a..b]` and `text.slice` make a new list or text. In a loop over something long, carry the place along, not the rest.
- A list of bytes is a list of numbers. Packing with `Writer` or a `Vec<u8>` costs a table entry for each byte.

## Looks odd, and is right

- A list, struct or map lent `mut` is changed in place. A number, text, bool, enum or option lent `mut` comes back as an extra result, before the answer; a failure is always the last result.
- `b.vel.y = 1.0` becomes `b.vel = Vector3.new(b.vel.X, 1, b.vel.Z)` when `Vector3` is the engine's: nobody can change a part of an engine value.
- `V { x: a.x + b.x, y: a.y + b.y, z: a.z + b.z }` becomes `a + b` when `V` is a vector of the engine, and `-`, `*` and `==` go the same way. The
  engine rounds each part to an f32, as Blood does.
- `f32(..)` rounds to an f32. Nothing that goes straight into a vector of the engine has one: the engine rounds it there.
- An `Option` is the value or nil. An `Option` of something that can itself be nothing is a table `{ value = x }`.
- An `Option` whose type stands in a list, a map or a set somewhere in the program is a table everywhere, `{ tag = "Some", value = x }` or
  `{ tag = "None" }`, because a list in Luau ends at the first nil. Other types of `Option` stay as they are.
- `xs[i + 1] or rt.past()` is the check that the place exists. In a loop `for i in 0..xs.len()` over the same list it is not needed and not written.
- An extra local or `rt.copy` in the middle of a line stands where Blood reads or copies a value before a later part of the same line changes it.
- `error("not printed from Blood: ...")` in a file is a gap that `--allow-gaps` let through. Look it up above.

## When it says that the compiler does not trust its own reading

The printer holds each function against what the compiler says about it, both ways, and refuses the function when
the two do not agree. That is a mistake in this tool, not in your code: please keep the file and the message.
`--unchecked` prints it all the same; do not trust that function then.
