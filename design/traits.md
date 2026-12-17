# Traits and iteration

[Design guide](README.md)

## Explicit conformance

A trait specifies a set of ordinary functions. `Self` stands for the implementing type. An `impl` declaration asks the compiler to confirm that the functions satisfy the contract.

```solas
trait Printable {
    fn to_string(value: Self) -> String
}

type Label = String

fn to_string(label: Label) -> String = label.0

impl Printable for Label
```

The declaring package must own the trait or the type. This rule limits conflicts between independent libraries. Ordinary functions on external types remain legal.

## Resource cleanup

`Closeable` requires an infallible `close`. Use a separate fallible operation for work that needs to report an error, such as a file flush.

```solas
trait Closeable {
    fn close(resource: Self)
}

fn use<T: Closeable, R>(resource: T, action: (T) -> R) -> R {
    let result = action(resource);
    resource.close();
    result
}
```

`use` is a library function. If the callback returns `String!`, then `R` is `String!`. Storing that value lets `use` close the resource before it returns either outcome.

```solas
fn read_text(path: String) -> String! {
    fs.open(path)!.use { file =>
        file.read_all()
    }
}
```

## Iterators

`iterator T` is a type. An ordinary `fn` can return an existing iterator or use `yield` to produce elements lazily.

```solas
fn filter<T>(items: iterator T, predicate: (T) -> Bool) -> iterator T {
    for item in items do {
        if predicate(item) then yield item;
    }
}
```

`yield` belongs inside an iterator-producing body. A bare `return` ends generation.

## Open questions

See [traits and iteration](open-questions.md#traits-and-iteration) for open questions about conformance, iterator conversion, failure and resource lifetime.
