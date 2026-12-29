// What to write instead of something the compiler refuses, by the reason it gives. The first line that fits counts. CANNOT.md says more.
const ADVICE: [RegExp, string][] = [
  [/^the compiler does not trust its own reading/, "this is a mistake in the compiler, not in your code. Keep this file and the message for whoever works on the compiler; the same thing written another way may well print"],
  [/^waiting while a lock is held/, "wait outside of the block given to `with_mutex`"],
  [/^a lock around a function that is not written in place/, "write the block in place: `with_mutex(at, { m => .. })`"],
  [/with a closure that can fail$/, "write the loop yourself: a block given to this library function cannot fail"],
  [/ of a type that writes its own /, "write the loop out, and compare or show the values there"],
  [/^a map or set whose key says itself what is equal/, "derive `Eq` and `Hash` for the key, and make the key what counts, such as `word.lower()`"],
  [/^a list of `\(\)`/, "count them: a number says as much as a list of `()`"],
  [/^the answer of .* also stands in a list$|, with an `Option` of a type that also stands in a list$/, "write in Blood what you need of this library function"],
  [/also stands in a list/, "such an `Option` is a table here, and nobody outside knows that: hand over a struct or an enum of your own that holds it"],
  [/^the outcome of a call$/, "say what the outcome is to be: `let n: Option<u32> = try f()`"],
  [/can hold a float that is no number/, "compare the number that counts, or write the `if`"],
  [/values that can be nil$|value that can be nil$/, "put the value in a struct"],
  [/^a part of a list lent to be changed/, "lend the whole list and the two places"],
  [/^a part of an engine value/, "take it out, change it and put it back: `let y = v.y; lower(mut y); v.y = y`. In a loop, name the whole item: `for v in mut all { v.y = 0.0 }`"],
  [/^an enum taken apart to be changed/, "give the item a new value: `for x in mut all { x = .. }`"],
  [/^a whole number past 2\^53|past 2\^53$/, "Luau's numbers are exact up to 9007199254740992: use u32, two u32 or f64, and an `Option` where a highest number means nothing. The bits of an f32 do print"],
  [/^bit operations on i/, "use u32 for sets of bits"],
  [/^the standard function /, "this function of the library has no Luau yet: write in Blood what you need of it, or ask for it through a service of your own and name the Luau with `--host SERVICE.op=symbol`"],
  [/^nobody answers |^the service |^the layer /, "say who answers it: `provide { .. } { .. }` around the call, a `default` layer, or the Luau with `--host SERVICE.op=symbol`"],
  [/^a guard that needs statements/, "work it out before the `match`"],
  [/^a failure with a field called `tag`/, "name the field something else"],
  [/a layer that can fail to be made/, "make the value first and hand it to the layer"],
  [/a layer with `errdefer`/, "use `defer`"],
  [/^(\S+) is given again|keeps something and is given in a task/, "give the layer once, outside, before the tasks start"],
  [/tasks of the program's own/, "use the library's own `Tasks`"],
  [/^a `fork` outside of a scope/, "put it in a `scope`"],
  [/^an operation of the compiler that has no Luau yet|: no function$/, "this part of the library works on raw memory: write in Blood what you need of it"],
]

const CONTAINERS = /^std\.(BinaryHeap|OrderedMap|BTree|Bit(Set|Matrix)|IdSet|Worklist|Flags)/

/** `library`: the name of the library function it is in, when it is not in the program's own code. */
export const instead = (why: string, library = "") => {
  if (CONTAINERS.test(library)) return "of the library's containers `Vec`, `VecDeque`, `Map` and `Set` print: use those (maps and sets keep the order things went in), `sort_by`, and a u32 for flags"
  const found = ADVICE.find(([says]) => says.test(why))?.[1]
  if (library && (!found || /past 2\^53/.test(why))) return "this function of the library has no Luau yet: write in Blood what you need of it"
  return found ?? "look it up in compiler/CANNOT.md"
}
