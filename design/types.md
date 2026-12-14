# Values and types

[Design guide](README.md)

## Bindings and literals

`let` prevents reassignment. `var` permits it. The compiler uses both the expression and its expected type to infer missing types.

```solas
let name = "Ana"
var count = 0
count += 1

let numbers = [1, 2, 3]
let ids: List<Int> = []
let ages: Map<String, Int> = {}
let scores = { "Ana": 8, "Sam": 5 }

let empty = []             // Error: unknown element type
let invalid = { name: 8 }  // Error: bare identifiers are not map keys
```

Use quoted strings for string keys. Map literals reject computed keys such as `user.id`. All values need a common type. Use a named tuple for fields of different types.

Strings use `{expression}` for interpolation. Double the braces to print literal braces.

```solas
println("Hello, {name}!")
println("{{hello}}")  // Prints {hello}
```

## Nominal types and aliases

`type` creates a new type with its own identity. `type alias` gives an existing type another name.

```solas
type UserId = Int
type ProductId = Int
type alias Age = Int

let age: Age = 30
let id = UserId(42)
let number: Int = id.0
let product: ProductId = id  // Error: different types
```

`Int`, `(Int)` and `((Int))` mean the same thing on the right of a declaration. Parentheses group types. They do not create anonymous one-element tuples.

The wrapper supplies `.0`. An alias adds no wrapper. A new type does not automatically inherit all operations of its underlying type.

## Tuples and constructors

```solas
let pair = (10, 20)
let profile = (name: "Ana", age: 30)

type Point = (Int, Int)
type Origin = Point
type User = (name: String, age: Int, active: Bool = true)

let point = Point(10, 20)
let origin = Origin(point)
let x = origin.0.0
```

Use `type` for records. Solas has no separate `struct` declaration. Use either named or positional members throughout a declaration.

Named constructors require labels in any order. `name:` means `name: name`. Only constructors support named arguments.

```solas
let name = "Ana"
let age = 30
let user = User(age:, name:)
let full = User(name: "Ana", age: 30, active: true)

User("Ana", 30)                  // Error: missing labels
user.0                           // Error: use user.name
type Invalid = (name: String, Int) // Error: mixed member styles
```

An anonymous named tuple gets its type from its fields. A matching shape alone does not give it the identity of `User`.

## Type values

A bare type name denotes a type value. It is not a constructor function.

```solas
let t: Type<User> = User
let makeUser = { name: String, age: Int => User(name:, age:) }
```

Type values do not require a public reflection API. See [type receivers](functions.md#type-receivers).

## Variants

A sum type represents one of several variants. Qualify the variant when constructing a value. A match can infer the variant from the input type.

```solas
type Shape =
    | Circle(radius: Float)
    | Rectangle(width: Float, height: Float)
    | Origin

let shape = Shape.Circle(radius: 2.0)
let originShape = Shape.Origin
```

## Open questions

See [values and types](open-questions.md#values-and-types) for open questions about mutation, constructors, tuples and collections.
