{
  open Token

  exception Error of string
}

let digit = ['0'-'9']
let whitespace = [' ' '\t' '\r']

rule token = parse
  | whitespace+  { token lexbuf }
  | '\n'         { Lexing.new_line lexbuf; token lexbuf }
  | digit+ as digits { INT (int_of_string digits) }
  | '+'          { PLUS }
  | '-'          { MINUS }
  | '*'          { STAR }
  | '('          { LPAREN }
  | ')'          { RPAREN }
  | eof          { EOF }
  | _ as character {
      let message : string = Printf.sprintf "Unexpected character: %c" character in
      raise (Error message)
    }

