# Absence and failure

[Design guide](README.md)

`T?` represents a value or absence. `T!` represents success or failure. Solas uses explicit failures instead of exceptions.

```solas
error DivisionByZero
error InvalidInput(value: String)

fn divide(a: Int, b: Int) -> Int! {
    if b == 0 then fail DivisionByZero;
    a / b
}
```

Each `error` declaration introduces an error type that implements `Error`. `fail` produces a failure. `return` exits normally.

## Store first, handle on extraction

Calling a fallible function does not force immediate handling. A fallible value can go into a binding or collection.

```solas
let result = divide(10, 0);  // Int!
let results = [result, divide(6, 2)];  // List<Int!>

let n = result else 0;
let doubled = result * 2;  // Error: result is still fallible
```

Use `!` to propagate failure and `?` to propagate absence. The enclosing function or lambda must permit the corresponding outcome.

```solas
fn half_then_add(n: Int) -> Int! {
    let half = divide(n, 2)!;
    half + 1
}

fn first_name(user: User?) -> String? {
    let found = user?;
    found.name
}
```

## Recover with `else`

`else` supplies a fallback for either absence or failure. Bind an error with `else err do`. The handler is a control-flow expression, not a lambda.

```solas
fn calculate(n: Int) -> Int {
    let value = divide(10, n) else err do {
        println("Division failed: {err}");
        return -1;
    };
    value * 2
}
```

`calculate(0)` returns `-1`, not `-2`. The handler exits `calculate` directly.

```solas
let name = optional_name else "Anonymous";
let age = parse_age(input) else fail InvalidInput(input);
```

## Open questions

See [absence and failure](open-questions.md#absence-and-failure) for open questions about error contracts, nested modifiers and handling failures.
