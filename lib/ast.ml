type unary_operator = Negate
type binary_operator = Add | Subtract | Multiply | Divide | Remainder

type expression = { kind : expression_kind; span : Source.source_span }

and expression_kind =
  | Int of string
  | Float of string
  | Unary of {
      operator : unary_operator;
      operator_span : Source.source_span;
      operand : expression;
    }
  | Binary of {
      operator : binary_operator;
      operator_span : Source.source_span;
      left : expression;
      right : expression;
    }

let unary_operator_to_string (operator : unary_operator) : string =
  match operator with Negate -> "-"

let binary_operator_to_string (operator : binary_operator) : string =
  match operator with
  | Add -> "+"
  | Subtract -> "-"
  | Multiply -> "*"
  | Divide -> "/"
  | Remainder -> "%"

let rec to_string (expression : expression) : string =
  match expression.kind with
  | Int literal | Float literal -> literal
  | Unary unary ->
      Printf.sprintf "(%s%s)"
        (unary_operator_to_string unary.operator)
        (to_string unary.operand)
  | Binary binary ->
      Printf.sprintf "(%s %s %s)" (to_string binary.left)
        (binary_operator_to_string binary.operator)
        (to_string binary.right)
