{
  open Token

  exception Error of string
}

let whitespace = [' ' '\t' '\r']
let digit = ['0'-'9']
let digits = digit+
let lowercase = ['a'-'z']
let uppercase = ['A'-'Z']
let identifier_character = lowercase | uppercase | digit | '_'
let value_identifier = lowercase identifier_character*
let type_identifier = uppercase identifier_character*
let integer_literal = digits
(* An exponent consists of 'e' or 'E', an optional sign,
   and one or more digits. Examples: e10, E-3, e+5. *)
let exponent = ['e' 'E'] ['+' '-']? digits

(* A floating-point literal must contain either a decimal
   point with digits on both sides or an exponent, or both. *)
let float_literal =
  digits '.' digits exponent?
  | digits exponent

rule token = parse
  | whitespace+  { token lexbuf }
  | '\n'         { Lexing.new_line lexbuf; token lexbuf }
  | "true"       { BOOL true }
  | "false"      { BOOL false }
  | "not"        { NOT }
  | "and"        { AND }
  | "or"         { OR }
  | "let"        { LET }
  | "var"        { VAR }
  | value_identifier as name {
      VALUE_IDENTIFIER (Identifier.ValueIdentifier name)
    }
  | type_identifier as name {
      TYPE_IDENTIFIER (Identifier.TypeIdentifier name)
    }
  | "=="         { EQUAL }
  | "!="         { NOT_EQUAL }
  | "<="         { LESS_EQUAL }
  | ">="         { GREATER_EQUAL }
  | '<'          { LESS }
  | '>'          { GREATER }
  | float_literal as literal { FLOAT literal }
  | integer_literal as literal { INT literal }
  | '+'          { PLUS }
  | '-'          { MINUS }
  | '*'          { STAR }
  | '/'          { SLASH }
  | '%'          { PERCENT }
  | '('          { LPAREN }
  | ')'          { RPAREN }
  | '{'          { LBRACE }
  | '}'          { RBRACE }
  | ';'          { SEMICOLON }
  | eof          { EOF }
  | _ as character {
      let message : string = Printf.sprintf "Unexpected character: %c" character in
      raise (Error message)
    }
