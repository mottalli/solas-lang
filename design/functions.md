# Functions

[Design guide](README.md)

## Signatures and calls

`fn` declares a named function. In a [trait](traits.md#explicit-conformance), `fn` can specify a required signature without a body. A function definition supplies a Solas body or binds a [builtin implementation](#builtin-functions-and-operators).

Named functions declare parameter and result types. An omitted result means `Unit`. It does not request inference. `-> !` means `-> Unit!`.

```solas
fn double(number: Int) -> Int = number * 2

fn greet(name: String) {
    println("Hello, {name}!");
}

fn multiplier(factor: Int) -> (Int) -> Int {
    { x => x * factor }
}

fn apply_twice<T>(value: T, f: (T) -> T) -> T {
    f(f(value))
}
```

Ordinary calls take positional arguments. A trailing lambda supplies the last parameter. Calls need parentheses, a trailing lambda, or both.

```solas
add(1, 2)
add(a: 1, b: 2)         // Error: labels are for constructors
apply_twice(5) { _ * 2 }
```

## Builtin functions and operators

```solas
fn add(left: Int, right: Int) -> Int = left + right
```

Integer `+` works without the standard library. The library defines `add` in terms of `+`, so the function above does not call itself.

```solas
1 + 2       // Primitive integer addition
add(1, 2)   // Standard library function
1.add(2)    // The same library function, using dot syntax
```

**Primitive operations** are part of the language. The type checker selects them from operator syntax and primitive operand types. The interpreter implements them directly. They have no Solas function names or signatures and cannot be passed as values. Arithmetic, numeric ordering, string concatenation, negation and primitive equality work this way. [`and` and `or`](control-flow.md#boolean-short-circuiting) are language constructs that control evaluation.

**Ordinary functions** have Solas bodies. The same rules apply to library and application code. The standard library provides `add` for `Int`, `Float` and `String` pairs and `equal` for primitives with [equality](types.md#equality-and-inequality). These functions use the corresponding operators.

**Builtin functions** have a Solas declaration that explicitly binds an interpreter implementation instead of supplying a Solas body. The declaration determines the public name, signature and visibility. Registering an implementation with the interpreter alone exposes no Solas name. For example, a library can expose a square-root implementation as `sqrt` even if its internal name differs. The compiler checks that the implementation exists and its signature matches the declaration.

Callers can use either kind of function by name, through [dot syntax](#dot-calls-and-references) or as a first-class value. Builtin binding syntax and who may declare bindings are [open questions (F6)](open-questions.md#functions).

### Operators and traits

For a user-defined type, `+` selects `add` through [explicit `Add` conformance](traits.md#explicit-conformance). Defining `add` alone enables named and dot calls, not `+`. Likewise, `Equal` supplies `equal` for user-defined equality. Standard library wrappers can satisfy primitive trait requirements without changing how concrete primitive operators resolve.

### Negation and Boolean functions

Unary `-` accepts numbers and `not` accepts only `Bool`. The standard library builds the `negate` overloads and the eager Boolean functions on these language constructs:

```solas
fn negate(value: Int) -> Int = -value
fn negate(value: Float) -> Float = -value
fn negate(value: Bool) -> Bool = not value
fn both(a: Bool, b: Bool) -> Bool = a and b
fn either(a: Bool, b: Bool) -> Bool = a or b

-true       // Error: unary - requires a number
not 42      // Error: not requires Bool
```

`not`, `and` and `or` are operator keywords. Use `negate`, `both` and `either` as ordinary functions, including when passing them as values. `both` returns `true` when both arguments are true. `either` returns `true` when at least one is true, including when both are true.

```solas
let invert_flag: (Bool) -> Bool = negate;
let require_both: (Bool, Bool) -> Bool = both;
let accept_either: (Bool, Bool) -> Bool = either;
```

`both` and `either` evaluate both arguments before the call. Use [`and` and `or`](control-flow.md#boolean-short-circuiting) when the right operand should be skipped if the left determines the result.

## Lambdas

A lambda is an anonymous function expression. Named functions and lambdas share the same execution rules. With matching signatures, they are interchangeable as function values.

```solas
let from_name: (Int, Int) -> Int = add;
let from_lambda: (Int, Int) -> Int = { (x: Int, y: Int) -> Int => x + y };
```

`->` introduces a result type. `=>` starts a lambda body. The compiler can infer lambda result types and use context to infer parameter types.

```solas
let answer = { => 42 };
let double = { x: Int => x * 2 };
let sum = { (a: Int, b: Int) -> Int =>
    let result = a + b;
    result
};
```

`_` and `_1` can each denote a single parameter. Repeated occurrences refer to the same argument. Use numbered placeholders for multiple arguments. Do not mix the two styles.

```solas
numbers.map { _ * _ }
numbers.map { _1 * 2 }
numbers.fold(0) { _1 + _2 }
users.map { user => user.orders.filter { _.price > user.budget } }
```

Placeholders refer to the innermost shorthand lambda. Name an outer parameter to use it inside another lambda.

## Dot calls and references

Uniform function call syntax (UFCS) lets the receiver supply the first argument. `a.f(b)` means `f(a, b)`.

```solas
let result = 5.add(10);  // add(5, 10)
let f: (Int, Int) -> Int = add;
let add_five = 5.add;  // (Int) -> Int
let value = add_five(10);

let get_max = numbers.max;  // Bound reference
let maximum = numbers.max();  // Invocation
```

A bound reference captures the receiver once. A bare reference never calls the function.

Overloads can differ by argument types or count. The return type alone cannot distinguish overloads. An expected function type can resolve an overloaded reference.

Ambiguous calls fail at compile time. Qualify the function with its module to select an import.

## Type receivers

`type T` in a parameter list abbreviates `_: Type<T>`. It can appear in any position. A type receiver uses the same dot syntax as any other receiver.

```solas
type User = (name: String, age: Int)

fn anonymous(type User) -> User {
    User(name: "Anonymous", age: 0)
}

let a = User.anonymous();
let b = anonymous(User);
```

## Open questions

See [functions](open-questions.md#functions) for open questions about placeholders, bound references, overloads and builtin bindings.

**Deferred:** Named arguments for ordinary functions.
