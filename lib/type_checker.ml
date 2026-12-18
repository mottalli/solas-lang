let ( let* ) = Result.bind

let check_integer_literal (digits : string) (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  match Int64.of_string_opt digits with
  | Some number ->
      Ok
        {
          Typed_ast.kind = Literal (Value.Int number);
          solas_type = Types.Int;
          span;
        }
  | None ->
      Diagnostic.error span "Invalid integer, or integer literal out of range"

(** Converts a floating-point literal into a finite double-precision value.

    Rejects literals such as [1e9999] that would produce infinity. Runtime
    arithmetic may still produce infinity or NaN. *)
let check_float_literal (literal : string) (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  match float_of_string_opt literal with
  | Some number when Float.is_finite number ->
      Ok
        {
          Typed_ast.kind = Literal (Value.Float number);
          solas_type = Types.Float;
          span;
        }
  | _ ->
      Diagnostic.error span
        "Invalid float, or floating-point literal out of range"

(** Selects a primitive operation by the types of its checked operands. If none
    matches, reports the operator and operand types at [operation_span].
    [expression_span] covers the entire expression. *)
let check_primitive_operation (operator_text : string)
    (operations : Primitive_operations.primitive_operation list)
    (operands : Typed_ast.expression list)
    ~(operation_span : Source.source_span)
    ~(expression_span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  let operand_types : Types.solas_type list =
    List.map
      (fun (operand : Typed_ast.expression) -> operand.solas_type)
      operands
  in
  match Primitive_operations.resolve operations operand_types with
  | Some operation ->
      Ok
        {
          Typed_ast.kind = Primitive { operation; operands; operation_span };
          solas_type = operation.signature.result_type;
          span = expression_span;
        }
  | None ->
      let type_names : string list = List.map Types.to_string operand_types in
      Diagnostic.error operation_span
        (Printf.sprintf "Operator '%s' is not defined for (%s)" operator_text
           (String.concat ", " type_names))

(** Verifies that a checked expression has the expected type. Reports a mismatch
    at the expression's source location. *)
let require_type (expected_type : Types.solas_type)
    (expression : Typed_ast.expression) : (unit, Diagnostic.diagnostic) result =
  if expression.solas_type = expected_type then Ok ()
  else
    Diagnostic.error expression.span
      (Printf.sprintf "Expected %s, found %s"
         (Types.to_string expected_type)
         (Types.to_string expression.solas_type))

(** Builds the typed literal for an explicit or implicit Unit value. *)
let unit_literal (span : Source.source_span) : Typed_ast.expression =
  { kind = Literal Value.Unit; solas_type = Types.Unit; span }

(** Resolves a value identifier in the current lexical environment. Reports an
    unknown name at the identifier itself, excluding any surrounding
    parentheses. *)
let check_reference (environment : Lexical_environment.environment)
    (identifier : Ast.value_identifier) (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  match Lexical_environment.lookup identifier.value environment with
  | Some binding ->
      Ok
        {
          Typed_ast.kind = Reference binding;
          solas_type = binding.solas_type;
          span;
        }
  | None ->
      let (Identifier.ValueIdentifier name) = identifier.value in
      Diagnostic.error identifier.span
        (Printf.sprintf "Unknown identifier '%s'" name)

(** Checks an expression and returns its typed representation. Each kind of
    expression is handled by its own checking function. *)
let rec check_expression (environment : Lexical_environment.environment)
    (expression : Ast.expression) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  match expression.kind with
  | Ast.Int digits -> check_integer_literal digits expression.span
  | Ast.Float literal -> check_float_literal literal expression.span
  | Ast.Bool value ->
      Ok
        {
          Typed_ast.kind = Literal (Value.Bool value);
          solas_type = Types.Bool;
          span = expression.span;
        }
  | Ast.Unit -> Ok (unit_literal expression.span)
  | Ast.Reference identifier ->
      check_reference environment identifier expression.span
  | Ast.Block { statements; result } ->
      check_block environment statements result expression.span
  | Ast.Unary { operator; operator_span; operand } ->
      check_unary environment operator operator_span operand expression.span
  | Ast.Binary { operator; operator_span; left; right } ->
      check_binary environment operator operator_span left right expression.span

(** Checks statements in order, omits empty statements and supplies Unit at the
    end of a block without a final expression. *)
and check_block (environment : Lexical_environment.environment)
    (statements : Ast.statement list)
    (result : Ast.expression option) (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  let rec check_statements (checked : Typed_ast.statement list)
      (remaining : Ast.statement list) :
      (Typed_ast.statement list, Diagnostic.diagnostic) result =
    match remaining with
    | [] -> Ok (List.rev checked)
    | Ast.Empty :: rest -> check_statements checked rest
    | Ast.Expression expression :: rest ->
        let* (value : Typed_ast.expression) =
          check_expression environment expression
        in
        check_statements (Typed_ast.Expression value :: checked) rest
  in
  let* (statements : Typed_ast.statement list) =
    check_statements [] statements
  in
  let* (result : Typed_ast.expression) =
    match result with
    | Some expression -> check_expression environment expression
    | None ->
        Ok (unit_literal (Source.make_span span.end_position span.end_position))
  in
  Ok
    {
      Typed_ast.kind = Block { statements; result };
      solas_type = result.solas_type;
      span;
    }

(** Checks a unary expression.

    Convert negative numeric literals with their sign. This lets us represent
    the smallest signed 64-bit integer and preserves negative floating-point
    zero. *)
and check_unary (environment : Lexical_environment.environment)
    (operator : Ast.unary_operator)
    (operator_span : Source.source_span) (operand : Ast.expression)
    (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  match (operator, operand.kind) with
  | Ast.Negate, Ast.Int digits -> check_integer_literal ("-" ^ digits) span
  | Ast.Negate, Ast.Float literal -> check_float_literal ("-" ^ literal) span
  | _ ->
      let* (checked_operand : Typed_ast.expression) =
        check_expression environment operand
      in
      check_primitive_operation
        (Ast.unary_operator_to_string operator)
        (Primitive_operations.unary_operations operator)
        [ checked_operand ] ~operation_span:operator_span ~expression_span:span

(** Checks both operands before selecting a primitive operation or building a
    conditional expression. *)
and check_binary (environment : Lexical_environment.environment)
    (operator : Ast.binary_operator)
    (operator_span : Source.source_span) (left : Ast.expression)
    (right : Ast.expression) (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  let* (checked_left : Typed_ast.expression) =
    check_expression environment left
  in
  let* (checked_right : Typed_ast.expression) =
    check_expression environment right
  in
  match operator with
  | Ast.Add | Ast.Subtract | Ast.Multiply | Ast.Divide | Ast.Remainder
  | Ast.Equal | Ast.Less | Ast.LessEqual | Ast.Greater | Ast.GreaterEqual ->
      check_primitive_operation
        (Ast.binary_operator_to_string operator)
        (Primitive_operations.binary_operations operator)
        [ checked_left; checked_right ]
        ~operation_span:operator_span ~expression_span:span
  | Ast.NotEqual ->
      let* (equality_result : Typed_ast.expression) =
        check_primitive_operation
          (Ast.binary_operator_to_string operator)
          (Primitive_operations.binary_operations Ast.Equal)
          [ checked_left; checked_right ]
          ~operation_span:operator_span ~expression_span:span
      in
      check_primitive_operation "not"
        (Primitive_operations.unary_operations Ast.Not)
        [ equality_result ] ~operation_span:operator_span ~expression_span:span
  | Ast.And | Ast.Or ->
      let* () = require_type Types.Bool checked_left in
      let* () = require_type Types.Bool checked_right in
      (* [and] and [or] are syntactic sugar for [if] expressions:
         [a and b] means [if a then b else false].
         [a or b] means [if a then true else b]. *)
      let is_or : bool = operator = Ast.Or in
      let literal : Typed_ast.expression =
        {
          kind = Literal (Value.Bool is_or);
          solas_type = Types.Bool;
          span = operator_span;
        }
      in
      let then_branch : Typed_ast.expression =
        if is_or then literal else checked_right
      in
      let else_branch : Typed_ast.expression =
        if is_or then checked_right else literal
      in
      Ok
        {
          Typed_ast.kind =
            Conditional { condition = checked_left; then_branch; else_branch };
          solas_type = Types.Bool;
          span;
        }

(** Starts type checking with an empty lexical environment. *)
let check (expression : Ast.expression) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  check_expression Lexical_environment.empty expression
