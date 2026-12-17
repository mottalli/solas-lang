# Open questions and inconsistencies

[Design guide](README.md)

This page tracks unresolved decisions. The examples below test possible rules. They do not establish valid syntax.

| Start here | What needs a decision |
|---|---|
| [Conflicts and ambiguities](#conflicts-and-ambiguities) | Rules or examples that lead to competing interpretations |
| [Values and types](#values-and-types) | Mutation, identity, constructors and literals |
| [Functions](#functions) | Placeholders, inference, references and overloads |
| [Control flow and grammar](#control-flow-and-grammar) | Parsing, patterns and expression types |
| [Absence and failure](#absence-and-failure) | Error contracts, extraction and propagation |
| [Traits and iteration](#traits-and-iteration) | Conformance, lazy execution and cleanup |
| [Modules and execution](#modules-and-execution) | Visibility, imports and entry points |
| [Deferred topics](#deferred-topics) | Features set aside for later |

When a decision settles a question, update the linked guide page and its examples. Remove the resolved item here. Keep the remaining identifiers stable.

## Conflicts and ambiguities

### C1. Do error constructors require labels?

[Named constructors](types.md#tuples-and-constructors) require labels. The [error examples](errors.md#recover-with-else) use a positional argument for a named field.

```solas
error InvalidInput(value: String)

fail InvalidInput(input)
fail InvalidInput(value: input)
```

Which form is valid? If errors follow the ordinary constructor rule, does `error InvalidInput(String)` declare the positional form?

### C2. Which `else` binds first?

[Conditionals](control-flow.md#expressions-and-blocks) and [fallbacks](errors.md#recover-with-else) both use `else`. Consider a function `lookup()` that returns `User?`.

```solas
if ready then lookup() else guest
```

Is `guest` the result when `ready` is false, or the fallback when `lookup()` returns `null`? When must the author use parentheses or a block?

### C3. Does a dot select a field or bind a function?

[Named members](types.md#tuples-and-constructors) and [bound functions](functions.md#dot-calls-and-references) both use `value.name`.

```solas
type User = (name: String)
fn name(user: User) -> String = "Guest"

let selected = user.name;
let result = user.name();
```

Does a field win, or is the reference ambiguous? If the field itself holds a function, which function does `user.name()` call?

### C4. Inferred or unrestricted errors?

Two proposals for [fallible signatures](errors.md) have different consequences. If `Int!` means `Int!Error`, callers must allow any error. If it exposes the inferred errors, callers can match a closed set.

```solas
fn divide(a: Int, b: Int) -> Int!
```

Can a caller handle only `DivisionByZero` when that is the only failure in the body? Can a body change break an exhaustive match in another module?

### C5. Which braces introduce a lambda?

[Blocks](control-flow.md#expressions-and-blocks) and [shorthand lambdas](functions.md#lambdas) share braces. An inner block can contain a placeholder from an outer lambda.

```solas
numbers.map { if _ > 0 then { _ * 2 } else 0 }
```

Does the inner `_` refer to the number or introduce another lambda? Which positions permit a shorthand lambda, and which force a block?

### C6. Which collection calls need an iterator?

The [opening example](README.md) iterates over a list. The [iterator example](traits.md#iterators) defines `filter` for `iterator T`. [Dot syntax](functions.md#dot-calls-and-references) alone does not convert a list.

```solas
for n in numbers do println(n);
numbers.filter { _ > 0 }
numbers.iter().filter { _ > 0 }
```

Does `for` use a special conversion? Do ordinary calls use the same rule, a collection overload or an explicit `.iter()`? What must a custom collection implement?

### C7. What does a bare error name denote?

[Bare type names](types.md#type-values) denote type values. An [error declaration](errors.md) introduces a type, yet `fail DivisionByZero` treats the name as a failure value.

```solas
error DivisionByZero
let e = DivisionByZero;
```

Is `e` an error instance or `Type<DivisionByZero>`? Is `fail` special here? How does this compare with a variant that carries no data, such as `Shape.Origin`?

## Values and types

[Current rules](types.md) · Related: [C1](#c1-do-error-constructors-require-labels), [C3](#c3-does-a-dot-select-a-field-or-bind-a-function), [C7](#c7-what-does-a-bare-error-name-denote)

- **T1. Assignment and mutation.** After `let b = a;`, does a field update through `b` affect `a`? Which fields and collections permit mutation through a `let` binding?
- **T2. Capture.** Does a closure capture a `var` by value or share its binding? A bound reference evaluates its receiver once. Does it retain a copy or a reference?
- **T3. Built-in operations.** Do new types get [equality](types.md#equality-and-inequality), hashing, ordering, formatting or copying automatically? Which operators besides `+`, `==` and `!=` can traits enable? Which operations can a wrapper reuse from its underlying type?
- **T4. Constructor access.** Given `let t = User;`, can `t(name:, age:)` construct a `User`? Can a module hide a constructor or `.0` to protect a validated type?
- **T5. Tuple identity.** Does field order affect anonymous named tuple compatibility? If `type alias Pair = (Int, Int)`, does `type P = Pair` expose two fields or wrap one tuple?
- **T6. Maps.** Which non-string literals qualify as keys? Are interpolated strings literal keys? What equality and hashing rules apply to keys supplied through indexing?
- **T7. Common types.** How do collection elements and branch results acquire a common type under the [numeric conversion rules](types.md#numeric-conversions)? Is there a universal value type?
- **T8. Collections and ranges.** Which collections are mutable by default? What does missing-key or out-of-bounds access produce? Which range spellings include the upper bound?
- **T9. Defaults and updates.** When do constructor defaults run? Can they refer to earlier fields? How does code create a copy with one changed field?

## Functions

[Current rules](functions.md) · Related: [C3](#c3-does-a-dot-select-a-field-or-bind-a-function), [C5](#c5-which-braces-introduce-a-lambda)

- **F1. Partial application.** Are bound references and `{ multiply(_, 2) }` enough? If `multiply(_, 2)` can stand alone, how does it differ inside a lambda? When do bound arguments run?
- **F2. Lambda inference.** Can `let double = { multiply(_, 2) };` infer its parameter from `multiply` alone? What if several overloads match? Does `_2` alone imply two parameters?
- **F3. Lambda signatures.** When are parentheses around parameters required? How does a lambda declare a fallible `Unit` result? When can the compiler infer failure from `fail` or `!`?
- **F4. Overload selection.** If a generic function and a concrete overload both match, does one win? How do imports, type receivers and implicit conversions affect selection?
- **F5. Defaults and trailing lambdas.** Can ordinary functions declare default arguments? If so, which parameters can a caller omit before a trailing lambda?
- **F6. Builtin bindings.** How does a [builtin function declaration](functions.md#builtin-functions-and-operators) identify its interpreter implementation? May application code declare bindings, or only privileged libraries?

## Control flow and grammar

[Current rules](control-flow.md) · Related: [C2](#c2-which-else-binds-first), [C5](#c5-which-braces-introduce-a-lambda)

- **G1. Match syntax.** Is `with` mandatory? Can a pattern use `Circle(radius:)`? Does a single-line sum declaration require a leading `|`?
- **G2. Pattern coverage.** Which guards, wildcards, nested patterns and destructuring bindings are legal? How do guards affect exhaustiveness? Can code match a stored failure directly?
- **G3. Expression results.** What type does `if` without `else` produce? Can a `Unit` body end in a non-`Unit` expression? How do `return`, `fail` and `Never` affect branch types?
- **G5. Precedence.** How do chained fallbacks associate? How do postfix `!` and `?` interact with field access, calls and arithmetic? How does the parser distinguish type arguments from comparisons?
- **G6. Loop exits.** Can `break` or `continue` target an outer loop? Can either cross a lambda boundary? Does `break value` apply only to `loop`?

## Absence and failure

[Current rules](errors.md) · Related: [C1](#c1-do-error-constructors-require-labels), [C2](#c2-which-else-binds-first), [C4](#c4-inferred-or-unrestricted-errors), [C7](#c7-what-does-a-bare-error-name-denote)

- **E1. Error constraints.** How does a signature restrict failures to one error or a set? What type does `err` have in `else err do`? Which operations does `Error` guarantee?
- **E2. Nesting.** Do `T??` and `T!!` preserve layers or flatten them? Can `first` distinguish an empty list from a first element of `null`?
- **E3. Mixed modifiers.** Are `T?!` and `T!?` both valid? Which layer does `else` handle? In which order can code apply `!` and `?`?
- **E4. Construction and forwarding.** Can an expression create a failed value without exiting? When can a `T` become `T!` or `T?` implicitly? Can a function return another fallible call directly?
- **E5. Discarding failures.** Can `save()` stand alone if it returns `Unit!`? Must code mark intentional discards? Does the same rule apply to unused bindings?
- **E6. Null handling.** Does a null test narrow the type inside a branch? Is safe navigation such as `user?.name` distinct from propagation?
- **E7. Fallback evaluation.** Does the fallback run only on absence or failure? Can it return another fallible or nullable value?

## Traits and iteration

[Current rules](traits.md) · Related: [C6](#c6-which-collection-calls-need-an-iterator)

- **I1. Trait resolution.** Which functions can satisfy an `impl`? When does the compiler bind them? How does it reject duplicate or overlapping generic implementations?
- **I2. Trait capabilities.** Can traits provide defaults or associated types? How do multiple constraints combine? Can a trait serve as a value type as well as a generic constraint?
- **I3. Iterator consumption.** Does a second traversal resume, restart or produce nothing? Do copies share a cursor? How does a caller request the next item?
- **I4. Failure timing.** Does `iterator T!` yield individual failures while `(iterator T)!` reports failure at creation? How can iteration itself fail and stop? What does `!` in a generator target?
- **I5. Evaluation timing.** When does code before the first `yield` run? Are collection operations lazy or eager? How can a pipeline stop at the first failure?
- **I6. Resource lifetime.** `use` closes a resource when its callback returns. What happens if the callback returns the resource, a closure or a lazy iterator that still needs it? Who closes an abandoned iterator?

## Modules and execution

The [design goals](README.md#design-goals) describe the intended runtime. The guide does not yet specify these boundaries.

- **M1. Names and visibility.** What defines a module or package? How do imports, aliases, qualification and visibility work for types, fields, functions and implementations?
- **M2. Module initialization.** Can modules define shared immutable bindings such as a named tuple of defaults? When do their initializers run?
- **M3. Entry point.** Which signatures can `main` use? How does an unhandled failure from `main` affect diagnostics and the process exit status?
- **M4. First release.** Which features belong in the first interpreter? What project layout and commands support standalone files and projects?

## Deferred topics

These features do not supply rules for current examples.

- **T11. String ordering.** Revisit in [M11](../plan/M11.md). Should a comparison trait support string ordering? If so, how should it compare strings?
- **T12. Empty maps.** Decide in [M12](../plan/M12.md) how to construct an empty map. `{}` is an [empty block](control-flow.md#expressions-and-blocks) and `()` is the [Unit literal](types.md#unit).
- Named arguments for ordinary functions.
- Public reflection over type values and custom string literal prefixes.
- Purity and effect tracking, compile-time evaluation, annotations and macros.
