# Solas language design

## User

I want to design a new programming language and I want you to help me think of ideas in terms of syntax. I will tell you the things I want, and I want you to propose ideas to me about how the language should look like.

Here are the things I'd like about the programming language:
- Statically typed. Every expression has a type.
  - It should be able to deduce the type of every expression whenever possible. If not possible, it's an error
- Generics
- Curly brace syntax
- Good support for functional programming (lambdas, returning functions)
- Version 0.1 of the language can be interpreted instead of compiled
- Garbage collected, memory management is not manual
- No need for JVM or any other type of VM, other than the interpreter
- No exceptions, errors should be first-class. There should be a special syntax when a method can fail.

I want to design a language that is easy to write and does not require much boilerplate. Here are the things I like and don't like about many languages:
- Rust: I like the language, specially its type system, but I find it really hard to write (because of memory management) and slow to compile
- Go: Very easy syntax, but it has bad support for functional programming (very verbose lambdas) and error handling is horrible; most of the code seems to be error handling. I want an language where error handling is explicit but not tedious. For example I like that in rust you have the "?" operator for propagating errors
- Kotlin: My favourite language, but it runs on the JVM. I would like something like Kotlin but that does not require the JVM (I know Kotlin Native exists but it uses Gradle, which is a very complicated build system)
- Python / Ruby: I do prefer Ruby, but they're both loosely typed

What comes to your mind?

---

## Assistant

I really like this combination of requirements. I think there's a sweet spot between **Kotlin's expressiveness, Rust's type system, and Go's simplicity** that would make for a very pleasant programming language.

The key is to take inspiration from these languages without inheriting the complexity that comes with some of their design decisions.

I'll call the language **Solas** for now, based on your project directory.

## 1. First impressions

Before getting into individual design decisions, here's what I imagine a typical Solas program could look like:

```solas
struct User {
    name: String
    age: Int
    email: String
}

fn findAdults(users: List<User>) -> List<User> {
    users.filter { it.age >= 18 }
}

fn loadUsers(path: String) -> List<User> ! {
    let content = fs.read(path)?
    json.decode<List<User>>(content)?
}

fn main() ! {
    let users = loadUsers("users.json")?

    users
        .filter { it.age >= 18 }
        .map { it.name }
        .sorted()
        .forEach { println(it) }
}
```

Or something more functional:

```solas
fn multiplier(factor: Int) -> (Int) -> Int {
    { x -> x * factor }
}

fn main() {
    let double = multiplier(2)
    let triple = multiplier(3)

    let numbers = [1, 2, 3, 4, 5]

    println(numbers.map(double))
    println(numbers.map(triple))
}
```

I think this already gives us a good foundation to work from.

---

## 2. Variables and type inference

I'd go with immutable variables by default and explicit mutability.

```solas
let name = "Marcelo"
let age = 30
let active = true
let price = 19.99

var counter = 0
counter += 1
```

Explicit types are always available:

```solas
let name: String = "Marcelo"
let age: Int = 30
let numbers: List<Int> = [1, 2, 3]
```

I prefer `let` and `var` over Kotlin's `val` and `var` because they're more visually distinct. Rust's `let mut` is also an option, but it's a little more verbose.

### Type inference

The compiler should infer types from both the expression and its surrounding context.

```solas
let numbers = [1, 2, 3]            // List<Int>
let names = ["Alice", "Bob"]       // List<String>
let empty: List<Int> = []          // List<Int>
let other = []                     // Error: cannot infer element type
```

Including generic function calls:

```solas
let user: User = json.decode(content)?
```

Instead of requiring:

```solas
let user = json.decode<User>(content)?
```

Both should work. This is called **bidirectional type inference**, and I think it's particularly important for a language that aims to reduce boilerplate.

---

## 3. Functions

There are a few syntax options that I like.

### Option A — Rust-inspired

```solas
fn add(a: Int, b: Int) -> Int {
    a + b
}
```

### Option B — Kotlin-inspired

```solas
fun add(a: Int, b: Int): Int {
    a + b
}
```

### Option C — Go-inspired

```solas
fn add(a: Int, b: Int) Int {
    a + b
}
```

**My preference is A.** The arrow makes the return type easy to distinguish, particularly when dealing with generics and higher-order functions.

I'd also support expression-bodied functions:

```solas
fn add(a: Int, b: Int) = a + b

fn square(x: Int) = x * x

fn isEven(x: Int) = x % 2 == 0
```

And implicit returns from blocks:

```solas
fn calculatePrice(price: Float, discount: Float) -> Float {
    let reduction = price * discount
    price - reduction
}
```

Explicit early returns are still useful:

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 {
        return 1
    }

    n * factorial(n - 1)
}
```

### How much should we infer?

I'd allow return type inference for functions whenever possible:

```solas
fn greet(name: String) {
    "Hello, {name}!"
}
```

But require parameter types for named functions, at least initially.

```solas
fn add(a, b) = a + b  // Error: cannot infer parameter types
```

Lambdas, on the other hand, should infer parameter types from context.

I'd also have a `Unit` type, like Kotlin and Rust, for functions that don't return a meaningful value.

---

## 4. Lambdas and functional programming

This is where I think Kotlin gets a lot of things right.

I'd borrow its trailing lambda syntax almost directly.

```solas
let numbers = [1, 2, 3, 4, 5]

let doubled = numbers.map { it * 2 }

let evens = numbers.filter { it % 2 == 0 }

let sum = numbers.fold(0) { acc, n -> acc + n }
```

Compare that with Go:

```go
doubled := Map(numbers, func(n int) int {
    return n * 2
})
```

The difference is enormous when writing functional code.

### Lambda syntax

```solas
let double = { x: Int -> x * 2 }

let add = { a: Int, b: Int -> a + b }

let greet = { -> println("Hello!") }
```

When the expected type is known:

```solas
let double: (Int) -> Int = { x -> x * 2 }
```

And for single-parameter lambdas, an implicit `it`:

```solas
let double: (Int) -> Int = { it * 2 }
```

### Higher-order functions

```solas
fn applyTwice<T>(value: T, f: (T) -> T) -> T {
    f(f(value))
}

let result = applyTwice(5) { it * 2 }

// 20
```

### Returning functions

```solas
fn adder(n: Int) -> (Int) -> Int {
    { x -> x + n }
}

let addFive = adder(5)

println(addFive(10))  // 15
```

### Function composition

We could even provide composition as a standard library function:

```solas
fn compose<A, B, C>(
    f: (A) -> B,
    g: (B) -> C
) -> (A) -> C {
    { x -> g(f(x)) }
}
```

Functions should be first-class citizens, with no special distinction between a named function, a closure, or a lambda when passing them around.

```solas
fn double(x: Int) = x * 2

let result = [1, 2, 3].map(double)
```

---

## 5. Error handling

**This is probably the most interesting design decision in the language.**

I would like to combine three ideas:

- Rust's `Result<T, E>` and `?` operator.
- Zig's error union types.
- Kotlin's concise expression-oriented syntax.

I see a few possible approaches.

### Option A — Explicit Result types, like Rust

```solas
fn divide(a: Int, b: Int) -> Result<Int, MathError> {
    if b == 0 {
        return Err(MathError.DivisionByZero)
    }

    Ok(a / b)
}
```

Usage:

```solas
let result = divide(10, 2)?
```

Very expressive and type-safe, but wrapping everything in `Ok` and `Err` gets tedious.

### Option B — A dedicated failure syntax

This is my favourite option.

```solas
fn divide(a: Int, b: Int) -> Int ! MathError {
    if b == 0 {
        fail MathError.DivisionByZero
    }

    a / b
}
```

The `!` separates the success type from the error type.

You could read it as:

> This function returns an Int or fails with a MathError.

Success requires no wrapping, while failure is explicit.

```solas
fn calculate() -> Int ! MathError {
    let a = divide(10, 2)?
    let b = divide(20, 4)?

    a + b
}
```

The `?` operator propagates the error to the caller.

### Inferred error types

We could allow the error type to be inferred by simply writing `!`:

```solas
fn loadConfig(path: String) -> Config ! {
    let content = fs.read(path)?
    json.decode<Config>(content)?
}
```

The compiler infers that this function can fail with either an `IoError` or a `JsonError`.

The explicit equivalent might be:

```solas
fn loadConfig(path: String) -> Config ! (IoError | JsonError) {
    let content = fs.read(path)?
    json.decode<Config>(content)?
}
```

I particularly like the idea that **you must explicitly declare that a function can fail, but you don't necessarily have to specify how it can fail.**

That gives us a nice balance between safety and convenience.

### Handling errors locally

Instead of propagating an error, you could use an `else` block:

```solas
let config = loadConfig("config.json") else {
    Config.default()
}
```

Or capture the error:

```solas
let config = loadConfig("config.json") else { err ->
    println("Could not load configuration: {err}")
    Config.default()
}
```

Or return early:

```solas
fn start() {
    let config = loadConfig("config.json") else { err ->
        println(err)
        return
    }

    server.start(config)
}
```

Another keyword worth considering is `catch`:

```solas
let config = loadConfig("config.json") catch { err ->
    Config.default()
}
```

Although it resembles exception handling, it's really just an operation on a result value.

### Errors as first-class values

A fallible function call should return a value that you can store, pass around, or inspect.

```solas
let result = divide(10, 0)
```

Here, `result` has the type `Int ! MathError`, which could simply be syntactic sugar for `Result<Int, MathError>`.

You could then pattern match on it:

```solas
match result {
    Ok(value) -> println(value)
    Err(error) -> println(error)
}
```

Or use functional operations:

```solas
let result = divide(10, 2)
    .map { it * 2 }
    .orElse(0)
```

The important thing is that the compiler never implicitly converts a fallible value into its successful type.

```solas
let value: Int = divide(10, 2)   // Error
let value: Int = divide(10, 2)?  // OK
```

I'd also make silently discarding a result a compile-time error.

### Defining errors

Perhaps a dedicated `error` declaration:

```solas
error MathError {
    DivisionByZero
    Overflow
    InvalidInput(value: String)
}
```

Or just use ordinary enums, which would reduce the number of language concepts.

```solas
enum MathError {
    DivisionByZero
    Overflow
    InvalidInput(value: String)
}
```

I'd lean toward ordinary enums initially.

---

## 6. Null safety and optional values

I'd borrow Kotlin's nullable type syntax, but consider implementing it internally as an `Option<T>`.

```solas
let name: String? = null
let age: Int? = 30
```

Non-nullable by default:

```solas
let name: String = null  // Compile-time error
```

Safe navigation:

```solas
let city = user?.address?.city
```

Default values:

```solas
let city = user?.address?.city ?? "Unknown"
```

I slightly prefer `??` over Kotlin's Elvis operator `?:`.

### Smart casts

```solas
fn greet(name: String?) {
    if name != null {
        println(name.uppercase())
    }
}
```

The compiler knows that `name` cannot be null inside the block.

### Optional propagation

We could also reuse the `?` operator for optional values:

```solas
fn findCity(id: Int) -> String? {
    let user = findUser(id)?
    let address = user.address?

    address.city
}
```

That gives us a nice symmetry:

| Type | Meaning | Propagation |
|---|---|---|
| `T` | A value | — |
| `T?` | A value or absence | `?` |
| `T ! E` | A value or an error | `?` |

One thing I'd be careful about is keeping absence and failure distinct.

A user not being found might be perfectly normal, while a database connection failure is an error.

```solas
fn findUser(id: Int) -> User? ! DatabaseError
```

This is a very expressive signature.

---

## 7. Structs and data types

I would avoid traditional class-based inheritance entirely, at least initially.

Instead, I'd use structs, enums, interfaces, and composition.

```solas
struct User {
    name: String
    email: String
    age: Int
}
```

Construction:

```solas
let user = User(
    name: "Alice",
    email: "alice@example.com",
    age: 30
)
```

With default values:

```solas
struct User {
    name: String
    email: String
    age: Int = 0
    active: Bool = true
}
```

```solas
let user = User(
    name: "Alice",
    email: "alice@example.com"
)
```

I'd also like shorthand construction when variable names match field names:

```solas
fn createUser(name: String, email: String) -> User {
    User(name, email)
}
```

### Immutable data

I'd favour immutable fields by default:

```solas
struct Point {
    x: Float
    y: Float
}
```

With a convenient way to create modified copies:

```solas
let p1 = Point(x: 10.0, y: 20.0)

let p2 = p1.copy(x: 15.0)
```

Or perhaps dedicated syntax:

```solas
let p2 = Point(x: 15.0, ..p1)
```

I really like Kotlin's data classes, and I'd make most of their functionality automatic for structs:

- Structural equality
- String representation
- Copying
- Destructuring

```solas
let Point(x, y) = p1
```

---

## 8. Methods

There are several approaches here.

### Option A — Methods inside structs

```solas
struct Rectangle {
    width: Float
    height: Float

    fn area() -> Float {
        width * height
    }

    fn perimeter() -> Float {
        2.0 * (width + height)
    }
}
```

### Option B — Rust-style implementation blocks

```solas
struct Rectangle {
    width: Float
    height: Float
}

impl Rectangle {
    fn area() -> Float {
        self.width * self.height
    }
}
```

### Option C — Kotlin-style extension functions

```solas
struct Rectangle {
    width: Float
    height: Float
}

fn Rectangle.area() -> Float {
    self.width * self.height
}
```

I find **Option C particularly interesting** because it could be the standard way to define all methods.

```solas
fn String.isPalindrome() -> Bool {
    self == self.reversed()
}

fn Int.isEven() -> Bool {
    self % 2 == 0
}
```

```solas
println("racecar".isPalindrome())
println(42.isEven())
```

Even generic types:

```solas
fn <T> List<T>.second() -> T? {
    self.get(1)
}
```

This gives you a language where data and behaviour can be defined independently, without having to introduce a separate extension mechanism.

It also works nicely with functional programming.

---

## 9. Enums and algebraic data types

This is one of Rust's best features, and something I would absolutely include.

```solas
enum Shape {
    Circle(radius: Float)
    Rectangle(width: Float, height: Float)
    Square(side: Float)
}
```

```solas
fn area(shape: Shape) -> Float {
    match shape {
        Circle(r) -> 3.14159 * r * r
        Rectangle(w, h) -> w * h
        Square(s) -> s * s
    }
}
```

The compiler should enforce exhaustive matching.

If you add a new variant:

```solas
enum Shape {
    Circle(radius: Float)
    Rectangle(width: Float, height: Float)
    Square(side: Float)
    Triangle(base: Float, height: Float)
}
```

Every incomplete match becomes a compile-time error.

This is incredibly useful when refactoring.

### Generic enums

```solas
enum Option<T> {
    Some(T)
    None
}

enum Result<T, E> {
    Ok(T)
    Err(E)
}
```

These could even be defined in the standard library, with the compiler providing syntactic sugar for them.

### Pattern matching with guards

```solas
fn describe(n: Int) -> String {
    match n {
        0 -> "Zero"
        1 -> "One"
        x if x < 0 -> "Negative"
        x if x > 100 -> "Large"
        _ -> "Something else"
    }
}
```

---

## 10. Expression-oriented syntax

One of my strongest recommendations would be to make the language expression-oriented.

Since you want every expression to have a type, let's take full advantage of that.

### If expressions

```solas
let status = if age >= 18 {
    "Adult"
} else {
    "Minor"
}
```

Or a more compact version:

```solas
let max = if a > b { a } else { b }
```

No ternary operator necessary.

### Match expressions

```solas
let message = match response.status {
    200 -> "Success"
    404 -> "Not found"
    500 -> "Server error"
    _ -> "Unknown"
}
```

### Block expressions

```solas
let result = {
    let a = expensiveOperation()
    let b = anotherOperation()

    a + b
}
```

This introduces a syntax question about distinguishing blocks from lambdas, which we'd need to resolve when designing the grammar. One option is to use `do` for standalone block expressions:

```solas
let result = do {
    let a = expensiveOperation()
    let b = anotherOperation()

    a + b
}
```

### A `Never` type

I'd also include a bottom type called `Never`, like Kotlin's `Nothing` or Rust's `!`.

Statements such as `return` and `fail` would have this type because they never produce a value at that point.

This makes constructs like the following type-safe:

```solas
let user = findUser(id) ?? fail UserError.NotFound(id)
```

---

## 11. Generics

I'd stick with familiar angle bracket syntax.

```solas
fn identity<T>(value: T) -> T {
    value
}
```

```solas
fn first<T>(items: List<T>) -> T? {
    if items.isEmpty() {
        return null
    }

    items[0]
}
```

```solas
struct Pair<A, B> {
    first: A
    second: B
}
```

Generic types should be inferred whenever possible:

```solas
let pair = Pair(first: "Alice", second: 42)

// Pair<String, Int>
```

### Generic constraints

```solas
fn max<T: Comparable>(a: T, b: T) -> T {
    if a > b { a } else { b }
}
```

Multiple constraints:

```solas
fn process<T: Serializable + Comparable>(value: T) {
    // ...
}
```

Or a `where` clause for more complicated cases:

```solas
fn process<T>(value: T)
    where T: Serializable + Comparable {
    // ...
}
```

I'd avoid introducing too many ways of expressing the same thing initially.

---

## 12. Interfaces or traits

This is another important design decision.

I really like Go's implicit interface implementation, but I also like Rust's ability to implement traits for existing types.

We could consider two approaches.

### Go-style implicit interfaces

```solas
interface Printable {
    fn print()
}

struct User {
    name: String
}

fn User.print() {
    println(self.name)
}
```

`User` automatically satisfies `Printable`.

```solas
fn display<T: Printable>(value: T) {
    value.print()
}
```

### Rust-style explicit traits

```solas
trait Printable {
    fn print()
}

impl Printable for User {
    fn print() {
        println(self.name)
    }
}
```

Explicit traits reduce accidental conformance and make it easier to understand which capabilities a type is intended to provide.

My initial inclination would be **explicit traits**, especially if we want a strong generic type system. But this is something I'd like to explore further.

---

## 13. Collections

Collections should be a joy to work with.

```solas
let numbers = [1, 2, 3, 4, 5]

let names = ["Alice", "Bob", "Charlie"]

let ages = [
    "Alice": 30,
    "Bob": 25,
    "Charlie": 35
]
```

Types:

```solas
let numbers: List<Int> = []
let ages: Map<String, Int> = [:]
```

I'd make collections immutable by default, with mutable alternatives when needed.

```solas
let numbers = [1, 2, 3]

let more = numbers + [4, 5]
```

```solas
let numbers = MutableList<Int>()

numbers.add(1)
numbers.add(2)
```

### Collection operations

```solas
let result = users
    .filter { it.active }
    .filter { it.age >= 18 }
    .sortedBy { it.name }
    .map { it.email }
    .distinct()
```

```solas
let byDepartment = employees.groupBy { it.department }

let total = orders.sumOf { it.price }

let oldest = users.maxBy { it.age }

let found = users.find { it.name == "Alice" }

let valid = users.all { it.age >= 0 }
```

This is technically more of a standard library decision than a syntax decision, but the syntax should be designed to make these operations feel natural.

---

## 14. Loops and ranges

I'd keep these very simple.

```solas
for user in users {
    println(user.name)
}
```

```solas
for i in 0..10 {
    println(i)
}
```

I'd use Rust's range conventions:

```solas
0..10     // 0 through 9
0..=10    // 0 through 10
```

Destructuring:

```solas
for (index, user) in users.enumerate() {
    println("{index}: {user.name}")
}
```

```solas
for (key, value) in ages {
    println("{key}: {value}")
}
```

Traditional while loops:

```solas
while counter < 10 {
    counter += 1
}
```

Infinite loops:

```solas
loop {
    let command = readLine()

    if command == "exit" {
        break
    }
}
```

No need for C-style `for` loops.

---

## 15. String interpolation

There are several nice options:

```solas
// Kotlin
"Hello, $name! You are ${user.age} years old."

// Ruby
"Hello, #{name}! You are #{user.age} years old."

// Python-inspired
"Hello, {name}! You are {user.age} years old."
```

I think I prefer the last one, without requiring the `f` prefix.

```solas
let name = "Alice"

println("Hello, {name}!")
println("The answer is {6 * 7}")
println("Found {users.size} users")
```

With double braces for escaping:

```solas
println("{{hello}}")  // {hello}
```

And multiline strings:

```solas
let message = """
    Hello, {name}!

    Welcome to Solas.
    """
```

---

## 16. An idea worth considering: the pipeline operator

Given that you like functional programming and Ruby, you might enjoy a pipeline operator, inspired by Elixir, F# and Gleam.

Instead of:

```solas
let result = capitalize(trim(lowercase(name)))
```

You could write:

```solas
let result = name
    |> lowercase
    |> trim
    |> capitalize
```

With arguments:

```solas
let result = numbers
    |> filter { it > 0 }
    |> map { it * 2 }
    |> take(10)
    |> sum
```

The first argument would be supplied by the previous expression.

```solas
value |> foo(a, b)
```

Is equivalent to:

```solas
foo(value, a, b)
```

However, if we have extension methods and trailing lambdas, we might not need this at all.

```solas
let result = numbers
    .filter { it > 0 }
    .map { it * 2 }
    .take(10)
    .sum()
```

I'd probably leave the pipeline operator out of v0.1 and see whether we miss it.

---

## 17. Modules and tooling

Given your experience with Gradle, I would make simplicity in tooling a core language goal.

I love what Go and Rust have done here.

```sh
solas new hello
solas run
solas test
solas fmt
solas check
solas build
```

And running a standalone file should be as simple as:

```sh
solas run hello.sol
```

No project configuration required.

A project might look like this:

```text
hello/
├── solas.toml
├── src/
│   ├── main.sol
│   ├── user.sol
│   └── config.sol
└── tests/
    └── user_test.sol
```

Imports:

```solas
import std.fs
import std.json
import std.http

import app.user.User
import app.config.loadConfig
```

Or grouped imports:

```solas
import app.user.{User, findUser, createUser}
```

Public declarations could use `pub`:

```solas
pub fn greet(name: String) -> String {
    "Hello, {name}!"
}
```

Private by default.

---

## 18. Putting everything together

Here's a more complete example of what the language could look like.

```solas
import std.fs
import std.json

struct User {
    id: Int
    name: String
    email: String
    age: Int
    active: Bool = true
}

enum UserError {
    NotFound(id: Int)
    InvalidAge(age: Int)
    InvalidEmail(email: String)
}

fn User.isAdult() = self.age >= 18

fn User.validate() -> Unit ! UserError {
    if self.age < 0 {
        fail UserError.InvalidAge(self.age)
    }

    if !self.email.contains("@") {
        fail UserError.InvalidEmail(self.email)
    }
}

fn loadUsers(path: String) -> List<User> ! {
    let content = fs.read(path)?

    json.decode<List<User>>(content)?
}

fn findUser(users: List<User>, id: Int) -> User ! UserError {
    users.find { it.id == id } ?? fail UserError.NotFound(id)
}

fn activeAdults(users: List<User>) -> List<User> {
    users
        .filter { it.active }
        .filter { it.isAdult() }
        .sortedBy { it.name }
}

fn main() ! {
    let users = loadUsers("users.json")?

    let adults = activeAdults(users)

    println("Found {adults.size} active adults")

    for user in adults {
        println("{user.name} <{user.email}>")
    }

    let admin = findUser(users, 1) else { err ->
        println("Could not find administrator: {err}")
        return
    }

    println("Administrator: {admin.name}")
}
```

I find this very readable. There's relatively little syntax getting in the way of understanding what the program does.

---

## 19. What I'd include in v0.1

I'd be careful about making the first version too ambitious. Designing a programming language is one of those projects where every feature interacts with several others.

| Feature | v0.1 |
|---|---|
| Static type checking | Yes |
| Local type inference | Yes |
| Immutable and mutable bindings | Yes |
| Functions and closures | Yes |
| Higher-order functions | Yes |
| Generics | Yes |
| Structs | Yes |
| Enums with associated data | Yes |
| Pattern matching | Yes |
| First-class errors | Yes |
| Error propagation | Yes |
| Nullable types | Yes |
| Basic collections | Yes |
| String interpolation | Yes |
| Modules | Yes |
| Extension methods | Yes |
| Traits | Maybe |
| Operator overloading | Later |
| Async/await | Later |
| Concurrency | Later |
| Macros | Later |
| Native compilation | Later |
| Package manager | Later |
| Class inheritance | Probably never |

For the implementation, a perfectly reasonable initial architecture would be:

```text
Source code
    ↓
Lexer
    ↓
Parser
    ↓
Abstract Syntax Tree
    ↓
Name resolution
    ↓
Type checking and inference
    ↓
Typed AST
    ↓
Tree-walking interpreter
```

You could implement the interpreter in Go, for instance, and leverage Go's garbage collector for Solas values. That would give you a standalone executable, fast development cycles, and no separate VM installation.

If you eventually decide to compile Solas to native code, much of the frontend would remain useful.

---

## 20. Languages I'd recommend taking inspiration from

Besides the ones you've already mentioned, there are a few that I think are particularly relevant.

| Language | What I'd borrow |
|---|---|
| **Kotlin** | Lambdas, null safety, extension functions, collections |
| **Rust** | Enums, pattern matching, traits, error propagation |
| **Go** | Tooling, simplicity, fast feedback |
| **Ruby** | Blocks, readability, developer experience |
| **Zig** | Error unions and error handling |
| **Gleam** | Functional simplicity, type inference, consistent syntax |
| **Swift** | Optional handling, structs, argument labels |
| **Roc** | Functional programming and type inference |
| **Koka** | Inferred effects and typed failures |
| **OCaml** | Algebraic data types and inference |

I'd particularly recommend looking at **Gleam, Zig, and Koka**. They have some very interesting ideas that overlap with what you're trying to achieve.

---

## Where I'd like to start the discussion

There are four decisions that I think will define Solas's personality more than anything else.

**1. Function syntax**

```solas
fn add(a: Int, b: Int) -> Int { a + b }
```

vs.

```solas
fun add(a: Int, b: Int): Int { a + b }
```

**2. Lambda syntax**

```solas
numbers.map { it * 2 }          // Kotlin
numbers.map { x -> x * 2 }      // Kotlin, explicit
numbers.map { |x| x * 2 }       // Ruby
numbers.map(x => x * 2)         // JavaScript / Scala
numbers.map(|x| x * 2)          // Rust
```

**3. Error handling**

```solas
fn read() -> String ! IoError
```

vs.

```solas
fn read() -> String throws IoError
```

vs.

```solas
fn read() -> Result<String, IoError>
```

**4. Defining methods**

```solas
struct User {
    name: String

    fn greet() = "Hello, {name}!"
}
```

vs.

```solas
struct User {
    name: String
}

fn User.greet() = "Hello, {self.name}!"
```

My personal choices would be `fn` with `->`, Kotlin-style lambdas, `!` for error types, and extension-style methods.

But what I'm most excited to explore is the **error handling syntax**. I think there's an opportunity here to design something genuinely nicer than what most mainstream languages offer, while retaining the type safety of Rust.

---

## User

> fn multiplier(factor: Int) -> (Int) -> Int {
>     { x -> x * factor }
> }

I like this

> I prefer let and var over Kotlin's val and var because they're more visually distinct. Rust's let mut is also an option, but it's a little more verbose.

I aggree

> My preference is A. The arrow makes the return type easy to distinguish, particularly when dealing with generics and higher-order functions.

I agree

> fn add(a: Int, b: Int) = a + b

A function's return type should be explicit (even when I can be automatically deduced)

> I'd allow return type inference for functions whenever possible:

No, I like function types to be explicit

> 'd borrow its trailing lambda syntax almost directly.

Yes, I really like this. With one change: instead of `it`, I'd like to use `_` for single-parameters lambdas. Or even `_1`, `_2`, etc, for multiple parameters lambdas.

> let double = { x: Int -> x * 2 }

It's OK for lambdas not to define their return type explicitly.
Something to discuss: How would multiple-line lambdas look like? What could be the syntax if we wanted to be explicit about its return type?

> fn adder(n: Int) -> (Int) -> Int {
>     { x -> x + n }
> }

I like this

> fn divide(a: Int, b: Int) -> Int ! MathError {
>     if b == 0 {
>         fail MathError.DivisionByZero
>     }
>
>     a / b
> }

I really like this BUT with one idea... Maybe the type of the error does not need to be explicit. I understand this goes against my previous preference of "Functions return types should be explicit". Let's discuss about this.

> let content = fs.read(path)?

You say below that the `?` syntax should be used for `null`, and I agree with this, so we could use a `!` suffix operator to return errors (same as `?` for Rust)

> I particularly like the idea that you must explicitly declare that a function can fail, but you don't necessarily have to specify how it can fail.

YES

> Another keyword worth considering is catch:

No, `else` is better (no need to introduce another keyword, and this could be confused with exceptions, which this language will not have)

> Here, result has the type Int ! MathError, which could simply be syntactic sugar for Result<Int, MathError>.

Mmmh... I'm not sure if I want ! to be syntactic sugar. I want errors to be first-class citizens as well. Let's revisit this.

> Perhaps a dedicated error declaration:

Yes, I like an explicit keyword for this

> We could also reuse the ? operator for optional values:

Yes, I like this. ? for optional values and ! for errors

> I find Option C particularly interesting because it could be the standard way to define all methods.

Yes, I like this. The only defect I find about this is that you cannot define "static" methods with this syntax.

I have an idea (challenge me if it's inconsistent), but we could have something like this for static methods:

fn <Universe>.answer() -> Int = 42

> This gives you a language where data and behaviour can be defined independently, without having to introduce a separate extension mechanism.
> It also works nicely with functional programming.

Yes I like this

> enum Result<T, E> {
>     Ok(T)
>     Err(E)
> }

I'm still not 100% convinced that Error should be a type, since again, I'd like for error handling to be more explicit (and not handled like any other type, like Rust)

> This introduces a syntax question about distinguishing blocks from lambdas, which we'd need to resolve when designing the grammar. One option is to use do for standalone block expressions:

No... I think lambdas should have the arrow syntax, so 
{ x } // Block with value x
{ -> x } // lambda that returns x when evaluated

Makse sense?

But then again, we might need to have a different syntax for multiline lambdas. Let's think about it

> My initial inclination would be explicit traits, especially if we want a strong generic type system. But this is something I'd like to explore further.

I'm tending towards this as well.

> let ages: Map<String, Int> = [:]

I don't understand this syntax? I'd use this for maps:
{ "a": 1, "b": 2}

> I think I prefer the last one, without requiring the f prefix.
> let name = "Alice"
>
> println("Hello, {name}!")
> println("The answer is {6 * 7}")
> println("Found {users.size} users")
> With double braces for escaping:
> println("{{hello}}")  // {hello}

I agree with all of this

> However, if we have extension methods and trailing lambdas, we might not need this at all.

We have these so we should not need a special syntax

Here's some of my feedback. Ask me questions about things that are ambiguous, inconsistent or unclear

---

## Assistant

I think we're starting to give Solas a very distinct personality. I particularly like the symmetry we're arriving at with `?` and `!`, both in type declarations and as postfix operators.

There are some interesting design tensions in your feedback. Let's explore them.

## 1. Lambdas, blocks and multiline expressions

> `{ x }` // Block with value x  
> `{ -> x }` // lambda that returns x when evaluated

Yes, this makes perfect sense. In fact, I think we can make the distinction quite elegant.

```solas
// Block expression
let result = {
    let x = 10
    let y = 20
    x + y
}

// Zero-parameter lambda
let calculate = { ->
    let x = 10
    let y = 20
    x + y
}

// Single-parameter lambda
let double = { x: Int ->
    let result = x * 2
    result
}

// Multiple-parameter lambda
let add = { a: Int, b: Int ->
    let result = a + b
    result
}
```

I don't think we need a separate syntax for multiline lambdas. The arrow separates the parameters from the body, and the body is simply a sequence of expressions.

### Explicit lambda return types

There are a few options here.

**Option A — Annotate the variable**

```solas
let double: (Int) -> Int = { x ->
    x * 2
}
```

This already works with our existing syntax, without introducing anything new.

**Option B — Put the return type after the arrow**

```solas
let double = { x: Int -> Int
    x * 2
}
```

I don't particularly like this because it's ambiguous whether `Int` is a return type or the first expression in the body.

**Option C — Parenthesized signature**

```solas
let double = { (x: Int) -> Int =>
    x * 2
}
```

Two different arrows are a little noisy.

**Option D — Anonymous functions**

```solas
let double = fn(x: Int) -> Int {
    x * 2
}
```

Or even:

```solas
let double = fn(x: Int) -> Int = x * 2
```

I actually quite like this last option. We could think of lambdas as a shorthand for anonymous functions.

```solas
// Fully explicit
let double = fn(x: Int) -> Int {
    x * 2
}

// Explicit parameter types
let double = { x: Int -> x * 2 }

// Explicit function type
let double: (Int) -> Int = { x -> x * 2 }

// Contextually inferred
numbers.map { x -> x * 2 }

