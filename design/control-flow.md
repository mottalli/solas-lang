# Control flow

[Design guide](README.md)

## Expressions and blocks

`then`, `else` and `do` accept expressions. Use a block for several steps. Newlines and indentation do not separate statements.

- End every `let` or `var` declaration with `;`, even when its initializer ends in a block.
- End an expression used as a statement with `;` to discard its result. A block used as a statement, including an `if` with a block body, can omit `;`.
- A final expression without `;` supplies the block's value. Without a final expression, the block produces [Unit](types.md#unit).

```solas
let answer: Int = {
    var n: Int = 40;
    if n > 0 then {
        n += 2;
    }
    n
};

let empty: Unit = {};
let discarded: Unit = { 42; };
let explicit: Unit = ();
```

The rules for intentionally discarding a fallible result remain [open (E5)](open-questions.md#absence-and-failure).

```solas
let larger = if a > b then a else b;

let price = if discounted then {
    let reduction = subtotal * 0.1;
    subtotal - reduction
} else subtotal;

let value = { 42 };  // Block: 42
let compute = { => 42 };  // Lambda: () -> Int
```

Use `and`, `or` and `not` for Boolean logic. `then` separates a condition from its body, even when the condition ends in a lambda.

```solas
if users.any { _.active } then println("Active users found");
if not valid then return;
```

Only functions and lambdas introduce a new target for `return`, `fail`, `!` and `?`. Blocks and [error handlers](errors.md) keep the enclosing target.

## Operator precedence

Solas defines the operator symbols, precedence and associativity. Programs cannot introduce custom operators. Overloading an existing operator changes its behavior for a type, not its syntax.

Higher rows bind more tightly. Parentheses override this order. Associativity determines how operators in the same row group.

| Precedence | Operators | Associativity |
|---|---|---|
| 7 | Unary `-`, `not` | Right |
| 6 | `*`, `/`, `%` | Left |
| 5 | `+`, `-` | Left |
| 4 | `<`, `<=`, `>`, `>=` | None |
| 3 | `==`, `!=` | None |
| 2 | `and` | Left |
| 1 | `or` | Left |

Solas rejects chained comparisons. Operators in a row marked **None** cannot chain without parentheses. Use `and` to combine two comparisons.

```solas
not a == b       // (not a) == b
not (a == b)     // Negate the comparison
1 < x < 3        // Error: chained comparisons
1 < x and x < 3
a == b != c      // Error: chained equality operators
```

## Boolean short-circuiting

`and` and `or` are built-in control-flow operators. Traits cannot overload them. Both operands must have type `Bool`. Solas checks both operands before execution, even when it can skip the right operand.

Evaluation starts on the left. If the left operand is `false`, `and` returns `false` immediately. If it is `true`, `or` returns `true` immediately. Otherwise, the right operand supplies the result.

```solas
false and (10 / 0 > 5)  // false, no panic
true or (10 / 0 > 5)    // true, no panic
false and 42            // Error: expected Bool, found Int
true or "Hi"            // Error: expected Bool, found String
```

The corresponding [Boolean functions](functions.md#negation-and-boolean-functions) take ordinary arguments. The same division that `and` or `or` skips above causes a panic here:

```solas
both(false, 10 / 0 > 5)  // Runtime panic: integer division by zero
either(true, 10 / 0 > 5) // Runtime panic: integer division by zero
```

## Loops

```solas
for user in users do {
    if not user.active then continue;
    println(user.name);
}

while running do process_next();

let user = loop {
    let id = prompt_user_id();
    let found = find_user(id) else continue;
    break found;
};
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
