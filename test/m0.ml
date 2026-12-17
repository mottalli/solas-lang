(** M0: arithmetic, grouping and basic syntax errors. *)
open Solas
open Helpers

(* Lexer tests *)

let test_tokens () =
  Alcotest.(check (list string))
    "tokens"
    [ "INT(10)"; "PLUS"; "INT(20)"; "STAR"; "INT(3)"; "EOF" ]
    (tokenize "10 + 20 * 3")

let test_minus_token () =
  Alcotest.(check (list string))
    "minus token"
    [ "INT(10)"; "MINUS"; "INT(3)"; "EOF" ]
    (tokenize "10 - 3")

let test_whitespace () =
  Alcotest.(check (list string))
    "whitespace"
    [ "INT(10)"; "PLUS"; "INT(20)"; "EOF" ]
    (tokenize "  10  +\n\t20  ")

let test_invalid_character () =
  Alcotest.check_raises "invalid character"
    (Lexer.Error "Unexpected character: @") (fun () ->
      ignore (tokenize "10 @ 20"))

(* Parser tests *)

let test_precedence () =
  let expr = parse "10 + 20 * 3" in
  Alcotest.(check string) "precedence" "(10 + (20 * 3))" (Ast.to_string expr)

let test_parentheses () =
  let expr = parse "(10 + 20) * 3" in
  Alcotest.(check string) "parentheses" "((10 + 20) * 3)" (Ast.to_string expr)

let test_associativity () =
  let expr = parse "1 + 2 + 3" in
  Alcotest.(check string) "associativity" "((1 + 2) + 3)" (Ast.to_string expr)

let test_subtraction_precedence () =
  let expr = parse "10 - 2 * 3" in
  Alcotest.(check string)
    "subtraction precedence" "(10 - (2 * 3))" (Ast.to_string expr)

let test_subtraction_associativity () =
  let expr = parse "9 - 3 - 1" in
  Alcotest.(check string)
    "subtraction associativity" "((9 - 3) - 1)" (Ast.to_string expr)

let test_missing_operand () =
  Alcotest.check_raises "missing operand" Parser.Error (fun () ->
      ignore (parse "10 +"))

let test_missing_parenthesis () =
  Alcotest.check_raises "missing parenthesis" Parser.Error (fun () ->
      ignore (parse "(10 + 20"))

let test_unexpected_token () =
  Alcotest.check_raises "unexpected token" Parser.Error (fun () ->
      ignore (parse "10 20"))

(* Interpreter tests *)

let test_integer () = check_integer "42" 42L

let test_addition () = check_integer "10 + 20" 30L

let test_subtraction () = check_integer "10 - 3" 7L

let test_multiplication () = check_integer "20 * 3" 60L

let test_nested () = check_integer "10 + 20 * 3" 70L

(* Test runner *)

let () =
  Alcotest.run "Solas M0"
    [
      ( "Lexer",
        [
          Alcotest.test_case "Tokens" `Quick test_tokens;
          Alcotest.test_case "Minus token" `Quick test_minus_token;
          Alcotest.test_case "Whitespace" `Quick test_whitespace;
          Alcotest.test_case "Invalid character" `Quick test_invalid_character;
        ] );
      ( "Parser",
        [
          Alcotest.test_case "Precedence" `Quick test_precedence;
          Alcotest.test_case "Parentheses" `Quick test_parentheses;
          Alcotest.test_case "Associativity" `Quick test_associativity;
          Alcotest.test_case "Subtraction precedence" `Quick
            test_subtraction_precedence;
          Alcotest.test_case "Subtraction associativity" `Quick
            test_subtraction_associativity;
          Alcotest.test_case "Missing operand" `Quick test_missing_operand;
          Alcotest.test_case "Missing parenthesis" `Quick
            test_missing_parenthesis;
          Alcotest.test_case "Unexpected token" `Quick test_unexpected_token;
        ] );
      ( "Interpreter",
        [
          Alcotest.test_case "Integer" `Quick test_integer;
          Alcotest.test_case "Addition" `Quick test_addition;
          Alcotest.test_case "Subtraction" `Quick test_subtraction;
          Alcotest.test_case "Multiplication" `Quick test_multiplication;
          Alcotest.test_case "Nested expression" `Quick test_nested;
        ] );
    ]
