(** M2: bindings, scopes and local type inference. *)
open Solas
open Helpers

(** Checks that an expression has type Unit and evaluates to Unit. *)
let unit_case ?name source =
  Alcotest.test_case (Option.value name ~default:source) `Quick (fun () ->
      match Type_checker.check (parse source) with
      | Error diagnostic -> Alcotest.fail diagnostic.message
      | Ok expression -> (
          Alcotest.(check string) "static type" "Unit"
            (Types.to_string expression.solas_type);
          match Interpreter.eval expression with
          | Ok Value.Unit -> ()
          | Ok value ->
              Alcotest.failf "Expected Unit, got %s"
                (Types.to_string (Value.type_of value))
          | Error diagnostic -> Alcotest.fail diagnostic.message))

let unit_tests =
  [
    unit_case "()";
    unit_case "(())";
    unit_case "((()))";
    unit_case "( )";
    unit_case "(\n)";
    static_error_case "() + 1" "Operator '+' is not defined for (Unit, Int)";
    static_error_case "-()" "Operator '-' is not defined for (Unit)";
    static_error_case "not ()" "Operator 'not' is not defined for (Unit)";
    static_error_case "() < 42" "Operator '<' is not defined for (Unit, Int)";
    static_error_case "true and ()" "Expected Bool, found Unit";
  ]

(** Empty statements are visible to the parser but need no runtime work. *)
let test_empty_statements () =
  let expression = parse ";1;;42" in
  Alcotest.(check string) "source statements" "{ ; 1; ; 42 }"
    (Ast.to_string expression);
  match Type_checker.check expression with
  | Error diagnostic -> Alcotest.fail diagnostic.message
  | Ok { kind = Block { statements = [ Expression _ ]; _ }; solas_type = Int; _ } ->
      ()
  | Ok _ -> Alcotest.fail "Expected one checked statement and an Int result"

(** A discarded expression still runs, and its panic stops the sequence. *)
let test_statement_panic () =
  let source = ";;1 / 0;; 1 % 0; 42" in
  match Result.bind (Type_checker.check (parse source)) Interpreter.eval with
  | Error diagnostic ->
      Alcotest.(check string) "first panic" "Integer division by zero"
        diagnostic.message;
      Alcotest.(check int) "division position" 4
        diagnostic.span.start_position.pos_cnum
  | Ok _ -> Alcotest.fail "Expected division by zero"

let sequence_tests =
  [
    unit_case ~name:"Empty input" "";
    unit_case ~name:"Whitespace only" " \n\t";
    unit_case ";";
    unit_case ";;";
    unit_case "42;;";
    unit_case "1 + 2; 40 + 2;";
    Alcotest.test_case "Leading semicolon" `Quick (fun () ->
        check_integer ";42" 42L);
    Alcotest.test_case "Repeated separators" `Quick (fun () ->
        check_integer "1;;2;;;42" 42L);
    Alcotest.test_case "Final expression" `Quick (fun () ->
        check_integer "1 + 2; 40 + 2" 42L);
    Alcotest.test_case "Empty statements" `Quick test_empty_statements;
    Alcotest.test_case "Statement panic" `Quick test_statement_panic;
    static_error_case "1 / 0; true + 1"
      "Operator '+' is not defined for (Bool, Int)";
    static_error_case ";true + 1;;42"
      "Operator '+' is not defined for (Bool, Int)";
    Alcotest.test_case "Missing separator" `Quick (fun () ->
        Alcotest.check_raises "newline" Parser.Error (fun () ->
            ignore (parse "1\n42")));
  ]

(** Whitespace cannot turn subtraction into a separate negative expression. *)
let test_block_subtraction () =
  List.iter
    (fun source -> check_integer source 8L)
    [ "{ 10 } - 2"; "{ 10 } -2"; "{ 10 }- 2"; "{ 10 }-2"; "{ 10 }\n-2" ];
  check_integer "{ 10 }; -2" (-2L)

(** Only a standalone block can omit its statement terminator. *)
let test_block_separator () =
  check_integer "{ { 10; } 42 }" 42L;
  check_integer "1; {} { 2 } { 40 } + 2" 42L;
  List.iter
    (fun source ->
      Alcotest.check_raises source Parser.Error (fun () -> ignore (parse source)))
    [ "1 42"; "({ 10 }) 42"; "1 + { 10 } 42" ]

(** Check both ends of a span using one-based lines and columns.
    The end position is immediately after the last character. *)
let check_location label expected (span : Source.source_span) =
  let position (p : Lexing.position) =
    (p.pos_lnum, p.pos_cnum - p.pos_bol + 1)
  in
  Alcotest.(check (pair (pair int int) (pair int int)))
    label expected (position span.start_position, position span.end_position)

(** Braces belong to the block, but separators do not belong to its children. *)
let test_nested_block_spans () =
  let expression = parse "  {\n  10;\n  { 40 + 2 }\n}  " in
  check_location "outer block" ((1, 3), (4, 2)) expression.span;
  match expression.kind with
  | Block { statements = [ Expression first ]; result = Some inner } -> (
      check_location "discarded expression" ((2, 3), (2, 5)) first.span;
      check_location "inner block" ((3, 3), (3, 13)) inner.span;
      match inner.kind with
      | Block { statements = []; result = Some sum } ->
          check_location "inner result" ((3, 5), (3, 11)) sum.span
      | _ -> Alcotest.fail "Expected an inner block with a final expression")
  | _ -> Alcotest.fail "Expected a statement followed by a nested block"

(** A later type error must be found before an earlier statement can panic. *)
let test_nested_static_error () =
  let source = "{ 1 / 0;\n  { true + 1; 42 }\n}" in
  match Type_checker.check (parse source) with
  | Ok _ -> Alcotest.fail "Expected a type error inside the nested block"
  | Error diagnostic ->
      Alcotest.(check string) "invalid addition"
        "Operator '+' is not defined for (Bool, Int)" diagnostic.message;
      check_location "inner operator" ((2, 10), (2, 11)) diagnostic.span

(** A type mismatch on a block operand should highlight the entire block. *)
let test_block_operand_error () =
  match Type_checker.check (parse "true and {\n  42;\n}") with
  | Ok _ -> Alcotest.fail "Expected a Unit operand to be rejected"
  | Error diagnostic ->
      Alcotest.(check string) "block type" "Expected Bool, found Unit"
        diagnostic.message;
      check_location "block operand" ((1, 10), (3, 2)) diagnostic.span

(** A block without a semicolon still runs before the next expression. *)
let test_nested_panic () =
  let source = "{\n  { 1;\n    10 / 0 }\n  1 % 0\n}" in
  match Type_checker.check (parse source) with
  | Error diagnostic -> Alcotest.fail diagnostic.message
  | Ok expression -> (
      match Interpreter.eval expression with
      | Ok _ -> Alcotest.fail "Expected the inner block to panic"
      | Error diagnostic ->
          Alcotest.(check string) "first panic" "Integer division by zero"
            diagnostic.message;
          check_location "division operator" ((3, 8), (3, 9)) diagnostic.span)

(** Check the token that causes a syntax error, including end of input. *)
let block_syntax_error source expected =
  Alcotest.test_case source `Quick (fun () ->
      let lexbuf = Lexing.from_string source in
      Alcotest.check_raises source Parser.Error (fun () ->
          ignore (Parser.program Lexer.token lexbuf));
      check_location "unexpected token" expected
        (Source.make_span (Lexing.lexeme_start_p lexbuf) (Lexing.lexeme_end_p lexbuf)))

