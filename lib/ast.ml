type unary_operator = Negate | Not

type binary_operator =
  | Add
  | Subtract
  | Multiply
  | Divide
  | Remainder
  | Equal
  | NotEqual
  | Less
  | LessEqual
  | Greater
  | GreaterEqual
  | And
  | Or

type expression = { kind : expression_kind; span : Source.source_span }

and expression_kind =
  | Int of string
  | Float of string
  | Bool of bool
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
  match operator with
  | Negate -> "-"
  | Not -> "not"

let binary_operator_to_string (operator : binary_operator) : string =
  match operator with
  | Add -> "+"
  | Subtract -> "-"
  | Multiply -> "*"
  | Divide -> "/"
  | Remainder -> "%"
  | Equal -> "=="
  | NotEqual -> "!="
  | Less -> "<"
  | LessEqual -> "<="
  | Greater -> ">"
  | GreaterEqual -> ">="
  | And -> "and"
  | Or -> "or"

let rec to_string (expression : expression) : string =
  match expression.kind with
  | Int literal | Float literal -> literal
  | Bool value -> string_of_bool value
  | Unary unary ->
      let separator : string =
        match unary.operator with Negate -> "" | Not -> " "
      in
      Printf.sprintf "(%s%s%s)"
        (unary_operator_to_string unary.operator)
        separator (to_string unary.operand)
  | Binary binary ->
      Printf.sprintf "(%s %s %s)" (to_string binary.left)
        (binary_operator_to_string binary.operator)
        (to_string binary.right)
