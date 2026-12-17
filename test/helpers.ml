open Solas

let parse source =
  let lexbuf = Lexing.from_string source in
  Parser.program Lexer.token lexbuf

let tokenize source =
  let lexbuf = Lexing.from_string source in
  let rec next () =
    match Lexer.token lexbuf with
    | Token.EOF -> [ "EOF" ]
    | token -> Token.to_string token :: next ()
  in
  next ()

(** Parses, type-checks and evaluates a Solas expression.
    Verifies that the result is the expected integer. *)
let check_integer source expected =
  let expression = parse source in
  match Result.bind (Type_checker.check expression) Interpreter.eval with
  | Ok (Value.Int number) -> Alcotest.(check int64) source expected number
  | Ok value ->
      Alcotest.failf "Expected Int, got %s"
        (Types.to_string (Value.type_of value))
  | Error diagnostic -> Alcotest.fail diagnostic.message