let block_tests =
  [
    unit_case "{}";
    unit_case "{ 42; }";
    unit_case "{ { 42 }; }";
    unit_case "{ ;; { 42; } }";
    Alcotest.test_case "Blocks as arithmetic operands" `Quick (fun () ->
        check_integer "2 * { 10; 20 } + { 2 }" 42L);
    Alcotest.test_case "Short-circuit skips a whole block" `Quick (fun () ->
        let source = "{ true } or { 1 / 0; false }" in
        match Result.bind (Type_checker.check (parse source)) Interpreter.eval with
        | Ok (Value.Bool true) -> ()
        | Ok _ -> Alcotest.fail "Expected true"
        | Error diagnostic -> Alcotest.fail diagnostic.message);
    static_error_case "false and { 1 + true; true }"
      "Operator '+' is not defined for (Int, Bool)";
    Alcotest.test_case "Nested result" `Quick (fun () ->
        check_integer "{ 10; { 20; 40 + 2 } }" 42L);
    Alcotest.test_case "Subtraction after a block" `Quick test_block_subtraction;
    Alcotest.test_case "Optional block terminator" `Quick test_block_separator;
    Alcotest.test_case "Nested source spans" `Quick test_nested_block_spans;
    Alcotest.test_case "Nested static error" `Quick test_nested_static_error;
    Alcotest.test_case "Invalid block operand" `Quick test_block_operand_error;
    Alcotest.test_case "Nested panic location" `Quick test_nested_panic;
    block_syntax_error "{ { 42 }" ((1, 9), (1, 9));
    block_syntax_error "{ 42 }}" ((1, 7), (1, 8));
    block_syntax_error "{ 1 42 }" ((1, 5), (1, 7));
    block_syntax_error "{ 1 + }" ((1, 7), (1, 8));
  ]

let () =
  Alcotest.run "Solas M2"
    [ ("Unit", unit_tests); ("Sequences", sequence_tests); ("Blocks", block_tests) ]