// Shorthand
numbers.map { _ * 2 }
```

They're all expressions producing the same kind of function value.

**Question 1:** Do you like the idea of anonymous functions using `fn` when you want a fully explicit signature, or would you prefer a single lambda syntax that supports an explicit return type?

### The `_` shorthand introduces an ambiguity

Your preference for `_` is interesting, but it slightly complicates the distinction between blocks and lambdas.

```solas
let result = { x + 1 }      // Block
let result = { -> x + 1 }   // Zero-argument lambda
let result = { _ + 1 }      // Single-argument lambda?
```

We could establish a rule that the presence of a placeholder makes a block into a lambda.

```solas
numbers.map { _ * 2 }
numbers.filter { _ > 10 }
numbers.fold(0) { _1 + _2 }
numbers.sortedWith { _1.age - _2.age }
```

I really like how compact that is.

But what about:

```solas
numbers.map { _ * _ }
```

Does this mean:

```solas
numbers.map { x -> x * x }
```

Or:

```solas
numbers.map { x, y -> x * y }
```

Scala uses something closer to the second interpretation in its placeholder syntax. I'd strongly prefer the first.

My proposed rules would be:

- `_` always refers to the single parameter.
- `_1`, `_2`, etc. refer to positional parameters.
- Repeating a placeholder refers to the same parameter.
- Mixing `_` and numbered placeholders is forbidden.
- Placeholders are scoped to the innermost lambda.

```solas
numbers.map { _ * _ }                // Square
numbers.fold(0) { _1 + _2 }          // Sum
numbers.fold(0) { _1 + _2 * _2 }     // Sum of squares
```

However, we need to think about nested lambdas:

```solas
users.map {
    _.orders.filter { _.price > 100 }
}
```

This is fine, since each `_` refers to its innermost lambda.

But if you need both parameters, you'd have to name at least the outer one:

```solas
users.map { user ->
    user.orders.filter { _.price > user.budget }
}
```

Which I think is perfectly reasonable.

**Question 2:** Do you agree with these placeholder rules? And should `_1` also be valid for single-parameter lambdas, or should we enforce `_` in that case?

### Another issue: ignoring parameters

Many languages use `_` to ignore a parameter.

```solas
items.forEachIndexed { _, item ->
    println(item)
}
```

I'd still allow this. There's no ambiguity because `_` appears before the arrow, in a parameter declaration.

Likewise:

```solas
match value {
    0 -> "Zero"
    _ -> "Other"
}
```

The meaning of `_` depends on whether it's in a pattern or an expression.

---

## 2. Error handling — let's design something different

I think I understand what you're looking for a little better now.

You don't necessarily want Rust's `Result` with nicer syntax. You want **failure to be a fundamental concept in the language's type system**.

I think that's worth pursuing.

### The distinction between errors and fallibility

Consider:

```solas
error MathError {
    DivisionByZero
    Overflow
    InvalidInput(value: String)
}
```

```solas
fn divide(a: Int, b: Int) -> Int! {
    if b == 0 {
        fail MathError.DivisionByZero
    }

    a / b
}
```

There are two distinct concepts here:

- `MathError.DivisionByZero` is an error value.
- `Int!` describes a computation that can produce an integer or fail.

Those don't necessarily need to be modeled using a generic `Result<T, E>`.

The compiler could understand fallibility directly, just as it understands nullable types, functions, and primitive types.

### Three possible designs

#### Option A — Errors as ordinary values

Rust's approach, essentially.

```solas
let result = divide(10, 0)
```

`result` is a value that can be inspected later.

```solas
match result {
    Ok(value) -> println(value)
    Err(error) -> println(error)
}
```

We already know you're not entirely convinced by this.

#### Option B — Mandatory error handling at the call site

Whenever you call a fallible function, you must immediately decide what to do with the error.

```solas
let value = divide(10, 2)   // Compile-time error
```

You have three choices:

Propagate:

```solas
let value = divide(10, 2)!
```

Recover:

```solas
let value = divide(10, 2) else {
    0
}
```

Handle:

```solas
let value = divide(10, 2) else { err ->
    println("Division failed: {err}")
    return
}
```

This means a fallible computation cannot accidentally be stored in a variable and forgotten.

There's no `unwrap()`, no `isOk()`, no `Ok()` or `Err()`.

I think this might be closer to what you're imagining.

#### Option C — Mandatory handling with explicit capture

This is my favourite.

Keep Option B's mandatory handling, but provide an explicit way to capture the outcome when you actually need to.

For example, with a hypothetical `capture` keyword:

```solas
let outcome = capture divide(10, 2)
```

This could be useful for situations such as executing several operations before inspecting their outcomes.

However, I'd leave this out of v0.1 until we identify a compelling use case.

### Errors can still be first-class citizens

Even with mandatory handling, the errors themselves can be values.

```solas
let error = MathError.DivisionByZero
```

```solas
fn logError(err: MathError) -> Unit {
    println("Math operation failed: {err}")
}
```

```solas
fn divide(a: Int, b: Int) -> Int! {
    if b == 0 {
        let err = MathError.DivisionByZero

        logError(err)

        fail err
    }

    a / b
}
```

You can create, store, pass, inspect, and transform errors without treating the outcome of every fallible function like an ordinary container.

This is an important distinction:

**Errors can be first-class values without fallible computations being first-class result values.**

**Question 3:** Which of these should be legal?

```solas
let result = divide(10, 0)
```

- **A.** Legal. `result` contains either a value or an error.
- **B.** Illegal. You must use `!` or `else`.
- **C.** Illegal by default, but allow explicitly capturing the outcome.

I suspect you're leaning toward B or C.

---

## 3. Should error types be explicit?

I agree that we can make success types explicit while inferring error types without making the language feel inconsistent.

Consider:

```solas
fn loadConfig(path: String) -> Config! {
    let content = fs.read(path)!
    json.decode<Config>(content)!
}
```

We are explicitly declaring two things:

1. This function returns a `Config`.
2. This function can fail.

We're leaving the compiler to determine the set of possible failures.

Suppose the underlying functions are declared like this:

```solas
fn read(path: String) -> String!IoError
fn decode<T>(content: String) -> T!JsonError
```

Then the compiler knows that `loadConfig` can fail with either `IoError` or `JsonError`.

There are three approaches to this.

### Option A — Always infer the error set

```solas
fn loadConfig(path: String) -> Config!
```

There's no syntax for declaring specific error types.

The compiler still knows them, and your editor can display them.

Very little boilerplate.

### Option B — Allow explicit error sets

```solas
fn loadConfig(path: String) -> Config!
```

Or:

```solas
fn loadConfig(path: String) -> Config!(IoError | JsonError)
```

Or for a single error type:

```solas
fn divide(a: Int, b: Int) -> Int!MathError
```

This gives library authors a way to guarantee a stable API.

### Option C — Require explicit errors at public boundaries

```solas
fn loadConfig(path: String) -> Config!
```

But:

```solas
pub fn loadConfig(path: String) -> Config!ConfigError
```

Internal functions can infer errors. Public functions must declare them.

### Why this matters

Suppose you have:

```solas
pub fn loadConfig(path: String) -> Config! {
    let content = fs.read(path)!
    json.decode<Config>(content)!
}
```

Someone consumes your library and handles every possible failure:

```solas
let config = loadConfig(path) else { err ->
    match err {
        IoError.NotFound -> Config.default()
        IoError.PermissionDenied -> fail AppError.AccessDenied
        JsonError.InvalidSyntax -> fail AppError.InvalidConfig
    }
}
```

Later, you change the implementation of `loadConfig` to also support downloading a configuration file.

```solas
let content = http.get(url)!
```

You've just introduced `HttpError` into your public API without changing the function signature.

Existing exhaustive matches may stop compiling.

That's not necessarily bad. In fact, the compiler catching that is desirable. But it's something to consider when designing libraries.

My preference is **Option B**. Inference by default, explicit constraints when desired.

**Question 4:** Do you want developers to be able to constrain which errors a function can produce, or should the compiler always infer them with no explicit syntax available?

### Another related question: error transformation

I think we should make it easy to convert low-level errors into domain-specific errors.

```solas
error ConfigError {
    NotFound(path: String)
    InvalidFormat
}
```

```solas
fn loadConfig(path: String) -> Config!ConfigError {
    let content = fs.read(path) else {
        fail ConfigError.NotFound(path)
    }

    json.decode<Config>(content) else {
        fail ConfigError.InvalidFormat
    }
}
```

Notice that we don't use `!` at the call site when we're handling the error locally. The `else` takes its place.

This is concise and requires no additional operators or keywords.

---

## 4. The symmetry between `?` and `!`

I'm increasingly fond of this design.

| Declaration | Meaning |
|---|---|
| `String` | Always produces a string |
| `String?` | May produce no string |
| `String!` | May fail |
| `String?!` | May produce no string or fail |

And at the call site:

```solas
let name = getName()
let name = findName()?
let name = readName()!
let name = loadName()!?
```

The last example is interesting.

```solas
fn findUser(id: Int) -> User?!
```

This function can:

- Return a user.
- Return `null` because the user doesn't exist.
- Fail because the database is unavailable.

```solas
fn findEmail(id: Int) -> String?! {
    let user = findUser(id)!?
    user.email
}
```

The operators are applied from left to right:

```solas
findUser(id)    // User?!
findUser(id)!   // User?
findUser(id)!?  // User
```

That seems remarkably consistent to me.

### Handling absence and failure differently

```solas
fn requireUser(id: Int) -> User! {
    findUser(id)! ?? fail UserError.NotFound(id)
}
```

Or:

```solas
fn displayUser(id: Int) -> Unit {
    let user = findUser(id) else { err ->
        println("Database error: {err}")
        return
    }

    let existing = user ?? {
        println("User not found")
        return
    }

    println(existing.name)
}
```

### Should `else` also support nullability?

We could eliminate `??` entirely and use `else` for both.

```solas
let name = user.name else { "Anonymous" }
```

```solas
let user = findUser(id)! else {
    fail UserError.NotFound(id)
}
```

```solas
let config = loadConfig(path) else { err ->
    Config.default()
}
```

The compiler knows whether the expression is nullable or fallible.

However, I see a potential readability problem: you can't immediately tell whether `else` is handling absence or failure.

I'd probably keep them separate:

```solas
let name = user.name ?? "Anonymous"
let config = loadConfig(path) else { Config.default() }
```

**Question 5:** Do you like `User?!` and `findUser(id)!?`? Or is that getting too cryptic?

**Question 6:** Should `else` exclusively handle failures, with `??` handling nullability, or should `else` handle both?

### What about boolean negation?

We also have this:

```solas
if !user.active {
    // ...
}
```

Which means we could end up writing:

```solas
if !isAuthorized(user)! {
    // ...
}
```

It's technically unambiguous: prefix `!` is negation and postfix `!` is propagation. But visually, it's not great.

An alternative is to use keywords for logical operations:

```solas
if not isAuthorized(user)! {
    // ...
}
```

```solas
if user.active and not user.banned {
    // ...
}
```

```solas
if isAdmin or isOwner {
    // ...
}
```

This is one of the things I like about Python and Ruby.

**Question 7:** Do you prefer `and`, `or`, `not` or `&&`, `||`, `!` for boolean operations?

I'm leaning toward the keywords, particularly now that `!` has such an important role in error handling.

---

## 5. Static methods

> `fn <Universe>.answer() -> Int = 42`

I actually find this quite clever. You're distinguishing between a method on an instance and a method on a type.

```solas
fn Universe.age() -> Int {
    self.age
}

fn <Universe>.answer() -> Int = 42
```

Usage:

```solas
let universe = Universe()

universe.age()
Universe.answer()
```

The first problem I see is the interaction with generics.

Consider:

```solas
struct Box<T> {
    value: T
}
```

An instance method:

```solas
fn <T> Box<T>.get() -> T {
    self.value
}
```

A static method:

```solas
fn <T> <Box<T>>.of(value: T) -> Box<T> {
    Box(value)
}
```

It's parseable, but starting to look a little intimidating.

There are a few alternatives.

### Option A — Your angle bracket syntax

```solas
fn <Universe>.answer() -> Int = 42
```

### Option B — Double colon

```solas
fn Universe::answer() -> Int = 42
```

With instance methods using a single dot:

```solas
fn Universe.age() -> Int = self.age
```

We could even distinguish static and instance calls:

```solas
Universe::answer()
universe.age()
```

Or keep the distinction only in declarations and use a dot for both calls.

### Option C — Explicit `static` keyword

```solas
static fn Universe.answer() -> Int = 42
```

It's immediately understandable, although we introduce a new keyword.

### Option D — Explicit receiver parameters

This one is inspired by Rust, Python, and Go.

```solas
fn Universe.age(self) -> Int {
    self.age
}

fn Universe.answer() -> Int = 42
```

The presence or absence of `self` determines whether the method is an instance method.

```solas
fn User.greet(self, greeting: String) -> String {
    "{greeting}, {self.name}!"
}

fn User.anonymous() -> User {
    User(name: "Anonymous")
}
```

This is elegant in the sense that it doesn't require any new syntax, but every instance method becomes slightly more verbose.

### Option E — Type receiver keyword

```solas
fn Universe.age() -> Int = self.age

fn type Universe.answer() -> Int = 42
```

Or:

```solas
fn Universe.type.answer() -> Int = 42
```

I'm less convinced by these.

My preference is **B**, followed by your proposal, followed by C.

I particularly like how B looks with constructors:

```solas
struct User {
    name: String
    email: String
}

fn User::anonymous() -> User {
    User(
        name: "Anonymous",
        email: ""
    )
}

fn User::fromJson(json: String) -> User! {
    json.decode<User>()!
}

fn User.displayName() -> String {
    self.name.uppercase()
}
```

**Question 8:** How do you feel about `::` for static methods? Would you want the distinction to be visible at the call site too?

---

## 6. Maps, blocks and empty braces

> I don't understand this syntax? I'd use this for maps: `{ "a": 1, "b": 2 }`

The `[:]` syntax is borrowed from Swift. It's an empty dictionary, where the colon distinguishes it from an empty list.

I agree that your syntax is more familiar.

```solas
let ages = {
    "Alice": 30,
    "Bob": 25,
    "Charlie": 35
}
```

And we now have three uses for braces:

```solas
let block = { 42 }

let lambda = { -> 42 }

let map = { "answer": 42 }
```

All of these are distinguishable.

But there's one ambiguity:

```solas
let value = {}
```

Is that an empty block returning `Unit` or an empty map?

We have a few options.

### Option A — Empty braces always represent a map in expression position

```solas
let ages: Map<String, Int> = {}
```

Empty function bodies and control-flow blocks can still use `{}` because the parser knows a block is required.

```solas
fn noop() -> Unit {}

if condition {}
```

### Option B — Empty maps need an explicit constructor

```solas
let ages = Map<String, Int>()
```

While nonempty maps use literals:

```solas
let ages = { "Alice": 30 }
```

### Option C — Use a colon for an empty map

```solas
let ages: Map<String, Int> = {:}
```

I prefer A. I don't think an empty standalone block expression is useful enough to merit special consideration.

**Question 9:** Are you happy with `{}` representing an empty map in expression position, provided the compiler can infer its key and value types?

### Another consideration: map keys

Should we support expressions as keys?

```solas
let names = {
    user.id: user.name,
    admin.id: admin.name
}
```

And should this:

```solas
let user = {
    name: "Alice",
    age: 30
}
```

Represent string keys `"name"` and `"age"`, like JavaScript, or reference variables called `name` and `age`?

I'd strongly favour the latter. String keys should always be quoted, and maps should remain distinct from structs.

---

## 7. Explicit function return types and `Unit`

Since you want all named functions to have explicit return types, I'd like to clarify one thing.

Which of these do you prefer?

### Option A — Always explicit

```solas
fn greet(name: String) -> Unit {
    println("Hello, {name}!")
}

fn main() -> Unit {
    greet("Marcelo")
}
```

### Option B — Omission means `Unit`

```solas
fn greet(name: String) {
    println("Hello, {name}!")
}

fn main() {
    greet("Marcelo")
}
```

This is **not return type inference**. The language would define an omitted return type to mean `Unit`.

Therefore:

```solas
fn add(a: Int, b: Int) {
    a + b
}
```

Would be a compile-time error because the body produces `Int` while the function declares `Unit` by omission.

The challenge is how to represent fallible functions returning `Unit`.

```solas
fn save(user: User) -> Unit! {
    // ...
}
```

Or:

```solas
fn save(user: User)! {
    // ...
}
```

I'd favour Option B for ordinary functions, although I find the consistency of Option A compelling.

**Question 10:** Should `Unit` be explicitly declared? And how would you like a fallible function that doesn't return a meaningful value to look?

---

## 8. Multiline lambdas and early returns

There's another important question about lambdas that we haven't touched on yet.

What does `return` mean inside a lambda?

```solas
fn process(users: List<User>) -> Unit {
    users.forEach { user ->
        if not user.active {
            return
        }

        println(user.name)
    }

    println("Finished")
}
```

Does `return`:

- Exit the lambda and continue with the next user?
- Exit the entire `process` function?

Kotlin has some rather complicated rules around this involving inline functions, labeled returns, and non-local returns.

I'd strongly suggest that Solas **always returns from the innermost function or lambda**.

Practically, a lambda is just an anonymous function.

The same applies to error propagation:

```solas
let users = paths.map { path ->
    let content = fs.read(path)!
    json.decode<User>(content)!
}
```

This raises a more difficult question.

If the lambda can fail, what is the result of `map`?

There are several possibilities:

```solas
List<User!>   // A list of individual outcomes
List<User>!   // The entire operation can fail
```

If we choose mandatory error handling and don't treat failures as ordinary result values, the first option isn't naturally available.

We could instead support **fallible function types**:

```solas
(String) -> User!
```

And provide a dedicated collection operation:

```solas
let users = paths.tryMap { path ->
    let content = fs.read(path)!
    json.decode<User>(content)!
}!
```

Where:

```solas
fn <T, R> List<T>.tryMap(transform: (T) -> R!) -> List<R>! {
    // ...
}
```

Or, more ambitiously, make `map` itself generic over fallibility so that it automatically becomes fallible when its argument is fallible.

```solas
let names = users.map { _.name }
```

```solas
let users = paths.map { loadUser(_)! }!
```

This would be very expressive, but significantly more complicated to implement in the type system.

**Question 11:** Should `return` and `!` inside a lambda always apply to the lambda itself?

**Question 12:** Would you prefer separate functions like `map` and `tryMap`, or should higher-order functions automatically support fallible lambdas where appropriate?

This last question is particularly important because we want both excellent functional programming and excellent error handling. We need to make sure they work well together.

---

## 9. One more idea: declaring errors individually

We've been discussing errors as groups:

```solas
error MathError {
    DivisionByZero
    Overflow
    InvalidInput(value: String)
}
```

But if error sets are inferred, perhaps we don't need to manually group errors at all.

We could write:

```solas
error DivisionByZero
error Overflow
error InvalidInput(value: String)
```

Then:

```solas
fn divide(a: Int, b: Int) -> Int! {
    if b == 0 {
        fail DivisionByZero
    }

    a / b
}
```

```solas
fn parseNumber(input: String) -> Int! {
    if input.isEmpty() {
        fail InvalidInput(input)
    }

    // ...
}
```

And the compiler infers the precise set of errors that each function can produce.

This would even allow more granular exhaustive handling.

```solas
let value = calculate(input) else { err ->
    match err {
        DivisionByZero -> 0
        Overflow -> Int.MAX
        InvalidInput(value) -> {
            println("Invalid number: {value}")
            return
        }
    }
}
```

We could optionally create named error sets:

```solas
type MathError = DivisionByZero | Overflow | InvalidInput
```

This is a little closer to Zig's philosophy.

**Question 13:** Do you prefer grouped error declarations, individual error declarations, or supporting both?

Personally, I think individual error declarations combined with inferred error sets could become one of Solas's most distinctive features.

---

## Where we stand

Here's what I understand we've tentatively agreed upon so far:

| Feature | Syntax |
|---|---|
| Immutable binding | `let x = 42` |
| Mutable binding | `var x = 42` |
| Explicit type | `let x: Int = 42` |
| Named function | `fn add(a: Int, b: Int) -> Int` |
| Expression-bodied function | `fn square(x: Int) -> Int = x * x` |
| Function type | `(Int, Int) -> Int` |
| Lambda | `{ x -> x * 2 }` |
| Zero-parameter lambda | `{ -> 42 }` |
| Lambda shorthand | `{ _ * 2 }` |
| Multiple placeholders | `{ _1 + _2 }` |
| Block expression | `{ x + y }` |
| Nullable type | `String?` |
| Nullable propagation | `findUser(id)?` |
| Fallible function | `fn read() -> String!` |
| Error propagation | `read()!` |
| Error handling | `read() else { err -> ... }` |
| Raise a failure | `fail SomeError` |
| Error declaration | `error SomeError` |
| Instance method | `fn User.greet() -> String` |
| List literal | `[1, 2, 3]` |
| Map literal | `{ "a": 1, "b": 2 }` |
| String interpolation | `"Hello, {name}!"` |
| Escaped braces | `"{{hello}}"` |
| Pipeline operator | None |
| Traits | Explicit implementation, tentatively |

We're already getting something that looks quite cohesive.

Of all the questions above, I think **3, 4, 12, and 13 are the most consequential**. They determine the semantics of failure in Solas, and that will influence the rest of the language's design considerably.

---

## User

> Option C — Parenthesized signature
> let double = { (x: Int) -> Int =>
>     x * 2
> }
> Two different arrows are a little noisy.

Actually I like this better. In fact we should use the fat arrow syntax => for lambdas instead of -> , which is used for types. IMHO this is more consistent.

> Question 1: Do you like the idea of anonymous functions using fn when you want a fully explicit signature, or would you prefer a single lambda syntax that supports an explicit return type?

No, I think fn() is more verbose. I prefer option c

> let result = { _ + 1 }      // Single-argument lambda?

> We could establish a rule that the presence of a placeholder makes a block into a lambda.
> numbers.map { _ * 2 }
> numbers.filter { _ > 10 }
> numbers.fold(0) { _1 + _2 }
> numbers.sortedWith { _1.age - _2.age }
> I really like how compact that is.
> But what about:
> numbers.map { _ * _ }
> Does this mean:
> numbers.map { x -> x * x }
> Or:
> numbers.map { x, y -> x * y }

Yes, I like that rule. But it's easy: If _, it's just a single argument, so "_ * _" is "the argument squared".
If there's more than one argument we use _1, _2, etc

> My proposed rules would be:
> _ always refers to the single parameter.
> _1, _2, etc. refer to positional parameters.

> Question 2: Do you agree with these placeholder rules? And should _1 also be valid for single-parameter lambdas, or should we enforce _ in that case?

I agree 100%. For one-parameter lambdas, both _ and _1 are acceptable

> fail MathError.DivisionByZero

I LOVE that `fail` is a keyword distinct from `return`. This is awesome.

> B. Illegal. You must use ! or else.

I like this

> We're leaving the compiler to determine the set of possible failures.

Let's make something more consistent... Let's assume there is a special Error trait, and all errors defined with the `error` keyword implicitly implement this trait (or interface, or whatever we decide to call it).
Then, when you say "Int!", it's an alias for "Int!Error", which means "might return an error of unspecified type"

> My preference is Option B. Inference by default, explicit constraints when desired.

I agree with this

> I think we should make it easy to convert low-level errors into domain-specific errors.

Yes, but this is already possible with the current syntax, isn't it?

> Question 6: Should else exclusively handle failures, with ?? handling nullability, or should else handle both?

I actually like `else` for both, and there's no ambiguity (or at least there is not in most cases): `else` for `null` takes a value, where as `else` for failures takes a lambda

> Question 7: Do you prefer and, or, not or &&, ||, ! for boolean operations?
> I'm leaning toward the keywords, particularly now that ! has such an important role in error handling.

Yes, keywords

> Question 8: How do you feel about :: for static methods? Would you want the distinction to be visible at the call site too?

I love this. And yes, it should be explicit at call site.

> let lambda = { -> 42 }

I said this before but let's use fat arrows for lambdas, so it's { => 42 }

> Question 9: Are you happy with {} representing an empty map in expression position, provided the compiler can infer its key and value types?

Yes, I agree

> let names = {
>     user.id: user.name,
>     admin.id: admin.name
> }

No, this is not supported

> And should this:
> let user = {
>     name: "Alice",
>     age: 30
> }
> Represent string keys "name" and "age", like JavaScript, or reference variables called name and age?
> I'd strongly favour the latter. String keys should always be quoted, and maps should remain distinct from structs.

None. This is invalid syntax. It should be:

let user = {
  "name": "Alice",
  "age": 30
}

(although I don't see how this is possible: they values are of different types and the type system would reject this)

> Question 10: Should Unit be explicitly declared? And how would you like a fallible function that doesn't return a meaningful value to look?

No, let's say it should not be explicitly declared. But for consistency the syntax for a fallible function that returns Unit is:

fn save(user: User) -> ! {
// ...
}

> I'd strongly suggest that Solas always returns from the innermost function or lambda.

I'd like this but it's inconsistent with fallible types. E.g.

fn doSomething() -> Int {
  let result = divide(1, 0) else { error =>
      // This would set the value of `result` instead of returning from the outermost function
      return 0
  }
}

Let's think about this.

> If we choose mandatory error handling

To be clear, I don't mean that "error handling is mandatory". I mean that "Extracting a value from a fallible type introduces mandatory error handling". In this sense, there is no `.isSuccess`, `.isError`, `.unwrap`, etc. The syntax is:

let result = divide(1, 0)    // Type Int!
// do stuff
let double = (result else { 0 }) * 2

(although I agree this is not the best syntax)

> Question 11: Should return and ! inside a lambda always apply to the lambda itself?

Let's revisit this

> Question 12: Would you prefer separate functions like map and tryMap, or should higher-order functions automatically support fallible lambdas where appropriate?

No, based on my previous comment having a `List<User!>` is perfectly fine

> Personally, I think individual error declarations combined with inferred error sets could become one of Solas's most distinctive features.

I agree

This is my feedback. Let me know what outstanding issues/inconsistencies do you see

---

## Assistant

I think we're getting to a very interesting design. Your clarification about fallible types in particular changes how I think about Solas's type system, and I like where it's going.

There are a few genuine inconsistencies, a few ambiguities that we need to resolve, and some interesting opportunities for simplification.

## 1. Lambdas — I think we've got it

I completely agree about the fat arrow. We now have a clear distinction:

- `->` describes a return type.
- `=>` introduces a lambda body.

```solas
// Function type
let double: (Int) -> Int = { x => x * 2 }

// Explicit parameter type
let double = { x: Int => x * 2 }

// Explicit parameter and return types
let double = { (x: Int) -> Int => x * 2 }

// Multiline lambda
let double = { (x: Int) -> Int =>
    let result = x * 2
    result
}

// Zero-parameter lambda
let answer = { => 42 }

// Shorthand
numbers.map { _ * 2 }
numbers.map { _1 * 2 }
numbers.fold(0) { _1 + _2 }
```

And returning functions:

```solas
fn multiplier(factor: Int) -> (Int) -> Int {
    { x => x * factor }
}
```

Even fallible lambdas look good:

```solas
let parse = { (input: String) -> Int! =>
    if input.isEmpty() {
        fail EmptyInput
    }

    input.toInt()!
}
```

I think we can consider this mostly settled.

There's one remaining detail: should parentheses around lambda parameters be optional?

```solas
{ x, y => x + y }
{ (x, y) => x + y }
{ x: Int, y: Int => x + y }
{ (x: Int, y: Int) => x + y }
```

I'd allow omitting them unless an explicit return type is present, in which case they're required.

---

## 2. Fallible types — a much clearer model

Your clarification:

> Extracting a value from a fallible type introduces mandatory error handling.

This is a very important distinction.

We now effectively have two built-in type modifiers:

| Type | Meaning |
|---|---|
| `Int` | An integer |
| `Int?` | An integer or null |
| `Int!` | An integer or an error |
| `Int?!` | A nullable integer or an error |

They're part of the type system itself, rather than syntactic sugar for user-definable generic types.

```solas
let a: Int = 42
let b: Int? = null
let c: Int! = divide(10, 0)
```

All three are valid values that can be stored, passed as arguments, returned from functions, and placed in collections.

```solas
let results: List<Int!> = [
    divide(10, 2),
    divide(10, 0),
    divide(10, 5)
]
```

But:

```solas
let result = divide(10, 2)

println(result * 2)   // Compile-time error
println(result! * 2)  // OK inside a fallible function
```

This gives us a very useful separation:

- Errors are first-class values.
- Fallible types are first-class types.
- Extracting a successful value requires explicit handling.
- Failure propagation is explicit.
- No exceptions, unwrapping methods or result constructors.

I really like this.

However, this introduces several questions.

### 2.1. Can you implicitly promote a value to a fallible type?

```solas
let a: Int? = 42
let b: Int! = 42
```

I think both should be legal.

This is already necessary for our desired function syntax:

```solas
fn divide(a: Int, b: Int) -> Int! {
    if b == 0 {
        fail DivisionByZero
    }

    a / b
}
```

The final expression is an `Int`, but the declared return type is `Int!`.

The natural rule would be:

```text
T  →  T?     Allowed
T  →  T!     Allowed

T? →  T      Requires explicit extraction
T! →  T      Requires explicit extraction
```

But what about constructing a failed value directly?

```solas
let result: Int! = DivisionByZero
```

I don't think this should be allowed. An error is a value in its own right, so we shouldn't conflate an error value with a failed computation.

Perhaps:

```solas
let result: Int! = failure(DivisionByZero)
```

Although that starts bringing us back toward Rust's `Err()`.

**Question 1:** Should it be possible to construct a failed value outside a function's `fail` statement, or should failed values only originate from fallible function calls?

This becomes relevant for testing, mocking, and manipulating collections of fallible values.

### 2.2. Can fallible values be returned directly?

Consider:

```solas
fn readConfig() -> String! {
    fs.read("config.json")
}
```

Compared with:

```solas
fn readConfig() -> String! {
    fs.read("config.json")!
}
```

Both produce the desired outcome, but through different mechanisms.

The first returns the fallible value directly.

The second extracts the value, propagating failure if necessary, and then implicitly promotes the successful string into a fallible return value.

I'd allow both, with a preference for the first when no further processing is necessary.

```solas
fn readConfig() -> String! {
    fs.read("config.json")
}

fn readTrimmedConfig() -> String! {
    fs.read("config.json")!.trim()
}
```

This is consistent with the idea that fallible types are first-class.

### 2.3. Can you silently discard errors?

This is a more consequential issue.

```solas
fn main() {
    fs.delete("important.txt")
    println("File deleted")
}
```

If `fs.delete()` returns `Unit!`, this code silently discards a possible failure.

Technically, we're not extracting the value, so under your current rules this could be legal.

I would strongly recommend making this a compile-time error.

If the developer genuinely doesn't care, they should express that intention:

```solas
fs.delete("temp.txt") else { err =>
    // Deliberately ignored
}
```

Or perhaps:

```solas
let _ = fs.delete("temp.txt")
```

Or even a dedicated discard expression:

```solas
discard fs.delete("temp.txt")
```

I'd prefer `let _ =` because we don't need another keyword.

**Question 2:** Should silently discarding a fallible value be forbidden, even though extracting it is not mandatory?

---

## 3. `Int!` versus `Int!Error` — there's a real inconsistency here

You said:

> When you say `Int!`, it's an alias for `Int!Error`, which means "might return an error of unspecified type"

And also:

> Inference by default, explicit constraints when desired.

These are two subtly different designs.

Consider:

```solas
error DivisionByZero
error Overflow

fn divide(a: Int, b: Int) -> Int! {
    if b == 0 {
        fail DivisionByZero
    }

    a / b
}
```

### Design A — Unspecified error type

`Int!` is exactly equivalent to `Int!Error`.

The caller knows that it could fail with any error.

```solas
let value = divide(10, 0) else { err =>
    // err: Error
    0
}
```

Even though the implementation only produces `DivisionByZero`, the caller cannot rely on that fact.

Therefore:

```solas
match err {
    DivisionByZero => 0
}
```

Is not exhaustive. You need:

```solas
match err {
    DivisionByZero => 0
    _ => fail err
}
```

### Design B — Inferred error type

`Int!` means the compiler infers the possible errors.

The effective signature becomes:

```solas
fn divide(a: Int, b: Int) -> Int!DivisionByZero
```

The caller knows exactly what errors to expect.

If we introduce overflow checking, the effective signature becomes:

```solas
fn divide(a: Int, b: Int) -> Int!(DivisionByZero | Overflow)
```

This enables exhaustive error handling.

### Design C — Distinguish inferred and unrestricted errors

We could support both:

```solas
// Compiler infers the possible errors
fn divide(a: Int, b: Int) -> Int!

// Any error is permitted
fn divide(a: Int, b: Int) -> Int!Error

// Only this specific error is permitted
fn divide(a: Int, b: Int) -> Int!DivisionByZero

// Only these errors are permitted
fn divide(a: Int, b: Int) -> Int!(DivisionByZero | Overflow)
```

In this design, `Error` is a special trait, as you proposed, but `Int!` and `Int!Error` aren't aliases.

Personally, I strongly favour C. It gives you the best of both worlds.

However, there's an important alternative: we could require explicit error types whenever you want that precision. In that case, Design A is perfectly consistent with your preference for explicit function signatures.

**Question 3:** Given the distinction, do you prefer `Int!` to mean *any error* or *the precise set of errors inferred by the compiler*?

I think this is probably the most important outstanding type system decision.

### Error declarations

Regardless of the above, I really like this:

```solas
error DivisionByZero

error InvalidInput(value: String)

error UserNotFound(id: Int)

