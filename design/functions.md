# Functions

[Design guide](README.md)

## Signatures and calls

`fn` declares a named function. In a [trait](traits.md#explicit-conformance), `fn` can specify a required signature without a body. A function definition supplies the implementation.

Named functions declare parameter and result types. An omitted result means `Unit`. It does not request inference. `-> !` means `-> Unit!`.

```solas
fn double(number: Int) -> Int = number * 2

fn greet(name: String) {
    println("Hello, {name}!")
}

fn multiplier(factor: Int) -> (Int) -> Int {
    { x => x * factor }
}

fn applyTwice<T>(value: T, f: (T) -> T) -> T {
    f(f(value))
}
```

Ordinary calls take positional arguments. A trailing lambda supplies the last parameter. Calls need parentheses, a trailing lambda, or both.

```solas
add(1, 2)
add(a: 1, b: 2)         // Error: labels are for constructors
applyTwice(5) { _ * 2 }
```

## Native functions and operators

Solas programs can call native functions by name, pass them as values and use [dot syntax](#dot-calls-and-references). The same rules apply to functions written in Solas.

The standard library provides `add` for `Int`, `Float` and `String` pairs. These expressions call the same integer function:

```solas
1 + 2
add(1, 2)
1.add(2)
```

`+` selects the `add` function through the operands' [explicit `Add` implementation](traits.md#explicit-conformance). Defining a function named `add` alone permits ordinary and dot calls but does not enable `+`.

[`and` and `or`](control-flow.md#boolean-short-circuiting) are control-flow operators. They can skip the right operand.

## Lambdas

A lambda is an anonymous function expression. Named functions and lambdas share the same execution rules. With matching signatures, they are interchangeable as function values.

```solas
let fromName: (Int, Int) -> Int = add
let fromLambda: (Int, Int) -> Int = { (x: Int, y: Int) -> Int => x + y }
```

`->` introduces a result type. `=>` starts a lambda body. The compiler can infer lambda result types and use context to infer parameter types.

```solas
let answer = { => 42 }
let double = { x: Int => x * 2 }
let sum = { (a: Int, b: Int) -> Int =>
    let result = a + b
    result
}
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
let result = 5.add(10)  // add(5, 10)
let f: (Int, Int) -> Int = add
let addFive = 5.add     // (Int) -> Int
let value = addFive(10)

let getMax = numbers.max    // Bound reference
let maximum = numbers.max() // Invocation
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

let a = User.anonymous()
let b = anonymous(User)
```

## Open questions

See [functions](open-questions.md#functions) for open questions about placeholders, bound references and overloads.

**Deferred:** Named arguments for ordinary functions.
