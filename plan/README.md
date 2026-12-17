# Solas implementation plan

**Next: [M2 · Bindings, scopes and local type inference](M2.md).** M0 and M1 are complete. The first major target is [M5](M5.md): pass a lambda to a generic function and infer the types at the call site.

The [design guide](../design/README.md) defines Solas. This plan proposes implementation work and tests. Examples are targets, not verified programs. A design question needs a decision before its answer becomes a test expectation.

## Phase 1 · Foundations

- [x] [M0 · Prototype](M0.md)
- [x] [M1 · Numeric and Boolean expressions](M1.md)
- [ ] [M2 · Bindings, scopes and local type inference](M2.md)
- [ ] [M3 · Named functions, calls and recursion](M3.md): run factorial with `if` and a minimal `println`.
- [ ] [M4 · First-class functions, lambdas and closures](M4.md): return a function and call it later.
- [ ] [M5 · Generic functions and type inference](M5.md): run `apply_twice(10) { _ * 2 }`.

## Phase 2 · The type system

- [ ] [M6 · User-defined and generic types](M6.md): construct records and read fields.
- [ ] [M7 · Dot calls (UFCS), overloads and bound references](M7.md): save `5.add` and call it later.
- [ ] [M8 · Sum types and pattern matching](M8.md): evaluate a choice of operations.
- [ ] [M9 · Absence and failure](M9.md): recover locally or propagate with `?` and `!`.
- [ ] [M10 · Traits and generic constraints](M10.md): enable operators on user-defined types.

## Phase 3 · Practical programming

- [ ] [M11 · Strings, interpolation and Unicode](M11.md): format a calculated total.
- [ ] [M12 · Lists, maps and collection operations](M12.md): transform a list with a callback.
- [ ] [M13 · Loops, iterators and generators](M13.md): consume a sequence one item at a time.
- [ ] [M14 · Modules, imports and visibility](M14.md): split a calculation across files.
- [ ] [M15 · Standard library, I/O and resource management](M15.md): read a file and print a total.

## Phase 4 · Language maturity

- [ ] [M16 · Diagnostics and command-line tools](M16.md): check a program without running it.
- [ ] [M17 · Consistency, performance and documentation](M17.md): review the language against real programs.
- [ ] [M18 · Release Solas 0.1](M18.md): run the packaged interpreter on a clean machine.

## Scope and backlog

Each milestone adds one new kind of working program. Keep the example small and test it through parsing, checking and execution. If a dependency changes, move the related example and tests together.

Track deferred implementation work on its destination page. For example, M11 owns escape syntax and M16 owns clearer parser errors. Keep unresolved language rules in the [open questions register](../design/open-questions.md).

Question IDs refer to the [open questions register](../design/open-questions.md). For example, question M3 concerns the entry point. The file `M3.md` describes a milestone. Repeated IDs indicate interactions to test again.

## How to work through a milestone

1. Run the previous suite. Save a failing example for each new feature.
2. Read the linked rules. For each unresolved case, write the smallest program that distinguishes the alternatives.
3. Ask the language designer to choose the behavior or limit the scope. Record agreed rules in `design/`. Keep unresolved cases in the register.
4. Write tests for the agreed behavior. Implement one example through parsing, checking and execution before starting the next.
5. Run the whole suite. If a rule changes, update the guide and affected tests together. Keep a regression case for the original conflict.
6. Record the demonstration, test command, results and remaining limitations on the milestone page. Advance only after the exit checks pass.

## Shared test contract

Keep the inputs as Solas source so they survive a change of implementation language. Store expected results separately from the program.

| Suite | Compare | What a failure detects |
|---|---|---|
| Parse | Tree shape or syntax error and source span | Incorrect grouping, token boundaries or recovery |
| Pass | Successful static check and selected inferred types | Rejection of valid code or incorrect inference |
| Fail | Diagnostic category, source span and relevant names or types | Rejection for the wrong reason |
| Run | Result or printed output, observable effects and exit status where applicable | Incorrect execution despite successful checking |

M0 needs only parsing and evaluation. From M1 onward, check the entire input before execution. A rejected program must produce no program output. A host crash never counts as an expected diagnostic.

Use an expression harness through M2. From M3, run statements inside a function and declarations at file scope. Short snippets omit that surrounding context. This convention does not decide whether Solas permits top-level statements.

## Shared completion checks

- [ ] A clean checkout has reproducible build and test instructions.
- [ ] The demonstration runs and produces the listed result.
- [ ] All applicable suites pass, including earlier examples and interaction tests.
- [ ] The guide, diagnostics and examples agree on supported behavior.
- [ ] Each remaining question has a concrete example and a later review point, or an explicit scope decision.
