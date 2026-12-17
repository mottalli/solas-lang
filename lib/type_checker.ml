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

(** Checks whether a native function can be called with the supplied arguments,
    which must have already been type-checked.

    For example, given the expression [10 + 20], we look for a native function
    named "add" that accepts two integers.

    Returns a typed call expression if a matching function is found, or a
    diagnostic otherwise.

    [call_span] identifies the operator or function name, while [span] covers
    the entire expression. *)
let check_native_call (name : string) (arguments : Typed_ast.expression list)
    (call_span : Source.source_span) (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  let argument_types : Types.solas_type list =
    List.map
      (fun (argument : Typed_ast.expression) -> argument.solas_type)
      arguments
  in
  match Builtins.resolve_native_function name argument_types with
  | Some function_definition ->
      Ok
        {
          Typed_ast.kind = Call { function_definition; arguments; call_span };
          solas_type = function_definition.signature.return_type;
          span;
        }
  | None ->
      let type_names : string list = List.map Types.to_string argument_types in
      Diagnostic.error call_span
        (Printf.sprintf "No matching native function '%s(%s)'" name
           (String.concat ", " type_names))

(** Checks an expression and returns its typed representation. Each kind of
    expression is handled by its own checking function. *)
let rec check (expression : Ast.expression) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  match expression.kind with
  | Ast.Int digits -> check_integer_literal digits expression.span
  | Ast.Float literal -> check_float_literal literal expression.span
  | Ast.Unary { operator; operator_span; operand } ->
      check_unary operator operator_span operand expression.span
  | Ast.Binary { operator; operator_span; left; right } ->
      check_binary operator operator_span left right expression.span

(** Checks a unary expression.

    When negating an integer literal, include the negative sign before
    converting it to an integer. This allows the smallest signed 64-bit integer
    to be represented correctly.

    For other expressions, resolve the corresponding native function. For
    example, [-(10 + 20)] becomes [negate(add(10, 20))]. *)
and check_unary (operator : Ast.unary_operator)
    (operator_span : Source.source_span) (operand : Ast.expression)
    (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  match (operator, operand.kind) with
  | Ast.Negate, Ast.Int digits -> check_integer_literal ("-" ^ digits) span
  | Ast.Negate, _ ->
      let* (checked_operand : Typed_ast.expression) = check operand in
      check_native_call "negate" [ checked_operand ] operator_span span

(** Checks both operands of a binary expression and resolves the corresponding
    native function.

    For example, [10 + 20] becomes [add(10, 20)]. The operand types determine
    which overload is selected. *)
and check_binary (operator : Ast.binary_operator)
    (operator_span : Source.source_span) (left : Ast.expression)
    (right : Ast.expression) (span : Source.source_span) :
    (Typed_ast.expression, Diagnostic.diagnostic) result =
  let* (checked_left : Typed_ast.expression) = check left in
  let* (checked_right : Typed_ast.expression) = check right in
  let function_name : string =
    match operator with
    | Ast.Add -> "add"
    | Ast.Subtract -> "subtract"
    | Ast.Multiply -> "multiply"
    | Ast.Divide -> "divide"
    | Ast.Remainder -> "remainder"
  in
  check_native_call function_name
    [ checked_left; checked_right ]
    operator_span span
