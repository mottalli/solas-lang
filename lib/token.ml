type token =
  | INT of string
  | FLOAT of string
  | BOOL of bool
  | VALUE_IDENTIFIER of Identifier.value_identifier
  | TYPE_IDENTIFIER of Identifier.type_identifier
  | LET
  | VAR
  | PLUS
  | MINUS
  | NOT
  | AND
  | OR
  | EQUAL
  | NOT_EQUAL
  | LESS
  | LESS_EQUAL
  | GREATER
  | GREATER_EQUAL
  | STAR
  | SLASH
  | PERCENT
  | LPAREN
  | RPAREN
  | LBRACE
  | RBRACE
  | SEMICOLON
  | EOF

let to_string (token : token) : string =
  match token with
  | INT digits -> Printf.sprintf "INT(%s)" digits
  | FLOAT digits -> Printf.sprintf "FLOAT(%s)" digits
  | BOOL value -> Printf.sprintf "BOOL(%b)" value
  | VALUE_IDENTIFIER (Identifier.ValueIdentifier name) ->
      Printf.sprintf "VALUE_IDENTIFIER(%s)" name
  | TYPE_IDENTIFIER (Identifier.TypeIdentifier name) ->
      Printf.sprintf "TYPE_IDENTIFIER(%s)" name
  | LET -> "LET"
  | VAR -> "VAR"
  | PLUS -> "PLUS"
  | MINUS -> "MINUS"
  | NOT -> "NOT"
  | AND -> "AND"
  | OR -> "OR"
  | EQUAL -> "EQUAL"
  | NOT_EQUAL -> "NOT_EQUAL"
  | LESS -> "LESS"
  | LESS_EQUAL -> "LESS_EQUAL"
  | GREATER -> "GREATER"
  | GREATER_EQUAL -> "GREATER_EQUAL"
  | STAR -> "STAR"
  | SLASH -> "SLASH"
  | PERCENT -> "PERCENT"
  | LPAREN -> "LPAREN"
  | RPAREN -> "RPAREN"
  | LBRACE -> "LBRACE"
  | RBRACE -> "RBRACE"
  | SEMICOLON -> "SEMICOLON"
  | EOF -> "EOF"
