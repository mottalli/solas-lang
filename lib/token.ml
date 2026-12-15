type token =
  | INT of int
  | PLUS
  | MINUS
  | STAR
  | LPAREN
  | RPAREN
  | EOF

let to_string (token : token) : string =
  match token with
  | INT number -> Printf.sprintf "INT(%d)" number
  | PLUS -> "PLUS"
  | MINUS -> "MINUS"
  | STAR -> "STAR"
  | LPAREN -> "LPAREN"
  | RPAREN -> "RPAREN"
  | EOF -> "EOF"

