open Solas

let parse source =
  let lexbuf = Lexing.from_string source in
  Parser.program Lexer.token lexbuf

(** Compare tokens directly and use their text only to display failures. *)
let token : Token.token Alcotest.testable =
  Alcotest.testable
    (fun formatter value -> Format.pp_print_string formatter (Token.to_string value))
    ( = )

(** Read the entire input, including the end-of-file token. *)
let tokenize source =
  let lexbuf = Lexing.from_string source in
  let rec next () =
    match Lexer.token lexbuf with
    | Token.EOF -> [ Token.EOF ]
    | token -> token :: next ()
  in
  next ()

(** Check the token sequence produced for a source snippet. *)
let check_tokens source expected =
  Alcotest.(check (list token)) source expected (tokenize source)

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

(** Checks that the type checker rejects the expression before it runs. *)
let check_static_error source expected_message =
  match Type_checker.check (parse source) with
  | Error diagnostic ->
      Alcotest.(check string) source expected_message diagnostic.message
  | Ok _ -> Alcotest.failf "Expected a static error for %s" source

(** Creates a static error test named after the source expression. *)
let static_error_case source message =
  Alcotest.test_case source `Quick (fun () -> check_static_error source message)
