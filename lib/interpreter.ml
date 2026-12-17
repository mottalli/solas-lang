open Typed_ast

let ( let* ) = Result.bind

(** Evaluates a type-checked expression and returns its runtime value.

    Literals already contain their final values. Function calls require
    evaluating their arguments before invoking the resolved function.

    If a function panics, the diagnostic points to the call site. *)
let rec eval (expression : Typed_ast.expression) :
    (Value.value, Diagnostic.diagnostic) result =
  match expression.kind with
  | Literal value -> Ok value
  | Call { function_definition; arguments; call_span } -> (
      let* (values : Value.value list) = eval_arguments arguments in
      match function_definition.implementation values with
      | Ok value -> Ok value
      | Error panic -> Diagnostic.error call_span panic.message)

(** Evaluates function arguments from left to right. Stops immediately if
    evaluating an argument produces an error. *)
and eval_arguments (arguments : Typed_ast.expression list) :
    (Value.value list, Diagnostic.diagnostic) result =
  match arguments with
  | [] -> Ok []
  | first :: rest ->
      let* (value : Value.value) = eval first in
      let* (values : Value.value list) = eval_arguments rest in
      Ok (value :: values)
