# Values and types

[Design guide](README.md)

## Identifiers

Identifiers use ASCII letters, digits and underscores. The first character must be a letter. Names are case-sensitive. Leading underscores are reserved for language features such as [lambda placeholders](functions.md#lambdas).

| Names | Required first letter | Style convention |
|---|---|---|
| Local bindings, parameters, functions and fields | Lowercase | `snake_case` |
| Types, traits, variants and type parameters | Uppercase | `PascalCase` |

Only the initial capitalization is mandatory. For example, `user_id` and `userId` are both valid binding names.

```solas
let UserId = 42;   // Error: a binding must start with a lowercase letter
let _count = 1;    // Error: leading underscores are reserved
let café = 2;      // Error: identifiers must use ASCII
```

## Bindings and literals

`let` prevents reassignment. `var` permits it. Both require an initializer and a [terminating semicolon](control-flow.md#expressions-and-blocks). The compiler uses the initializer and its expected type to infer missing types. Reassignment cannot change a binding's type.

```solas
let limit = 10;          // Inferred Int
var count: Int = 0;
var pending: Bool;       // Error: missing initializer
count = true;            // Error: expected Int, found Bool
```

### Scope and shadowing

A local name becomes visible after its initializer, through the end of its block. Each declaration creates a fresh binding. It can hide an earlier binding in the same scope or an enclosing scope, even if the type or mutability changes.

```solas
let x: Int = 10;
let result: Int = {
    var x: Int = x + 1;  // Reads the outer x
    x += 1;              // Updates only the inner x
    x
};
// result is 12. The outer x is still 10.
let x: Bool = x > 5;     // Reads 10 and binds true
```

Initializers can only read names already in scope. Local bindings do not support forward references.

```solas
let a = a;  // Error: no earlier binding for a
let b = c;  // Error: c is not yet visible
let c: Int = 1;
```

### Assignment

Assignment updates the nearest visible binding. That binding must be mutable. Both `=` and compound assignments produce `Unit`, not the assigned value.

For local bindings, `x += y` means `x = x + y`. The same rule applies to `-=`, `*=`, `/=` and `%=`. Use the ordinary operator's type rules and check that its result fits the target.

```solas
var ready: Bool = false;
let updated: Unit = (ready = true);
if (ready = true) then {}  // Error: expected Bool, found Unit
```

### Unit

`Unit` has exactly one value, written `()`. A [block](control-flow.md#expressions-and-blocks) without a final expression also produces this value. `Never` describes an expression that cannot produce a value.

### Collections and strings

```solas
let name = "Ana";
var count = 0;
count += 1;

let numbers = [1, 2, 3];
let ids: List<Int> = [];
let scores = { "Ana": 8, "Sam": 5 };

let empty = [];  // Error: unknown element type
let invalid = { name: 8 };  // Error: bare identifiers are not map keys
```

Use quoted strings for string keys. Map literals reject computed keys such as `user.id`. All values need a common type. Use a named tuple for fields of different types.

**Deferred to [M12](../plan/M12.md):** Empty map syntax. `{}` is an empty block.

Strings use `{expression}` for interpolation. Double the braces to print literal braces.

```solas
println("Hello, {name}!");
println("{{hello}}");  // Prints {hello}
```

## Numeric types

`Int` is a signed 64-bit integer. Its range is `-9223372036854775808` through `9223372036854775807`, inclusive.

`Float` uses IEEE 754 double precision (binary64). Both numeric types have the same width on every platform.

## String concatenation

`String` holds immutable, valid UTF-8 text. Solas preserves the original sequence of Unicode code points.

`String + String` joins the left string and the right string in that order. Both operands must be strings.

```solas
"Hello, " + "Ana"  // "Hello, Ana"
"Age: " + 42       // Error: expected String, found Int
```

## Equality and inequality

```solas
a != b    // Equivalent to not (a == b)
```

Primitive equality is a [primitive operation](functions.md#builtin-functions-and-operators). It does not depend on a library function. For user-defined types, the [`Equal` trait](traits.md#explicit-conformance) requires one function:

```solas
trait Equal {
    fn equal(left: Self, right: Self) -> Bool
}
```

Implementing `Equal` enables both operators. `!=` evaluates each operand once, performs one equality comparison and negates its result. For a user-defined type this calls `equal` once. There is no separate `not_equal` requirement or way to override `!=` independently.

`Int`, `Float`, `Bool` and `String` support equality between values of the same type. Floating-point equality follows IEEE 754: NaN compares unequal to every value, including itself, and the two signed zeros compare equal.

```solas
true != false               // true
1 == 1.0                    // Error: cannot compare Int and Float
0.0 == -0.0                 // true
(0.0 / 0.0) == (0.0 / 0.0)  // false
(0.0 / 0.0) != (0.0 / 0.0)  // true
```

### String equality

Equality compares code points exactly. For example, a single `é` (U+00E9) differs from `e` followed by a combining acute accent (U+0065 U+0301). Normalization is a separate library operation.

**Deferred for review in [M11](../plan/M11.md):** String ordering with `<`, `<=`, `>` and `>=`.

```solas
"abc" == "abc"  // true
"abc" != "xyz"  // true
```

## Numeric conversions

Numeric conversions are explicit. An expected `Float` does not change an integer literal into a floating-point literal.

```solas
1 + 2.5                 // Error: cannot add Int and Float
1.0 + 2.5               // Float: 3.5
let amount: Float = 1;  // Error: expected Float, found Int
```

## Integer overflow

If an arithmetic result falls outside the range of `Int`, evaluation stops with a runtime panic. The result never wraps around. This rule also applies to negation and integer division.

## Division

`Int / Int` produces an `Int` and truncates toward zero. `Float / Float` produces a `Float`. Both operands must have the same type.

Integer division by zero causes a runtime panic. It stops the program and does not produce a fallible value. An `else` fallback cannot catch a panic.

Floating-point division by zero follows IEEE 754. A finite, nonzero numerator produces infinity, negative when the operand signs differ. Zero divided by zero produces NaN (not a number).

```solas
5 / 2       // 2
-5 / 2      // -2
5.0 / 2.0   // 2.5
5 / 2.0     // Error: cannot divide Int by Float
5 / 0       // Runtime panic: integer division by zero
1.0 / 0.0   // Positive infinity
-1.0 / 0.0  // Negative infinity
1.0 / -0.0  // Negative infinity
0.0 / 0.0   // NaN
```

## Integer remainder

`%` takes two `Int` operands and returns an `Int`. A nonzero remainder has the sign of the dividend. A zero divisor causes a runtime panic.

Whenever integer division succeeds, `a == (a / b) * b + (a % b)`.

```solas
7 % 3       // 1
-7 % 3      // -1
7 % -3      // 1
-7 % -3     // -1
7 % 0       // Runtime panic: remainder by zero
7.0 % 3.0   // Error: expected Int operands
```

## Nominal types and aliases

`type` creates a new type with its own identity. `type alias` gives an existing type another name.

```solas
type UserId = Int
type ProductId = Int
type alias Age = Int

let age: Age = 30;
let id = UserId(42);
let number: Int = id.0;
let product: ProductId = id;  // Error: different types
```

`Int`, `(Int)` and `((Int))` mean the same thing on the right of a declaration. Parentheses group types. They do not create anonymous one-element tuples.

The wrapper supplies `.0`. An alias adds no wrapper. A new type does not automatically inherit all operations of its underlying type.

## Tuples and constructors

```solas
let pair = (10, 20);
let profile = (name: "Ana", age: 30);

type Point = (Int, Int)
type Origin = Point
type User = (name: String, age: Int, active: Bool = true)

let point = Point(10, 20);
let origin = Origin(point);
let x = origin.0.0;
```

Use `type` for records. Solas has no separate `struct` declaration. Use either named or positional members throughout a declaration.

Named constructors require labels in any order. `name:` means `name: name`. Only constructors support named arguments.

```solas
let name = "Ana";
let age = 30;
let user = User(age:, name:);
let full = User(name: "Ana", age: 30, active: true);

User("Ana", 30)                  // Error: missing labels
user.0                           // Error: use user.name
type Invalid = (name: String, Int) // Error: mixed member styles
```

An anonymous named tuple gets its type from its fields. A matching shape alone does not give it the identity of `User`.

## Type values

A bare type name denotes a type value. It is not a constructor function.

```solas
let t: Type<User> = User;
let make_user = { name: String, age: Int => User(name:, age:) };
```

Type values do not require a public reflection API. See [type receivers](functions.md#type-receivers).

## Variants

A sum type represents one of several variants. Qualify the variant when constructing a value. A match can infer the variant from the input type.

```solas
type Shape =
    | Circle(radius: Float)
    | Rectangle(width: Float, height: Float)
    | Origin

let shape = Shape.Circle(radius: 2.0);
let origin_shape = Shape.Origin;
```

## Open questions

See [values and types](open-questions.md#values-and-types) for open questions about mutation, constructors, tuples and collections.
