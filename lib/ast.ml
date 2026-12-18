(** In [(subtotal)], the identifier spans only [subtotal], while the expression
    spans both parentheses as well. *)
type value_identifier = Identifier.value_identifier Source.located

(** The type name and its location, excluding any surrounding syntax. *)
type type_identifier = Identifier.type_identifier Source.located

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
  | Unit
  | Int of string
  | Float of string
  | Bool of bool
  | Reference of value_identifier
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
  | Block of { statements : statement list; result : expression option }

and statement = Empty | Expression of expression

let unary_operator_to_string (operator : unary_operator) : string =
  match operator with Negate -> "-" | Not -> "not"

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
  | Unit -> "()"
  | Int literal | Float literal -> literal
  | Bool value -> string_of_bool value
  | Reference { value = Identifier.ValueIdentifier name; _ } -> name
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
  | Block { statements; result } ->
      let statements_text : string list =
        List.map statement_to_string statements
      in
      let result_text : string list =
        Option.to_list (Option.map to_string result)
      in
      let contents : string =
        String.concat " " (statements_text @ result_text)
      in
      if contents = "" then "{}" else Printf.sprintf "{ %s }" contents

(** Formats a statement with its terminating semicolon. *)
and statement_to_string (statement : statement) : string =
  match statement with
  | Empty -> ";"
  | Expression expression -> to_string expression ^ ";"
