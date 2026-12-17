open Solas
open Ast

(* Helpers *)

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

(** Checks that the type checker rejects the expression before it runs. *)
let check_static_error source expected_message =
  match Type_checker.check (parse source) with
  | Error diagnostic ->
      Alcotest.(check string) source expected_message diagnostic.message
  | Ok _ -> Alcotest.failf "Expected a static error for %s" source

(** Checks that the expression passes type checking but panics when it runs. *)
let check_runtime_panic source expected_message =
  match Type_checker.check (parse source) with
  | Error diagnostic ->
      Alcotest.failf "Unexpected static error for %s: %s" source diagnostic.message
  | Ok expression -> (
      match Interpreter.eval expression with
      | Error diagnostic ->
          Alcotest.(check string) source expected_message diagnostic.message
      | Ok _ -> Alcotest.failf "Expected a runtime panic for %s" source)

let check_span description expected (span : Source.source_span) =
  let actual = (span.start_position.pos_cnum, span.end_position.pos_cnum) in
  Alcotest.(check (pair int int)) description expected actual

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

(** Check the tree because both ways of grouping this expression give -30. *)
let test_negation_precedence () =
  Alcotest.(check string) "negation before multiplication" "((-10) * 3)"
    (Ast.to_string (parse "-10 * 3"))

let test_missing_operand () =
  Alcotest.check_raises "missing operand" Parser.Error (fun () ->
      ignore (parse "10 +"))

let test_missing_parenthesis () =
  Alcotest.check_raises "missing parenthesis" Parser.Error (fun () ->
      ignore (parse "(10 + 20"))

let test_unexpected_token () =
  Alcotest.check_raises "unexpected token" Parser.Error (fun () ->
      ignore (parse "10 20"))

(* Source span tests *)

let test_expression_span () =
  let expression = parse "10 + 20 * 3" in
  check_span "entire expression" (0, 11) expression.span;
  match expression.kind with
  | Binary binary -> (
      check_span "left operand" (0, 2) binary.left.span;
      check_span "addition operator" (3, 4) binary.operator_span;
      check_span "right operand" (5, 11) binary.right.span;
      match binary.right.kind with
      | Binary product ->
          check_span "multiplication operator" (8, 9) product.operator_span
      | _ -> Alcotest.fail "Expected a multiplication on the right")
  | _ -> Alcotest.fail "Expected a binary expression"

(** The minus sign has its own span so a panic can point to it. *)
let test_negation_span () =
  let expression = parse "-42" in
  check_span "entire expression" (0, 3) expression.span;
  match expression.kind with
  | Unary unary -> check_span "negation operator" (0, 1) unary.operator_span
  | _ -> Alcotest.fail "Expected a unary expression"

let test_parentheses_span () =
  let expression = parse "(10 + 20)" in
  check_span "parenthesized expression" (0, 9) expression.span

let test_multiline_span () =
  let expression = parse "10 +\n  20" in
  match expression.kind with
  | Binary binary ->
      let position = binary.right.span.start_position in
      Alcotest.(check int) "line" 2 position.pos_lnum;
      Alcotest.(check int) "column" 3 (position.pos_cnum - position.pos_bol + 1)
  | _ -> Alcotest.fail "Expected a binary expression"

(* Interpreter tests *)

let test_integer () = check_integer "42" 42L

let test_addition () = check_integer "10 + 20" 30L

let test_subtraction () = check_integer "10 - 3" 7L

let test_multiplication () = check_integer "20 * 3" 60L

let test_nested () = check_integer "10 + 20 * 3" 70L

(* Unary negation tests *)

let test_negative_literal () = check_integer "-42" (-42L)

let test_double_negation () = check_integer "--42" 42L

let test_negated_sum () = check_integer "-(10 + 20)" (-30L)

let test_negative_factor () = check_integer "10 * -3" (-30L)

let test_subtract_negative () = check_integer "10 - -3" 13L

(* Division and remainder tests *)

(** Use each expression as its test name so failures identify the exact inputs. *)
let integer_case source expected =
  Alcotest.test_case source `Quick (fun () -> check_integer source expected)

(** Check that the expression passes type checking and panics at runtime. *)
let panic_case source message =
  Alcotest.test_case source `Quick (fun () -> check_runtime_panic source message)

let division_and_remainder_tests =
  [
    integer_case "7 / 3" 2L;
    integer_case "-7 / 3" (-2L);
    integer_case "7 / -3" (-2L);
    integer_case "-7 / -3" 2L;
    integer_case "7 % 3" 1L;
    integer_case "-7 % 3" (-1L);
    integer_case "7 % -3" 1L;
    integer_case "-7 % -3" (-1L);
    integer_case "20 / 5 * 2" 8L;
    integer_case "20 % 6 * 2" 4L;
    integer_case "10 + 20 / 5" 14L;
    panic_case "1 / 0" "Integer division by zero";
    panic_case "1 % 0" "Integer remainder by zero";
    panic_case "-9223372036854775808 / -1" "Integer overflow";
    integer_case "-9223372036854775808 % -1" 0L;
  ]

(* Integer boundary tests *)

let test_max_integer () = check_integer "9223372036854775807" Int64.max_int

let test_min_integer () =
  check_integer "0 - 9223372036854775807 - 1" Int64.min_int

(** The minimum integer fits only when the sign is included before conversion. *)
let test_min_integer_literal () =
  check_integer "-9223372036854775808" Int64.min_int

