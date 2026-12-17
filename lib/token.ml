type token =
  | INT of string
  | FLOAT of string
  | BOOL of bool
  | PLUS
  | MINUS
  | NOT
  | AND
  | OR
  | EQUAL
  | NOT_EQUAL
  | STAR
  | SLASH
  | PERCENT
  | LPAREN
  | RPAREN
  | EOF

let to_string (token : token) : string =
  match token with
  | INT digits -> Printf.sprintf "INT(%s)" digits
  | FLOAT digits -> Printf.sprintf "FLOAT(%s)" digits
  | BOOL value -> Printf.sprintf "BOOL(%b)" value
  | PLUS -> "PLUS"
  | MINUS -> "MINUS"
  | NOT -> "NOT"
  | AND -> "AND"
  | OR -> "OR"
  | EQUAL -> "EQUAL"
  | NOT_EQUAL -> "NOT_EQUAL"
  | STAR -> "STAR"
  | SLASH -> "SLASH"
  | PERCENT -> "PERCENT"
  | LPAREN -> "LPAREN"
  | RPAREN -> "RPAREN"
  | EOF -> "EOF"
