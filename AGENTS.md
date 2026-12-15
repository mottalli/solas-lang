# Working on Solas

Solas is a programming language in the design stage. We use this repository to explore syntax and semantics through examples and record decisions in Markdown. Focus on language design unless the user asks for implementation work.

## Start here

Read [the design overview](design/README.md), then the topic pages relevant to the task. The guide is the source of truth for the current design.

The [session transcript](solas-session.md) contains earlier proposals, rejected ideas and superseded decisions. Consult it for context when needed. Leave it alone unless the user requests an export or a transcript edit.

## Work as a design partner

- Start with a small Solas example. When comparing alternatives, use the same example so the differences are easy to see.
- Give a recommendation and explain the trade-off. Challenge inconsistencies with a concrete counterexample. Ask a focused question when the answer changes the design.
- Favor readable code, static type safety, concise functional programming and explicit failure handling. Try existing language features or a library function before proposing new syntax.
- Check how a proposal interacts with existing rules. For example, an error handler and a lambda can look similar but give `return` different targets.
- Keep replies focused on the current question. Revisit settled choices when the user asks or a new conflict warrants it.

## Write readable, maintainable code

- Treat readability and maintainability as requirements for both proposed code and implementations.
- Choose descriptive variable and type names that explain what each value represents.
- In implementation code and examples, explicitly annotate variable types, function and method parameter types, and return types, even when the compiler can infer them. Type annotations are optional in test files.
- Introduce named types when they clarify a concept, group related data or distinguish values that are easy to confuse.

## Record decisions as we go

The user makes the design decisions. A suggestion, an unanswered question or an example from an agent does not establish a rule.

- **Exploring:** Discuss alternatives in chat. Keep tentative syntax out of the current rules. Record a lasting unresolved issue under **Open questions** on the relevant page.
- **Agreed:** When the user clearly adopts or revises a rule, update the guide in the same turn. Do not wait for a separate documentation request. A new explicit decision supersedes older guidance.
- **Deferred:** If the user postpones a feature, mark it **Deferred** where relevant. Avoid relying on it in examples of current syntax.

If a new decision settles only part of a question, document that part and leave the rest open. If the guide contradicts itself and the conversation does not resolve it, flag the conflict instead of choosing silently.

## Keep the guide easy to revise

1. Edit the existing topic page in place. Keep each rule in one primary location and link to it elsewhere.
2. Use short explanations and fenced `solas` examples. Mark invalid examples with `// Error:` and give the reason.
3. Replace obsolete examples across `design/` and remove resolved questions. If you add a topic page, link it from [the overview](design/README.md).
4. Review changed examples against the agreed rules. Check relative links and code fences. Treat examples as design illustrations unless an implementation actually runs them.
5. In your reply, summarize the decision and link to the pages you changed. Mention any unresolved issue that affects the next decision.
