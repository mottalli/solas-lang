# Control flow

[Design guide](README.md)

## Expressions and blocks

`then`, `else` and `do` accept expressions. Use a block for several steps. Its final expression supplies the value.

```solas
let larger = if a > b then a else b

let price = if discounted then {
    let reduction = subtotal * 0.1
    subtotal - reduction
} else subtotal

let value = { 42 }      // Block: 42
let compute = { => 42 } // Lambda: () -> Int
```

Use `and`, `or` and `not` for Boolean logic. `then` separates a condition from its body, even when the condition ends in a lambda.

```solas
if users.any { _.active } then println("Active users found")
if not valid then return
```

Only functions and lambdas introduce a new target for `return`, `fail`, `!` and `?`. Blocks and [error handlers](errors.md) keep the enclosing target.

## Loops

```solas
for user in users do {
    if not user.active then continue
    println(user.name)
}

while running do processNext()

let user = loop {
    let id = promptUserId()
    let found = findUser(id) else continue
    break found
}
```

`for` and `while` produce `Unit`. A `loop` takes its result type from its reachable `break` expressions. Their types must agree.

A bare `break` supplies `Unit`. A loop without a reachable `break` has type `Never`, which means it cannot produce a value.

## Pattern matching

The input type identifies the variants. This example uses the [Shape declaration](types.md#variants).

```solas
fn area(shape: Shape) -> Float {
    match shape with {
        Circle(radius: r) => 3.14159 * r * r
        Rectangle(width: w, height: h) => w * h
        Origin => 0.0
    }
}
```

## Open questions

See [control flow and grammar](open-questions.md#control-flow-and-grammar) for open questions about `else`, blocks, patterns and expression boundaries.
