open Typed_ast

let ( let* ) = Result.bind

(** Evaluates a type-checked expression and returns its runtime value.

    Primitive operations evaluate their operands before execution.
    Conditional expressions evaluate only the selected branch.

    If an operation panics, the diagnostic points to its source location. *)
let rec eval_expression (environment : Runtime_environment.environment)
    (expression : Typed_ast.expression) :
    (Value.value, Diagnostic.diagnostic) result =
  match expression.kind with
  | Literal value -> Ok value
  | Reference binding -> Ok !(Runtime_environment.lookup binding environment)
  | Primitive { operation; operands; operation_span } -> (
      let* (values : Value.value list) = eval_operands environment operands in
      match operation.invoke values with
      | Ok value -> Ok value
      | Error panic -> Diagnostic.error operation_span panic.message)
  | Conditional { condition; then_branch; else_branch } ->
      let* (value : bool) = eval_boolean environment condition in
      eval_expression environment (if value then then_branch else else_branch)
  | Block { statements; result } -> eval_block environment statements result

(** Discards statement values, stopping at the first panic. Only the final
    expression supplies the block's value. *)
and eval_block (environment : Runtime_environment.environment)
    (statements : Typed_ast.statement list)
    (result : Typed_ast.expression) :
    (Value.value, Diagnostic.diagnostic) result =
  match statements with
  | [] -> eval_expression environment result
  | Expression expression :: rest ->
      let* _ = eval_expression environment expression in
      eval_block environment rest result

(** Evaluates operands from left to right. Stops immediately if
    evaluating an operand produces an error. *)
and eval_operands (environment : Runtime_environment.environment)
    (operands : Typed_ast.expression list) :
    (Value.value list, Diagnostic.diagnostic) result =
  match operands with
  | [] -> Ok []
  | first :: rest ->
      let* (value : Value.value) = eval_expression environment first in
      let* (values : Value.value list) = eval_operands environment rest in
      Ok (value :: values)

(** Evaluates an expression that the type checker has already verified to be
    Boolean.

    Receiving any other type indicates an internal interpreter bug. *)
and eval_boolean (environment : Runtime_environment.environment)
    (expression : Typed_ast.expression) :
    (bool, Diagnostic.diagnostic) result =
  let* (value : Value.value) = eval_expression environment expression in
  match value with
  | Value.Bool boolean -> Ok boolean
  | _ -> invalid_arg "Expected a Boolean expression"

(** Starts evaluation with an empty runtime environment. *)
let eval (expression : Typed_ast.expression) :
    (Value.value, Diagnostic.diagnostic) result =
  eval_expression Runtime_environment.empty expression
