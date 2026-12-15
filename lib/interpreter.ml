open Ast

let rec eval (expression : Ast.expr) : int =
  match expression with
  | Int number -> number
  | Add (left, right) -> eval left + eval right
  | Subtract (left, right) -> eval left - eval right
  | Multiply (left, right) -> eval left * eval right