let test_negative_literal_overflow () =
  check_static_error "-9223372036854775809"
    "Invalid integer, or integer literal out of range"

(** The inner literal is valid, but negating its value overflows at runtime. *)
let test_negation_overflow () =
  check_runtime_panic "-(-9223372036854775808)" "Integer overflow"

let test_integer_literal_overflow () =
  check_static_error "9223372036854775808"
    "Invalid integer, or integer literal out of range"

let test_addition_overflow () =
  check_runtime_panic "9223372036854775807 + 1" "Integer overflow"

let test_subtraction_overflow () =
  check_runtime_panic "0 - 9223372036854775807 - 2" "Integer overflow"

let test_multiplication_overflow () =
  check_runtime_panic "9223372036854775807 * 2" "Integer overflow"

(* Floating-point tests *)

(** Check the result of a Float expression. NaN needs its own check because
    it never compares equal, even to itself. *)
let float_case source expected =
  Alcotest.test_case source `Quick (fun () ->
      match Result.bind (Type_checker.check (parse source)) Interpreter.eval with
      | Ok (Value.Float actual) ->
          if Float.is_nan expected then
            Alcotest.(check bool) "is NaN" true (Float.is_nan actual)
          else if expected <> actual then
            Alcotest.failf "Expected %.17g, got %.17g" expected actual
      | Ok value ->
          Alcotest.failf "Expected Float, got %s"
            (Types.to_string (Value.type_of value))
      | Error diagnostic -> Alcotest.fail diagnostic.message)

(** Verify that an invalid expression is rejected before evaluation. *)
let static_error_case source message =
  Alcotest.test_case source `Quick (fun () -> check_static_error source message)

(** A decimal point needs at least one digit on each side. *)
let invalid_decimal_case source =
  Alcotest.test_case source `Quick (fun () ->
      Alcotest.check_raises source (Lexer.Error "Unexpected character: .")
        (fun () -> ignore (tokenize source)))

let float_tests =
  [
    float_case "3.14" 3.14;
    float_case "-3.14" (-3.14);
    float_case "1e3" 1000.0;
    float_case "1.5e-3" 0.0015;
    float_case "2.5E+10" 25000000000.0;
    float_case "1.5 + 2.5" 4.0;
    float_case "5.0 - 2.5" 2.5;
    float_case "1.5 * 2.0" 3.0;
    float_case "5.0 / 2.0" 2.5;
    float_case "1.0 / 0.0" Float.infinity;
    float_case "-1.0 / 0.0" Float.neg_infinity;
    float_case "1.0 / -0.0" Float.neg_infinity;
    float_case "0.0 / 0.0" Float.nan;
    float_case "1e308 * 1e308" Float.infinity;
    static_error_case "1e9999"
      "Invalid float, or floating-point literal out of range";
    static_error_case "1 + 2.5" "No matching native function 'add(Int, Float)'";
    static_error_case "1.0 + 2" "No matching native function 'add(Float, Int)'";
    static_error_case "7.0 % 3.0"
      "No matching native function 'remainder(Float, Float)'";
    invalid_decimal_case ".5";
    invalid_decimal_case "5.";
  ]

(* Test runner *)

let () =
  Alcotest.run "Solas"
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
          Alcotest.test_case "Negation precedence" `Quick test_negation_precedence;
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
      ( "Source spans",
        [
          Alcotest.test_case "Expression" `Quick test_expression_span;
          Alcotest.test_case "Negation" `Quick test_negation_span;
          Alcotest.test_case "Parentheses" `Quick test_parentheses_span;
          Alcotest.test_case "Multiline" `Quick test_multiline_span;
        ] );
      ( "Interpreter",
        [
          Alcotest.test_case "Integer" `Quick test_integer;
          Alcotest.test_case "Addition" `Quick test_addition;
          Alcotest.test_case "Subtraction" `Quick test_subtraction;
          Alcotest.test_case "Multiplication" `Quick test_multiplication;
          Alcotest.test_case "Nested expression" `Quick test_nested;
        ] );
      ( "Unary negation",
        [
          Alcotest.test_case "Negative literal" `Quick test_negative_literal;
          Alcotest.test_case "Double negation" `Quick test_double_negation;
          Alcotest.test_case "Negated sum" `Quick test_negated_sum;
          Alcotest.test_case "Negative factor" `Quick test_negative_factor;
          Alcotest.test_case "Subtract negative" `Quick test_subtract_negative;
        ] );
      ("Division and remainder", division_and_remainder_tests);
      ("Floating point", float_tests);
      ( "Integer boundaries",
        [
          Alcotest.test_case "Maximum integer" `Quick test_max_integer;
          Alcotest.test_case "Minimum integer" `Quick test_min_integer;
          Alcotest.test_case "Minimum integer literal" `Quick
            test_min_integer_literal;
          Alcotest.test_case "Negative literal overflow" `Quick
            test_negative_literal_overflow;
          Alcotest.test_case "Negation overflow" `Quick test_negation_overflow;
          Alcotest.test_case "Literal overflow" `Quick
            test_integer_literal_overflow;
          Alcotest.test_case "Addition overflow" `Quick test_addition_overflow;
          Alcotest.test_case "Subtraction overflow" `Quick
            test_subtraction_overflow;
          Alcotest.test_case "Multiplication overflow" `Quick
            test_multiplication_overflow;
        ] );
    ]
