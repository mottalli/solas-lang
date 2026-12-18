# Future improvements

[Plan](README.md) · [Performance review](M17.md)

These are implementation ideas to revisit when measurements justify the work. They are not milestone requirements.

## Faster access to local bindings

**Current plan:** In [M2](M2.md), the interpreter looks up a binding ID in a persistent map to find its mutable cell. A lookup takes O(log n) time for `n` bindings. The type checker has already resolved the name and checked whether assignment is legal.

**Candidate:** Give each local binding a slot in an array. Store the slot number in the typed tree so the interpreter can access the cell in O(1) time. Keep binding IDs distinct from slot numbers: different functions can reuse the same slot number.

```solas
fn factorial(n: Int) -> Int {
    if n <= 1 then 1
    else n * factorial(n - 1)
}
```

In `factorial(3)`, all three calls use the same declaration of `n`, but each needs its own value. Allocate a separate array for each active call (a stack frame). A single global array indexed by binding ID would overwrite the caller's `n`.

**When to revisit:** If local lookups account for a significant share of execution time, compare the map and array implementations on the same programs. Measure execution time, allocations and peak memory. Include [recursive calls](M3.md) and [closures](M4.md) that outlive their creating call.

## Reduce cell allocations

**Current plan:** Both `let` and `var` use cells so reads and writes have a uniform representation.

**Candidate:** If profiling shows that cell allocation is expensive, test storing values directly in frame slots. Keep separate cells where closures need to share a mutable binding. Decide [capture semantics (T2)](../design/open-questions.md#values-and-types) before choosing which bindings need cells.

Compare this change separately from array lookup. Verify that shadowing still creates independent bindings, assignments still reach the correct binding and closures retain the right values after a call returns.
