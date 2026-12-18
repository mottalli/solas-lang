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

(** Read past valid prefixes such as [caf] in [café] to catch invalid characters. *)
let invalid_identifier_case source =
  Alcotest.test_case source `Quick (fun () ->
      match tokenize source with
      | exception Lexer.Error _ -> ()
      | _ -> Alcotest.failf "Expected a lexer error for %s" source)

let identifier_tests =
  [
    Alcotest.test_case "Value identifiers" `Quick (fun () ->
        check_tokens "x x2 subtotal userId user_id x42"
          [
            VALUE_IDENTIFIER (ValueIdentifier "x");
            VALUE_IDENTIFIER (ValueIdentifier "x2");
            VALUE_IDENTIFIER (ValueIdentifier "subtotal");
            VALUE_IDENTIFIER (ValueIdentifier "userId");
            VALUE_IDENTIFIER (ValueIdentifier "user_id");
            VALUE_IDENTIFIER (ValueIdentifier "x42");
            EOF;
          ]);
    Alcotest.test_case "Type identifiers" `Quick (fun () ->
        check_tokens "T Int UserId HTTP2 Type_Name"
          [
            TYPE_IDENTIFIER (TypeIdentifier "T");
            TYPE_IDENTIFIER (TypeIdentifier "Int");
            TYPE_IDENTIFIER (TypeIdentifier "UserId");
            TYPE_IDENTIFIER (TypeIdentifier "HTTP2");
            TYPE_IDENTIFIER (TypeIdentifier "Type_Name");
            EOF;
          ]);
    Alcotest.test_case "Keywords" `Quick (fun () ->
        check_tokens "let var true false and or not"
          [ LET; VAR; BOOL true; BOOL false; AND; OR; NOT; EOF ]);
    Alcotest.test_case "Keyword prefixes" `Quick (fun () ->
        check_tokens "letter variable variant true_value false2 android orbit nothing"
          [
            VALUE_IDENTIFIER (ValueIdentifier "letter");
            VALUE_IDENTIFIER (ValueIdentifier "variable");
            VALUE_IDENTIFIER (ValueIdentifier "variant");
            VALUE_IDENTIFIER (ValueIdentifier "true_value");
            VALUE_IDENTIFIER (ValueIdentifier "false2");
            VALUE_IDENTIFIER (ValueIdentifier "android");
            VALUE_IDENTIFIER (ValueIdentifier "orbit");
            VALUE_IDENTIFIER (ValueIdentifier "nothing");
            EOF;
          ]);
    Alcotest.test_case "Case sensitivity" `Quick (fun () ->
        check_tokens "int Int INT"
          [
            VALUE_IDENTIFIER (ValueIdentifier "int");
            TYPE_IDENTIFIER (TypeIdentifier "Int");
            TYPE_IDENTIFIER (TypeIdentifier "INT");
            EOF;
          ]);
    invalid_identifier_case "_";
    invalid_identifier_case "_count";
    invalid_identifier_case "_User";
    invalid_identifier_case "café";
    invalid_identifier_case "ação";
    invalid_identifier_case "π";
  ]

(** Supply a declaration directly until the parser supports local bindings. *)
let one : Binding.binding =
  {
    id = BindingId 7;
    identifier = { value = ValueIdentifier "one"; span = (parse "one").span };
    solas_type = Int;
    mutability = Immutable;
  }

(** Check an expression with only [one] in scope. *)
let check_with_one source =
  let environment = Lexical_environment.add one Lexical_environment.empty in
  match Type_checker.check_expression environment (parse source) with
  | Ok expression -> expression
  | Error diagnostic -> Alcotest.fail diagnostic.message

(** Parentheses widen the expression span without changing the name's span. *)
let test_reference_spans () =
  let expression = parse "((one))" in
  check_location "expression" ((1, 1), (1, 8)) expression.span;
  match expression.kind with
  | Reference identifier ->
      check_location "identifier" ((1, 3), (1, 6)) identifier.span
  | _ -> Alcotest.fail "Expected a reference"

(** A fresh check starts empty, even after checking the same name in scope. *)
let test_unknown_reference () =
  let source = "1 +\n  ((one))" in
  ignore (check_with_one source);
  match Type_checker.check (parse source) with
  | Ok _ -> Alcotest.fail "Expected an unknown identifier"
  | Error diagnostic ->
      Alcotest.(check string) "unknown name" "Unknown identifier 'one'"
        diagnostic.message;
      check_location "name only" ((2, 5), (2, 8)) diagnostic.span

(** Both uses resolve to the same declaration but retain their own locations. *)
let test_repeated_reference () =
  let expression = check_with_one "one + ((one))" in
  match expression.kind with
  | Primitive { operands = [ left; right ]; _ } ->
      check_location "left use" ((1, 1), (1, 4)) left.span;
      check_location "right use" ((1, 7), (1, 14)) right.span;
      List.iter
        (fun (operand : Typed_ast.expression) ->
          match operand.kind with
          | Reference binding ->
              Alcotest.(check bool) "resolved declaration" true (binding = one)
          | _ -> Alcotest.fail "Expected a resolved reference")
        [ left; right ]
  | _ -> Alcotest.fail "Expected an addition with two operands"

(** References must remain visible through blocks, operands and conditionals. *)
let test_reference_evaluation () =
  let expression = check_with_one "{ one; { -one == -1 and one + one == 2 } }" in
  let environment = Runtime_environment.add one (Value.Int 1L) Runtime_environment.empty in
  match Interpreter.eval_expression environment expression with
  | Ok (Value.Bool true) -> ()
  | Ok _ -> Alcotest.fail "Expected true"
  | Error diagnostic -> Alcotest.fail diagnostic.message

(** A resolved reference cannot run without storage for its declaration. *)
let test_missing_runtime_binding () =
  let expression = check_with_one "one" in
  Alcotest.check_raises "missing cell"
    (Failure "Internal error: missing runtime binding 'one' (ID: 7)")
    (fun () -> ignore (Interpreter.eval expression))

(** A second declaration with the same spelling must not replace the cell
    used by a reference that was resolved before shadowing. *)
let test_runtime_binding_identity () =
  let shadow = { one with id = BindingId 8 } in
  let environment =
    Runtime_environment.empty
    |> Runtime_environment.add one (Value.Int 1L)
    |> Runtime_environment.add shadow (Value.Int 42L)
  in
  match Interpreter.eval_expression environment (check_with_one "one") with
  | Ok (Value.Int value) -> Alcotest.(check int64) "original binding" 1L value
  | Ok _ -> Alcotest.fail "Expected an integer"
  | Error diagnostic -> Alcotest.fail diagnostic.message

let reference_tests =
  [
    Alcotest.test_case "Parenthesized name" `Quick test_reference_spans;
    Alcotest.test_case "Fresh scope and error span" `Quick test_unknown_reference;
    static_error_case "1 + missing" "Unknown identifier 'missing'";
    static_error_case "false and missing" "Unknown identifier 'missing'";
    Alcotest.test_case "Repeated uses" `Quick test_repeated_reference;
    Alcotest.test_case "Nested evaluation" `Quick test_reference_evaluation;
    Alcotest.test_case "Missing runtime cell" `Quick test_missing_runtime_binding;
    Alcotest.test_case "Lookup by ID" `Quick test_runtime_binding_identity;
  ]

let () =
  Alcotest.run "Solas M2"
    [
      ("Unit", unit_tests);
      ("Sequences", sequence_tests);
      ("Blocks", block_tests);
      ("Identifiers", identifier_tests);
      ("References", reference_tests);
    ]
