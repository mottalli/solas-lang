# Solas language design

This guide records the current design for Solas. It describes the language we want to build, not the features of a released interpreter.

Solas source files use the `.sol` extension, as in `example.sol`.

```solas
type User = (name: String, age: Int)

fn is_adult(user: User) -> Bool = user.age >= 18

fn main() {
    let users = [
        User(name: "Ana", age: 24),
        User(name: "Sam", age: 16)
    ];

    for user in users do {
        if user.is_adult() then println("Hello, {user.name}!");
    }
}
```

## Find a rule

| Page | Topics |
|---|---|
| [Values and types](types.md) | [Identifiers](types.md#identifiers), bindings, assignment, `Unit`, collections, tuples, constructors, variants and type values |
| [Functions](functions.md) | Calls, lambdas, placeholders, dot syntax and overloads |
| [Control flow](control-flow.md) | Blocks, conditionals, loops and pattern matching |
| [Absence and failure](errors.md) | `?`, `!`, `fail`, `else` and error bindings |
| [Traits and iteration](traits.md) | Explicit implementations, `use`, cleanup and `yield` |
| [Open questions and inconsistencies](open-questions.md) | Conflicting examples, undecided rules and deferred features |

## Design goals

Solas should feel as quick to run as an interpreted language while retaining static type safety. Use Go as a benchmark for simple grammar and fast parsing. When introducing a new construct, prioritize syntax that is easy and quick to parse.

Every expression has a static type. Infer types where the rules permit it. Report an error if the compiler cannot determine a type.

Keep functions easy to pass, compose and return. Make failure visible at the point where code needs a successful value. Use garbage collection for memory management.

The [first Solas interpreter](../plan/M0.md) uses OCaml. Running Solas must not require a separate virtual machine. See the [implementation roadmap](../plan/README.md) for milestones, examples and current progress.

## How to revise this guide

Each page states the current rules first. Its **Open questions** section links to the [shared list](open-questions.md). **Deferred** means we agreed to revisit a feature later.

1. Edit the rule on its topic page. Replace obsolete examples rather than appending a correction.
2. Show the smallest useful example. For a subtle restriction, include a rejected example with the reason.
3. Update affected examples on other pages. Remove the open question when the decision settles it.

The [session transcript](../solas-session.md) preserves earlier alternatives and discussion. Use this guide for the current syntax.