error InvalidCredentials
```

Every declaration implicitly implements `Error`.

Errors could also have methods:

```solas
fn UserNotFound.message() -> String {
    "User {self.id} was not found"
}
```

We might even give the `Error` trait a default implementation of `message()` so developers don't need to write one for every error.

And yes, you're absolutely right about error transformation. We already have everything we need:

```solas
fn loadUser(id: Int) -> User! {
    database.find(id) else { err =>
        fail UserNotFound(id)
    }
}
```

Except that this brings us directly to our next problem.

---

## 4. `else`, lambdas and non-local returns

I think this is the biggest syntactic design problem we currently have.

Consider your example:

```solas
fn doSomething() -> Int {
    let result = divide(1, 0) else { error =>
        return 0
    }

    result * 2
}
```

If `{ error => ... }` is genuinely a lambda, and `return` always returns from the innermost function, then `return 0` returns from the lambda.

The function continues executing.

This might be surprising, and becomes even more problematic with `fail`.

```solas
fn loadUser(id: Int) -> User! {
    let user = database.find(id) else { err =>
        fail UserNotFound(id)
    }

    user
}
```

Does `fail` exit `loadUser`, or does it produce a failed lambda result?

We have several potential solutions.

### Option A — Special semantics for `else` handlers

Define an `else` handler as a **control-flow block**, not a lambda, even though it has similar syntax.

```solas
fn doSomething() -> Int {
    let result = divide(1, 0) else { err =>
        return 0
    }

    result * 2
}
```

Here `return` exits `doSomething`.

Whereas:

```solas
numbers.map { n =>
    if n < 0 {
        return 0
    }

    n * 2
}
```

Here `return` exits the lambda.

The compiler can distinguish these because `else` is a language construct.

This works, but I don't love having identical syntax with different semantics.

### Option B — Give error handlers a distinct binding syntax

For example:

```solas
fn doSomething() -> Int {
    let result = divide(1, 0) else err {
        println(err)
        return 0
    }

    result * 2
}
```

Or:

```solas
let result = divide(1, 0) else (err) {
    println(err)
    return 0
}
```

Now it's clearly a control-flow block, not a lambda.

This is similar to how `for` works:

```solas
for user in users {
    // ...
}
```

The block introduces a local variable, but doesn't introduce a function boundary.

Without capturing the error:

```solas
let result = divide(1, 0) else {
    return 0
}
```

And simple fallbacks:

```solas
let result = divide(1, 0) else 0
```

This also opens the door to some extremely nice syntax:

```solas
let user = findUser(id) else return

let config = loadConfig() else Config::default()

let value = parse(input) else fail InvalidInput(input)
```

No lambda or unnecessary braces required.

### Option C — Use a dedicated early return operator or keyword

Keep `else` as a genuine lambda, but provide a way to return from the enclosing named function.

```solas
let result = divide(1, 0) else { err =>
    return@doSomething 0
}
```

Kotlin-style labels.

I really don't like this. It introduces complexity precisely where we want simplicity.

### Option D — No `return` inside lambdas

Lambdas can only return their final expression. An explicit `return` always targets the enclosing named function.

This creates serious problems with escaping closures:

```solas
fn makeFunction() -> () -> Int {
    { =>
        return 42
    }
}
```

What happens when the lambda is executed after `makeFunction` has already returned?

Ruby has some complicated semantics around this. I'd avoid it.

### My preference: Option B

```solas
fn calculate() -> Int {
    let a = divide(10, 2) else 0

    let b = divide(20, 0) else err {
        println(err)
        return -1
    }

    a + b
}
```

This establishes an extremely simple rule:

**Only functions and lambdas introduce return boundaries. Control-flow blocks never do.**

It applies equally to `return`, `fail`, `!` and `?`.

**Question 4:** How do you feel about `else err { ... }` instead of `else { err => ... }`?

I think it resolves several problems simultaneously.

---

## 5. Using `else` for both nullable and fallible types

You proposed:

> `else` for `null` takes a value, whereas `else` for failures takes a lambda.

I like the intention, but there's an ambiguity when the nullable value is itself a function.

```solas
let callback: ((Int) -> Int)? = null

let transform = callback else { x => x * 2 }
```

Here the lambda is a fallback **value**, not an error handler.

Fortunately, the compiler knows the type of the left-hand side, so it can resolve this particular ambiguity.

The more interesting issue is this:

```solas
let result = divide(1, 0) else { 0 }
```

Under our lambda syntax rules, `{ 0 }` is a block, not a lambda.

A zero-parameter lambda would be:

```solas
let result = divide(1, 0) else { => 0 }
```

And a one-parameter lambda ignoring its argument would be:

```solas
let result = divide(1, 0) else { _ => 0 }
```

This is another reason I'm increasingly in favour of making `else` a control-flow operator rather than something that necessarily accepts a lambda.

We could unify the syntax:

```solas
// Nullable
let name = findName(id) else "Anonymous"

// Fallible
let number = parseInt(input) else 0

// Nullable with early return
let user = findUser(id) else return

// Fallible with early return
let config = loadConfig() else return

// Fallible with error capture
let config = loadConfig() else err {
    println(err)
    Config::default()
}
```

The fallback would always be lazily evaluated.

```solas
let config = loadConfig() else expensiveDefault()
```

`expensiveDefault()` is only called on failure.

### What happens with `User?!`?

```solas
fn findUser(id: Int) -> User?!
```

I propose that operators always act on the outermost type modifier.

```solas
let result = findUser(id)  // User?!
let user = result!         // User?
let existing = user?       // User
```

Likewise with `else`:

```solas
let user = findUser(id) else err {
    println("Database error: {err}")
    return
}

// user is User?

let existing = user else {
    println("User not found")
    return
}
```

Or:

```solas
let user = findUser(id)! else fail UserNotFound(id)
```

Beautifully concise, in my opinion.

**Question 5:** Would you be happy with `else` being a unified fallback operator for both fallible and nullable types, with optional error binding for fallible types?

---

## 6. Nested fallible and nullable types

Now that fallibility is a first-class type modifier, we need to decide whether these are legal:

```solas
Int??
Int!!
Int?!
Int!?
```

This might seem academic until we introduce generics.

Consider:

```solas
fn first<T>(items: List<T>) -> T? {
    // ...
}
```

What happens when `T` is already nullable?

```solas
let items: List<Int?> = [null, 1, 2]

let result = first(items)
```

Is the result `Int?` or `Int??`?

There are two distinct possibilities:

- The list was empty.
- The list contained `null` as its first element.

Those are semantically different.

Likewise:

```solas
fn execute<T>(operation: () -> T) -> T! {
    // ...
}
```

If `T` is already `Int!`, do we get `Int!!`?

### Option A — Flatten automatically

```text
Int??  → Int?
Int!!  → Int!
```

This is easier to write, but loses information. Kotlin effectively flattens nested nullability.

### Option B — Preserve nesting

```text
Int??  → Optional<Optional<Int>>
Int!!  → Fallible<Fallible<Int>>
```

Not literally those generic types, but conceptually.

More expressive, but potentially tedious.

### Option C — Treat nullability and fallibility differently

We could flatten nullability if `null` is simply an additional possible value, but preserve nested fallibility.

Or flatten nested failures into a union of possible errors.

```text
(Int!IoError)!ParseError → Int!(IoError | ParseError)
```

My instinct is to flatten both for simplicity, but this has real consequences for generic programming. Preserving nesting is the more principled choice if we want `first<T>` to behave uniformly for every `T`.

**Question 6:** Do you think distinguishing a missing value from a present-but-null value is important enough to support nested nullability? And should nested fallibility behave the same way?

---

## 7. Functional programming with fallible types

Your approach makes this much simpler than I originally thought.

```solas
let paths = [
    "alice.json",
    "bob.json",
    "charlie.json"
]

let users = paths.map { loadUser(_) }
```

The result is naturally:

```solas
List<User!>
```

No need for special support in `map`.

You can process each result:

```solas
for result in users {
    let user = result else err {
        println("Could not load user: {err}")
        continue
    }

    println(user.name)
}
```

This is another example where treating `else` as a control-flow block is useful. `continue` refers to the enclosing loop.

### What if I want to fail on the first error?

This is still a common use case.

```solas
fn loadUsers(paths: List<String>) -> List<User>! {
    paths.map { loadUser(_) }
}
```

This should fail type checking because:

```text
Expected: List<User>!
Found:    List<User!>
```

The types have different semantics.

We could provide a standard library method:

```solas
fn loadUsers(paths: List<String>) -> List<User>! {
    paths.map { loadUser(_) }.collect()
}
```

Where:

```solas
fn <T> List<T!>.collect() -> List<T>! {
    let values = MutableList<T>()

    for result in self {
        values.add(result!)
    }

    values.toList()
}
```

Alternatively:

```solas
paths.map { loadUser(_) }.sequence()
```

`sequence` is the established functional programming name for this transformation.

The downside is that with an eager `map`, all operations execute before `collect()` encounters the first failure.

We could also provide:

```solas
paths.tryMap { loadUser(_) }
```

Which stops immediately on the first failure.

These are standard library concerns rather than fundamental syntax concerns, so I think we can postpone them.

### An interesting consequence for `!` in lambdas

```solas
let users = paths.map { loadUser(_)! }
```

If `!` propagates from the innermost lambda, the lambda must itself be fallible.

Therefore, the result is still:

```solas
List<User!>
```

In this example, the `!` is redundant.

But here it's necessary:

```solas
let names = paths.map { path =>
    let user = loadUser(path)!
    user.name
}
```

Result:

```solas
List<String!>
```

I think this is entirely consistent, provided lambdas can infer their fallibility along with their return type.

---

## 8. Maps — key restrictions

You mentioned that this should be invalid:

```solas
let names = {
    user.id: user.name,
    admin.id: admin.name
}
```

And that this should be valid:

```solas
let names = {
    "alice": "Alice",
    "bob": "Bob"
}
```

I'd like to understand how far you want to take that restriction.

Should integer literal keys be allowed?

```solas
let statusCodes = {
    200: "OK",
    404: "Not Found",
    500: "Internal Server Error"
}
```

What about enum variants?

```solas
let colors = {
    Status.Active: "green",
    Status.Inactive: "gray"
}
```

What about interpolated strings?

```solas
let names = {
    "user-{id}": name
}
```

There are several possible rules:

- Only plain string literals.
- Any primitive literal.
- Any compile-time constant.
- Any expression with an appropriate key type.

I'm curious about your motivation for rejecting expressions as keys, because even if we disallow them in literals, we're likely to support them when manipulating maps:

```solas
let names = MutableMap<Int, String>()

names[user.id] = user.name
```

Restricting literals is certainly possible, but it does introduce an asymmetry between construction and modification.

**Question 7:** Is your objection specifically to unquoted identifiers, or do you want map literals to be restricted to literal keys? Should non-string map keys be supported?

### Heterogeneous maps

And yes, you're absolutely right:

```solas
let user = {
    "name": "Alice",
    "age": 30
}
```

I'd make this a type inference error by default.

Some languages would infer `Map<String, Any>`, but I'm not convinced we should implicitly widen unrelated types to `Any`. That can hide mistakes.

If we eventually support a universal supertype, explicit declarations could permit it:

```solas
let user: Map<String, Any> = {
    "name": "Alice",
    "age": 30
}
```

But a struct is a much better representation of that particular data.

---

## 9. `Unit` and fallible functions

I like your proposal:

```solas
fn greet(name: String) {
    println("Hello, {name}!")
}

fn save(user: User) -> ! {
    database.insert(user)!
}
```

We can establish these equivalences:

```solas
fn greet()                // -> Unit
fn greet() -> Unit        // Explicit equivalent

fn save() -> !            // -> Unit!
fn save() -> Unit!        // Explicit equivalent
```

And if explicit error constraints are supported:

```solas
fn save() -> !DatabaseError
```

This looks good to me.

But what about function types?

```solas
fn execute(action: () -> Unit) {
    action()
}
```

```solas
fn execute(action: () -> !) -> ! {
    action()!
}
```

I'd allow `() -> !` as a shorthand for `() -> Unit!`, but require `() -> Unit` for non-fallible function types, because `()` by itself doesn't sufficiently communicate that it's a function.

Another detail:

```solas
fn save(user: User) -> ! {
    if user.isValid() {
        return
    }

    fail InvalidUser
}
```

A bare `return` here means successful completion.

I don't see any inconsistencies with this syntax.

---

## 10. A few lexical and grammatical ambiguities

These aren't necessarily problems with the language design, but they're things we should consider before implementing a parser.

### Trailing lambdas versus control-flow blocks

```solas
if users.any { _.active } {
    println("Found active users")
}
```

Which braces belong to the function call and which belong to the `if`?

This particular example is understandable to us, but consider:

```solas
if isReady {
    start()
}
```

Is this an `if` condition or a function accepting a trailing lambda?

Our explicit `=>` and placeholder rules help considerably, but there are still tricky cases.

One solution is to require parentheses around conditions containing trailing lambdas:

```solas
if (users.any { _.active }) {
    println("Found active users")
}
```

Another is to define grammar rules that distinguish them based on the contents of the braces.

I'd try to avoid mandatory parentheses wherever possible.

### Are function call parentheses mandatory?

Because you mentioned liking Ruby:

```solas
println("Hello")
```

Versus:

```solas
println "Hello"
```

And:

```solas
let result = add 1, 2
```

I would strongly prefer mandatory parentheses, with trailing lambdas as the only exception.

```solas
numbers.map { _ * 2 }
numbers.fold(0) { _1 + _2 }
```

This makes it straightforward to distinguish between referencing a function and calling it:

```solas
let f = getUser
let user = getUser()
```

### Match arrows

Now that we're using `=>` for lambda bodies, I'd suggest also using it for match branches:

```solas
match shape {
    Circle(radius) => PI * radius * radius
    Rectangle(w, h) => w * h
}
```

This makes the more general rule:

- `->` introduces a return type.
- `=>` introduces the expression associated with parameters or a pattern.

**Question 8:** Are you happy with mandatory function call parentheses, except for trailing lambdas, and `=>` for match branches?

---

## 11. What Solas currently looks like

Assuming some of the proposals above, here's a reasonably complete example of the current language.

```solas
import std.fs
import std.json

error UserNotFound(id: Int)
error InvalidAge(age: Int)
error InvalidEmail(email: String)
error InvalidUserFile(path: String)

struct User {
    id: Int
    name: String
    age: Int
    email: String
    active: Bool = true
}

fn User.isAdult() -> Bool = self.age >= 18

fn User.validate() -> ! {
    if self.age < 0 {
        fail InvalidAge(self.age)
    }

    if not self.email.contains("@") {
        fail InvalidEmail(self.email)
    }
}

fn User::fromFile(path: String) -> User! {
    let content = fs.read(path)!

    let user = json.decode<User>(content) else {
        fail InvalidUserFile(path)
    }

    user.validate()!

    user
}

fn findUser(users: List<User>, id: Int) -> User? {
    users.find { _.id == id }
}

fn requireUser(users: List<User>, id: Int) -> User! {
    findUser(users, id) else fail UserNotFound(id)
}

fn activeAdults(users: List<User>) -> List<User> {
    users
        .filter { _.active and _.isAdult() }
        .sortedBy { _.name }
}

fn multiplier(factor: Int) -> (Int) -> Int {
    { x => x * factor }
}

fn main() -> ! {
    let paths = [
        "alice.json",
        "bob.json",
        "charlie.json"
    ]

    let results = paths.map { User::fromFile(_) }

    for result in results {
        let user = result else err {
            println("Could not load user: {err}")
            continue
        }

        println("{user.name} <{user.email}>")
    }

    let double = multiplier(2)

    let numbers = [1, 2, 3, 4, 5]

    let sum = numbers
        .map(double)
        .filter { _ > 4 }
        .fold(0) { _1 + _2 }

    println("Sum: {sum}")
}
```

I think this is becoming quite a beautiful language.

---

## Outstanding decisions

To summarize, these are the things I think we should resolve next, in order of importance.

| # | Decision | My recommendation |
|---|---|---|
| 1 | Constructing failed values directly | Allow explicit construction, syntax TBD |
| 2 | Silently discarded failures | Compile-time error |
| 3 | Meaning of `Int!` | Inferred error set; `Int!Error` for unrestricted errors |
| 4 | Error handler syntax | `else err { ... }` as a control-flow block |
| 5 | Unified fallback operator | `else` for both nullable and fallible values |
| 6 | Nested nullability and fallibility | Preserve nesting initially |
| 7 | Map key restrictions | Support arbitrary typed keys |
| 8 | Function calls and match branches | Mandatory parentheses except trailing lambdas; `=>` for matches |

There are also some larger topics we haven't really explored yet, which I'd like to discuss once we've settled these:

- **Mutability and reference semantics:** Does assigning a struct copy it or share it? Can immutable bindings refer to mutable objects?
- **Traits and generics:** Explicit conformance, generic constraints, default implementations, associated types.
- **Type equality and conversions:** Numeric conversions, structural equality, universal supertypes.
- **Constructors:** Generated constructors, named arguments, positional arguments, validation.
- **Destructuring and pattern matching:** How powerful should patterns be?
- **Visibility and modules:** File-level, module-level and package-level visibility.
- **Semicolons and newlines:** How to separate expressions without introducing surprising parsing rules.

Of everything we've discussed so far, I think **making nullability and fallibility parallel, built-in concepts, with explicit extraction and propagation, is the strongest design idea in Solas**. It has the potential to make error handling feel like a natural part of writing expressions rather than an interruption to the program's logic.

---

## User

Let me go a bit off a tangent here. It seems like a lot of the ambiguity in the syntax is because we are using brackets ({}) for both functions/lambdas bodies and control flow. What if we had a different syntax for each? Keep brackets for functions and lambdas and perhaps something else for control flow (if, for, etc). What do you think? What options do I have? How would they look like?

---

## Assistant

I think this is a very worthwhile tangent to explore. In fact, given your appreciation for Ruby, I think there's an opportunity to give Solas a distinctive syntax here.

There's also a conceptual distinction that might justify different syntax, beyond simply resolving parsing ambiguities:

- **Functions and lambdas introduce execution boundaries.** They establish a new context for `return`, `fail`, `!` and `?`.
- **Control-flow constructs introduce lexical scopes.** They don't establish new execution boundaries.

Having a visual distinction between these two concepts could make the language easier to reason about.

Let's explore some alternatives. I'll use approximately the same examples throughout so we can compare how they feel.

## Option A — Ruby-style `end`

Keep curly braces for functions and lambdas, but use `end` for control flow.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1
        return 1
    end

    n * factorial(n - 1)
}
```

```solas
fn describe(age: Int) -> String {
    if age < 13
        "Child"
    else if age < 18
        "Teenager"
    else
        "Adult"
    end
}
```

```solas
fn printUsers(users: List<User>) {
    for user in users
        if user.active
            println(user.name)
        end
    end
}
```

With lambdas:

```solas
fn activeUsers(users: List<User>) -> List<User> {
    users.filter { user =>
        if user.banned
            return false
        end

        user.active
    }
}
```

And error handling:

```solas
fn loadConfig(path: String) -> Config {
    let content = fs.read(path) else err
        println("Could not read configuration: {err}")
        return Config::default()
    end

    json.decode<Config>(content) else Config::default()
}
```

Pattern matching:

```solas
fn area(shape: Shape) -> Float {
    match shape
        Circle(r) => PI * r * r
        Rectangle(w, h) => w * h
        Square(s) => s * s
    end
}
```

### What I like

- Very little punctuation.
- Visually distinguishes functions from control flow.
- Familiar to Ruby, Lua and Elixir developers.
- Works well with expression-oriented syntax.
- No indentation dependency.

### What I don't like

- The beginning of a control-flow body is somewhat implicit.
- Several nested `end` statements can be difficult to associate with their respective constructs.
- We'd need to define fairly precise rules around newlines.

```solas
fn process(users: List<User>) {
    for user in users
        if user.active
            for order in user.orders
                if order.pending
                    processOrder(order)
                end
            end
        end
    end
}
```

Although, to be fair, nested closing braces have exactly the same problem.

---

## Option B — Lua-style `then`, `do`, `end`

Similar to the previous option, but explicitly delimit the beginning of each body.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 then
        return 1
    end

    n * factorial(n - 1)
}
```

```solas
fn describe(age: Int) -> String {
    if age < 13 then
        "Child"
    else if age < 18 then
        "Teenager"
    else
        "Adult"
    end
}
```

Loops:

```solas
fn printUsers(users: List<User>) {
    for user in users do
        if user.active then
            println(user.name)
        end
    end
}
```

```solas
while counter < 10 do
    println(counter)
    counter += 1
end
```

This also completely resolves the trailing lambda ambiguity:

```solas
if users.any { _.active } then
    println("Found active users")
end
```

And it reads quite naturally for more complicated conditions:

```solas
if user.active and not user.banned then
    grantAccess(user)
else
    denyAccess(user)
end
```

### Single-line expressions

This is where this syntax gets particularly interesting.

```solas
let max = if a > b then a else b end
```

Or, if we allow single-line expressions to omit `end`:

```solas
let max = if a > b then a else b
```

```solas
let status = if user.active then "Active" else "Inactive"
```

```solas
fn abs(n: Int) -> Int = if n < 0 then -n else n
```

That last one is quite beautiful, in my opinion.

### Error handling

```solas
let config = loadConfig(path) else err do
    println(err)
    Config::default()
end
```

Or we could use a binding keyword:

```solas
let config = loadConfig(path) else as err
    println(err)
    Config::default()
end
```

### What I like

- Grammatically very clear.
- No confusion between trailing lambdas and control-flow bodies.
- Reads naturally with `and`, `or`, `not`.
- Excellent syntax for expression-oriented conditionals.

### What I don't like

- More keywords.
- Slightly more verbose.
- `else err do` doesn't feel particularly natural.

---

## Option C — Python-style indentation

Keep braces for functions and lambdas, but use indentation for control flow.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1:
        return 1

    n * factorial(n - 1)
}
```

```solas
fn describe(age: Int) -> String {
    if age < 13:
        "Child"
    else if age < 18:
        "Teenager"
    else:
        "Adult"
}
```

```solas
fn printUsers(users: List<User>) {
    for user in users:
        if user.active:
            println(user.name)
}
```

With functional programming:

```solas
fn activeUsers(users: List<User>) -> List<User> {
    users.filter { user =>
        if user.banned:
            return false

        user.active
    }
}
```

Error handling:

```solas
fn loadUser(id: Int) -> User! {
    let user = database.find(id) else err:
        println(err)
        fail UserNotFound(id)

    if not user.active:
        fail InactiveUser(id)

    user
}
```

Pattern matching:

```solas
fn area(shape: Shape) -> Float {
    match shape:
        Circle(r) => PI * r * r
        Rectangle(w, h) => w * h
        Square(s) => s * s
}
```

### What I like

- Extremely clean.
- No closing delimiter noise for control flow.
- Functions and lambdas have visually obvious boundaries.
- Particularly good for deeply nested code.

Compare:

```solas
fn process(users: List<User>) {
    for user in users:
        if user.active:
            for order in user.orders:
                if order.pending:
                    processOrder(order)
}
```

### What I don't like

- Mixing significant whitespace with explicit braces feels a little inconsistent.
- Copying, pasting and reformatting code becomes more consequential.
- Multiline expressions require special consideration.
- More complicated lexer implementation.

Personally, if we were going to introduce significant whitespace, I'd be tempted to go all the way and remove braces everywhere. But that contradicts one of your original requirements.

I wouldn't discard this option, though. It looks better than I expected.

---

## Option D — Square brackets for control flow

This is a more unconventional alternative.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 [
        return 1
    ]

    n * factorial(n - 1)
}
```

```solas
fn describe(age: Int) -> String {
    if age < 13 [
        "Child"
    ] else if age < 18 [
        "Teenager"
    ] else [
        "Adult"
    ]
}
```

```solas
fn printUsers(users: List<User>) {
    for user in users [
        if user.active [
            println(user.name)
        ]
    ]
}
```

With lambdas:

```solas
users.filter { user =>
    if user.banned [
        return false
    ]

    user.active
}
```

Error handling:

```solas
let config = loadConfig(path) else err [
    println(err)
    Config::default()
]
```

I actually don't hate how this looks, but there's a major problem.

We're already using square brackets for lists and indexing.

```solas
if users[0].active [
    println(users[0].name)
]
```

Consider:

```solas
if condition [0]
```

Are we indexing `condition` or returning `0` from an `if` body?

We'd probably need mandatory parentheses around conditions or whitespace-sensitive parsing rules.

It feels like we'd be moving the ambiguity rather than eliminating it.

---

## Option E — Parentheses for control-flow bodies

Inspired a little by OCaml and other expression-oriented languages.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 then (
        return 1
    )

    n * factorial(n - 1)
}
```

```solas
fn describe(age: Int) -> String {
    if age < 13 then (
        "Child"
    ) else if age < 18 then (
        "Teenager"
    ) else (
        "Adult"
    )
}
```

```solas
for user in users do (
    if user.active then (
        println(user.name)
    )
)
```

Error handling:

```solas
let config = loadConfig(path) else (
    println("Could not load configuration")
    Config::default()
)
```

An interesting possibility is to make parentheses represent **general-purpose grouping of expressions**, including sequences of expressions.

```solas
let result = (
    let x = 10
    let y = 20

    x + y
)
```

This would allow us to reserve curly braces for lambdas, functions, and map literals.

We could then establish a simple rule: a control-flow construct accepts an expression as its body. If you need multiple expressions, group them with parentheses.

```solas
if condition then println("Yes")
```

```solas
if condition then (
    println("Yes")
    performAction()
)
```

```solas
let max = if a > b then a else b
```

It's surprisingly consistent conceptually, although visually I'm not completely sold on it.

---

## Option F — Colon and `end`

This combines Python's explicit body delimiter with Ruby's explicit closing keyword.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1:
        return 1
    end

    n * factorial(n - 1)
}
```

```solas
fn describe(age: Int) -> String {
    if age < 13:
        "Child"
    else if age < 18:
        "Teenager"
    else:
        "Adult"
    end
}
```

```solas
fn printUsers(users: List<User>) {
    for user in users:
        if user.active:
            println(user.name)
        end
    end
}
```

```solas
if users.any { _.active }:
    println("Found active users")
end
```

Error handling:

```solas
let config = loadConfig(path) else err:
    println("Could not load configuration: {err}")
    Config::default()
end
```

Pattern matching:

```solas
fn area(shape: Shape) -> Float {
    match shape:
        Circle(r) => PI * r * r
        Rectangle(w, h) => w * h
        Square(s) => s * s
    end
}
```

This has several nice properties:

- No significant whitespace.
- No need for `then` and `do` keywords.
- Unambiguous opening and closing delimiters.
- Only one additional keyword, `end`.
- Consistent syntax across control-flow constructs.

And single-line expressions could look like:

```solas
let max = if a > b: a else: b
```

Although I find `then` more readable here.

The main disadvantage is that it feels like we're paying the syntactic cost of both Python and Ruby.

---

## Option G — Explicit closing keywords

Inspired by languages such as Ada, Bash and older structured programming languages.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 then
        return 1
    endif

    n * factorial(n - 1)
}
```

```solas
fn process(users: List<User>) {
    for user in users do
        if user.active then
            for order in user.orders do
                if order.pending then
                    processOrder(order)
                endif
            endfor
        endif
    endfor
}
```

Or with separated keywords:

```solas
fn process(users: List<User>) {
    for user in users do
        if user.active then
            for order in user.orders do
                if order.pending then
                    processOrder(order)
                end if
            end for
        end if
    end for
}
```

Pattern matching:

```solas
match shape
    Circle(r) => PI * r * r
    Rectangle(w, h) => w * h
end match
```

The advantage is that it's very easy to determine what is being closed, and the parser can potentially produce excellent error messages.

The disadvantage is that we're moving away from the low-boilerplate language you want.

I'd probably discard this one.

---

## Option H — Keep braces, but introduce control-flow delimiters

Before abandoning braces for control flow, there's another possibility worth considering.

Perhaps braces themselves aren't the problem. Perhaps the problem is that we don't explicitly indicate **where the condition ends and the body begins**.

We could keep curly braces everywhere and introduce `then` and `do`.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 then {
        return 1
    }

    n * factorial(n - 1)
}
```

```solas
for user in users do {
    if user.active then {
        println(user.name)
    }
}
```

This resolves the ambiguity:

```solas
if users.any { _.active } then {
    println("Found active users")
}
```

But importantly, it would allow control-flow constructs to take arbitrary expressions, with braces used only when multiple expressions are necessary.

```solas
let max = if a > b then a else b
```

```solas
if not user.active then return
```

```solas
if age < 0 then fail InvalidAge(age)
```

```solas
for user in users do println(user.name)
```

```solas
while running do processNext()
```

For longer bodies:

```solas
if not user.active then {
    println("Inactive user")
    return
}
```

```solas
for user in users do {
    let name = user.name.uppercase()
    println(name)
}
```

This could give us a fundamental grammar rule:

```text
if <expression> then <expression> else <expression>

for <binding> in <expression> do <expression>

while <expression> do <expression>
```

And since blocks are themselves expressions, the syntax falls out naturally.

This is arguably the most consistent option from a language design perspective.

However, we still have the distinction between block expressions and lambdas to resolve.

---

## Option I — A dedicated block syntax using `do ... end`

This might be my favourite alternative for conceptual simplicity, even though you previously weren't keen on `do` for standalone blocks.

What if we reserve curly braces **exclusively for function bodies, lambdas, and data declarations/literals**, and use `do ... end` for ordinary executable blocks?

```solas
let result = do
    let x = 10
    let y = 20

    x + y
end
```

```solas
let calculate = { =>
    let x = 10
    let y = 20

    x + y
}
```

Now there's absolutely no ambiguity about the difference between these two expressions.

Control flow could uniformly use `do`:

```solas
if user.active do
    println(user.name)
end
```

```solas
for user in users do
    println(user.name)
end
```

```solas
while running do
    processNext()
end
```

```solas
match shape do
    Circle(r) => PI * r * r
    Rectangle(w, h) => w * h
end
```

And fallbacks:

```solas
let config = loadConfig(path) else do
    println("Using default configuration")
    Config::default()
end
```

With an error binding:

```solas
let config = loadConfig(path) else err do
    println(err)
    Config::default()
