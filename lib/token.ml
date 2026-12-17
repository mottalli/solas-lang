type token =
  | INT of string
  | FLOAT of string
  | PLUS
  | MINUS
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
  | PLUS -> "PLUS"
  | MINUS -> "MINUS"
  | STAR -> "STAR"
  | SLASH -> "SLASH"
  | PERCENT -> "PERCENT"
  | LPAREN -> "LPAREN"
  | RPAREN -> "RPAREN"
  | EOF -> "EOF"
