type expr =
  | Int of int
  | Add of expr * expr
  | Subtract of expr * expr
  | Multiply of expr * expr

let rec to_string (expression : expr) : string =
  match expression with
  | Int number -> string_of_int number
  | Add (left, right) ->
      Printf.sprintf "(%s + %s)" (to_string left) (to_string right)
  | Subtract (left, right) ->
      Printf.sprintf "(%s - %s)" (to_string left) (to_string right)
  | Multiply (left, right) ->
      Printf.sprintf "(%s * %s)" (to_string left) (to_string right)
