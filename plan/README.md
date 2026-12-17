# Solas implementation plan

Each milestone adds a working slice of the interpreter. M0 tests the tooling. M1 through M12 build on the previous milestone.

The [design guide](../design/README.md) defines Solas. This plan proposes implementation work and tests. Examples are targets, not verified programs. A design question needs a decision before its answer becomes a test expectation.

## Milestone checklist

- [x] [M0 · Prototype](M0.md)
- [ ] [M1 · Expressions](M1.md)
- [ ] [M2 · Bindings](M2.md)
- [ ] [M3 · Functions and control flow](M3.md)
- [ ] [M4 · User-defined types](M4.md)
- [ ] [M5 · Variants and matching](M5.md)
- [ ] [M6 · Absence and failure](M6.md)
- [ ] [M7 · First-class functions](M7.md)
- [ ] [M8 · Generics and collections](M8.md)
- [ ] [M9 · Dot syntax and overloads](M9.md)
- [ ] [M10 · Traits](M10.md)
- [ ] [M11 · Iteration](M11.md)
- [ ] [M12 · Modules and standard library](M12.md)

## Demonstrations and design questions

| Milestone | Demonstration | Questions to review |
|---|---|---|
| [M0 · Prototype](M0.md) | Evaluate arithmetic from source | Tooling choice |
| [M1 · Expressions](M1.md) | Check and evaluate a typed calculator expression | T7, G5 |
| [M2 · Bindings](M2.md) | Calculate a total in nested scopes | G4, T1 |
| [M3 · Functions and control flow](M3.md) | Run recursive and iterative calculations | G3, G6, M3 |
| [M4 · User-defined types](M4.md) | Construct and read contact records | T1, T3, T5, T9 |
| [M5 · Variants and matching](M5.md) | Evaluate a tagged arithmetic operation | G1, G2 |
| [M6 · Absence and failure](M6.md) | Validate input and recover from failure | C1, C2, C4, C7, E1–E7, G2, G5 |
| [M7 · First-class functions](M7.md) | Return a closure and call it later | C5, F2, F3, F5, T2, G6 |
| [M8 · Generics and collections](M8.md) | Transform a list with a generic function | T6–T8, G5, E2 |
| [M9 · Dot syntax and overloads](M9.md) | Bind a receiver and select an overload | C3, F1, F4, T2, T4, G4 |
| [M10 · Traits](M10.md) | Run a generic resource helper | I1, I2, T3, T11, E1 |
| [M11 · Iteration](M11.md) | Consume a lazy sequence one item at a time | C6, I3–I6, T8 |
| [M12 · Modules and standard library](M12.md) | Run a multi-file command-line tool | M1–M4, T4, F4, I1, I6 |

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