end
```

Alternatively, we use `then` specifically for `if`, because it reads more naturally.

The important benefit is that **every standalone executable `{ ... }` expression that isn't a map is now a lambda**.

```solas
let a = { 42 }       // Zero-parameter lambda
let b = { _ * 2 }    // Single-parameter lambda
let c = { _1 + _2 }  // Two-parameter lambda
```

We could even reconsider whether `{ => 42 }` needs the arrow, since we've removed the ordinary block ambiguity.

Although keeping it might still be desirable for clarity.

---

# Comparing the options in real code

I think looking at a slightly more realistic example is useful. Small examples often conceal the disadvantages of a syntax.

Let's write a function that processes a collection of users, handles errors, filters invalid entries, and computes a result.

### Current Solas syntax

```solas
fn processUsers(paths: List<String>) -> List<User>! {
    let users = MutableList<User>()

    for path in paths {
        let user = User::fromFile(path) else err {
            println("Skipping {path}: {err}")
            continue
        }

        if not user.active {
            continue
        }

        if user.age < 0 {
            fail InvalidAge(user.age)
        }

        users.add(user)
    }

    users
        .filter { _.isAdult() }
        .sortedBy { _.name }
}
```

### Ruby-style

```solas
fn processUsers(paths: List<String>) -> List<User>! {
    let users = MutableList<User>()

    for path in paths
        let user = User::fromFile(path) else err
            println("Skipping {path}: {err}")
            continue
        end

        if not user.active
            continue
        end

        if user.age < 0
            fail InvalidAge(user.age)
        end

        users.add(user)
    end

    users
        .filter { _.isAdult() }
        .sortedBy { _.name }
}
```

### Lua-style

```solas
fn processUsers(paths: List<String>) -> List<User>! {
    let users = MutableList<User>()

    for path in paths do
        let user = User::fromFile(path) else err do
            println("Skipping {path}: {err}")
            continue
        end

        if not user.active then
            continue
        end

        if user.age < 0 then
            fail InvalidAge(user.age)
        end

        users.add(user)
    end

    users
        .filter { _.isAdult() }
        .sortedBy { _.name }
}
```

### Indentation-based

```solas
fn processUsers(paths: List<String>) -> List<User>! {
    let users = MutableList<User>()

    for path in paths:
        let user = User::fromFile(path) else err:
            println("Skipping {path}: {err}")
            continue

        if not user.active:
            continue

        if user.age < 0:
            fail InvalidAge(user.age)

        users.add(user)

    users
        .filter { _.isAdult() }
        .sortedBy { _.name }
}
```

### Expression-oriented with `then`, `do` and braces

```solas
fn processUsers(paths: List<String>) -> List<User>! {
    let users = MutableList<User>()

    for path in paths do {
        let user = User::fromFile(path) else err {
            println("Skipping {path}: {err}")
            continue
        }

        if not user.active then continue

        if user.age < 0 then fail InvalidAge(user.age)

        users.add(user)
    }

    users
        .filter { _.isAdult() }
        .sortedBy { _.name }
}
```

### Expression-oriented with `then`, `do` and `end`

If we distinguish single-line and multiline bodies using newlines:

```solas
fn processUsers(paths: List<String>) -> List<User>! {
    let users = MutableList<User>()

    for path in paths do
        let user = User::fromFile(path) else err do
            println("Skipping {path}: {err}")
            continue
        end

        if not user.active then continue

        if user.age < 0 then fail InvalidAge(user.age)

        users.add(user)
    end

    users
        .filter { _.isAdult() }
        .sortedBy { _.name }
}
```

I find this last one particularly attractive.

---

# Another opportunity: Ruby-style postfix conditionals

Since we're exploring control-flow syntax, there's something else from Ruby that might fit Solas very well.

```solas
return if not user.active
```

```solas
fail InvalidAge(age) if age < 0
```

```solas
continue if user.banned
```

```solas
break if counter >= 10
```

Compared with:

```solas
if not user.active then return
```

```solas
if age < 0 then fail InvalidAge(age)
```

Both are quite readable.

This would let us write:

```solas
fn divide(a: Int, b: Int) -> Int! {
    fail DivisionByZero if b == 0

    a / b
}
```

```solas
fn User.validate() -> ! {
    fail InvalidAge(self.age) if self.age < 0
    fail InvalidEmail(self.email) if not self.email.contains("@")
}
```

```solas
fn factorial(n: Int) -> Int {
    return 1 if n <= 1

    n * factorial(n - 1)
}
```

I think this is lovely.

However, it introduces another way of expressing the same operation. We should consider whether the readability improvement justifies the additional grammar.

We could restrict postfix conditionals to control-transfer expressions:

```solas
return value if condition
fail error if condition
break if condition
continue if condition
```

Rather than allowing arbitrary expressions:

```solas
println("Hello") if condition
```

That would make guard clauses a distinct language feature.

---

# My recommendation

If I were designing Solas with your preferences, I'd seriously consider these three finalists:

| | Ruby-style | Lua-style | Expression-oriented braces |
|---|---|---|---|
| Condition | `if x` | `if x then` | `if x then {` |
| For loop | `for x in xs` | `for x in xs do` | `for x in xs do {` |
| While loop | `while x` | `while x do` | `while x do {` |
| Closing delimiter | `end` | `end` | `}` |
| Significant indentation | No | No | No |
| Explicit body delimiter | No | Yes | Yes |
| Distinguishes lambda bodies visually | Yes | Yes | Partially |
| Trailing lambda parsing | More complex | Straightforward | Straightforward |
| Punctuation | Minimal | Minimal | Moderate |

My personal preference is a variation of **Option B — Lua-style control flow, Kotlin-style lambdas, Rust-style function declarations**.

Something like this:

```solas
error DivisionByZero
error InvalidAge(age: Int)

struct User {
    name: String
    age: Int
    active: Bool
}

fn User.isAdult() -> Bool = self.age >= 18

fn User.validate() -> ! {
    if self.age < 0 then
        fail InvalidAge(self.age)
    end
}

fn divide(a: Int, b: Int) -> Int! {
    if b == 0 then
        fail DivisionByZero
    end

    a / b
}

fn multiplier(factor: Int) -> (Int) -> Int {
    { x => x * factor }
}

fn describe(user: User) -> String {
    if not user.active then
        "Inactive"
    else if user.isAdult() then
        "Adult"
    else
        "Minor"
    end
}

fn main() -> ! {
    let users = loadUsers("users.json")!

    let adults = users
        .filter { _.active and _.isAdult() }
        .sortedBy { _.name }

    for user in adults do
        println("{user.name}: {describe(user)}")
    end

    let result = divide(10, 0) else err do
        println("Calculation failed: {err}")
        0
    end

    println("Result: {result}")
}
```

There's something appealing about this combination. It feels like a statically typed Ruby with functional programming features, rather than another member of the C syntax family.

And there's a particularly nice semantic property we could establish:

```solas
// Function boundary
fn example() -> Int {
    // ...
}

// Function boundary
let example = { =>
    // ...
}

// Ordinary scope
do
    // ...
end
```

**Braces introduce callable bodies. Keywords introduce control flow.**

Structs, enums, traits and map literals could still use braces, of course, since none of those are executable control-flow blocks.

---

## A few questions for you

**1. Do you like the visual combination of braces and `end`?**

```solas
fn example() {
    if condition then
        performAction()
    end
}
```

Or does mixing two different families of syntax feel inconsistent?

**2. Which conditional syntax do you find most attractive?**

```solas
// A
if condition
    action()
end

// B
if condition then
    action()
end

// C
if condition:
    action()
end

// D
if condition:
    action()

// E
if condition then {
    action()
}
```

**3. How do you feel about significant whitespace?** Is that something you fundamentally dislike, or would you be open to it if it resulted in cleaner code?

**4. What do you think about single-expression control flow?**

```solas
let max = if a > b then a else b

if not valid then return

if age < 0 then fail InvalidAge(age)

for user in users do println(user.name)
```

**5. What do you think about Ruby-style postfix conditions?**

```solas
return if not valid

fail InvalidAge(age) if age < 0
```

**6. If we eliminate ordinary executable blocks from curly braces, would you reconsider the zero-parameter lambda syntax?**

```solas
let answer = { 42 }
```

Versus:

```solas
let answer = { => 42 }
```

I think the first one becomes much more compelling if `{ 42 }` can unambiguously be a lambda.

And finally, I'd be interested in whether your motivation for separating the syntaxes is primarily **making the grammar less ambiguous for the compiler**, or **making the semantics more obvious to the programmer**. They are both worthwhile goals, but they might lead us towards different solutions.

---

## User

I think "Expression-oriented braces" is by far the nicest approach

---

## Assistant

I agree. I think it gives us the best balance between readability, consistency, and expressiveness without moving too far away from the original vision of Solas.

And there's a particularly elegant principle behind it:

**Control-flow constructs accept expressions. Blocks are simply expressions containing other expressions.**

This means we don't really need separate grammatical constructs for single-line and multiline control flow.

Let's explore what that would look like across the language.

## 1. Conditionals

```solas
let max = if a > b then a else b

let status = if user.active then "Active" else "Inactive"

fn abs(n: Int) -> Int = if n < 0 then -n else n
```

With blocks:

```solas
if user.active then {
    println("User is active")
    grantAccess(user)
} else {
    println("User is inactive")
    denyAccess(user)
}
```

With multiple branches:

```solas
fn describe(age: Int) -> String {
    if age < 13 then {
        "Child"
    } else if age < 18 then {
        "Teenager"
    } else {
        "Adult"
    }
}
```

But we could also write:

```solas
fn describe(age: Int) -> String {
    if age < 13 then "Child"
    else if age < 18 then "Teenager"
    else "Adult"
}
```

No special syntax required. An `else if` is simply an `else` whose expression happens to be another `if`.

### Guard clauses

This is something I particularly like.

```solas
fn divide(a: Int, b: Int) -> Int! {
    if b == 0 then fail DivisionByZero

    a / b
}
```

```solas
fn User.validate() -> ! {
    if self.age < 0 then fail InvalidAge(self.age)
    if self.name.isEmpty() then fail EmptyName
    if not self.email.contains("@") then fail InvalidEmail(self.email)
}
```

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 then return 1

    n * factorial(n - 1)
}
```

I actually prefer this to Ruby's postfix conditionals. I don't think we need both.

## 2. Loops

The same principle applies to loops.

```solas
for user in users do println(user.name)
```

```solas
for user in users do {
    if not user.active then continue

    println(user.name)
}
```

```solas
while counter < 10 do counter += 1
```

```solas
while running do {
    let event = nextEvent()

    if event.isShutdown() then break

    process(event)
}
```

And trailing lambdas no longer introduce ambiguity:

```solas
for user in users.filter { _.active } do {
    println(user.name)
}
```

```solas
if users.any { _.isAdmin() } then {
    println("Administrator found")
}
```

```solas
while tasks.any { not _.completed } do {
    processNext()
}
```

For infinite loops, I'd probably keep:

```solas
loop {
    let command = readLine()

    if command == "exit" then break

    execute(command)
}
```

Since there's no condition, there's no ambiguity to resolve with `do`.

## 3. Pattern matching

We could apply the same principle using `=>` for individual branches.

```solas
fn area(shape: Shape) -> Float {
    match shape {
        Circle(r) => PI * r * r
        Rectangle(w, h) => w * h
        Square(s) => s * s
    }
}
```

Each branch accepts an expression, which can be a block:

```solas
fn describe(n: Int) -> String {
    match n {
        0 => "Zero"
        1 => "One"
        x if x < 0 => "Negative"
        x if x > 100 => {
            println("Large number: {x}")
            "Large"
        }
        _ => "Other"
    }
}
```

However, we still have the trailing lambda ambiguity with the expression being matched.

```solas
match users.find { _.active } {
    // ...
}
```

We could introduce a delimiter here too:

```solas
match shape with {
    Circle(r) => PI * r * r
    Rectangle(w, h) => w * h
    Square(s) => s * s
}
```

Or reuse `do`:

```solas
match shape do {
    Circle(r) => PI * r * r
    Rectangle(w, h) => w * h
    Square(s) => s * s
}
```

I personally prefer `with`. It reads more naturally and has precedent in functional languages such as OCaml and F#.

```solas
match users.find { _.active } with {
    null => println("No active users")
    user => println(user.name)
}
```

## 4. Error handling

This is where expression-oriented syntax really starts to shine.

### Simple fallback

```solas
let number = parseInt(input) else 0
```

### Complex fallback

```solas
let number = parseInt(input) else {
    println("Invalid number, using default")
    0
}
```

### Early return

```solas
let number = parseInt(input) else return 0
```

### Error transformation

```solas
let number = parseInt(input) else fail InvalidNumber(input)
```

### Loop control

```solas
for input in inputs do {
    let number = parseInt(input) else continue

    println(number)
}
```

### Error propagation

```solas
let number = parseInt(input)!
```

This is already quite expressive, and notice that none of these examples requires a lambda.

### Capturing the error

This is the one remaining syntax question.

We previously discussed:

```solas
let number = parseInt(input) else err {
    println(err)
    0
}
```

But given our new preference for explicit delimiters, we could consider the following.

**Option A — `else err do`**

```solas
let number = parseInt(input) else err do {
    println(err)
    0
}
```

**Option B — `else (err)`**

```solas
let number = parseInt(input) else (err) {
    println(err)
    0
}
```

**Option C — `else |err|`**

Inspired by Zig and Ruby.

```solas
let number = parseInt(input) else |err| {
    println(err)
    0
}
```

This also works nicely with single expressions:

```solas
let number = parseInt(input) else |err| fail InvalidNumber(err)
```

**Option D — `else err =>`**

```solas
let number = parseInt(input) else err => {
    println(err)
    0
}
```

Notice that this is different from a lambda:

```solas
// Lambda
{ err => println(err) }

// Error handler
else err => { println(err) }
```

The position of the binding relative to the braces distinguishes them.

This looks particularly nice with error transformation:

```solas
let user = database.find(id) else err => fail DatabaseError(err)
```

And it introduces an interesting consistency with pattern matching:

```solas
match err with {
    NotFound => Config::default()
    PermissionDenied => fail AccessDenied
}
```

I think **Option D might be my favourite**. The `=>` associates a binding or pattern with an expression, while curly braces around the entire lambda introduce the function boundary.

## 5. Nullable values

Exactly the same rules, except there's no error to capture.

```solas
let name = user.name else "Anonymous"
```

```solas
let user = findUser(id) else return
```

```solas
let user = findUser(id) else fail UserNotFound(id)
```

```solas
let user = findUser(id) else {
    println("User not found")
    return
}
```

And combinations of absence and failure:

```solas
fn requireUser(id: Int) -> User! {
    findUser(id)! else fail UserNotFound(id)
}
```

Assuming:

```solas
fn findUser(id: Int) -> User?!
```

It's remarkable how much we can express using only `!`, `?`, `else` and `fail`.

## 6. Blocks versus lambdas

With this approach, we can retain our previous syntax.

```solas
// Block
let result = {
    let x = 10
    x * 2
}

// Zero-parameter lambda
let calculate = { =>
    let x = 10
    x * 2
}

// Single-parameter lambda
let double = { x: Int =>
    x * 2
}

// Explicitly typed lambda
let double = { (x: Int) -> Int =>
    x * 2
}

// Shorthand lambda
numbers.map { _ * 2 }
```

And the semantics of `return` become straightforward:

```solas
fn example() -> Int {
    let value = divide(10, 0) else err => {
        println(err)
        return 42
    }

    value * 2
}
```

`return 42` exits `example`, because the error handler is a block.

Whereas:

```solas
fn example() -> List<Int> {
    [1, 2, 3].map { n =>
        if n == 2 then return 42

        n * 2
    }
}
```

This produces `[2, 42, 6]`, because the return exits the lambda.

The rule remains simple: **`return`, `fail`, `!` and `?` operate on the innermost function or lambda.** Ordinary blocks never change their target.

## 7. A potential issue with `else`

There's one grammatical ambiguity we should address before settling on this design.

We're now using `else` for two purposes:

```solas
let result = if condition then a else b
```

And:

```solas
let result = nullableValue else defaultValue
```

Consider:

```solas
let result = if condition then findUser(id) else defaultUser
```

Does this mean:

```solas
if condition then (findUser(id) else defaultUser)
```

Or:

```solas
(if condition then findUser(id) else defaultUser)
```

I'd establish a precedence rule that an unmatched `if` takes priority over a fallback `else`.

If you want the other interpretation, use parentheses:

```solas
if condition then (findUser(id) else defaultUser)
```

Or a block:

```solas
if condition then {
    findUser(id) else defaultUser
}
```

We should also establish that an `if` without an `else` produces `Unit`, which makes this particular ambiguity easier to detect through type checking.

This is manageable, but worth considering.

## 8. The emerging grammar

What I particularly like about this direction is that we can describe a significant portion of the language with a relatively small number of rules.

```text
if <condition> then <expression> [else <expression>]

for <binding> in <expression> do <expression>

while <condition> do <expression>

loop <block>

match <expression> with {
    <pattern> => <expression>
    ...
}

<expression> else <expression>

<expression> else <binding> => <expression>
```

Everything composes.

```solas
let result = if valid then calculate() else defaultValue
```

```solas
let result = calculate() else {
    if useDefault then defaultValue
    else fail CalculationFailed
}
```

```solas
let result = calculate() else err => match err with {
    DivisionByZero => 0
    Overflow => Int::MAX
    _ => fail err
}
```

There's very little special-case syntax.

## 9. Putting it all together

Here's what I'd envision Solas looking like with this approach:

```solas
import std.fs
import std.json

error InvalidAge(age: Int)
error InvalidEmail(email: String)
error UserNotFound(id: Int)
error InvalidUserFile(path: String)

struct User {
    id: Int
    name: String
    age: Int
    email: String
    active: Bool = true
}

fn User.isAdult() -> Bool = self.age >= 18

fn User.validate() -> ! {
    if self.age < 0 then fail InvalidAge(self.age)

    if not self.email.contains("@") then {
        fail InvalidEmail(self.email)
    }
}

fn User::fromFile(path: String) -> User! {
    let content = fs.read(path)!

    let user = json.decode<User>(content)
        else fail InvalidUserFile(path)

    user.validate()!

    user
}

fn User.category() -> String {
    if not self.active then "Inactive"
    else if self.age < 18 then "Minor"
    else "Adult"
}

fn findUser(users: List<User>, id: Int) -> User? {
    users.find { _.id == id }
}

fn requireUser(users: List<User>, id: Int) -> User! {
    findUser(users, id) else fail UserNotFound(id)
}

fn main() -> ! {
    let paths = fs.list("users")!

    let users = MutableList<User>()

    for path in paths do {
        let user = User::fromFile(path) else err => {
            println("Skipping {path}: {err}")
            continue
        }

        if not user.active then continue

        users.add(user)
    }

    let adults = users
        .filter { _.isAdult() }
        .sortedBy { _.name }

    if adults.isEmpty() then {
        println("No active adults found")
        return
    }

    for user in adults do {
        println("{user.name} <{user.email}>")
    }
}
```

I think this strikes a very nice balance. It retains the familiarity of curly-brace languages while incorporating some of the readability of Ruby and expression-oriented functional languages.

---

## A few decisions to settle

**1. Should `then` and `do` always be mandatory?**

```solas
if condition then {
    action()
}
```

Versus allowing:

```solas
if condition {
    action()
}
```

I'd make them mandatory, even when followed by braces. Consistency and unambiguous parsing are worth the extra few characters.

**2. Which error binding syntax do you prefer?**

```solas
let value = read() else err do { ... }
let value = read() else (err) { ... }
let value = read() else |err| { ... }
let value = read() else err => { ... }
```

I'm leaning towards the last one.

**3. Do you like `with` for pattern matching?**

```solas
match shape with {
    Circle(r) => PI * r * r
    Square(s) => s * s
}
```

Or would you prefer reusing `do` to minimize the number of keywords?

**4. Should ordinary standalone block expressions remain legal?**

```solas
let result = {
    let x = 10
    let y = 20
    x + y
}
```

I think yes. They're useful, and our lambda syntax already provides a way to distinguish them.

**5. Should we drop Ruby-style postfix conditionals entirely?**

```solas
if invalid then return
```

I think this is already concise enough that we don't need `return if invalid`.

My general preference is to have **one obvious way of expressing each concept, with the ability to compose those concepts freely**. This direction seems particularly well suited to that philosophy.

---

## User

What other keywords could be use for error unwrapping instead of `else`? You mentioned `catch` before... Can you think of other ideas? Answer concisely.

---

## Assistant

Here are some alternatives, using the same example for comparison.

| Keyword | Example |
|---|---|
| `else` | `let n = parse(input) else 0` |
| `catch` | `let n = parse(input) catch 0` |
| `rescue` | `let n = parse(input) rescue 0` |
| `recover` | `let n = parse(input) recover 0` |
| `otherwise` | `let n = parse(input) otherwise 0` |
| `fallback` | `let n = parse(input) fallback 0` |
| `except` | `let n = parse(input) except 0` |
| `onfail` | `let n = parse(input) onfail 0` |
| `orelse` | `let n = parse(input) orelse 0` |
| `handle` | `let n = parse(input) handle 0` |

My three favourites:

### 1. `rescue` — Ruby-inspired

```solas
let n = parse(input) rescue 0

let user = findUser(id) rescue err => {
    println(err)
    return
}
```

### 2. `recover` — functional programming-inspired

```solas
let n = parse(input) recover 0

let user = findUser(id) recover err => {
    println(err)
    User::anonymous()
}
```

### 3. `onfail` — symmetrical with `fail`

```solas
let n = parse(input) onfail 0

let user = findUser(id) onfail err => {
    println(err)
    fail UserNotFound(id)
}
```

I'm particularly drawn to **`onfail`** because it establishes a natural relationship with `fail` without suggesting exceptions.

We could also differentiate nullability from fallibility:

```solas
let name = findName(id) else "Anonymous"
let age = parseAge(input) onfail 0
```

Or even:

```solas
let name = findName(id) orelse "Anonymous"
let age = parseAge(input) onfail 0
```

This would eliminate the ambiguity with `if ... then ... else` entirely.

---

## User

I think I like the `else` too much... Anything else is too hard to remember :(

---

## Assistant

Then let's keep `else`! I think familiarity and ease of use outweigh the additional parser complexity.

```solas
// Conditional
let max = if a > b then a else b

// Nullable fallback
let name = findName(id) else "Anonymous"

// Error fallback
let age = parseAge(input) else 0

// Error handling
let user = loadUser(id) else err => {
    println(err)
    return
}

// Error transformation
let config = loadConfig() else fail InvalidConfig
```

They all convey the same fundamental idea: **use this alternative if the preceding condition or operation doesn't produce the desired value.**

The ambiguity with `if` is solvable through grammar rules and explicit parentheses when necessary.

A language should be designed primarily for the people writing it, not for the convenience of the people implementing its parser.

---

## User

Are we introducing any ambiguity in the "else err" syntax if we don't add the => at the end?

---

## Assistant

Yes, potentially. Consider:

```solas
let result = calculate() else err {
    println(err)
    0
}
```

The parser needs to distinguish between:

- `err` as an error binding followed by a handler block.
- `err` as a fallback expression followed by a trailing lambda.

For example, this is a perfectly reasonable fallback expression:

```solas
let result = calculate() else retry { => calculate()! }
```

However, we could resolve this by inspecting the contents of the braces using our existing block-versus-lambda rules.

The bigger issue is **single-expression handlers**:

```solas
let result = calculate() else err fail CalculationError(err)
```

That looks awkward without a delimiter.

With `=>`:

```solas
let result = calculate() else err => fail CalculationError(err)
```

I'd suggest two possible approaches:

**Option A — Require braces when capturing an error.**

```solas
let result = calculate() else 0
let result = calculate() else { return }
let result = calculate() else err { fail CalculationError(err) }
```

**Option B — Require `=>` when capturing an error.**

```solas
let result = calculate() else 0
let result = calculate() else err => fail CalculationError(err)
let result = calculate() else err => {
    println(err)
    return
}
```

I think A looks cleaner, but B is more consistent with our expression-oriented philosophy and easier to parse unambiguously.

---

## User

What about the => vs `do` keyword?

---

## Assistant

I think `do` is actually a very strong contender.

### Using `=>`

```solas
let result = calculate() else err => {
    println(err)
    return
}

let result = calculate() else err => fail CalculationError(err)
```

### Using `do`

```solas
let result = calculate() else err do {
    println(err)
    return
}

let result = calculate() else err do fail CalculationError(err)
```

The advantage of `do` is consistency with our control-flow constructs:

```solas
if condition then { ... }
for user in users do { ... }
while running do { ... }
let result = calculate() else err do { ... }
```

It also reinforces the distinction between lambdas and control-flow blocks:

```solas
// Lambda — introduces a return boundary
users.map { user => user.name }

// Error handler — does not introduce a return boundary
let user = findUser(id) else err do {
    println(err)
    return
}
```

| | `=>` | `do` |
|---|---|---|
| Unambiguous parsing | Yes | Yes |
| Consistent with pattern matching | Yes | No |
| Consistent with loops | No | Yes |
| Visually distinct from lambdas | Less so | Yes |
| Introduces a new keyword | No | No |

**I'd choose `do`.** It lets us establish a particularly clean convention:

- `->` introduces a return type.
- `=>` introduces a lambda body or match branch.
- `then` introduces a conditional body.
- `do` introduces a loop or error-handling body.

And simple fallbacks remain unchanged:

```solas
let value = calculate() else 0
let value = calculate() else return
let value = calculate() else fail InvalidCalculation
let value = calculate() else err do fail InvalidCalculation(err)
```

---

## User

Yes I like that more

---

## Assistant

Settled! We'll use `do` for error handlers that capture the error.

```solas
// Propagate
let value = calculate()!

// Fallback
let value = calculate() else 0

// Early return
let value = calculate() else return

// Transform error
let value = calculate() else err do fail CalculationError(err)

// Handle error
let value = calculate() else err do {
    println("Calculation failed: {err}")
    0
}
```

Our control-flow syntax is now:

```solas
if condition then expression
if condition then expression else expression
for item in collection do expression
while condition do expression
value else expression
value else err do expression
```

All accept either a single expression or a block, and none introduce a new return boundary.

---

## User

Lately, I've been reading a bit about the Nim programming language and I liked it a lot. The worst thing for me was that they syntax was very much Python-like. I am not a Python hater by any means, though. But what are some cool features of Nim that would fit nicely in this langage?

One thing I really liked about Nim is that you can do this:

proc next(x: Int) = x+1
echo 12.next()

Not sure if this is something we'd like to implement in this language, though... what cool features could we take inspiration from ?

---

## Assistant

I think Nim is an excellent language to take inspiration from for Solas. It has some very interesting ideas about reducing abstraction costs, making functions composable, and keeping the language expressive without necessarily introducing complicated object-oriented machinery.

There are also a few things that Nim does that could simplify decisions we've already been discussing.

## 1. Uniform Function Call Syntax (UFCS)

This is the feature you mentioned, and I think it's particularly interesting for Solas.

In Nim:

```nim
proc next(x: int): int = x + 1

echo next(12)
echo 12.next()
```

Both calls are equivalent.

In Solas, this would look like:

```solas
fn next(x: Int) -> Int = x + 1

println(next(12))
println(12.next())
```

The general rule is that:

```solas
a.foo(b, c)
```

Is equivalent to:

```solas
foo(a, b, c)
```

### Why this is particularly interesting for Solas

Remember that we previously discussed extension-style methods?

```solas
fn User.isAdult() -> Bool {
    self.age >= 18
}
```

With UFCS, we could eliminate the need for special instance method declaration syntax entirely.

```solas
fn isAdult(user: User) -> Bool {
    user.age >= 18
}
```

And both of these work:

```solas
isAdult(user)
user.isAdult()
```

No `self` keyword. No special receiver syntax. No distinction between methods and functions at the declaration level.

Even generic functions:

```solas
fn first<T>(items: List<T>) -> T? {
    if items.isEmpty() then return null

    items[0]
}
```

```solas
let numbers = [1, 2, 3]

let a = first(numbers)
let b = numbers.first()
```

### The real beauty: functional programming

```solas
fn double(x: Int) -> Int = x * 2

fn increment(x: Int) -> Int = x + 1

fn square(x: Int) -> Int = x * x
```

Instead of:

```solas
let result = square(increment(double(5)))
```

You can write:

```solas
let result = 5
    .double()
    .increment()
    .square()
```

This effectively gives us a pipeline operator without introducing a pipeline operator.

And it works with our trailing lambdas:

```solas
fn map<T, R>(items: List<T>, transform: (T) -> R) -> List<R> {
    // ...
}
```

All of these would be equivalent:

```solas
map(numbers, { _ * 2 })

map(numbers) { _ * 2 }

numbers.map { _ * 2 }
```

It also means we can pass methods as ordinary functions without introducing special syntax for method references.

```solas
fn isAdult(user: User) -> Bool = user.age >= 18

let adults = users.filter(isAdult)
```

### The downside

Consider:

```solas
fn save(user: User) -> ! { ... }
fn save(document: Document) -> ! { ... }
fn save(config: Config) -> ! { ... }
```

We would need function overloading (or another suitable mechanism for selecting declarations).

We'd also need rules for conflicting imports:

```solas
import formatting
import serialization

user.format()
```

What happens if both modules define a compatible `format` function?

I'd suggest a compile-time ambiguity error, with explicit qualification as the escape hatch.

```solas
formatting.format(user)
```

Another downside is discoverability. Any function accepting a `User` as its first argument could potentially appear in the editor's autocomplete for `user.`.

```solas
user.isAdult()
user.validate()
user.save()
user.println()
```

That last one might be a little strange, although logically consistent.

### Three possible approaches

| Approach | Declaration | Invocation |
|---|---|---|
| Extension methods | `fn User.next()` | `user.next()` |
| Full UFCS | `fn next(user: User)` | `next(user)` or `user.next()` |
| Opt-in UFCS | `fn next(self: User)` | `next(user)` or `user.next()` |

The third approach is interesting. We could use `self` as a conventional or reserved first parameter that enables method-call syntax.

```solas
fn isAdult(self: User) -> Bool = self.age >= 18
```

But personally, **I'm leaning toward full UFCS**. It reduces the number of concepts in the language and complements our functional programming goals extremely well.

We'd retain `::` for type-associated functions:

```solas
fn User::anonymous() -> User {
    User(name: "Anonymous", age: 0)
}
```

---

## 2. Distinct types

This is one of my favourite Nim features, and something I would absolutely consider for Solas.

In many programming languages, you have type aliases:

```solas
type UserId = Int
type ProductId = Int
```

But these are both still integers, so the following is legal:

```solas
fn findUser(id: UserId) -> User!

let productId: ProductId = 42

findUser(productId)  // Oops
```

Nim has `distinct` types, which create genuinely different types based on existing ones.

In Solas:

```solas
distinct UserId = Int
distinct ProductId = Int
```

```solas
let userId = UserId(42)
let productId = ProductId(42)

findUser(userId)      // OK
findUser(productId)   // Compile-time error
findUser(42)          // Compile-time error
```

Other examples:

```solas
distinct Email = String
distinct Password = String

distinct Meters = Float
distinct Seconds = Float

distinct Dollars = Float
distinct Euros = Float
```

Combined with UFCS:

```solas
fn toKilometers(distance: Meters) -> Kilometers {
    Kilometers(Float(distance) / 1000.0)
}

let distance = Meters(1500.0)

println(distance.toKilometers())
```

And type-associated constructors:

```solas
error InvalidEmail(value: String)

fn Email::parse(value: String) -> Email! {
    if not value.contains("@") then fail InvalidEmail(value)

    Email(value)
}
```

We could eventually allow restricting access to the underlying constructor to enforce validation.

Nim also allows selectively borrowing operations from the underlying type. This is worth exploring because we might want equality between two `UserId` values, but probably don't want to multiply them together.

**Fit for Solas: 10/10.** Very little boilerplate for a significant improvement in type safety.

---

## 3. Named tuples

Nim has first-class support for tuples with named fields.

Sometimes creating a dedicated struct for a function's return value is unnecessary.

Consider:

```solas
struct MinMax {
    min: Int
    max: Int
}

fn minMax(numbers: List<Int>) -> MinMax {
    // ...
}
```

Instead:

```solas
fn minMax(numbers: List<Int>) -> (min: Int, max: Int) {
    // ...
}
```

Usage:

```solas
let result = minMax(numbers)

println(result.min)
println(result.max)
```

Or destructuring:

```solas
let (min, max) = minMax(numbers)
```

Another example:

```solas
fn splitName(name: String) -> (first: String, last: String) {
    let parts = name.split(" ")

    (first: parts[0], last: parts[1])
}
```

Fallible functions:

```solas
fn parseUrl(url: String) -> (host: String, port: Int)! {
    // ...
}
```

```solas
let (host, port) = parseUrl(url)!
```

This also gives us a solution to something we discussed previously: heterogeneous map literals.

We agreed this shouldn't work:

```solas
let user = {
    "name": "Alice",
    "age": 30
}
```

Because the values have different types.

But a named tuple could express precisely that:

```solas
let user = (
    name: "Alice",
    age: 30
)
```

```solas
println(user.name)
println(user.age)
```

The type is statically known:

```solas
(name: String, age: Int)
```

No `Any`, no dynamic typing, no additional struct declaration.

**Fit for Solas: 9/10.**

---

## 4. `defer`

Nim supports `defer`, as do Go, Zig and Swift.

Even though Solas is garbage collected, there are still resources that require deterministic cleanup:

- Files
- Database connections
- Network sockets
- Locks
- Temporary directories

```solas
fn readConfig(path: String) -> Config! {
    let file = fs.open(path)!

    defer file.close()

    let content = file.readAll()!

    json.decode<Config>(content)!
}
```

The file is closed regardless of how execution leaves the scope:

- Normal completion.
- Early `return`.
- `fail`.
- Error propagation with `!`.
- Nullable propagation with `?`, where applicable.

With our expression-oriented syntax:

```solas
defer {
    println("Closing connection")
    connection.close()
}
```

Multiple deferred expressions execute in reverse order.

```solas
fn example() {
    defer println("Third")
    defer println("Second")

    println("First")
}
```

Output:

```text
First
Second
Third
```

I'd borrow Nim's **scope-based** semantics rather than Go's function-based semantics.

```solas
for path in paths do {
    let file = fs.open(path)!

    defer file.close()

    process(file)!
}
```

Each file is closed at the end of its respective iteration instead of keeping all the files open until the function returns.

One design question we'd need to resolve is what happens when cleanup itself can fail.

```solas
defer file.close()!
```

If the function is already propagating another error, which failure takes precedence? We could initially require deferred expressions to handle their own failures locally.

**Fit for Solas: 10/10.**

---

## 5. Iterators and `yield`

Nim has dedicated iterator declarations.

This is something I think would be particularly valuable given our emphasis on functional programming.

```solas
iterator range(start: Int, end: Int) -> Int {
    var current = start

    while current < end do {
        yield current
        current += 1
    }
}
```

Usage:

```solas
for n in range(0, 10) do {
    println(n)
}
```

A more interesting example:

```solas
iterator fibonacci() -> Int {
    var a = 0
    var b = 1

    loop {
        yield a

        let next = a + b
        a = b
        b = next
    }
}
```

```solas
fibonacci()
    .take(10)
    .forEach { println(_) }
```

Or:

```solas
let result = fibonacci()
    .filter { _ % 2 == 0 }
    .take(10)
    .sum()
```

This enables lazy collection processing without manually implementing iterator interfaces.

### An alternative syntax for Solas

Instead of introducing `iterator` as a declaration keyword, we could use a normal function:

```solas
fn fibonacci() -> Iterator<Int> {
    var a = 0
    var b = 1

    loop {
        yield a

        let next = a + b
        a = b
        b = next
    }
}
```

The presence of `yield` makes it a generator.

And because we have first-class fallible types:

```solas
fn readUsers(paths: List<String>) -> Iterator<User!> {
    for path in paths do {
        yield User::fromFile(path)
    }
}
```

```solas
for result in readUsers(paths) do {
    let user = result else err do {
        println(err)
        continue
    }

    println(user.name)
}
```

This could also eventually solve our earlier problem of processing lists of fallible values without evaluating every operation eagerly.

Nim distinguishes between inline iterators and closure iterators, but I wouldn't expose that distinction initially.

**Fit for Solas: 9/10.** Although I'd probably postpone implementation until after v0.1 because resumable execution complicates a simple tree-walking interpreter.

---

## 6. Range types

Nim allows you to constrain the range of values a type can represent.

Conceptually:

```solas
type Percentage = range 0..=100
type Month = range 1..=12
type Hour = range 0..=23
type Port = range 0..=65535
```

```solas
let hour: Hour = 15    // OK
let hour: Hour = 25    // Compile-time error
```

Or:

```solas
fn setVolume(volume: Percentage) {
    // ...
}

setVolume(50)    // OK
setVolume(150)   // Compile-time error
```

This raises an interesting question for Solas: what happens when the compiler cannot determine whether a value is valid?

```solas
let volume = readInt()!

setVolume(volume)
```

Nim can perform runtime range checks. Since Solas has explicit errors, I'd take this in a slightly different direction:

```solas
let volume = Percentage::from(readInt()!)!

setVolume(volume)
```

The conversion is fallible unless the compiler can prove the value is valid.

We could even combine this with generics:

```solas
type Percentage = Int<0..=100>
```

Or introduce constrained distinct types in the future.

```solas
distinct Percentage = Int where 0 <= self and self <= 100
```

That last example is a step towards refinement types, which is an entire field of type system design itself.

**Fit for Solas: 7/10.** Very useful, but I'd establish distinct types first.

---

## 7. Pure functions and effect tracking

Nim makes a distinction between `proc` and `func`.

A `func` is essentially a procedure declared to have no side effects according to Nim's effect system.

This interests me because we already have a distinction between ordinary and fallible functions.

In Solas, we could introduce an optional `pure` modifier:

```solas
pure fn add(a: Int, b: Int) -> Int {
    a + b
}
```

```solas
pure fn calculateTax(amount: Float) -> Float {
    amount * 0.21
}
```

The compiler rejects observable side effects:

```solas
pure fn calculateTax(amount: Float) -> Float {
    println("Calculating tax")  // Compile-time error

    amount * 0.21
}
```

Pure functions could still be fallible:

```solas
pure fn divide(a: Int, b: Int) -> Int! {
    if b == 0 then fail DivisionByZero

    a / b
}
```

An explicitly represented failure doesn't inherently violate purity.

This becomes particularly interesting for higher-order functions:

```solas
fn parallelMap<T, R>(
    items: List<T>,
    transform: pure (T) -> R
) -> List<R> {
    // ...
}
```

The compiler could help guarantee that the operation doesn't introduce shared-state side effects.

### An even more interesting possibility: inferred purity

Instead of requiring:

```solas
pure fn add(a: Int, b: Int) -> Int = a + b
```

The compiler could infer that `add` is pure.

An explicit `pure` annotation would only be necessary when you want the compiler to enforce that guarantee as part of your API.

This is very similar to the error-set inference discussion we had earlier.

**Fit for Solas: 8/10.** I wouldn't implement a full effect system initially, but I'd keep the possibility in mind when designing function types.

---

## 8. Compile-time function execution

Nim has excellent compile-time evaluation capabilities.

Many languages force developers to learn a completely separate subset of the language for compile-time operations. Nim allows much ordinary code to execute at compile time.

For example, in Solas we could distinguish between `let` and `const`:

```solas
let x = calculate()    // Evaluated at runtime
const y = calculate()  // Evaluated at compile time
```

Regular functions could participate in compile-time evaluation.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 then return 1

    n * factorial(n - 1)
}

const VALUE = factorial(10)
```

Or:

```solas
const PRIMES = (2..1000)
    .filter { _.isPrime() }
    .toList()
```

This is especially interesting because our first implementation will already be an interpreter!

We could eventually reuse much of the interpreter during type checking and constant evaluation, with restrictions on available operations, effects and resource usage.

### Compile-time assertions

```solas
static {
    assert(Int::SIZE == 8)
    assert(factorial(5) == 120)
}
```

Or simply:

```solas
const assert(factorial(5) == 120)
```

This could become a very useful building block for future generic programming and metaprogramming.

**Fit for Solas: 9/10.**

---

## 9. Generic types with static value parameters

Nim supports generic parameters that are values known at compile time, rather than types.

This is similar to Rust's const generics.

Consider:

```solas
struct Array<T, const N: Int> {
    // ...
}
```

```solas
let a: Array<Int, 3> = [1, 2, 3]
let b: Array<Int, 4> = [1, 2, 3, 4]
```

These are different types.

A more compelling example is matrix multiplication:

```solas
fn multiply<const M: Int, const N: Int, const P: Int>(
    a: Matrix<M, N>,
    b: Matrix<N, P>
) -> Matrix<M, P> {
    // ...
}
```

The compiler can verify that the dimensions are compatible.

```solas
let a: Matrix<2, 3> = ...
let b: Matrix<3, 4> = ...

let c = multiply(a, b)  // Matrix<2, 4>
```

And:

```solas
let a: Matrix<2, 3> = ...
let b: Matrix<4, 5> = ...

let c = multiply(a, b)  // Compile-time error
```

This can be useful for dimensional analysis, fixed-size collections and other strongly typed abstractions.

**Fit for Solas: 7/10.** Definitely a future feature rather than a priority.

---

## 10. String literals with custom prefixes

Nim allows generalized raw string literals using identifiers as prefixes.

For example:

```nim
let pattern = re"\d+"
```

This could fit beautifully into Solas:

```solas
let pattern = regex"[a-z]+"
let path = path"/home/marcelo/projects"
let date = date"2026-01-15"
let url = url"https://example.com"
```

Conceptually, they could be a special form of function invocation:

```solas
regex"[a-z]+"
```

Equivalent to passing a raw string to a function:

```solas
regex("[a-z]+")
```

But without needing to escape backslashes.

```solas
let pattern = regex"\d{4}-\d{2}-\d{2}"
```

This is especially useful since our ordinary strings already use braces for interpolation.

If we combine this with compile-time execution, we could eventually validate literals during compilation.

```solas
let birthday = date"2025-02-30"  // Compile-time error
```

However, we should carefully define how these interact with fallibility. An ordinary fallible function shouldn't suddenly become infallible just because it's called using literal syntax.

**Fit for Solas: 8/10.** Very nice syntactic sugar.

---

## 11. Block expressions with labels

Nim supports named blocks and breaking out of them.

This can be useful for nested loops:

```solas
block search {
    for row in matrix do {
        for value in row do {
            if value == target then break search
        }
    }
}
```

But since Solas is expression-oriented, we could take inspiration from Rust as well and allow breaking with a value.

```solas
let result = loop {
    let input = readLine()

    if input.isEmpty() then continue

    break input
}
```

Or:

```solas
let user = loop {
    let id = promptUserId()

    let user = findUser(id) else continue

    break user
}
```

The compiler infers the type of the loop expression from the values supplied to `break`.

This fits particularly well with the principle that every expression has a type.

```solas
let connection = loop {
    let connection = connect() else err do {
        println("Connection failed: {err}")
        continue
    }

    break connection
}
```

I'd probably introduce `break value` before considering labeled blocks.

**Fit for Solas: 8/10.**

---

## 12. Pragmas and annotations

Nim uses pragmas to convey additional information to the compiler.

```nim
proc calculate(x: int): int {.inline.} =
    x * 2
```

I wouldn't borrow Nim's exact syntax, but annotations are worth considering.

```solas
@inline
fn double(x: Int) -> Int = x * 2
```

```solas
@deprecated("Use findUser instead")
fn getUser(id: Int) -> User? {
    findUser(id)
}
```

```solas
@test
fn additionWorks() {
    assert(1 + 1 == 2)
}
```

```solas
@derive(Json, Comparable)
struct User {
    name: String
    age: Int
}
```

One thing I would particularly like to avoid is annotations turning into a second programming language, as sometimes happens in Java ecosystems.

I'd initially keep annotations as compiler-recognized metadata.

**Fit for Solas: 8/10.**

---

## 13. Templates and macros

This is perhaps Nim's most powerful feature, but also one I'd be most hesitant to introduce.

Nim lets you manipulate the language's AST and create syntax that looks like native language constructs.

For example, one could imagine implementing this in Solas:

```solas
repeat(5) {
    println("Hello")
}
```

Or:

```solas
time("Loading users") {
    loadUsers()!
}
```

Or even testing DSLs:

```solas
test("addition") {
    assert(1 + 1 == 2)
}
```

However, **we can already achieve much of this using trailing lambdas**.

```solas
fn repeat(times: Int, action: () -> Unit) {
    for i in 0..times do {
        action()
    }
}
```

Using our current zero-parameter lambda syntax:

```solas
repeat(5) { =>
    println("Hello")
}
```

Macros become necessary when we want to inspect or transform the actual syntax, change control-flow behavior, or generate declarations.

For example:

```solas
deriveJson(User)
```

Generating serialization and deserialization functions at compile time.

While powerful, unrestricted macros could undermine several things we want from Solas:

- Fast compilation.
- Predictable semantics.
- Excellent editor support.
- Simple syntax.
- Easy-to-understand error messages.

I'd postpone macros for quite a while.

**Fit for Solas: 5/10 initially, potentially higher later.**

---

## 14. Method calls without parentheses

Another Nim feature that's closely related to UFCS is optional parentheses.

In Nim, you can often write:

```nim
echo message
echo name.len
```

This would allow Solas code like:

```solas
println "Hello"

let length = name.length

let adults = users
    .filter { _.isAdult }
    .sortedBy { _.name }
```

However, this conflicts with our goal of making functions first-class.

```solas
let f = user.validate
```

Is this a reference to a bound function or an invocation of `validate()`?

Similarly:

```solas
let value = getValue
```

Is this a function or its result?

I would **not** borrow this feature from Nim.

I'd maintain:

```solas
let f = getValue
let value = getValue()
```

Although we could eventually have explicitly declared computed properties if we really wanted property-like access.

---

## 15. Grouped variable declarations

Nim allows grouping declarations under a single keyword.

```nim
let
  name = "Alice"
  age = 30
  active = true
```

A curly-brace equivalent could be:

```solas
let {
    name = "Alice"
    age = 30
    active = true
}
```

Or:

```solas
const {
    MAX_CONNECTIONS = 100
    DEFAULT_TIMEOUT = 30
    RETRY_COUNT = 3
}
```

I particularly like this for groups of related constants.

However, we could also achieve something similar with named tuples:

```solas
const Defaults = (
    maxConnections: 100,
    timeout: 30,
    retryCount: 3
)
```

```solas
connect(timeout: Defaults.timeout)
```

I'm not sure grouped declarations justify an additional grammatical construct, but it's worth considering.

---

## What I would borrow from Nim

Here's how I'd prioritize these features for Solas.

| Feature | Priority | Complexity |
|---|---|---|
| Uniform Function Call Syntax | Very high | Medium |
| Distinct types | Very high | Low–medium |
| `defer` | Very high | Low |
| Named tuples | High | Medium |
| Compile-time constants | High | Medium |
| Iterators and `yield` | High | High |
| Loop expressions with `break value` | High | Low–medium |
| Pure functions | Medium | High |
| Generalized string literals | Medium | Medium |
| Range types | Medium | Medium–high |
| Annotations | Medium | Low initially |
| Static generic parameters | Later | High |
| Templates and macros | Much later | Very high |
| Optional call parentheses | Avoid | — |
| Grouped declarations | Undecided | Low |

## What Solas could look like with these features

Putting some of my favourites together:

```solas
import std.fs
import std.json

distinct UserId = Int
distinct Email = String

error InvalidEmail(value: String)
error UserNotFound(id: UserId)

struct User {
    id: UserId
    name: String
    email: Email
    age: Int
    active: Bool
}

fn Email::parse(value: String) -> Email! {
    if not value.contains("@") then fail InvalidEmail(value)

    Email(value)
}

fn isAdult(user: User) -> Bool = user.age >= 18

fn displayName(user: User) -> String {
    "{user.name} <{user.email}>"
}

fn findUser(users: List<User>, id: UserId) -> User? {
    users.find { _.id == id }
}

fn loadUsers(path: String) -> List<User>! {
    let file = fs.open(path)!

    defer file.close()

    file.readAll()!.decodeJson<List<User>>()
}

fn statistics(users: List<User>) -> (total: Int, adults: Int) {
    (
        total: users.size(),
        adults: users.filter(isAdult).size()
    )
}

fn main() -> ! {
    let users = loadUsers("users.json")!

    let stats = users.statistics()

    println("Total users: {stats.total}")
    println("Adults: {stats.adults}")

    users
        .filter { _.active }
        .filter(isAdult)
        .sortedBy { _.name }
        .map(displayName)
        .forEach { println(_) }

    let admin = users.findUser(UserId(1))
        else fail UserNotFound(UserId(1))

    println("Administrator: {admin.displayName()}")
}
```

---

## The most interesting question: should Solas have methods at all?

Going back to UFCS, I think this is the feature that deserves the most immediate discussion, because it affects the fundamental design of the language.

Compare these two approaches.

**Our previous design:**

```solas
fn User.isAdult() -> Bool = self.age >= 18

fn User.displayName() -> String {
    "{self.name} <{self.email}>"
}

let adults = users.filter { _.isAdult() }
```

**With UFCS:**

```solas
fn isAdult(user: User) -> Bool = user.age >= 18

fn displayName(user: User) -> String {
    "{user.name} <{user.email}>"
}

let adults = users.filter(isAdult)
```

And you retain:

```solas
user.isAdult()
user.displayName()
```

I think there's something very elegant about a language where:

- Structs define data.
- Functions define behaviour.
- Traits define capabilities.
- Modules define namespaces.
- Method calls are simply an alternative syntax for function calls.

No implicit receivers. No special method declarations. No distinction between free functions and instance functions.

The only thing I'd want to explore before committing to UFCS is how it interacts with **function overloading, name resolution, traits, and autocomplete**.

But philosophically, I think it fits Solas extremely well. It makes the language more functional without making it feel less familiar to developers coming from Kotlin, Java, or Ruby.

---

## User

> We would need function overloading (or another suitable mechanism for selecting declarations).

I think the benefits of UFCS outweigh this

> 'd suggest a compile-time ambiguity error, with explicit qualification as the escape hatch.

Yes, I like this

> Another downside is discoverability. Any function accepting a User as its first argument could potentially appear in the editor's autocomplete for user..

I see this as a good thing!

> , I'm leaning toward full UFCS

Yes, I agree, I like this.

> We'd retain :: for type-associated functions:
> fn User::anonymous() -> User {
>     User(name: "Anonymous", age: 0)
> }

> We'd retain :: for type-associated functions:
> fn User::anonymous() -> User {
>     User(name: "Anonymous", age: 0)
> }

Let's revisit this. I'm not entirely sure this is necessary with UFCS

> In Solas:
> distinct UserId = Int
> distinct ProductId = Int

I like this but let's use a different syntax:

type UserId = distinct Int

> 3. Named tuples

I love this

> 4. defer

No, I don't like this. We could implement this with std functions, for example let's say we introduce a function called "with":

with (fs.open(path)!) { file =>
   // Do something with file
}  // Releases file when it gets out of scope

This would require some sort of interface/trait, e.g. in Rust we'd write:

trait Freeable {
  fn free(self);
}

Let's discuss this.

> 5. Iterators and yield

Yes, I like that `iterator` is a separate keyword. So you know that the `yield` can only be used inside an `iterator` method.

> 6. Range types

No, this is too much

> 7. Pure functions and effect tracking
> Nim makes a distinction between proc and func.

No need at this point, maybe in the future

> 8. Compile-time function execution
> Nim has excellent compile-time evaluation capabilities.

Too complicated for v1

> 9. Generic types with static value parameters
> Nim supports generic parameters that are values known at compile time, rather than types.

I don't see the use for this in this languagae

> 10. String literals with custom prefixes
> Nim allows generalized raw string literals using identifiers as prefixes.

Let's reconsider this in the future, it's too early at this stage to talk about this

> let user = loop {
>     let id = promptUserId()
>
>     let user = findUser(id) else continue
>
>     break user
> }

I prefer this since it follows the `else` semantics

> 12. Pragmas and annotations
> Nim uses pragmas to convey additional information to the compiler.

Let's not worry about this now

> 13. Templates and macros
> This is perhaps Nim's most powerful feature, but also one I'd be most hesitant to introduce.

I agree, this is too much at this stage

> Similarly:
> let value = getValue
> Is this a function or its result?
> I would not borrow this feature from Nim.

I agree: all function calls should have a parenthesis

> const Defaults = (
>     maxConnections: 100,
>     timeout: 30,
>     retryCount: 3
> )
> connect(timeout: Defaults.timeout)
> I'm not sure grouped declarations justify an additional grammatical construct, but it's worth considering.

This is very interesting. Definitely worth exploring.

What do you think about these observations?

---

## Assistant

I think these decisions are making Solas considerably simpler without sacrificing expressiveness. In particular, UFCS and your proposal for `with` reinforce a design philosophy I'd like us to adopt:

**Whenever something can be implemented elegantly in the standard library, prefer that over introducing a language feature.**

Let's explore the implications of your observations.

## 1. UFCS — do we still need static methods?

You're right to question this. Now that we have UFCS, let's reconsider why we wanted static methods in the first place.

Consider:

```solas
struct User {
    name: String
    age: Int
}

fn User::anonymous() -> User {
    User(name: "Anonymous", age: 0)
}

fn User::fromJson(content: String) -> User! {
    json.decode<User>(content)
}
```

The primary benefit of static methods here is **namespacing**. Neither function actually needs access to a `User` instance.

We have several alternatives.

### Option A — Ordinary functions

```solas
fn anonymousUser() -> User {
    User(name: "Anonymous", age: 0)
}

fn userFromJson(content: String) -> User! {
    json.decode<User>(content)
}
```

Usage:

```solas
let user = anonymousUser()
let other = userFromJson(content)!
```

Simple, although potentially verbose as the number of types increases.

### Option B — Modules as namespaces

This is something Go does very well.

```solas
import app.users

let user = users.anonymous()
let other = users.fromJson(content)!
```

Inside `users.sol`:

```solas
pub struct User {
    name: String
    age: Int
}

pub fn anonymous() -> User {
    User(name: "Anonymous", age: 0)
}

pub fn fromJson(content: String) -> User! {
    json.decode<User>(content)
}
```

No special syntax for static methods. Modules already provide namespacing.

The disadvantage is that it encourages organizing files around types, which might not always be desirable.

### Option C — Types as receivers through UFCS

This is where things get interesting.

What if types themselves could be passed as arguments?

Imagine a built-in `Type<T>` representing the type `T`.

```solas
fn anonymous(t: Type<User>) -> User {
    User(name: "Anonymous", age: 0)
}
```

Now, using UFCS:

```solas
anonymous(User)
```

Is equivalent to:

```solas
User.anonymous()
```

Likewise:

```solas
fn fromJson(t: Type<User>, content: String) -> User! {
    json.decode<User>(content)
}
```

```solas
let user = User.fromJson(content)!
```

We could even make this generic:

```solas
fn fromJson<T: Decodable>(t: Type<T>, content: String) -> T! {
    json.decode<T>(content)
}
```

And suddenly:

```solas
let user = User.fromJson(content)!
let config = Config.fromJson(content)!
let order = Order.fromJson(content)!
```

All from the same function declaration.

Here's another useful example:

```solas
fn parse(t: Type<Int>, input: String) -> Int! {
    // ...
}

fn parse(t: Type<Float>, input: String) -> Float! {
    // ...
}
```

```solas
let number = Int.parse("42")!
let price = Float.parse("19.99")!
```

This is inspired by Nim's `typedesc` and similar concepts in other languages.

The downside is introducing types as expressions, which requires additional type-system machinery. We wouldn't necessarily need full runtime reflection, but we'd still need to define how type values work.

### My recommendation

I'd start with **Option B**, ordinary functions and modules, and keep Option C in mind.

I wouldn't introduce `::` until we encounter a compelling use case that modules and UFCS can't solve.

**Question 1:** How do you feel about types as receivers? Do you like the idea that `User.anonymous()` is simply syntactic sugar for `anonymous(User)`?

---

## 2. Distinct types

I prefer your syntax.

```solas
type UserId = distinct Int
type ProductId = distinct Int
type Email = distinct String
```

It establishes a nice distinction between aliases and genuinely new types.

```solas
type Name = String
type Email = distinct String
```

```solas
let name: Name = "Alice"              // OK
let email: Email = "alice@test.com"   // Error
let email = Email("alice@test.com")   // OK
```

And it composes nicely with UFCS:

```solas
fn domain(email: Email) -> String {
    String(email).split("@")[1]
}
```

```solas
let email = Email("alice@example.com")

println(email.domain())
```

### Should distinct types inherit operations?

This is something we need to think about.

```solas
type UserId = distinct Int

let a = UserId(10)
let b = UserId(20)
```

Should these compile?

```solas
a == b
a < b
a + b
a * b
a + 1
```

For identifiers, arithmetic doesn't make much sense.

But consider:

```solas
type Meters = distinct Float

let a = Meters(10.0)
let b = Meters(20.0)

let distance = a + b
```

Addition makes perfect sense here, but multiplication arguably should produce a different type representing square meters.

I'd initially provide structural equality and explicit conversions, but require other operations to be defined explicitly.

```solas
fn add(a: Meters, b: Meters) -> Meters {
    Meters(Float(a) + Float(b))
}
```

Eventually, traits could provide a mechanism for selectively enabling operators.

### Another interesting possibility: constrained construction

```solas
type Email = distinct String

error InvalidEmail(value: String)

fn parseEmail(value: String) -> Email! {
    if not value.contains("@") then fail InvalidEmail(value)

    Email(value)
}
```

We could make the underlying constructor private to the declaring module.

```solas
let email = Email("invalid")       // Error outside module
let email = parseEmail("invalid")  // Email!
```

This gives us a practical way to enforce invariants without introducing refinement types.

**Question 2:** Should distinct types implicitly inherit the underlying type's operations, or should they start with a minimal set of capabilities?

---

## 3. Resource management with `with`

I really like your proposal. It's a perfect example of how higher-order functions and trailing lambdas can eliminate the need for special language syntax.

```solas
with(fs.open(path)!) { file =>
    println(file.readAll()!)
}
```

This resembles Kotlin's `use`, Ruby's `File.open` with a block, and C#'s `using`.

### The trait

I'd suggest something like:

```solas
trait Closeable {
    fn close(self)
}
```

Or:

```solas
trait Disposable {
    fn dispose(self)
}
```

Or your proposal:

```solas
trait Freeable {
    fn free(self)
}
```

I'd lean toward `Closeable` or `Disposable`, because `Freeable` sounds a bit like manual memory management, whereas Solas is garbage collected.

We're managing the lifetime of external resources rather than freeing memory.

### The implementation

Assuming explicit trait implementations:

```solas
impl Closeable for File {
    fn close(self) {
        // Release the file handle
    }
}
```

And the standard library function:

```solas
fn with<T: Closeable, R>(
    resource: T,
    action: (T) -> R
) -> R {
    let result = action(resource)

    resource.close()

    result
}
```

That's it.

No compiler magic. No special syntax. Just generics, traits and higher-order functions.

### And here's where our error model really shines

Consider:

```solas
fn readConfig(path: String) -> Config! {
    with(fs.open(path)!) { file =>
        let content = file.readAll()!

        json.decode<Config>(content)!
    }
}
```

The lambda's inferred return type is `Config!`.

Therefore, the generic parameter `R` in `with` becomes `Config!`.

This line:

```solas
let result = action(resource)
```

Stores the fallible value without extracting it.

Even if the lambda fails, execution continues inside `with`:

```solas
resource.close()
```

And then the fallible result is returned to the caller.

**We don't need `try`, `finally`, `defer`, or special handling of fallible lambdas.** Our existing semantics already solve the problem for normal completion and language-level failures.

Here's another example:

```solas
fn readFirstLine(path: String) -> String! {
    with(fs.open(path)!) { file =>
        let line = file.readLine()!

        if line.isEmpty() then fail EmptyFile

        line
    }
}
```

The file gets closed in either case.

I think this is a particularly satisfying consequence of our earlier decisions about errors and lambdas.

### What if closing the resource can fail?

This is the main complication.

```solas
trait Closeable {
    fn close(self) -> !
}
```

Now:

```solas
fn with<T: Closeable, R>(
    resource: T,
    action: (T) -> R
) -> R! {
    let result = action(resource)

    resource.close()!

    result
}
```

If `R` is already `Config!`, we end up with `Config!!`.

This brings us back to our previous unresolved discussion about nested fallibility.

We also need to decide what happens if both the action and cleanup fail.

There are a few possibilities:

- Preserve the original error.
- Return the cleanup error.
- Combine both errors.
- Define `close()` as infallible and provide explicit fallible operations such as `flush()` separately where appropriate.

I'd start with the infallible `Closeable` trait for resources that can genuinely support it, and design fallible cleanup separately.

### Another issue: escaping resources

Consider:

```solas
let file = with(fs.open(path)!) { file =>
    file
}
```

Now `file` refers to a closed file.

Without Rust-style lifetime analysis, we can't generally prevent this statically.

We could simply accept this limitation and have operations on closed resources return an error:

```solas
error ResourceClosed
```

This is a fairly reasonable trade-off for a garbage-collected language.

### What about UFCS?

Because `with` is an ordinary function, we could also write:

```solas
fs.open(path)!.with { file =>
    println(file.readAll()!)
}
```

Or perhaps use `use` as the standard library function name:

```solas
fs.open(path)!.use { file =>
    println(file.readAll()!)
}
```

```solas
database.connect()!.use { connection =>
    connection.query("SELECT ...")!
}
```

I quite like `use`, especially with UFCS.

There's also a potential keyword collision with `match value with { ... }`, which we previously considered. Keeping `use` as an ordinary function avoids that concern.

**Question 3:** Which combination do you prefer?

```solas
with(file) { f => ... }
file.with { f => ... }
file.use { f => ... }
```

And for the trait:

```solas
Closeable
Disposable
Freeable
```

My choices would be `use` and `Closeable`.

---

## 4. We need to clarify how traits interact with UFCS

Your `Freeable` example raises an important question.

If we're removing special instance method declaration syntax, does it make sense to retain `self` inside trait declarations?

We could define traits using ordinary functions instead.

### Option A — Explicit `Self` type

```solas
trait Closeable {
    fn close(resource: Self)
}
```

Implementation:

```solas
impl Closeable for File {
    fn close(file: File) {
        // ...
    }
}
```

The only special construct is `Self`, representing the implementing type.

```solas
trait Comparable {
    fn compare(a: Self, b: Self) -> Int
}
```

```solas
trait Printable {
    fn toString(value: Self) -> String
}
```

Then:

```solas
fn print<T: Printable>(value: T) {
    println(value.toString())
}
```

Because of UFCS, that's simply:

```solas
fn print<T: Printable>(value: T) {
    println(toString(value))
}
```

### Option B — Parameterized traits

We could eliminate even the `Self` keyword:

```solas
trait Closeable<T> {
    fn close(resource: T)
}
```

```solas
impl Closeable<File> {
    fn close(file: File) {
        // ...
    }
}
```

```solas
trait Comparable<T> {
    fn compare(a: T, b: T) -> Int
}
```

This has some similarities to Haskell type classes.

### Option C — Explicit conformance with ordinary functions

Another possibility is to separate the declaration of functions from the declaration of conformance.

```solas
trait Closeable {
    fn close(resource: Self)
}
```

```solas
fn close(file: File) {
    // ...
}

impl Closeable for File
```

The compiler checks that the required functions exist with compatible signatures.

This is an interesting combination of Go's structural interfaces and Rust's explicit conformance.

No implementation block required if the appropriate functions already exist.

We could also imagine implementing multiple traits:

```solas
impl Closeable for File
impl Readable for File
impl Writable for File
```

I find Option C particularly appealing now that we've agreed on UFCS, although we'd need clear rules about which functions an implementation refers to.

**Question 4:** Do you like the idea that traits are contracts describing a set of ordinary functions, rather than a collection of special methods?

---

## 5. Named tuples and grouped constants

I think named tuples have more potential than we initially explored.

```solas
let point = (x: 10, y: 20)

println(point.x)
println(point.y)
```

With explicit types:

```solas
let point: (x: Int, y: Int) = (x: 10, y: 20)
```

And type aliases:

```solas
type Point = (x: Int, y: Int)
```

```solas
let origin: Point = (x: 0, y: 0)
```

### Named tuples as configuration

```solas
let defaults = (
    maxConnections: 100,
    timeout: 30,
    retryCount: 3
)
```

```solas
connect(
    timeout: defaults.timeout,
    retries: defaults.retryCount
)
```

Nested named tuples:

```solas
let config = (
    server: (
        host: "localhost",
        port: 8080
    ),
    database: (
        host: "localhost",
        port: 5432,
        name: "solas"
    ),
    logging: (
        enabled: true,
        level: "info"
    )
)
```

```solas
println(config.database.port)
```

All statically typed, with no struct declarations.

This gives us something approaching the convenience of JavaScript object literals without losing type safety.

### What about `const`?

Since we're postponing compile-time evaluation, we don't necessarily need `const` in the first version.

We could allow module-level immutable bindings:

```solas
pub let Defaults = (
    maxConnections: 100,
    timeout: 30,
    retryCount: 3
)
```

Then:

```solas
import app.config.Defaults

println(Defaults.timeout)
```

And eventually introduce `const` when it has a meaningful semantic distinction from `let`.

### A more fundamental question: do we need structs?

Consider:

```solas
struct User {
    name: String
    age: Int
}
```

Versus:

```solas
type User = (
    name: String,
    age: Int
)
```

The second is a type alias for a named tuple. That means:

```solas
type User = (name: String, age: Int)
type Employee = (name: String, age: Int)
```

`User` and `Employee` are the same type.

However, combined with your distinct type proposal:

```solas
type User = distinct (
    name: String,
    age: Int
)

type Employee = distinct (
    name: String,
    age: Int
)
```

Now they're genuinely different types.

This raises an intriguing possibility: **structs could be nominal named tuples with additional features.**

We might still want dedicated struct syntax for default values, visibility, mutability, constructor generation, documentation, and readability.

```solas
struct User {
    name: String
    age: Int
    active: Bool = true
}
```

But the underlying representation and type-checking mechanisms could share a lot of machinery.

I'd retain structs for now, but this is definitely worth exploring.

**Question 5:** Should named tuples be structurally typed?

For example:

```solas
type Point = (x: Int, y: Int)
type Position = (x: Int, y: Int)

let point: Point = (x: 1, y: 2)
let position: Position = point
```

I'd say yes, unless one of them is explicitly declared `distinct`.

---

## 6. Iterators

We're agreed on the dedicated keyword.

```solas
iterator range(start: Int, end: Int) -> Int {
    var current = start

    while current < end do {
        yield current
        current += 1
    }
}
```

I like that you can immediately identify whether a declaration produces a single value or a sequence of values.

```solas
fn nextNumber() -> Int
iterator numbers() -> Int
```

And UFCS makes iterators particularly interesting.

```solas
iterator filter<T>(
    items: List<T>,
    predicate: (T) -> Bool
) -> T {
    for item in items do {
        if predicate(item) then yield item
    }
}
```

```solas
iterator map<T, R>(
    items: List<T>,
    transform: (T) -> R
) -> R {
    for item in items do {
        yield transform(item)
    }
}
```

Later, once we have an `Iterable<T>` trait, these functions can operate on both collections and other iterators.

```solas
let names = users
    .filter { _.active }
    .map { _.name }
    .take(10)
    .toList()
```

### Fallible iterators

We need to distinguish these two concepts eventually:

```solas
iterator readUsers(paths: List<String>) -> User! {
    for path in paths do {
        yield readUser(path)
    }
}
```

This yields individual fallible values.

But what about an iterator that can fail while obtaining its next value, terminating the entire iteration?

For example, streaming records from a database.

That's a separate semantic question that we can leave for when we design iterators in detail.

---

## 7. Loop expressions

I agree with your preference.

```solas
let user = loop {
    let id = promptUserId()

    let user = findUser(id) else continue

    break user
}
```

It composes perfectly with our existing control-flow system.

More examples:

```solas
let age = loop {
    let input = readLine()

    let age = parseInt(input) else {
        println("Please enter a valid number")
        continue
    }

    if age < 0 then continue

    break age
}
```

```solas
let connection = loop {
    let connection = connect() else err do {
        println("Connection failed: {err}")
        sleep(1000)
        continue
    }

    break connection
}
```

We can establish clear typing rules:

- `loop` takes its result type from its `break` expressions.
- All reachable `break` values must have compatible types.
- A bare `break` produces `Unit`.
- A loop with no reachable `break` has type `Never`.
- `for` and `while` produce `Unit`, since they may execute zero times.

---

## 8. Function call parentheses

There's a small inconsistency worth clarifying.

You said:

> All function calls should have a parenthesis.

But we previously agreed upon:

```solas
numbers.map { _ * 2 }
```

Which is technically a function call without parentheses.

I'm assuming your intention is that the trailing lambda syntax is the **only exception**.

```solas
println("Hello")              // Valid
println "Hello"               // Invalid

getUser()                     // Invocation
getUser                       // Function reference

user.isAdult()                // Invocation

numbers.map { _ * 2 }         // Valid
numbers.map({ _ * 2 })        // Valid
numbers.fold(0) { _1 + _2 }   // Valid
```

I think we can articulate a slightly more general rule:

**A function invocation must have an explicit argument list, an explicit trailing lambda, or both.**

A bare reference never invokes a function implicitly.

---

## 9. One more consequence of UFCS: function overloading

Now that we've committed to full UFCS, we should discuss overloading sooner rather than later.

```solas
fn length(value: String) -> Int
fn length<T>(value: List<T>) -> Int
fn length<K, V>(value: Map<K, V>) -> Int
```

```solas
"Hello".length()
[1, 2, 3].length()
```

Simple enough.

But consider:

```solas
fn print(value: Int)
fn print(value: String)
```

What is the type of this expression?

```solas
let f = print
```

The answer is that the compiler cannot determine which overload you're referring to. It should be a compile-time error.

However:

```solas
let f: (Int) -> Unit = print
```

Should work.

Likewise:

```solas
let numbers = [1, 2, 3]

numbers.forEach(print)
```

The expected argument type is `(Int) -> Unit`, so the compiler knows precisely which overload to select.

This fits nicely with the bidirectional type inference we discussed earlier.

My proposed initial overloading rules:

- Functions can be overloaded by parameter types and arity.
- Functions cannot be overloaded exclusively by return type.
- Expected function types can resolve overloaded function references.
- Ambiguous calls are compile-time errors.
- Module qualification resolves conflicts between imported declarations.
- UFCS and ordinary calls use exactly the same overload resolution algorithm.

I'd also avoid implicit numeric conversions initially, because they complicate overload resolution considerably.

---

## Where we're heading

Here's an example incorporating these latest decisions, assuming `use` and `Closeable` for now.

```solas
import std.fs
import std.json

type UserId = distinct Int
type Email = distinct String

error InvalidEmail(value: String)
error UserNotFound(id: UserId)

struct User {
    id: UserId
    name: String
    email: Email
    age: Int
    active: Bool = true
}

let Defaults = (
    minAge: 18,
    file: "users.json",
    maxResults: 100
)

fn isAdult(user: User) -> Bool {
    user.age >= Defaults.minAge
}

fn displayName(user: User) -> String {
    "{user.name} <{user.email}>"
}

fn findUser(users: List<User>, id: UserId) -> User? {
    users.find { _.id == id }
}

fn loadUsers(path: String) -> List<User>! {
    fs.open(path)!.use { file =>
        let content = file.readAll()!

        json.decode<List<User>>(content)
    }
}

fn statistics(users: List<User>) -> (total: Int, adults: Int) {
    (
        total: users.size(),
        adults: users.filter(isAdult).count()
    )
}

iterator activeUsers(users: List<User>) -> User {
    for user in users do {
        if not user.active then continue

        yield user
    }
}

fn main() -> ! {
    let users = loadUsers(Defaults.file)!

    let stats = users.statistics()

    println("Total users: {stats.total}")
    println("Adults: {stats.adults}")

    users.activeUsers()
        .filter(isAdult)
        .take(Defaults.maxResults)
        .map(displayName)
        .forEach { println(_) }

    let admin = users.findUser(UserId(1))
        else fail UserNotFound(UserId(1))

    println("Administrator: {admin.displayName()}")
}
```

I find this very cohesive. Particularly the fact that functions such as `isAdult`, `displayName`, `statistics`, and `activeUsers` are all ordinary declarations that can be used in whatever calling style makes the most sense.

## Decisions worth discussing next

| Topic | My recommendation |
|---|---|
| Static methods | Remove `::` initially; explore `Type<T>` |
| Distinct types | Minimal inherited operations |
| Resource management | Standard library `use` function |
| Resource trait | `Closeable` |
| Traits | Explicit conformance through ordinary functions |
| Named tuples | Structural typing |
| Structs | Retain as nominal types |
| Grouped constants | Module-level immutable named tuples |
| Function calls | Parentheses or trailing lambda required |
| Overloading | Based on argument types and arity |

I think our next major discussion should probably be **traits**. Now that we've settled on UFCS, we have an opportunity to design a trait system that feels considerably simpler than Rust's while retaining much of its expressiveness.

In fact, I'm starting to think Solas might be better described as a language with **functions, types, and capabilities**, rather than objects and methods. That distinction could guide many of our subsequent design decisions.

---

## User

> Question 1: How do you feel about types as receivers? Do you like the idea that User.anonymous() is simply syntactic sugar for anonymous(User)?

I really like option 3. Maybe even with runtime reflection, but it doesn't sound like it's a strict requirement for this?

> Question 2: Should distinct types implicitly inherit the underlying type's operations, or should they start with a minimal set of capabilities?

Minimal set of capabilities. Following Rust, we could have some sort of `.0` operator to get the underlying value, or a new keyword, or something like that, so we can do:

type Meters = distinct Float

let length1 = Meters(1.1)
let length2 = Meters(2.3)

if length1.0 < length2.0 then {
  // ...
}

Maybe not `.0`, but something like that

> What if closing the resource can fail?

If this is a possibility, then it would need a different method. We should enforce that `close()` should not return any error. This is the same behaviour as `defer` in Go or Nim, I think,

> My choices would be use and Closeable.

I agree with this

> Question 4: Do you like the idea that traits are contracts describing a set of ordinary functions, rather than a collection of special methods?

If by this you mean option C, then yes, I really like that and I like to make the `impl Trait for Type` explicit. The compiler can check this.

> 'd say yes, unless one of them is explicitly declared distinct.

Actually, I have a different idea... let's say that `type` _always_ introduces a distinct type:

type UserId = Int    // UserId is NOT an int, it's a new type, backed by an int

But then we can have the `type alias` declaration:

type alias Distance = Float  // Distance is an ordinary float

Makes sense?

> Later, once we have an Iterable<T> trait, these functions can operate on both collections and other iterators.

I wanted to avoid having an `Iterable` type but I guess you are right, we need this with UFCS... Unless we do something like

iterator filter(list: iterator T, predicate: ...)

What do you think? I would like to make these "visually distinct" from ordinary types. And we would be reusing the `iterator` keyword

> We can establish clear typing rules:
> loop takes its result type from its break expressions.
> All reachable break values must have compatible types.
> A bare break produces Unit.
> A loop with no reachable break has type Never.
> for and while produce Unit, since they may execute zero times.

100% agree

> A function invocation must have an explicit argument list, an explicit trailing lambda, or both.
> A bare reference never invokes a function implicitly.

Yes I agree. Saying that all function calls should have a parenthesis is not correct.

But just writing "[1, 2].max" is a reference to the `List.max` function, it does not call it. That's what I meant.

Here's my feedback. I agree with everything else you've said.

---

## Assistant

I particularly like two of your proposals: making distinct types the default and reusing `iterator` in type declarations. Both reduce the number of concepts a developer needs to learn.

There are also some interesting consequences of your clarification about function references.

## 1. Types as receivers — `Type<T>`

> Maybe even with runtime reflection, but it doesn't sound like it's a strict requirement for this?

Correct. We don't need runtime reflection to implement this.

We can introduce a built-in generic type, `Type<T>`, whose values represent types.

```solas
let t = User
```

The inferred type of `t` is `Type<User>`.

Then:

```solas
fn anonymous(t: Type<User>) -> User {
    User(name: "Anonymous", age: 0)
}
```

```solas
let user = User.anonymous()
```

The compiler simply translates the invocation into:

```solas
let user = anonymous(User)
```

And we get static methods essentially for free through UFCS.

### Avoiding unused parameters

Since the type parameter often won't be used directly, we could use `_` to discard it.

```solas
fn anonymous(_: Type<User>) -> User {
    User(name: "Anonymous", age: 0)
}

fn parse(_: Type<Int>, input: String) -> Int! {
    // ...
}

fn parse(_: Type<Float>, input: String) -> Float! {
    // ...
}
```

```solas
let user = User.anonymous()
let age = Int.parse("42")!
let price = Float.parse("19.99")!
```

### Generic constructors

This is where this approach becomes especially powerful.

```solas
fn fromJson<T: Decodable>(_: Type<T>, content: String) -> T! {
    json.decode<T>(content)
}
```

```solas
let user = User.fromJson(content)!
let config = Config.fromJson(content)!
let order = Order.fromJson(content)!
```

One ordinary generic function effectively introduces a static method for every type satisfying `Decodable`.

We could even support:

```solas
fn parse<T>(t: Type<T>, input: String) -> T!
    where T: Parseable {
    // ...
}
```

### What about reflection?

I'd distinguish three levels of functionality:

| Level | Example | Complexity |
|---|---|---|
| Type values | `User.anonymous()` | Low |
| Type metadata | `User.name()` | Moderate |
| Runtime reflection | `User.fields()`, dynamic invocation | High |

We only need the first level initially. An interpreter can represent a type value using a reference to its type descriptor, without exposing any reflection API.

Later, we might introduce functions such as:

```solas
fn name<T>(t: Type<T>) -> String

fn typeOf<T>(value: T) -> Type<T>
```

```solas
println(User.name())       // User
println(user.typeOf())     // User
```

One thing we'll need to resolve is namespace collisions between constructors, variables and type names. But that's manageable.

**I think we can officially discard `::`.**

---

## 2. Distinct types by default

> `type UserId = Int`

I think this is an improvement over both our previous proposals.

```solas
type UserId = Int
type ProductId = Int

type Meters = Float
type Seconds = Float

type Email = String
type Password = String
```

And aliases:

```solas
type alias Distance = Float
type alias UserList = List<User>
type alias Predicate<T> = (T) -> Bool
```

This gives us a beautifully simple distinction:

- `type` creates a type.
- `type alias` creates another name for an existing type.

```solas
type UserId = Int
type alias Age = Int

let id: UserId = 42         // Error
let id = UserId(42)         // OK

let age: Age = 42           // OK
let number: Int = age       // OK
```

It also works nicely with `Type<T>`:

```solas
fn parse(_: Type<UserId>, input: String) -> UserId! {
    let value = Int.parse(input)!

    if value <= 0 then fail InvalidUserId(value)

    UserId(value)
}
```

```solas
let id = UserId.parse("123")!
```

`UserId` and `Int` have different type identities. `Age` and `Int` do not.

### An interesting consequence for named tuples

```solas
type Point = (x: Float, y: Float)
type Position = (x: Float, y: Float)
```

These are now distinct types.

```solas
type alias Point = (x: Float, y: Float)
type alias Position = (x: Float, y: Float)
```

These are interchangeable.

That's exactly the behaviour I'd want.

---

## 3. Accessing the underlying value of a distinct type

I agree that we need a convenient solution here. Let's explore several possibilities.

```solas
type Meters = Float

let a = Meters(1.1)
let b = Meters(2.3)
```

### Option A — Positional access (`.0`)

Inspired by Rust's tuple structs.

```solas
if a.0 < b.0 then {
    println("Shorter")
}
```

This becomes somewhat natural if we support ordinary positional tuples:

```solas
let pair = ("Alice", 42)

println(pair.0)
println(pair.1)
```

However, I find `a.0` a little cryptic when `a` isn't actually a tuple.

It can also look rather strange with numeric values:

```solas
Meters(1.5).0
```

### Option B — Built-in `.value` property

```solas
if a.value < b.value then {
    println("Shorter")
}
```

```solas
fn add(a: Meters, b: Meters) -> Meters {
    Meters(a.value + b.value)
}
```

Very readable, but reserves the name `value` and introduces a special property that users might want to define themselves.

### Option C — Built-in `.raw` property

```solas
if a.raw < b.raw then {
    println("Shorter")
}
```

```solas
fn add(a: Meters, b: Meters) -> Meters {
    Meters(a.raw + b.raw)
}
```

```solas
let email = Email("alice@example.com")

println(email.raw.uppercase())
```

I prefer `raw` over `value` because it explicitly communicates that we're accessing the underlying representation.

### Option D — Built-in function `raw()`

Since we've adopted UFCS, why not use it?

```solas
if a.raw() < b.raw() then {
    println("Shorter")
}
```

Equivalent to:

```solas
if raw(a) < raw(b) then {
    println("Shorter")
}
```

We could think of every distinct type declaration as automatically generating a constructor and an accessor.

```solas
type Meters = Float
```

Conceptually generates:

```solas
fn Meters(value: Float) -> Meters
fn raw(value: Meters) -> Float
```

No special syntax. No new keyword. Just compiler-provided functions.

It even works nicely in functional code:

```solas
let distances = [Meters(10.0), Meters(20.0)]

let values = distances.map(raw)
```

### Option E — Explicit conversion

```solas
if Float(a) < Float(b) then {
    println("Shorter")
}
```

Or:

```solas
if a as Float < b as Float then {
    println("Shorter")
}
```

The disadvantage is that it requires you to know the underlying type, and it conflates representation access with general type conversion.

### Option F — Destructuring

```solas
let Meters(x) = a
let Meters(y) = b

if x < y then {
    println("Shorter")
}
```

This could be useful independently of whichever approach we choose.

### My preference

I'd choose **Option D, `raw()`**, potentially supplemented by destructuring.

```solas
type Meters = Float
type Seconds = Float
type Speed = Float

fn speed(distance: Meters, duration: Seconds) -> Speed {
    Speed(distance.raw() / duration.raw())
}
```

It's explicit, readable and requires no new grammatical constructs.

### What should happen with nested distinct types?

```solas
type UserId = Int
type AdminId = UserId

let id = AdminId(UserId(42))
```

I'd expect:

```solas
id.raw()        // UserId
id.raw().raw()  // Int
```

Each operation removes exactly one layer of distinction.

**Question 1:** Which syntax for accessing the underlying representation do you prefer?

```solas
a.0
a.value
a.raw
a.raw()
Float(a)
a as Float
```

---

## 4. Resource management — `use` and `Closeable`

Agreed. Let's establish the following contract:

```solas
trait Closeable {
    fn close(resource: Self)
}
```

`close()` cannot return a failure. Operations that require reporting failures need to happen separately.

```solas
fn flush(file: File) -> !
fn close(file: File)

impl Closeable for File
```

And our standard library implementation becomes:

```solas
fn use<T: Closeable, R>(
    resource: T,
    action: (T) -> R
) -> R {
    let result = action(resource)

    resource.close()

    result
}
```

Usage:

```solas
fn saveConfig(config: Config, path: String) -> ! {
    fs.create(path)!.use { file =>
        file.write(config.toJson()!)!
        file.flush()!
    }
}
```

A small clarification regarding Go and Nim: their `defer` mechanisms don't necessarily require deferred operations to be infallible. For example, Go permits `defer file.Close()` even though `Close()` returns an error; the error is simply discarded in that expression.

Our proposed contract is stricter, which I think is a good thing.

### An interesting application: locks

The exact same pattern could be applied to other resources.

```solas
mutex.lock().use { guard =>
    // Protected operation
}
```

Or database transactions:

```solas
database.begin()!.use { transaction =>
    transaction.insert(user)!
    transaction.commit()!
}
```

The transaction's `close()` could release its resources and roll back an uncommitted transaction, provided the implementation has an appropriate policy for cleanup failures.

All without adding language constructs.

---

## 5. Traits as contracts for ordinary functions

I think we're converging on something quite elegant.

```solas
trait Closeable {
    fn close(resource: Self)
}

trait Printable {
    fn toString(value: Self) -> String
}

trait Comparable {
    fn compare(a: Self, b: Self) -> Int
}
```

And then:

```solas
struct User {
    name: String
    age: Int
}

fn toString(user: User) -> String {
    "{user.name} ({user.age})"
}

fn compare(a: User, b: User) -> Int {
    a.age.compare(b.age)
}

impl Printable for User
impl Comparable for User
```

If a required function doesn't exist, the compiler reports an error at the `impl` declaration.

```text
error: User does not satisfy Comparable

    impl Comparable for User
    ^^^^^^^^^^^^^^^^^^^^^^^^

Missing function:

    fn compare(a: User, b: User) -> Int
```

This gives us several nice properties:

- No special method declarations.
- No implicit receivers.
- No implementation blocks duplicating ordinary function syntax.
- No accidental trait conformance.
- Existing functions can satisfy multiple traits.
- The compiler verifies conformance.

### UFCS with generic constraints

```solas
fn max<T: Comparable>(a: T, b: T) -> T {
    if a.compare(b) >= 0 then a else b
}
```

Equivalent to:

```solas
fn max<T: Comparable>(a: T, b: T) -> T {
    if compare(a, b) >= 0 then a else b
}
```

### Static functions in traits

Now that we have `Type<T>`, we can express static capabilities without special syntax:

```solas
trait Parseable {
    fn parse(t: Type<Self>, input: String) -> Self!
}
```

Implementation:

```solas
type UserId = Int

fn parse(_: Type<UserId>, input: String) -> UserId! {
    let value = Int.parse(input)!

    if value <= 0 then fail InvalidUserId(value)

    UserId(value)
}

impl Parseable for UserId
```

Generic usage:

```solas
fn parseAll<T: Parseable>(
    t: Type<T>,
    inputs: List<String>
) -> List<T!> {
    inputs.map { t.parse(_) }
}
```

```solas
let ids = UserId.parseAll(["1", "2", "3"])
let numbers = Int.parseAll(["10", "20", "30"])
```

I really like how these features compose.

### One issue we should resolve: external implementations

Suppose module A declares:

```solas
trait Printable {
    fn toString(value: Self) -> String
}
```

Module B declares:

```solas
struct User {
    name: String
}
```

Can module C do this?

```solas
fn toString(user: User) -> String {
    user.name
}

impl Printable for User
```

What if module D does the same thing with a different implementation?

Rust solves this through the orphan rules: broadly speaking, you must own either the trait or the implementing type to declare an implementation.

I'd consider adopting a similar rule initially, along with a requirement that each trait/type pair have only one implementation. The compiler should also bind required functions when checking the `impl`, rather than searching again at every call site.

**Question 2:** Should Solas allow implementing external traits for external types, or should we require ownership of at least one of them?

---

## 6. Iterators as a language-level type

> `iterator filter(list: iterator T, predicate: ...)`

I really like this idea.

With our current design, we already have several ways to construct types:

```solas
Int                 // Ordinary type
Int?                // Nullable type
Int!                // Fallible type
(Int) -> String     // Function type
(x: Int, y: Int)    // Named tuple type
```

Why not:

```solas
iterator Int        // Iterator type
```

Then:

```solas
iterator range(start: Int, end: Int) -> Int {
    var current = start

    while current < end do {
        yield current
        current += 1
    }
}
```

Calling it produces:

```solas
let numbers: iterator Int = range(0, 10)
```

Much like declaring a function:

```solas
fn next() -> Int
```

And referencing it:

```solas
let f: () -> Int = next
```

The parallel is quite nice.

### Generic iterator functions

```solas
iterator filter<T>(
    items: iterator T,
    predicate: (T) -> Bool
) -> T {
    for item in items do {
        if predicate(item) then yield item
    }
}
```

```solas
iterator map<T, R>(
    items: iterator T,
    transform: (T) -> R
) -> R {
    for item in items do {
        yield transform(item)
    }
}
```

```solas
iterator take<T>(
    items: iterator T,
    count: Int
) -> T {
    if count <= 0 then return

    var remaining = count

    for item in items do {
        yield item

        remaining -= 1

        if remaining == 0 then return
    }
}
```

Ordinary functions can consume iterators:

```solas
fn sum(items: iterator Int) -> Int {
    var total = 0

    for item in items do {
        total += item
    }

    total
}
```

```solas
fn first<T>(items: iterator T) -> T? {
    for item in items do {
        return item
    }

    null
}
```

Then:

```solas
let result = range(0, 1000)
    .filter { _ % 2 == 0 }
    .map { _ * 2 }
    .take(10)
    .sum()
```

All lazy until `sum()` consumes the iterator.

### But do we still need `Iterable`?

UFCS itself doesn't require an `Iterable` trait. The real question is how collections become iterators.

Consider:

```solas
let numbers = [1, 2, 3, 4, 5]

numbers.filter { _ > 2 }
```

Our `filter` function expects `iterator Int`.

But `numbers` has type `List<Int>`.

And a list isn't an iterator. A list can be traversed multiple times, whereas an iterator generally represents a stateful, consumable sequence.

There are three approaches.

### Option A — Explicit iterator conversion

```solas
let result = numbers
    .iter()
    .filter { _ > 2 }
    .map { _ * 2 }
    .toList()
```

Very similar to Rust.

Collections provide a function:

```solas
iterator iter<T>(items: List<T>) -> T {
    // ...
}
```

Likewise for custom collections.

```solas
iterator iter(users: UserCollection) -> User {
    // ...
}
```

Clear, predictable and no implicit conversions.

The disadvantage is writing `.iter()` frequently.

### Option B — Implicit conversion through an iteration protocol

The compiler knows that whenever an `iterator T` is expected, it can look for a compatible `iter()` function on the supplied value.

```solas
numbers.filter { _ > 2 }
```

Is interpreted as:

```solas
filter(numbers.iter(), { _ > 2 })
```

For custom collections:

```solas
struct ShoppingCart {
    products: List<Product>
}

iterator iter(cart: ShoppingCart) -> Product {
    for product in cart.products do {
        yield product
    }
}
```

Now:

```solas
cart
    .filter { _.available }
    .map { _.price }
    .sum()
```

Custom collections work automatically.

There's no need to expose an `Iterable<T>` type in function signatures, but we have effectively introduced an implicit iteration protocol.

### Option C — Explicit conformance, implicit conversion

We could combine your visual preference with our explicit trait philosophy.

```solas
trait Iterable<T> {
    fn iter(value: Self) -> iterator T
}
```

```solas
iterator iter(cart: ShoppingCart) -> Product {
    for product in cart.products do {
        yield product
    }
}

impl Iterable<Product> for ShoppingCart
```

Functions would still use your preferred syntax:

```solas
iterator filter<T>(
    items: iterator T,
    predicate: (T) -> Bool
) -> T
```

But the compiler would allow automatic conversion of types implementing `Iterable<T>` into `iterator T` when needed.

This avoids accidental conformance while keeping everyday code clean.

### My recommendation

I'd lean toward **C**, provided we restrict this conversion to iteration rather than introducing a general implicit conversion system.

| Feature | A | B | C |
|---|---|---|---|
| `.iter()` required | Yes | No | No |
| Explicit conformance | Not required | No | Yes |
| Custom collections | Yes | Yes | Yes |
| Special compiler rule for conversion | No | Yes | Yes |
| Clean collection pipelines | Good | Excellent | Excellent |

However, Option A would be perfectly reasonable for an initial implementation.

**Question 3:** How important is avoiding `.iter()` to you?

```solas
numbers.iter().filter { _ > 2 }.map { _ * 2 }
```

Versus:

```solas
numbers.filter { _ > 2 }.map { _ * 2 }
```

### Another question: iterator consumption

```solas
let numbers = range(0, 10)

numbers.forEach { println(_) }
numbers.forEach { println(_) }
```

I'd expect the second invocation to produce no output because the iterator has already been consumed.

Whereas:

```solas
let numbers = [1, 2, 3]

numbers.forEach { println(_) }
numbers.forEach { println(_) }
```

Both invocations work because each obtains a fresh iterator from the collection.

This distinction is important enough that I think making `iterator T` visually distinct is a particularly good idea.

---

## 7. Function references and bound functions

> Just writing `[1, 2].max` is a reference to the `List.max` function, it does not call it.

Yes! And there's an interesting semantic detail here.

Consider:

```solas
fn add(a: Int, b: Int) -> Int = a + b
```

```solas
let f = add
```

The inferred type of `f` is:

```solas
(Int, Int) -> Int
```

But what happens when we write:

```solas
let addFive = 5.add
```

I would expect the first argument to be bound automatically.

```solas
let addFive: (Int) -> Int = 5.add
```

```solas
println(addFive(10))  // 15
```

This is equivalent to:

```solas
let addFive = { x: Int => add(5, x) }
```

We've just introduced a limited form of **partial application** through UFCS, without any special syntax.

### Your example

Assuming `max` returns a nullable integer:

```solas
fn max(items: List<Int>) -> Int?
```

Then:

```solas
let getMax = [1, 2].max
```

Has type:

```solas
() -> Int?
```

And:

```solas
println(getMax())  // 2
```

### More examples

```solas
fn startsWith(text: String, prefix: String) -> Bool {
    // ...
}

let check = "Hello, world".startsWith

println(check("Hello"))   // true
println(check("Goodbye")) // false
```

```solas
fn send(client: HttpClient, request: Request) -> Response! {
    // ...
}

let sendRequest = client.send

let response = sendRequest(request)!
```

Or:

```solas
fn hasPermission(user: User, permission: Permission) -> Bool {
    // ...
}

let allowed = permissions.filter(user.hasPermission)
```

I think that's an extremely nice consequence of UFCS.

### One subtle implementation detail

The receiver expression should be evaluated exactly once, when the bound function is created.

```solas
let send = createClient().send
```

Should behave like:

```solas
let client = createClient()

let send = { request: Request =>
    client.send(request)
}
```

Not:

```solas
let send = { request: Request =>
    createClient().send(request)
}
```

Otherwise, every invocation would create a new client.

### Another ambiguity: fields versus functions

```solas
struct User {
    name: String
}

fn name(user: User) -> String {
    user.name.uppercase()
}
```

What is:

```solas
let x = user.name
```

A field or a bound function reference?

I'd establish the following rules:

```solas
user.name       // Field, if it exists
user.name()     // Invoke field if callable; otherwise UFCS
name(user)      // Explicit function invocation
```

If a field shadows a UFCS function reference, you can still write:

```solas
let f = { => name(user) }
```

Alternatively, we could reject ambiguous bindings entirely.

**Question 4:** Do you agree that `value.function` should automatically bind the first argument, giving us partial application?

I think this might be one of the most attractive functional programming features we've come up with so far.

---

## 8. An interesting consequence: a very small functional programming core

With all these decisions combined, look at how few concepts we actually need.

```solas
fn multiply(a: Int, b: Int) -> Int = a * b
fn greaterThan(a: Int, b: Int) -> Bool = a > b

let double = 2.multiply

let numbers = [1, 2, 3, 4, 5]

let result = numbers
    .map(double)
    .filter { _ > 5 }
    .toList()
```

Or using type-level receivers:

```solas
let parseInt = Int.parse

let results = ["1", "2", "3"]
    .map(parseInt)
    .toList()
```

Here `Int.parse` has type:

```solas
(String) -> Int!
```

And `results` has type:

```solas
List<Int!>
```

This combines:

- Generic functions.
- Type values.
- UFCS.
- Bound function references.
- First-class fallibility.
- Lazy iterators.
- Type inference.

Without requiring dedicated syntax for any of the interactions between them.

That's a really good sign for the language design.

---

## 9. Putting our latest decisions together

Here's what a moderately realistic Solas program might look like now, assuming `raw()` and implicit iteration for the sake of illustration.

```solas
import std.fs
import std.json

type UserId = Int
type Email = String

type alias UserList = List<User>
type alias UserPredicate = (User) -> Bool

error InvalidUserId(value: Int)
error InvalidEmail(value: String)
error UserNotFound(id: UserId)

struct User {
    id: UserId
    name: String
    email: Email
    age: Int
    active: Bool = true
}

trait Parseable {
    fn parse(t: Type<Self>, input: String) -> Self!
}

fn parse(_: Type<UserId>, input: String) -> UserId! {
    let value = Int.parse(input)!

    if value <= 0 then fail InvalidUserId(value)

    UserId(value)
}

fn parse(_: Type<Email>, input: String) -> Email! {
    if not input.contains("@") then fail InvalidEmail(input)

    Email(input)
}

impl Parseable for UserId
impl Parseable for Email

fn isAdult(user: User) -> Bool = user.age >= 18

fn displayName(user: User) -> String {
    "{user.name} <{user.email.raw()}>"
}

fn load(_: Type<User>, path: String) -> User! {
    fs.open(path)!.use { file =>
        let content = file.readAll()!

        json.decode<User>(content)
    }
}

iterator loadUsers(paths: iterator String) -> User! {
    for path in paths do {
        yield User.load(path)
    }
}

fn main() -> ! {
    let paths = fs.list("users")!

    let users = MutableList<User>()

    for result in paths.loadUsers() do {
        let user = result else err do {
            println("Skipping invalid user: {err}")
            continue
        }

        users.add(user)
    }

    users
        .filter { _.active }
        .filter(isAdult)
        .map(displayName)
        .forEach { println(_) }
}
```

---

## Current decisions

I think we can consider the following settled:

| Feature | Decision |
|---|---|
| Instance methods | Full UFCS |
| Static methods | Type values through `Type<T>` and UFCS |
| `::` syntax | Removed |
| Distinct types | `type UserId = Int` |
| Type aliases | `type alias UserId = Int` |
| Distinct type capabilities | Minimal by default |
| Named tuples | Supported |
| Traits | Contracts over ordinary functions |
| Trait implementation | Explicit `impl Trait for Type` |
| Resource management | Standard library `use` |
| Resource trait | `Closeable` with infallible `close()` |
| Iterator declarations | `iterator` keyword |
| Iterator types | `iterator T` |
| Loop expressions | Typed `break` values |
| Function references | Bare references never invoke functions |
| Function invocation | Argument list, trailing lambda, or both |

## Outstanding questions

1. **Underlying value access:** `.raw()`, `.raw`, `.0`, or something else?
2. **Trait ownership:** Should we adopt Rust-like orphan rules?
3. **Iterator conversion:** Explicit `.iter()` or implicit conversion through `Iterable<T>`?
4. **Bound functions:** Should `5.add` produce a function of type `(Int) -> Int`?
5. **Fields versus UFCS:** Should existing fields take precedence over bound function references?

I also think we're approaching the point where we should revisit **mutability, value semantics and reference semantics**. In particular, bound functions, iterators, closures and resource management all depend on what exactly happens when a value is assigned, passed to a function, or captured by a lambda.

That's probably the largest remaining foundational decision in Solas.

---

## User

> Avoiding unused parameters
> Since the type parameter often won't be used directly, we could use _ to discard it.
> fn anonymous(_: Type<User>) -> User {
>     User(name: "Anonymous", age: 0)
> }

Or we can just add a compiler rule... if the 1st parameter is of type `Type<T>`, naming it is optional. So there are both equivalent:

fn anonymous(Type<User>)

fn anonymous(_: Type<User>)

So the 1st one is just syntactic sugar. Maybe we can reuse the `type` keyword?

fn anonymous(type User) -> User

> These are now distinct types.
> type alias Point = (x: Float, y: Float)
> type alias Position = (x: Float, y: Float)
> These are interchangeable.
> That's exactly the behaviour I'd want.

I agree!

> Question 1: Which syntax for accessing the underlying representation do you prefer?
> a.0
> a.value
> a.raw
> a.raw()
> Float(a)
> a as Float

I think I still prefer the `.0` approach. Imagine this instead

type Point = (Int, Int)

Then we definitely need something like `.0`, `.1`, etc (to access unnamed members of the type)

A rule should be that type members should all be named or unnamed, you cannot mix both, e.g.

type Person = (name: String, Int) //Invalid

> struct User {
>     name: String
>     age: Int
> }

I'm still torn between adding `struct` or just using

type User = (name: String, age: Int)

What do you think?

> Question 2: Should Solas allow implementing external traits for external types, or should we require ownership of at least one of them?

I'd tend towards saying that allowing implementation of external traits is good but there's probably a downside and I guess this is not why Rust went this way. Can you tell me more?

> fn iter(value: Self) -> iterator T

I'm not sure if this should be like this or

iterator iter(value: Self) -> T

What do you think?

> iterator iter(cart: ShoppingCart) -> Product {
>     for product in cart.products do {
>         yield product
>     }
> }

Based on my previous comment, perhaps `iterator` should be part of the return type and not a separate keyword to declare functions, e.g.

fn iter(cart: ShoppingCart) -> iterator Product

Makes sense?

> We've just introduced a limited form of partial application through UFCS, without any special syntax.

Is this currying? I would prefer Scala's syntax for this, to make it explicit:

let addFive = 5.add(_)

---

## Assistant

I think we're at an interesting point where several of our design decisions are converging towards a smaller, more consistent language. In particular, I'm increasingly questioning whether we need `struct` at all.

Let's go through your observations.

## 1. Type receivers — reusing the `type` keyword

> `fn anonymous(type User) -> User`

I really like this proposal. Let's compare the three alternatives:

```solas
fn anonymous(_: Type<User>) -> User

fn anonymous(Type<User>) -> User

fn anonymous(type User) -> User
```

The third one communicates the intention most clearly, in my opinion.

Consider a more complete example:

```solas
type User = (
    name: String,
    age: Int
)

fn anonymous(type User) -> User {
    User(name: "Anonymous", age: 0)
}

fn fromJson(type User, content: String) -> User! {
    json.decode<User>(content)
}
```

```solas
let user = User.anonymous()
let other = User.fromJson(content)!
```

Particularly nice with distinct types:

```solas
type Email = String

fn parse(type Email, input: String) -> Email! {
    if not input.contains("@") then fail InvalidEmail(input)

    Email(input)
}
```

```solas
let email = Email.parse("alice@example.com")!
```

### What about generics?

```solas
fn fromJson<T: Decodable>(type T, content: String) -> T! {
    json.decode<T>(content)
}
```

That's very readable.

We could formally define:

```solas
type T
```

In a parameter declaration as syntactic sugar for:

```solas
_: Type<T>
```

And if you actually need to reference the type value through a parameter name, use the regular syntax:

```solas
fn parseAll<T: Parseable>(
    t: Type<T>,
    inputs: List<String>
) -> List<T!> {
    inputs.map { t.parse(_) }
}
```

### Should it be restricted to the first parameter?

I'm inclined to say no.

Consider:

```solas
fn decode<T: Decodable>(content: String, type T) -> T! {
    // ...
}
```

This allows:

```solas
let user = content.decode(User)!
```

Compare that with:

```solas
let user = User.decode(content)!
```

Both are ordinary applications of UFCS, depending on how the function was declared.

I don't see a strong reason to restrict the shorthand to the first parameter, although that's probably where it would be most commonly used.

### Another possibility

We could make `type` itself the syntax for type values, eliminating `Type<T>` from user-facing syntax altogether.

```solas
fn anonymous(type User) -> User

fn parseAll<T: Parseable>(
    t: type T,
    inputs: List<String>
) -> List<T!>
```

```solas
let t: type User = User
```

This would be consistent with your proposed iterator syntax:

```solas
let t: type User
let items: iterator User
```

However, we should consider whether reusing `type` in so many contexts becomes confusing.

**My preference:** Keep `Type<T>` as the underlying type and introduce `type T` as shorthand for an unnamed type parameter.

---

## 2. Positional access with `.0`, `.1`, etc.

Your example has convinced me.

```solas
type Point = (Int, Int)
```

```solas
let point = Point(10, 20)

println(point.0)
println(point.1)
```

This is very natural, particularly given that we're already supporting tuples.

Now consider:

```solas
type UserId = Int
```

We could establish a uniform model where a distinct type backed by a single scalar value behaves, for positional access, like a single-member aggregate.

```solas
let id = UserId(42)

println(id.0)  // 42
```

Similarly:

```solas
type Meters = Float
type Seconds = Float
type Speed = Float

fn speed(distance: Meters, duration: Seconds) -> Speed {
    Speed(distance.0 / duration.0)
}
```

### Named versus unnamed members

I agree that we should prohibit mixing them.

```solas
type Point = (Int, Int)                    // Valid
type Point = (x: Int, y: Int)              // Valid

type Person = (name: String, Int)          // Invalid
type Person = (String, age: Int)           // Invalid
```

Then I'd establish the following access rules:

```solas
type Point = (Int, Int)

let point = Point(10, 20)

point.0    // OK
point.1    // OK
point.x    // Error
point.2    // Error
```

```solas
type Point = (x: Int, y: Int)

let point = Point(x: 10, y: 20)

point.x    // OK
point.y    // OK
point.0    // Error
```

I'd prohibit positional access for named members to avoid making their declaration order part of the public interface unnecessarily.

### An interesting consistency

```solas
type UserId = Int
type Coordinates = (Float, Float)
type Person = (name: String, age: Int)
```

All three declarations introduce nominal types. The difference is simply the shape of the data they contain.

| Declaration | Construction | Access |
|---|---|---|
| `type A = Int` | `A(42)` | `a.0` |
| `type B = (Int, Int)` | `B(1, 2)` | `b.0`, `b.1` |
| `type C = (x: Int, y: Int)` | `C(x: 1, y: 2)` | `c.x`, `c.y` |

There's a small semantic detail we'll need to formalize: a tuple written directly in a `type` declaration defines its members, rather than wrapping the entire tuple in an additional `.0` member.

```solas
type Point = (Int, Int)

point.0      // Int
point.0.0    // Invalid
```

Whereas wrapping an existing nominal type would preserve that layer:

```solas
type Point = (Int, Int)
type Origin = Point

let origin = Origin(Point(0, 0))

origin.0      // Point
origin.0.0    // Int
```

I think that is reasonable.

---

## 3. Do we actually need `struct`?

Honestly, **I'm leaning towards removing it.**

Let's compare both syntaxes.

### Traditional structs

```solas
struct User {
    id: UserId
    name: String
    email: Email
    age: Int
    active: Bool = true
}
```

### Nominal named tuples

```solas
type User = (
    id: UserId,
    name: String,
    email: Email,
    age: Int,
    active: Bool = true
)
```

Visually, I don't see any significant disadvantage to the second approach.

And it makes the language considerably more uniform.

### Consider all the following types

```solas
type UserId = Int

type Email = String

type Coordinates = (Float, Float)

type Point = (x: Float, y: Float)

type User = (
    id: UserId,
    name: String,
    email: Email,
    age: Int,
    active: Bool = true
)

type Pair<A, B> = (A, B)

type Response<T> = (
    status: Int,
    body: T
)
```

One keyword. One declaration mechanism. No distinction between tuple structs, ordinary structs, and single-value wrappers.

Since we have UFCS, we also don't need structs as containers for methods.

```solas
type Rectangle = (
    width: Float,
    height: Float
)

fn area(rect: Rectangle) -> Float {
    rect.width * rect.height
}

fn perimeter(rect: Rectangle) -> Float {
    2.0 * (rect.width + rect.height)
}

fn square(type Rectangle, side: Float) -> Rectangle {
    Rectangle(width: side, height: side)
}
```

```solas
let rect = Rectangle.square(10.0)

println(rect.area())
println(rect.perimeter())
```

I think this looks excellent.

### What would we lose by removing `struct`?

There are a few things traditional structs usually provide beyond named tuples.

#### Default values

We could simply allow them in nominal type declarations:

```solas
type ServerConfig = (
    host: String = "localhost",
    port: Int = 8080,
    timeout: Int = 30
)
```

```solas
let config = ServerConfig(port: 3000)
```

#### Field visibility

```solas
pub type User = (
    pub name: String,
    pub email: Email,
    passwordHash: String
)
```

We haven't settled visibility rules yet, but there's nothing preventing this syntax.

#### Mutable fields

```solas
type Counter = (
    var value: Int = 0
)
```

Again, something we haven't settled yet, but perfectly expressible.

#### Recursive types

```solas
type Node<T> = (
    value: T,
    next: Node<T>?
)
```

Whether this is allowed depends on our eventual representation and reference semantics, not whether we use the `struct` keyword.

#### Documentation

```solas
type User = (
    /// Unique database identifier.
    id: UserId,

    /// Public display name.
    name: String,

    /// Whether the account is enabled.
    active: Bool = true
)
```

No problem either.

### An important distinction: type declarations versus type aliases

```solas
type Point = (x: Int, y: Int)

type alias Coordinates = (x: Int, y: Int)
```

```solas
let a = Point(x: 1, y: 2)
let b = (x: 1, y: 2)

let c: Coordinates = b    // OK
let d: Point = b          // Error
```

The first is nominal, the second is structural.

This means that we get both nominal and structural data types using the same syntax, with one explicit keyword distinguishing them.

### My only reservation: constructors

Should we allow positional construction of named types?

```solas
type Point = (x: Int, y: Int)

let a = Point(x: 1, y: 2)
let b = Point(1, 2)
```

And should we allow shorthand when local variable names match?

```solas
let x = 10
let y = 20

let point = Point(x, y)
```

I lean towards requiring named arguments for named members, potentially with a shorthand:

```solas
let point = Point(x:, y:)
```

Ruby supports something similar, although I'm not entirely convinced by the trailing colon aesthetically.

**Question 1:** Would you be comfortable removing `struct` entirely and using `type` for all nominal data declarations?

**Question 2:** Should named members require named arguments during construction, or should positional construction also be allowed?

---

## 4. External trait implementations and Rust's orphan rules

This is a very interesting subject because the problem isn't necessarily apparent until you start building a package ecosystem.

The underlying issue is called **coherence**.

In simplified terms, coherence means that for a given combination of trait and type, the language can determine a single, consistent implementation.

### The scenario

Imagine three independent libraries.

**Library A — `serialization`**

```solas
pub trait JsonSerializable {
    fn toJson(value: Self) -> String
}
```

**Library B — `datetime`**

```solas
pub type Date = (
    year: Int,
    month: Int,
    day: Int
)
```

**Library C — `iso_dates`**

```solas
import serialization.JsonSerializable
import datetime.Date

pub fn toJson(date: Date) -> String {
    "\"{date.year}-{date.month}-{date.day}\""
}

impl JsonSerializable for Date
```

Neither the trait nor the type belongs to library C.

So far, everything is fine.

Now imagine somebody creates another library.

**Library D — `american_dates`**

```solas
import serialization.JsonSerializable
import datetime.Date

pub fn toJson(date: Date) -> String {
    "\"{date.month}/{date.day}/{date.year}\""
}

impl JsonSerializable for Date
```

Also perfectly reasonable in isolation.

Now your application depends on both libraries.

```solas
import iso_dates
import american_dates
```

Which implementation should be used?

```solas
let date = Date(year: 2026, month: 12, day: 14)

println(date.toJson())
```

At first glance, you might say: issue a compiler error and require qualification.

```solas
iso_dates.toJson(date)
```

Which is fine for direct calls. But consider generic functions.

```solas
fn serialize<T: JsonSerializable>(value: T) -> String {
    value.toJson()
}
```

```solas
serialize(date)
```

Which implementation does this use?

The implementation might even be selected inside another library that your code doesn't directly control.

### The more subtle problem: dependency updates

Suppose you're using library C, and everything works.

Later, the author of the `datetime` library decides to provide official JSON support:

```solas
impl JsonSerializable for Date
```

Suddenly, updating the dependency introduces a conflicting implementation.

Neither library author has necessarily done anything unreasonable, but your application no longer compiles.

### Rust's approach

Rust's orphan rules, simplified, require that a trait implementation be declared in a crate that owns either:

- The trait.
- The implementing type.

There are additional rules concerning generic parameters and covered types, but that's the underlying intuition.

| Trait | Type | Implementation allowed |
|---|---|---|
| Local | Local | Yes |
| Local | External | Yes |
| External | Local | Yes |
| External | External | No |

The orphan rules work alongside overlap checking to preserve coherence. They also allow library authors to reason about potential downstream implementations when evolving their APIs, although they don't prevent every possible breaking change.

### How would we solve this in Solas?

I see four approaches.

### Option A — Rust-style orphan rules

Require ownership of either the trait or the type.

If you really need an external implementation, create a wrapper:

```solas
type IsoDate = Date

fn toJson(date: IsoDate) -> String {
    let d = date.0

    "\"{d.year}-{d.month}-{d.day}\""
}

impl JsonSerializable for IsoDate
```

```solas
serialize(IsoDate(date))
```

In Solas, this is particularly attractive because creating a distinct type is so inexpensive.

```solas
type IsoDate = Date
type AmericanDate = Date
```

The two representations can now coexist without ambiguity.

### Option B — Allow everything, reject conflicting implementations

```solas
impl JsonSerializable for Date
```

Anyone can implement anything.

The compiler rejects any application containing conflicting implementations for the same trait/type combination.

Simple initially, but potentially frustrating once third-party packages become involved.

### Option C — Scoped implementations

Allow importing trait implementations explicitly.

Hypothetical syntax:

```solas
import iso_dates.impl JsonSerializable for Date
```

Different modules could have different implementations in scope.

This is similar in spirit to Scala's contextual abstractions.

The downside is that trait behaviour may depend on the imports of a particular module. We'd also need to define how implementations are passed through generic function calls.

### Option D — Named implementations

```solas
impl IsoSerialization: JsonSerializable for Date {
    // ...
}

impl AmericanSerialization: JsonSerializable for Date {
    // ...
}
```

Then explicitly select the implementation:

```solas
serialize(date, using: IsoSerialization)
```

Quite powerful, but now we've introduced a new level of complexity that I'm not sure we want.

### My recommendation

I'd adopt **Option A**, especially because Solas already makes distinct types easy to declare.

However, there's an important distinction given our UFCS design.

**We should allow ordinary functions on external types without restriction.**

```solas
import datetime.Date

fn isWeekend(date: Date) -> Bool {
    // ...
}
```

```solas
date.isWeekend()
```

Perfectly legal. You don't own `Date`, but you're just declaring a function.

Only explicit trait conformance needs the ownership restriction.

This gives us a large portion of the flexibility you're looking for without compromising global trait coherence.

---

## 5. Iterators — should `iterator` be part of the return type?

> `fn iter(cart: ShoppingCart) -> iterator Product`

Yes. I think I prefer this over the original approach.

Let's compare:

```solas
iterator range(start: Int, end: Int) -> Int {
    // ...
}
```

Versus:

```solas
fn range(start: Int, end: Int) -> iterator Int {
    // ...
}
```

The second one communicates the actual return type of the function.

It also means all functions are declared using `fn`, reinforcing the consistency of the language.

```solas
fn add(a: Int, b: Int) -> Int

fn findUser(id: Int) -> User?

fn loadUser(id: Int) -> User!

fn users() -> iterator User

fn multiplier(factor: Int) -> (Int) -> Int
```

And traits become more straightforward:

```solas
trait Iterable<T> {
    fn iter(value: Self) -> iterator T
}
```

```solas
fn iter(cart: ShoppingCart) -> iterator Product {
    for product in cart.products do {
        yield product
    }
}

impl Iterable<Product> for ShoppingCart
```

### The important distinction: returning an iterator versus generating one

Consider these two functions:

```solas
fn numbers() -> iterator Int {
    yield 1
    yield 2
    yield 3
}
```

```solas
fn numbers() -> iterator Int {
    range(1, 4)
}
```

The first creates an iterator using `yield`.

The second returns an existing iterator.

Both have exactly the same signature.

I think this is desirable. The caller shouldn't need to know how the iterator was created.

We could establish the following rules:

- `yield` is only legal inside a function or lambda whose result is an iterator.
- A function containing `yield` in its own body is a generator.
- A generator produces values lazily.
- A bare `return` ends iteration.
- Returning a value from a generator is prohibited.
- A function returning an iterator without using `yield` behaves like an ordinary function.

For example:

```solas
fn activeUsers(users: iterator User) -> iterator User {
    for user in users do {
        if user.active then yield user
    }
}
```

Equivalent implementation:

```solas
fn activeUsers(users: iterator User) -> iterator User {
    users.filter { _.active }
}
```

### Generic higher-order functions

```solas
fn map<T, R>(
    items: iterator T,
    transform: (T) -> R
) -> iterator R {
    for item in items do {
        yield transform(item)
    }
}
```

```solas
fn filter<T>(
    items: iterator T,
    predicate: (T) -> Bool
) -> iterator T {
    for item in items do {
        if predicate(item) then yield item
    }
}
```

```solas
fn take<T>(items: iterator T, n: Int) -> iterator T {
    if n <= 0 then return

    var remaining = n

    for item in items do {
        yield item

        remaining -= 1

        if remaining == 0 then return
    }
}
```

### Iterator types and fallibility

This also gives us an opportunity to establish precedence rules for type modifiers.

```solas
iterator User     // Iterator of users
iterator User?    // Iterator of nullable users
iterator User!    // Iterator of fallible users
(iterator User)!  // Fallible operation producing an iterator
```

These are genuinely different types.

```solas
fn readUsers(paths: iterator String) -> iterator User! {
    for path in paths do {
        yield loadUser(path)
    }
}
```

Versus:

```solas
fn readUsers(path: String) -> (iterator User)! {
    let content = fs.read(path)!
    let users = json.decode<List<User>>(content)!

    users.iter()
}
```

The second performs fallible work immediately and returns an iterator on success.

The first performs work lazily and produces individual fallible values.

### One thing we should be careful about

Generators and resource management can interact in surprising ways:

```solas
fn lines(path: String) -> (iterator String)! {
    fs.open(path)!.use { file =>
        file.lines()
    }
}
```

Here the file is closed before the returned iterator is consumed.

This is another example of resources escaping `use`. We'll need to think about resource-owning iterators when we get to the iterator implementation.

But as far as syntax is concerned, I'm completely sold on `fn ... -> iterator T`.

---

## 6. Currying versus partial application

> Is this currying?

Not quite, although they're closely related concepts.

### Currying

Currying transforms a function accepting multiple arguments into a sequence of functions, each accepting a single argument.

An ordinary function:

```solas
fn add(a: Int, b: Int) -> Int {
    a + b
}
```

Has type:

```solas
(Int, Int) -> Int
```

Its curried equivalent:

```solas
fn add(a: Int) -> (Int) -> Int {
    { b => a + b }
}
```

Has type:

```solas
(Int) -> (Int) -> Int
```

Usage:

```solas
let addFive = add(5)

println(addFive(10))  // 15
```

Or:

```solas
println(add(5)(10))  // 15
```

### Partial application

Partial application means supplying some arguments to a function and producing another function that accepts the remaining arguments.

```solas
fn add(a: Int, b: Int) -> Int = a + b

let addFive = add(5, _)
```

The original function remains:

```solas
(Int, Int) -> Int
```

But the resulting function has type:

```solas
(Int) -> Int
```

Your proposed syntax is **placeholder-based partial application**, and I think it's a very good fit for Solas.

---

## 7. Scala-style partial application

```solas
fn add(a: Int, b: Int) -> Int = a + b

let addFive = 5.add(_)
```

Equivalent to:

```solas
let addFive = add(5, _)
```

Equivalent to:

```solas
let addFive = { x: Int => add(5, x) }
```

Very nice.

And it allows binding arbitrary arguments, rather than only the receiver.

```solas
fn subtract(a: Int, b: Int) -> Int = a - b

let subtractFive = subtract(_, 5)
let subtractFromFive = subtract(5, _)
```

```solas
subtractFive(10)       // 5
subtractFromFive(10)   // -5
```

More examples:

```solas
fn multiply(a: Int, b: Int) -> Int = a * b

let double = multiply(_, 2)
let triple = multiply(_, 3)

numbers.map(double)
```

```solas
fn startsWith(text: String, prefix: String) -> Bool {
    // ...
}

let startsWithA = startsWith(_, "A")

names.filter(startsWithA)
```

Or even directly:

```solas
names.filter(startsWith(_, "A"))
```

Compared with:

```solas
names.filter { _.startsWith("A") }
```

I think both have their place.

### Multiple placeholders

Suppose:

```solas
fn calculate(a: Int, b: Int, c: Int) -> Int {
    a * b + c
}
```

We could write:

```solas
let f = calculate(_1, 2, _2)
```

Equivalent to:

```solas
let f = { a: Int, c: Int => calculate(a, 2, c) }
```

And even reorder arguments:

```solas
let reversed = subtract(_2, _1)
```

```solas
reversed(10, 20)  // 10
```

### Consistency with our existing placeholder semantics

We already agreed that `_` always refers to the same single argument.

Therefore:

```solas
let square = multiply(_, _)
```

Should be equivalent to:

```solas
let square = { x: Int => multiply(x, x) }
```

Whereas:

```solas
let product = multiply(_1, _2)
```

Would be equivalent to the original two-argument function.

This differs from Scala's positional placeholder semantics, but it's consistent with our earlier design.

```solas
numbers.map { _ * _ }
```

I think maintaining that consistency is important.

---

## 8. An ambiguity with shorthand lambdas

There's a significant interaction here we need to address.

Consider:

```solas
numbers.map { multiply(_, 2) }
```

Before introducing partial application, this meant:

```solas
numbers.map { x => multiply(x, 2) }
```

But now:

```solas
multiply(_, 2)
```

Is itself a function expression.

Does the outer block produce that function? Does it introduce a lambda? Are we accidentally mapping integers into functions?

I'd establish clear placeholder scoping rules.

### Proposal: explicit lambda shorthand takes precedence when present

Inside a shorthand lambda, placeholders belong to that lambda.

```solas
numbers.map { multiply(_, 2) }
```

Means:

```solas
numbers.map { x => multiply(x, 2) }
```

Outside such a lambda, a placeholder in a function argument list creates a partially applied function.

```solas
let double = multiply(_, 2)
```

And:

```solas
numbers.map(multiply(_, 2))
```

Works as expected.

However, consider an explicitly named lambda:

```solas
users.map { user =>
    hasPermission(user, _)
}
```

There is no shorthand parameter here, so `_` could produce a partially applied function.

The result would be a collection of functions:

```solas
List<(Permission) -> Bool>
```

Or an equivalent iterator type.

We need to establish the exact scope rules carefully, particularly for nested calls and trailing lambdas.

### A simple way to think about it

```solas
{ _ * 2 }              // Lambda shorthand
multiply(_, 2)         // Partial application
{ multiply(_, 2) }     // Lambda shorthand
{ x => multiply(x, _) } // Lambda returning a function
```

All potentially useful, but we need to keep them predictable.

---

## 9. What should happen with `5.add`?

This is the one thing I'd like to clarify given your previous observation.

You previously said:

> Just writing `[1, 2].max` is a reference to the `List.max` function, it does not call it.

And now you prefer explicit partial application:

```solas
let addFive = 5.add(_)
```

There's a potential inconsistency between these two preferences.

Consider:

```solas
fn max(items: List<Int>) -> Int?
fn add(a: Int, b: Int) -> Int
```

What are the types of these expressions?

```solas
let a = [1, 2].max
let b = 5.add
let c = 5.add(_)
```

### Option A — Implicit bound references

```solas
let a = [1, 2].max   // () -> Int?
let b = 5.add        // (Int) -> Int
let c = 5.add(_)     // (Int) -> Int
```

Both `b` and `c` mean the same thing.

It's consistent at the semantic level, but having two ways to partially apply the receiver may be unnecessary.

### Option B — Only explicit partial application

```solas
let a = [1, 2].max   // Error
let b = 5.add        // Error
let c = 5.add(_)     // (Int) -> Int
```

Reference the ordinary function by its name:

```solas
let f = max              // (List<Int>) -> Int?
let g = add              // (Int, Int) -> Int
```

Create a zero-argument lambda explicitly when needed:

```solas
let getMax = { => [1, 2].max() }
```

This is actually quite appealing because it means the dot operator has only two primary purposes:

- Accessing fields.
- Invoking functions through UFCS.

There's no special concept of bound method references.

### Option C — Bare dotted references resolve to the original function

```solas
let a = [1, 2].max   // (List<Int>) -> Int?
let b = 5.add        // (Int, Int) -> Int
```

The receiver is only used to select the correct overload, not to bind the argument.

I strongly dislike this one. It seems counterintuitive to write an expression whose value is effectively discarded.

### My recommendation

I'd choose **Option B**, even though it revises our earlier discussion.

```solas
add                 // Function reference
add(5, 10)          // Function invocation
5.add(10)           // UFCS invocation
add(5, _)           // Partial application
5.add(_)            // UFCS partial application

user.name           // Field access
user.displayName()  // UFCS invocation
```

It eliminates the ambiguity we previously discussed between field access and bound function references.

It also removes the need to introduce a separate semantic concept for bound functions. Partial application and lambdas already cover it.

**Question 3:** Given explicit placeholder-based partial application, would you still want `[1, 2].max` to be a valid expression?

---

## 10. Our language is getting surprisingly small

Consider what we've potentially eliminated over the last few discussions:

| Eliminated construct | Replaced by |
|---|---|
| Classes | Nominal types and functions |
| Structs | Nominal named tuples |
| Instance method declarations | UFCS |
| Static method declarations | Type receivers |
| `self` parameter convention | Ordinary parameters |
| `distinct` keyword | Default `type` semantics |
| Dedicated iterator declarations | `iterator T` return types |
| `defer` | `use` and `Closeable` |
| Bound method references | Explicit partial application |
| Pipeline operator | UFCS |
| Exceptions | First-class fallibility |
| Ternary operator | `if` expressions |

The resulting language feels increasingly orthogonal. Features are useful individually, but they also compose with other features instead of needing dedicated syntax for every combination.

Here's an example of what we're arriving at:

```solas
import std.fs
import std.json

type UserId = Int
type Email = String

type User = (
    id: UserId,
    name: String,
    email: Email,
    age: Int,
    active: Bool = true
)

type alias UserFilter = (User) -> Bool

error InvalidEmail(value: String)
error UserNotFound(id: UserId)

trait Parseable {
    fn parse(type Self, input: String) -> Self!
}

fn parse(type Email, input: String) -> Email! {
    if not input.contains("@") then fail InvalidEmail(input)

    Email(input)
}

impl Parseable for Email

fn anonymous(type User) -> User {
    User(
        id: UserId(0),
        name: "Anonymous",
        email: Email("anonymous@example.com"),
        age: 0
    )
}

fn olderThan(user: User, age: Int) -> Bool {
    user.age > age
}

fn displayName(user: User) -> String {
    "{user.name} <{user.email.0}>"
}

fn load(type User, path: String) -> User! {
    fs.open(path)!.use { file =>
        json.decode<User>(file.readAll()!)
    }
}

fn activeUsers(users: iterator User) -> iterator User {
    for user in users do {
        if user.active then yield user
    }
}

fn main() -> ! {
    let paths = fs.list("users")!

    let users = MutableList<User>()

    for path in paths do {
        let user = User.load(path) else err do {
            println("Skipping {path}: {err}")
            continue
        }

        users.add(user)
    }

    let adults = olderThan(_, 17)

    users
        .activeUsers()
        .filter(adults)
        .map(displayName)
        .forEach { println(_) }
}
```

I particularly like how `olderThan(_, 17)` reads.

---

## Outstanding decisions

| Decision | My recommendation |
|---|---|
| Unnamed type receivers | `fn anonymous(type User)` |
| Underlying value access | `.0` |
| Named and unnamed members | Never mix |
| Positional access on named members | Disallow |
| `struct` keyword | Remove |
| Constructors for named members | Require named arguments |
| Trait coherence | Rust-style orphan rules |
| Iterator declarations | `fn ... -> iterator T` |
| Partial application | Explicit `_`, `_1`, `_2` |
| Implicit bound function references | Remove |

There's also one more question I'd like to explore given our new direction with `type`.

**Should we eventually eliminate the `enum` keyword too?**

For example:

```solas
type Shape =
    | Circle(radius: Float)
    | Rectangle(width: Float, height: Float)
    | Square(side: Float)
```

Instead of:

```solas
enum Shape {
    Circle(radius: Float)
    Rectangle(width: Float, height: Float)
    Square(side: Float)
}
```

Or perhaps retain braces:

```solas
type Shape = {
    Circle(radius: Float)
    Rectangle(width: Float, height: Float)
    Square(side: Float)
}
```

That would give us a fascinating symmetry between **product types** (tuples) and **sum types** (variants):

```solas
type Point = (x: Float, y: Float)

type Shape = {
    Circle(radius: Float)
    Rectangle(width: Float, height: Float)
}
```

One represents data containing all its members; the other represents data containing one of its variants.

I'm not entirely convinced yet, but if we're pursuing a minimal, consistent type declaration system, it's worth exploring.

---

## User

> My recommendation
> I'd choose Option B, even though it revises our earlier discussion.

No I'm OK with option A, even if it introduces 2 ways of expressing the same thing

---

## Assistant

Agreed. Let's adopt **Option A — implicit bound function references alongside explicit partial application**.

```solas
fn add(a: Int, b: Int) -> Int = a + b
```

| Expression | Type | Meaning |
|---|---|---|
| `add` | `(Int, Int) -> Int` | Function reference |
| `add(5, 10)` | `Int` | Invocation |
| `5.add(10)` | `Int` | UFCS invocation |
| `5.add` | `(Int) -> Int` | Bound function reference |
| `5.add(_)` | `(Int) -> Int` | Explicit partial application |
| `add(5, _)` | `(Int) -> Int` | Partial application |
| `add(_, 5)` | `(Int) -> Int` | Partial application |

The same applies to zero-argument bound functions:

```solas
let numbers = [1, 2, 3]

let getMax = numbers.max    // () -> Int?
let max = numbers.max()     // Int?
```

And type receivers:

```solas
let parseInt = Int.parse    // (String) -> Int!

let results = ["1", "2", "3"].map(Int.parse)
```

The redundancy is justified because they represent two independently useful concepts:

- **Bound function references** capture the receiver.
- **Partial application** binds arbitrary arguments.

They simply overlap when binding only the first argument.

We should also establish that receiver expressions are evaluated exactly once when creating a bound reference, and that fields take precedence over UFCS references when accessing `value.name`.

---

## User

> _: Type<T>

I'm still torn as to whether `Type<T>` should actually exist as its own separate type. Like, what methods could exist over an instance of `Type<T>`

> Should it be restricted to the first parameter?
> I'm inclined to say no.

yeah makes sense

> I'd prohibit positional access for named members to avoid making their declaration order part of the public interface unnecessarily.

100%

> type UserId = Int

so this would be syntactic sugar for

type UserId = (Int)

> Whereas wrapping an existing nominal type would preserve that layer:
> type Point = (Int, Int)
> type Origin = Point
>
> let origin = Origin(Point(0, 0))
>
> origin.0      // Point
> origin.0.0    // Int
> I think that is reasonable.

Yes... It's ugly but it's consistent and I doubt it will be used in practice

> Question 1: Would you be comfortable removing struct entirely and using type for all nominal data declarations?

Yes

> Question 2: Should named members require named arguments during construction, or should positional construction also be allowed?

Named members should require named arguments. And in this case let's use the syntactic sugar

let Point = Point(x:, y:) // Equivalent to Point(x: x, y: y)

> My recommendation
> I'd adopt Option A, especially because Solas already makes distinct types easy to declare.

Ok, let's go with option A

> Consistency with our existing placeholder semantics
> We already agreed that _ always refers to the same single argument.
> Therefore:

> 7. Scala-style partial application

I'm not entirely convinced about using `_`, because as you pointed out this conflicts with the rule that "_ is the single argument for a lambda". 

I was thinking that something like
let square = multiply(_, _)

should be self-explanatory but it might conflict when this is present inside a lambda.

What do you suggest? Maybe we can introduce a new keyword/operator to declare partial application? E.g.

let square = multiply($, $)

or

let square = multiply(@, @)

I don't know... what do you think?

> numbers.map { multiply(_, 2) }

Yeah this is the problem I mentioned before

> type Shape =
>     | Circle(radius: Float)
>     | Rectangle(width: Float, height: Float)
>     | Square(side: Float)

I like this!

---

## Assistant

I think we're getting very close to a cohesive type declaration system. And I agree that we should reconsider `Type<T>` before committing to it.

## 1. Do we actually need `Type<T>`?

> What methods could exist over an instance of `Type<T>`?

Potentially quite a few, but most of them relate to reflection or metaprogramming:

```solas
User.name()
User.fields()
User.isAssignableFrom(other)
User.sizeOf()
User.traits()
User.default()
User.isNullable()
```

The question is whether we actually want to support operations like these.

For our current use case, we really only want to associate functions with types:

```solas
fn anonymous(type User) -> User {
    User(name: "Anonymous", age: 0)
}
```

```solas
let user = User.anonymous()
```

We don't necessarily need first-class type values to accomplish this.

### Option A — First-class type values

```solas
let t = User
let user = t.anonymous()
```

```solas
fn create<T: Default>(t: Type<T>) -> T {
    t.default()
}
```

Types can be stored, passed around and returned from functions.

Very flexible, but introduces a new category of values into the language.

### Option B — Compile-time type parameters

Treat `type User` as a special parameter declaration that participates in function resolution but doesn't represent a runtime value.

```solas
fn anonymous(type User) -> User {
    User(name: "Anonymous", age: 0)
}
```

Both invocations are valid:

```solas
User.anonymous()
anonymous(User)
```

But:

```solas
let t = User  // Invalid: expected a value, found a type
```

Generic functions could still work:

```solas
fn parseAll<T: Parseable>(
    type T,
    inputs: List<String>
) -> iterator T! {
    inputs.map { T.parse(_) }
}
```

```solas
let numbers = Int.parseAll(["1", "2", "3"])
```

And parameters can appear anywhere:

```solas
fn decode<T: Decodable>(content: String, type T) -> T! {
    // ...
}
```

```solas
let user = content.decode(User)!
```

We wouldn't expose `Type<T>` at all.

The compiler knows that `User` and `Int` in these contexts refer to types rather than ordinary values.

Bound function references would still work:

```solas
let parseInt = Int.parse
```

Because `parseInt` is an ordinary function value whose type argument has already been selected.

### Option C — First-class types using `type T` syntax

If we eventually want first-class type values, we could introduce them without introducing `Type<T>`.

```solas
let t: type User = User
```

```solas
fn create<T: Default>(t: type T) -> T {
    t.default()
}
```

This gives us a consistent type grammar:

```solas
User
User?
User!
iterator User
type User
```

### My recommendation

**Option B for now.** We can support everything we've discussed without exposing first-class type values or runtime reflection.

And importantly, we're not closing the door to Option C in the future.

There is one additional benefit: for a function like this:

```solas
fn parseAll<T: Parseable>(type T, inputs: List<String>) -> iterator T! {
    inputs.map(T.parse)
}
```

The `type T` parameter provides an explicit way of selecting the generic argument without angle brackets.

```solas
Int.parseAll(inputs)
parseAll(Int, inputs)
```

Both read quite naturally.

---

## 2. A unified type declaration system

I think we can now establish the following.

### Single-member types

```solas
type UserId = Int
type Email = String
type Meters = Float
```

Equivalent to:

```solas
type UserId = (Int)
type Email = (String)
type Meters = (Float)
```

```solas
let id = UserId(42)

println(id.0)
```

There is a minor grammar consideration: parentheses are also used for grouping types. We can define `(Int)` specially on the right-hand side of a nominal type declaration, or simply treat the two spellings as equivalent single-member declarations.

### Positional product types

```solas
type Point = (Float, Float)
type RGB = (Int, Int, Int)
type Pair<A, B> = (A, B)
```

```solas
let point = Point(10.0, 20.0)

println(point.0)
println(point.1)
```

### Named product types

```solas
type User = (
    id: UserId,
    name: String,
    email: Email,
    age: Int,
    active: Bool = true
)
```

```solas
let user = User(
    id: UserId(1),
    name: "Alice",
    email: Email("alice@example.com"),
    age: 30
)
```

Named arguments are mandatory:

```solas
type Point = (x: Float, y: Float)

Point(10.0, 20.0)        // Invalid
Point(x: 10.0, y: 20.0)  // Valid
```

And I really like your shorthand:

```solas
let x = 10.0
let y = 20.0

let point = Point(x:, y:)
```

More realistically:

```solas
fn createUser(name: String, email: Email, age: Int) -> User {
    let id = generateId()

    User(id:, name:, email:, age:)
}
```

Or mixing explicit and shorthand arguments:

```solas
User(
    id: generateId(),
    name:,
    email:,
    age:,
    active: true
)
```

I'd extend this shorthand to **all named arguments**, not just constructors.

```solas
fn connect(host: String, port: Int, timeout: Int) -> Connection!
```

```solas
let host = "localhost"
let port = 5432

let connection = connect(host:, port:, timeout: 30)!
```

### Type aliases

```solas
type alias Name = String
type alias UserList = List<User>
type alias Predicate<T> = (T) -> Bool
type alias Coordinates = (x: Float, y: Float)
```

### Sum types

Since you liked the pipe syntax:

```solas
type Shape =
    | Circle(radius: Float)
    | Rectangle(width: Float, height: Float)
    | Square(side: Float)
```

```solas
type Color =
    | Red
    | Green
    | Blue
    | Custom(r: Int, g: Int, b: Int)
```

```solas
type Option<T> =
    | Some(T)
    | None
```

```solas
type Tree<T> =
    | Leaf(T)
    | Branch(left: Tree<T>, right: Tree<T>)
```

We could even use the same syntax for compact declarations:

```solas
type Direction = North | South | East | West
```

Although I'd consider making the leading pipe mandatory to distinguish sum declarations from other uses of `type`.

```solas
type Direction = | North | South | East | West
```

Visually, I prefer the multiline version.

### Look at how consistent this becomes

```solas
// Scalar wrapper
type UserId = Int

// Positional product type
type RGB = (Int, Int, Int)

// Named product type
type Point = (x: Float, y: Float)

// Sum type
type Shape =
    | Circle(radius: Float)
    | Rectangle(width: Float, height: Float)

// Type alias
type alias Distance = Float
```

No `struct`, no `enum`, no `distinct`, no classes.

Just `type`.

I think this is becoming one of Solas's strongest design features.

---

## 3. Sum type constructors and pattern matching

Now that we've agreed on pipe syntax, there are a couple of related decisions worth exploring.

```solas
type Shape =
    | Circle(radius: Float)
    | Rectangle(width: Float, height: Float)
    | Square(side: Float)
```

### Should variants be qualified?

**Option A — Unqualified**

```solas
let circle = Circle(radius: 10.0)
```

**Option B — Qualified**

```solas
let circle = Shape.Circle(radius: 10.0)
```

**Option C — Contextually inferred**

```solas
let circle: Shape = .Circle(radius: 10.0)
```

The third option is inspired by Swift and Zig.

```solas
fn draw(shape: Shape) {
    // ...
}

draw(.Circle(radius: 10.0))
```

I'd initially favour B for construction and allow unqualified variants in pattern matching, where the expected type is already known.

### Pattern matching

```solas
fn area(shape: Shape) -> Float {
    match shape with {
        Circle(radius:) => PI * radius * radius
        Rectangle(width:, height:) => width * height
        Square(side:) => side * side
    }
}
```

Notice how the named argument shorthand also works nicely for destructuring.

We could support renaming bindings:

```solas
match shape with {
    Circle(radius: r) => PI * r * r
    Rectangle(width: w, height: h) => w * h
    Square(side: s) => s * s
}
```

This preserves your rule that named members should never depend on their positional order.

---

## 4. Partial application — resolving the `_` ambiguity

This is a genuinely interesting syntax problem.

We've already given `_` a very clear meaning:

```solas
numbers.map { _ * 2 }
numbers.map { _ * _ }
numbers.fold(0) { _1 + _2 }
```

And I would like to preserve that simplicity.

The problematic case is:

```solas
numbers.map { multiply(_, 2) }
```

We want this to mean:

```solas
numbers.map { x => multiply(x, 2) }
```

Not create a partially applied function.

So let's explore alternative syntax.

### Option A — Dollar placeholders (`$`)

```solas
let double = multiply($, 2)
let square = multiply($, $)
let addFive = add(5, $)
```

Multiple parameters:

```solas
let reversed = subtract($2, $1)

let calculate = formula($1, 10, $2)
```

Inside a lambda:

```solas
numbers.map { multiply(_, 2) }
```

No ambiguity.

Even more interesting:

```solas
numbers.map { multiply(_, $) }
```

This produces a collection of functions, each capturing a different multiplier.

```solas
let multipliers = [2, 3, 4].map { multiply(_, $) }

multipliers[0](10)  // 20
multipliers[1](10)  // 30
multipliers[2](10)  // 40
```

This is very expressive.

The disadvantage is that `$` is frequently associated with string interpolation, although we don't use it for that in Solas.

### Option B — At-sign placeholders (`@`)

```solas
let double = multiply(@, 2)
let square = multiply(@, @)
let addFive = add(5, @)
```

```solas
let reversed = subtract(@2, @1)
```

```solas
numbers.map { multiply(_, @) }
```

I think `$` looks a little better visually, but `@` is certainly viable.

My hesitation is that `@` would be a natural choice for annotations if we ever introduce them.

### Option C — Question mark placeholders (`?`)

```solas
let double = multiply(?, 2)
let square = multiply(?, ?)
```

There is some precedent for this in other language proposals and parameterized SQL queries.

However, we're already using `?` for nullability and propagation:

```solas
let f = find(?, user.id?)
```

I would avoid this.

### Option D — A dedicated `partial` keyword

```solas
let double = partial multiply(_, 2)
let square = partial multiply(_, _)
let addFive = partial add(5, _)
```

Numbered parameters:

```solas
let reversed = partial subtract(_2, _1)
```

This makes the intention very explicit and distinguishes partial application from an ordinary invocation.

But what about:

```solas
numbers.map {
    partial multiply(_, _)
}
```

Now we've reintroduced a scoping problem when we want one placeholder to refer to the enclosing lambda.

It's also verbose for something that should be convenient.

### Option E — A dedicated partial application operator

Perhaps a prefix operator that opens a new placeholder scope.

```solas
let double = &multiply(_, 2)
let square = &multiply(_, _)
let addFive = &add(5, _)
```

This draws some inspiration from Elixir's capture operator.

Or an operator before the argument list:

```solas
let double = multiply@(_, 2)
let square = multiply@(_, _)
```

I don't particularly like either. They introduce special syntax while still requiring us to resolve the placeholder scope.

### Option F — Reuse our existing lambda shorthand

This is the alternative I'd like to challenge you with.

**Do we actually need dedicated partial application syntax?**

Consider:

```solas
let double = { multiply(_, 2) }
let square = { multiply(_, _) }
let addFive = { add(5, _) }
```

Compared with:

```solas
let double = multiply($, 2)
let square = multiply($, $)
let addFive = add(5, $)
```

We're saving just two braces and some whitespace.

And the lambda version already allows arbitrary expressions:

```solas
let square = { _ * _ }
let double = { _ * 2 }
let addFive = { _ + 5 }
```

With UFCS and bound references:

```solas
let double = 2.multiply
let addFive = 5.add
```

For higher-order functions:

```solas
numbers.map { multiply(_, 2) }
```

Compared with:

```solas
numbers.map(multiply($, 2))
```

I actually prefer the first.

And for arbitrary argument binding:

```solas
let isAdult = { olderThan(_, 17) }
```

```solas
users.filter { olderThan(_, 17) }
```

```solas
let startsWithA = { startsWith(_, "A") }
```

Our existing lambda syntax already provides a concise solution.

There is one semantic distinction worth noting:

```solas
let f = { calculate(_, expensiveOperation()) }
```

Evaluates `expensiveOperation()` on every invocation, whereas conventional partial application would usually evaluate the bound argument when creating the function.

You can express that explicitly:

```solas
let value = expensiveOperation()
let f = { calculate(_, value) }
```

Nevertheless, I think it's worth asking whether dedicated partial application syntax earns its place in the language.

### Comparing the alternatives

| Lambda shorthand | Dollar placeholders | At-sign placeholders |
|---|---|---|
| `{ add(_, 5) }` | `add($, 5)` | `add(@, 5)` |
| `{ multiply(_, _) }` | `multiply($, $)` | `multiply(@, @)` |
| `{ sub(_2, _1) }` | `sub($2, $1)` | `sub(@2, @1)` |
| `{ f(_, 1, _) }` | `f($, 1, $)` | `f(@, 1, @)` |

My ranking would be:

1. Existing lambda shorthand.
2. `$` placeholders.
3. `@` placeholders.

One additional consideration is type inference. Given an unambiguous declaration:

```solas
fn multiply(a: Int, b: Int) -> Int = a * b
```

We should allow:

```solas
let double = { multiply(_, 2) }
```

The compiler can infer that `_` is an `Int` from the parameter expected by `multiply`, even without an expected function type for the entire lambda.

That makes dedicated partial application syntax even less necessary.

**My recommendation is to postpone dedicated partial application syntax and see whether we actually miss it.** If we do, I think `$` would be an excellent choice.

---

## 5. Our current type system

I think it's worth stepping back and looking at how expressive the type system is becoming.

### Type expressions

```solas
Int                         // Primitive
User                        // Nominal type
Int?                        // Nullable
Int!                        // Fallible
Int!MathError               // Constrained fallibility
Int?!                       // Fallible nullable
List<Int>                   // Generic
Map<String, Int>            // Generic
(Int, String)               // Positional tuple
(x: Int, y: Int)            // Named tuple
(Int) -> String             // Function
(Int, Int) -> Int           // Function
() -> Int!                  // Fallible function
iterator Int                // Iterator
iterator Int!               // Iterator of fallible values
(iterator Int)!             // Fallible iterator creation
```

### Type declarations

```solas
type UserId = Int

type Pair<A, B> = (A, B)

type Point = (
    x: Float,
    y: Float
)

type Shape =
    | Circle(radius: Float)
    | Rectangle(width: Float, height: Float)

type alias Predicate<T> = (T) -> Bool

type alias Transform<T, R> = (T) -> R
```

### Error declarations

```solas
error DivisionByZero

error InvalidEmail(value: String)

error UserNotFound(id: UserId)
```

### Traits

```solas
trait Parseable {
    fn parse(type Self, input: String) -> Self!
}

trait Closeable {
    fn close(resource: Self)
}

trait Iterable<T> {
    fn iter(value: Self) -> iterator T
}
```

### Functions

```solas
fn parse(type UserId, input: String) -> UserId! {
    UserId(Int.parse(input)!)
}

impl Parseable for UserId
```

There's a lot of expressive power here for relatively few language constructs.

---

## 6. A complete example with the latest syntax

```solas
import std.fs
import std.json

type UserId = Int
type Email = String

type Role =
    | Admin
    | Editor
    | Viewer

type User = (
    id: UserId,
    name: String,
    email: Email,
    role: Role,
    active: Bool = true
)

type alias UserFilter = (User) -> Bool

error InvalidEmail(value: String)
error UserNotFound(id: UserId)

trait Parseable {
    fn parse(type Self, input: String) -> Self!
}

fn parse(type Email, input: String) -> Email! {
    if not input.contains("@") then fail InvalidEmail(input)

    Email(input)
}

impl Parseable for Email

fn create(type User, name: String, email: Email) -> User {
    User(
        id: generateId(),
        name:,
        email:,
        role: Role.Viewer
    )
}

fn canEdit(user: User) -> Bool {
    match user.role with {
        Admin => true
        Editor => true
        Viewer => false
    }
}

fn displayName(user: User) -> String {
    "{user.name} <{user.email.0}>"
}

fn load(type User, path: String) -> User! {
    fs.open(path)!.use { file =>
        json.decode<User>(file.readAll()!)
    }
}

fn activeUsers(users: iterator User) -> iterator User {
    for user in users do {
        if user.active then yield user
    }
}

fn main() -> ! {
    let paths = fs.list("users")!

    let users = MutableList<User>()

    for path in paths do {
        let user = User.load(path) else err do {
            println("Skipping {path}: {err}")
            continue
        }

        users.add(user)
    }

    users
        .activeUsers()
        .filter(canEdit)
        .map(displayName)
        .forEach { println(_) }
}
```

I think this is one of the cleanest iterations of Solas we've had so far.

---

## Outstanding questions

| Decision | My recommendation |
|---|---|
| First-class `Type<T>` | Postpone |
| Compile-time type parameters | `type T` |
| Named argument shorthand | Support `name:` everywhere |
| Structs | Removed |
| Sum types | `type Shape = \| ...` |
| Variant construction | Qualified, e.g. `Shape.Circle(...)` |
| Variant matching | Contextually inferred |
| Positional access to named members | Prohibited |
| Trait ownership | Rust-style orphan rules |
| Partial application placeholders | Postpone; `$` if introduced |

The three things I'd particularly like your opinion on are:

**1.** Are you happy with `type T` parameters being exclusively a compile-time construct, at least initially?

**2.** How do you feel about foregoing dedicated partial application syntax in favour of our existing lambda shorthand and bound function references?

```solas
let square = { multiply(_, _) }
let double = 2.multiply
let isAdult = { olderThan(_, 17) }
```

**3.** Should sum type variants be qualified when constructing values?

```solas
let role = Role.Admin
let shape = Shape.Circle(radius: 10.0)
```

Or should we allow unqualified constructors?

```solas
let role = Admin
let shape = Circle(radius: 10.0)
```

Personally, I think the combination of qualified constructors and unqualified matching strikes a very nice balance between clarity and conciseness.

---

## User

> There is a minor grammar consideration: parentheses are also used for grouping types. We can define (Int) specially on the right-hand side of a nominal type declaration, or simply treat the two spellings as equivalent single-member declarations.

I don't know what you mean by this

> Named argument shorthand	Support name: everywhere

I like this but it introduces weird syntax... e.g. what happens with this:

fn newUser(name: String, age: Int, height: Float) -> User

what does this mean?

newUser(name: "Joe", 1, 2)
newUser(1, 2, name: "Joe")

What do other languages do?

> 1. Are you happy with type T parameters being exclusively a compile-time construct, at least initially?

Yes

> Personally, I think the combination of qualified constructors and unqualified matching strikes a very nice balance between clarity and conciseness.

OK

One thing worth mentioning... What is the type of this?

```
type User = (name: String, age: Int)
let user = User
```

Is it `type User`? Or is it a lambda `(String, Int) -> User`? What do you suggest?

---

## Assistant

## 1. Parentheses and single-member types

What I meant is that parentheses traditionally have two different purposes in type expressions.

**Grouping:**

```solas
(Int)                // Int
(Int!)?              // Nullable fallible integer
((Int) -> String)?   // Nullable function
```

**Defining tuples:**

```solas
(Int, String)        // Tuple
(Int, Int, Int)      // Tuple
```

The question is whether `(Int)` represents an integer surrounded by grouping parentheses or a tuple containing a single integer.

For example, Rust distinguishes between these using a trailing comma:

```rust
(Int)    // Int
(Int,)   // Single-element tuple
```

Python does something similar.

However, thinking about our design more carefully, **I don't think we have a problem here**.

Since `type` always introduces a distinct type:

```solas
type UserId = Int
type UserId = (Int)
type UserId = ((Int))
```

All three declarations can mean exactly the same thing. Parentheses are simply grouping the underlying type.

The `.0` accessor comes from the fact that `UserId` is a nominal type wrapping a single value, not from `Int` being a single-element tuple.

Meanwhile:

```solas
type alias UserId = (Int)
```

Is simply an alias for `Int`, without a `.0` accessor.

We don't need anonymous single-element tuples at all unless we discover a use case for them.

---

## 2. Mixing positional and named arguments

This is a very good question because different languages have made quite different decisions here.

Let's assume:

```solas
fn newUser(name: String, age: Int, height: Float) -> User
```

I'll use `1.80` for the height to avoid introducing numeric conversion questions.

### What Kotlin does

Kotlin allows named and positional arguments to be mixed, provided positional arguments remain in their corresponding declaration positions and named arguments preceding them are also in order.

```kotlin
newUser("Joe", 30, 1.80)                         // Valid
newUser("Joe", age = 30, height = 1.80)          // Valid
newUser(name = "Joe", 30, 1.80)                  // Valid
newUser(height = 1.80, age = 30, name = "Joe")   // Valid

newUser(30, 1.80, name = "Joe")                  // Invalid
newUser(age = 30, "Joe", 1.80)                   // Invalid
```

The rules have become more permissive over Kotlin's lifetime.

### What Python does

Python generally requires ordinary positional arguments to appear before keyword arguments.

```python
new_user("Joe", 30, 1.80)                         # Valid
new_user("Joe", age=30, height=1.80)              # Valid
new_user(height=1.80, name="Joe", age=30)         # Valid

new_user(name="Joe", 30, 1.80)                    # Invalid
new_user(30, 1.80, name="Joe")                    # Invalid: name supplied twice
```

Python also supports explicitly declaring positional-only and keyword-only parameters.

### What Swift does

Swift takes a different approach. Argument labels are part of the function's calling convention by default.

```swift
func newUser(name: String, age: Int, height: Double) -> User
```

You must provide the labels in declaration order:

```swift
newUser(name: "Joe", age: 30, height: 1.80)  // Valid
newUser("Joe", 30, 1.80)                      // Invalid
```

You can explicitly remove an argument label in the declaration:

```swift
func newUser(_ name: String, age: Int, height: Double) -> User
```

```swift
newUser("Joe", age: 30, height: 1.80)
```

This gives the API designer control over how a function is called.

### What C# does

C# allows positional arguments after named arguments when the named arguments occupy their correct positions, similar to modern Kotlin.

```csharp
NewUser(name: "Joe", 30, 1.80);                // Valid
NewUser("Joe", age: 30, 1.80);                 // Valid
NewUser(age: 30, name: "Joe", height: 1.80);   // Valid

NewUser(age: 30, "Joe", 1.80);                 // Invalid
```

### What Rust and Go do

Neither language supports named arguments for ordinary function calls.

```rust
new_user("Joe", 30, 1.80)
```

Both provide named construction syntax for structs, however.

---

## 3. What should Solas do?

I see four reasonable alternatives.

### Option A — Positional first, named afterwards

Inspired by Python.

```solas
newUser("Joe", 30, 1.80)
newUser("Joe", 30, height: 1.80)
newUser("Joe", age: 30, height: 1.80)
newUser("Joe", height: 1.80, age: 30)
newUser(name: "Joe", age: 30, height: 1.80)
```

All valid.

```solas
newUser(name: "Joe", 30, 1.80)     // Invalid
newUser("Joe", age: 30, 1.80)      // Invalid
newUser(30, 1.80, name: "Joe")     // Invalid
```

Rules:

- Positional arguments bind in declaration order.
- Once a named argument appears, subsequent arguments must be named.
- Named arguments can appear in any order.
- A parameter cannot be supplied twice.

Very simple.

### Option B — Either entirely positional or entirely named

```solas
newUser("Joe", 30, 1.80)
```

```solas
newUser(name: "Joe", age: 30, height: 1.80)
```

Both valid, but:

```solas
newUser("Joe", age: 30, height: 1.80)  // Invalid
```

This is even simpler, but I think it's unnecessarily restrictive.

Consider:

```solas
connect("localhost", port: 8080, timeout: 30)
```

Or:

```solas
fs.open("users.json", mode: FileMode.Read)
```

These are quite natural uses of mixed arguments.

### Option C — Kotlin-style mixing

```solas
newUser(name: "Joe", 30, 1.80)
newUser("Joe", age: 30, 1.80)
```

Valid because the positional arguments appear in the correct positions.

More flexible, but the rules are a little harder to remember.

### Option D — Explicit argument labels in the declaration

Inspired by Swift, but perhaps with inverted defaults.

```solas
fn newUser(name: String, @age: Int, @height: Float) -> User
```

```solas
newUser("Joe", age: 30, height: 1.80)
```

Or Python-style keyword-only parameters:

```solas
fn newUser(name: String, *, age: Int, height: Float) -> User
```

This is particularly useful for boolean parameters:

```solas
fn connect(host: String, *, secure: Bool, retry: Bool) -> Connection!
```

```solas
connect("localhost", secure: true, retry: false)
```

Much more readable than:

```solas
connect("localhost", true, false)
```

However, I'm not sure we need this level of control initially.

### My recommendation: Option A

I think Python's rule is the easiest to explain and remember without sacrificing much flexibility.

Your two examples would consequently both be invalid:

```solas
newUser(name: "Joe", 1, 2)   // Positional arguments after named argument
newUser(1, 2, name: "Joe")   // First argument binds to name, supplied again
```

And shorthand works exactly as expected:

```solas
let name = "Joe"
let age = 30
let height = 1.80

newUser(name:, age:, height:)
newUser(name, age:, height:)
newUser(name, age, height:)
```

Notice the rather nice distinction:

```solas
newUser(name, age, height)     // Positional
newUser(name:, age:, height:)  // Named
```

### Interaction with trailing lambdas

There's one exception worth establishing explicitly.

```solas
fn repeat(count: Int, action: () -> Unit)
```

Should this be legal?

```solas
repeat(count: 5) { =>
    println("Hello")
}
```

I'd say yes. A trailing lambda always binds to the last declared parameter, regardless of preceding named arguments, provided that parameter hasn't already been supplied.

This should be treated as a special part of the call syntax rather than an ordinary positional argument.

---

## 4. What is the type of `let user = User`?

This is a really interesting question because it brings together three things we've already discussed:

- Compile-time type arguments.
- First-class functions.
- Automatically generated constructors.

```solas
type User = (
    name: String,
    age: Int
)

let user = User
```

I see three possible interpretations.

### Option A — It represents the type itself

```solas
let user: Type<User> = User
```

This requires introducing first-class type values, which we've just agreed to postpone.

I'd discard this option for now.

### Option B — It represents the constructor function

```solas
let createUser = User
```

Conceptually, declaring:

```solas
type User = (
    name: String,
    age: Int
)
```

Automatically generates a constructor:

```solas
fn User(name: String, age: Int) -> User
```

Therefore, referring to `User` in a value context gives you a reference to its constructor.

This can be very useful.

```solas
type UserId = Int

let ids = [1, 2, 3].map(UserId)
```

Equivalent to:

```solas
let ids = [1, 2, 3].map { UserId(_) }
```

Or:

```solas
type Email = String

let emails = addresses.map(Email)
```

And generic types:

```solas
type Box<T> = (T)

let boxes = numbers.map(Box<Int>)
```

This is a feature I particularly like.

### Option C — Invalid expression

```solas
let user = User  // Compile-time error
```

Types cannot appear in value positions unless explicitly used as constructors or compile-time type arguments.

If you want a constructor function, you write a lambda:

```solas
let createUser = { name: String, age: Int =>
    User(name:, age:)
}
```

Or introduce special syntax for constructor references, like Kotlin:

```kotlin
val createUser = ::User
```

I'd rather avoid introducing additional syntax.

---

## 5. Constructor references and named arguments

I'm strongly leaning towards Option B, but there is an important inconsistency with our previous decision.

We've agreed that named members require named arguments:

```solas
type User = (name: String, age: Int)

User(name: "Alice", age: 30)  // Valid
User("Alice", 30)             // Invalid
```

Now consider:

```solas
let createUser = User
```

If its type is:

```solas
(String, Int) -> User
```

Then this would presumably be legal:

```solas
createUser("Alice", 30)
```

We've just bypassed our named constructor argument requirement.

There are three ways to address this.

### Option A — Argument names are part of function types

```solas
let createUser: (name: String, age: Int) -> User = User
```

Then:

```solas
createUser(name: "Alice", age: 30)  // Valid
createUser("Alice", 30)             // Invalid
```

This would introduce named function types alongside positional function types:

```solas
(String, Int) -> User
(name: String, age: Int) -> User
```

Which is remarkably consistent with our tuple syntax:

```solas
(String, Int)
(name: String, age: Int)
```

However, we'd have to decide whether these function types are compatible and how they interact with higher-order functions.

For example:

```solas
fn apply(f: (String, Int) -> User) -> User {
    f("Alice", 30)
}

apply(User)
```

Should this be allowed?

If we strictly enforce named construction, the answer would be no, unless an explicit adapter is supplied.

### Option B — Constructor references erase argument labels

Direct construction requires names:

```solas
User(name: "Alice", age: 30)
```

But when taking a constructor reference, it becomes an ordinary positional function:

```solas
let createUser: (String, Int) -> User = User

createUser("Alice", 30)
```

This is a practical approach. Swift, for example, doesn't retain argument labels in ordinary function types.

The disadvantage is that it makes constructor argument order part of the contract, even though we explicitly wanted to avoid that for named members.

Consider:

```solas
type Person = (
    firstName: String,
    lastName: String
)
```

If someone reverses the member declarations, existing positional constructor references could silently change behaviour.

That's unpleasant.

### Option C — Only positional constructors are ordinary function references

```solas
type UserId = Int
type Point = (Float, Float)
type User = (name: String, age: Int)
```

```solas
let makeId = UserId     // (Int) -> UserId
let makePoint = Point   // (Float, Float) -> Point
let makeUser = User     // Invalid
```

A named constructor requires an explicit lambda when converted to a positional function.

```solas
let makeUser = { name: String, age: Int =>
    User(name:, age:)
}
```

Simple, although somewhat inconsistent.

### My recommendation

I actually favour **Option A**, with a distinction between named and positional function types.

```solas
type User = (name: String, age: Int)

let createUser = User
// (name: String, age: Int) -> User
```

```solas
let alice = createUser(name: "Alice", age: 30)
```

This makes constructors first-class without sacrificing the guarantees of named members.

We could apply the same principle to ordinary function references, except ordinary function declarations permit both positional and named calls by default. We'd need to specify whether retaining their parameter names is part of their callable type or additional information available during type inference.

This is worth exploring further before committing.

---

## 6. Distinguishing types from constructor references

There's another potential ambiguity.

```solas
type User = (name: String, age: Int)

fn anonymous(type User) -> User {
    User(name: "Anonymous", age: 0)
}
```

Consider:

```solas
let constructor = User
let anonymous = User.anonymous
```

The first occurrence of `User` refers to its constructor function.

The second refers to a compile-time type receiver.

I'd suggest resolving names according to their syntactic and expected context:

| Expression | Meaning of `User` |
|---|---|
| `let user: User` | Type |
| `User(name:, age:)` | Constructor |
| `User.anonymous()` | Compile-time type receiver |
| `anonymous(User)` | Compile-time type argument |
| `let f = User` | Constructor reference |
| `items.map(User)` | Constructor reference, if compatible |
| `List<User>` | Generic type argument |

One genuinely ambiguous case would be:

```solas
fn process(type User)
fn process(f: (name: String, age: Int) -> User)

process(User)
```

Both overloads are potentially applicable.

I'd make this a compile-time ambiguity error, consistent with our general overload resolution philosophy.

---

## 7. Constructor references for sum types

This approach becomes even more interesting when applied to sum types.

```solas
type Shape =
    | Circle(Float)
    | Rectangle(width: Float, height: Float)
    | Origin
```

```solas
let makeCircle = Shape.Circle
// (Float) -> Shape

let makeRectangle = Shape.Rectangle
// (width: Float, height: Float) -> Shape
```

Then we can write:

```solas
let radii = [1.0, 2.0, 3.0]

let circles = radii.map(Shape.Circle)
```

One exception is variants without associated data.

```solas
let origin = Shape.Origin
```

I'd expect that to be a **value** of type `Shape`, not a function returning `Shape`.

Likewise:

```solas
type Direction =
    | North
    | South
    | East
    | West

let direction = Direction.North
```

No parentheses are necessary because there's no invocation involved. `North` is a constant variant.

Errors could follow the same semantics:

```solas
error DivisionByZero
error InvalidInput(value: String)
```

```solas
let err = DivisionByZero
// DivisionByZero

let makeError = InvalidInput
// (value: String) -> InvalidInput
```

This produces another nice consistency between nominal types, sum types and errors.

---

## What I'd settle on

| Decision | Recommendation |
|---|---|
| Single-member nominal types | `type UserId = Int` |
| Parenthesized equivalent | `type UserId = (Int)` |
| Anonymous single-element tuples | Unnecessary for now |
| Mixed arguments | Positional first, named afterwards |
| Named arguments | Any order, no duplicates |
| Argument shorthand | `name:` wherever named arguments are supported |
| Trailing lambdas | Bind to the final parameter |
| First-class type values | Postpone |
| Bare type in value context | Constructor reference |
| Named constructor references | Preserve argument labels |
| Empty sum variants | Values, not functions |

The most interesting question to me is whether **parameter names should become part of the function type system**.

```solas
type alias UserFactory = (name: String, age: Int) -> User
```

Compared with:

```solas
type alias UserFactory = (String, Int) -> User
```

Should these represent different types? If they do, we gain stronger guarantees and consistency with named tuples, but introduce some additional complexity in higher-order functions.

I think that's the next decision we should explore.

---

## User

> However, thinking about our design more carefully, I don't think we have a problem here.
> Since type always introduces a distinct type:
> type UserId = Int
> type UserId = (Int)
> type UserId = ((Int))
> All three declarations can mean exactly the same thing. Parentheses are simply grouping the underlying type.
> The .0 accessor comes from the fact that UserId is a nominal type wrapping a single value, not from Int being a single-element tuple.
> Meanwhile:
> type alias UserId = (Int)
> Is simply an alias for Int, without a .0 accessor.
> We don't need anonymous single-element tuples at all unless we discover a use case for them.

I agree with all of this

> My recommendation: Option A

Agree

> Should this be legal?
> repeat(count: 5) { =>
>     println("Hello")
> }
> I'd say yes.

Yes, absolutely

> Option A — It represents the type itself
> let user: Type<User> = User

Yeah let's go with this. We can always create lambdas for initialising types

> My recommendation
> I actually favour Option A, with a distinction between named and positional function types.

no, I don't like this, and it sounds like we are complicating ourselves way too much

I think we have dug ourselves a hole when it comes to naming parameters. So let's ignore this for now: named parameters only applies to types constructors. We can think about how these would apply to functions later.

---

## Assistant

Agreed. I think we've been trying to solve too many hypothetical problems at once. Let's simplify.

## 1. Named arguments are exclusive to constructors

```solas
type User = (
    name: String,
    age: Int,
    active: Bool = true
)
```

```solas
User(name: "Alice", age: 30)  // OK
User(age: 30, name: "Alice")  // OK
User("Alice", 30)             // Error
```

Shorthand is supported:

```solas
let name = "Alice"
let age = 30

let user = User(name:, age:)
```

Positional types require positional arguments:

```solas
type Point = (Int, Int)

Point(10, 20)  // OK
```

## 2. Ordinary functions only accept positional arguments

```solas
fn newUser(name: String, age: Int) -> User {
    User(name:, age:)
}
```

```solas
newUser("Alice", 30)            // OK
newUser(name: "Alice", age: 30) // Error
```

Consequently, our earlier example becomes:

```solas
repeat(5) { =>
    println("Hello")
}
```

Function types remain simple:

```solas
(String, Int) -> User
```

No named function types, no argument label compatibility rules.

## 3. Types are first-class values

This revises our earlier decision to postpone `Type<T>`, but I think it's a reasonable trade-off.

```solas
type User = (name: String, age: Int)

let t = User  // Type<User>
```

```solas
let t: Type<User> = User
```

And our type receiver syntax remains syntactic sugar:

```solas
fn anonymous(type User) -> User
```

Equivalent to:

```solas
fn anonymous(_: Type<User>) -> User
```

We still don't need runtime reflection initially.

## 4. Constructors are not function references

```solas
let constructor = User  // Type<User>, not a function
```

If we need a function, we create one explicitly:

```solas
let createUser = { name: String, age: Int =>
    User(name:, age:)
}
```

```solas
let ids = numbers.map { UserId(_) }
```

Or use an ordinary factory function:

```solas
fn createId(value: Int) -> UserId = UserId(value)

let ids = numbers.map(createId)
```

## 5. One remaining interesting consequence

If types are first-class values, should this work?

```solas
let t = User

let user = t(name: "Alice", age: 30)
```

I'd suggest **yes**. The compiler knows that `t` has type `Type<User>`, so it knows exactly which constructor to invoke and which arguments to validate.

Likewise:

```solas
let t = UserId
let id = t(42)
```

This doesn't mean that types are functions. It simply means that type values support construction syntax, just as collections support indexing syntax.

---

I think our rules are now considerably simpler:

| Construct | Arguments |
|---|---|
| Ordinary function | Positional |
| Lambda | Positional |
| Named type constructor | Named |
| Unnamed type constructor | Positional |
| Named tuple literal | Named |
| Unnamed tuple literal | Positional |
| Bare type reference | `Type<T>` |
| Bare function reference | Function value |

We can revisit named function arguments later if we encounter a compelling use case.

---

## User

OK... so how do you propose we write all these decisions down? We will probably have lots of iterations on the syntax, but I'd like to record these somewhere in an easy-to-read, easy-to-update format

---

## Assistant

I’ll turn the discussion into a Markdown design guide, with one short page per topic. I’ll put open questions next to the rules they affect, so a proposal from an earlier exchange doesn’t look like a decision.

---

## Assistant

I'd recommend a **living language design guide** written in Markdown, organized by topic rather than chronologically.

I've created an initial version based on our discussions:

```text
design/
├── README.md
├── types.md
├── functions.md
├── control-flow.md
├── errors.md
└── traits.md
```

### Start here

| Document | Contents |
|---|---|
| [Design overview](design/README.md) | Language philosophy and navigation |
| [Values and types](design/types.md) | Bindings, nominal types, tuples, constructors and variants |
| [Functions](design/functions.md) | Lambdas, UFCS, placeholders and overloading |
| [Control flow](design/control-flow.md) | Expressions, conditionals, loops and matching |
| [Error handling](design/errors.md) | Fallibility, nullability and propagation |
| [Traits and iteration](design/traits.md) | Traits, resource management and iterators |

### How we'll maintain it

Each document contains:

- **Current decisions** with short explanations.
- **Code examples** demonstrating valid and invalid syntax.
- **Open questions** that we haven't resolved.
- **Deferred features** that we might revisit later.

When we change our minds, we'll update the relevant document directly. The guide should always represent our latest design, even when it contradicts earlier decisions.

We can keep [solas-session.md](solas-session.md) as the historical discussion, and eventually use Git to track changes to the design itself.

I wouldn't introduce formal language specifications, RFCs or architectural decision records yet. We're still exploring, and changing a syntax decision should be as easy as editing a few lines of Markdown.

**Going forward, I suggest we update these documents whenever we reach an agreement during our discussions.** That way, we gradually build the language reference as we design the language.

---

## User

I think we need to write an `AGENTS.md` to explain LLM agents such as yourself what this repository is about, and how we will work

---

## Assistant

Created [AGENTS.md](AGENTS.md) at the repository root.

It establishes four areas of guidance for future agents:

- **Project context:** Solas is currently in the language design stage.
- **Collaboration:** Act as a design partner, challenge inconsistencies, propose alternatives, and explain trade-offs.
- **Decision management:** Distinguish between proposed, agreed, and deferred features. You make the final design decisions.
- **Documentation:** Automatically update the relevant design documents whenever we reach an agreement, keeping examples consistent across pages.

The most important rule is that `design/` is the source of truth for the language, while `solas-session.md` provides historical context.

This should allow us to start fresh conversations without losing our design decisions or having to explain our workflow again.

---

## User

Create a document in `design/` called `open-questions.md` with all the things that we haven't decided yet, and the things that are inconsistent

---

## Assistant

I found a concrete mismatch: the guide requires labels for named constructor fields, but the error example declares `InvalidInput(value: String)` and calls `InvalidInput(input)`. I’ll separate conflicts like that from questions where the guide simply leaves a choice open.

---

## Assistant

Created [design/open-questions.md](design/open-questions.md) with **44 unresolved issues**, organized by topic.

I identified seven conflicts and ambiguities worth prioritizing:

1. **Error constructors:** Named fields versus positional construction.
2. **`else` precedence:** Conditional branches versus fallback expressions.
3. **Dot syntax:** Field access versus bound function references.
4. **Fallibility:** Inferred error sets versus unrestricted errors.
5. **Braces:** Ordinary blocks versus shorthand lambdas.
6. **Iterator conversion:** Collections versus iterator parameters.
7. **Error identity:** Bare error names as values versus types.

The document also covers unresolved questions about mutability, generics, pattern matching, resource management, modules and other language features.

Each issue has a stable identifier so we can discuss individual decisions by reference, such as **C4** or **T1**.

I've updated the existing design pages to link to this document, keeping all outstanding questions in one place. As we resolve them, we'll update the corresponding design rules and remove the resolved questions.
