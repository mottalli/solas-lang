type expression = {
  kind : expression_kind;
  solas_type : Types.solas_type;
  span : Source.source_span;
}

and expression_kind =
  | Literal of Value.value
  | Reference of Binding.binding
  | Primitive of {
      operation : Primitive_operations.primitive_operation;
      operands : expression list;
      operation_span : Source.source_span;
    }
  | Conditional of {
      condition : expression;
      then_branch : expression;
      else_branch : expression;
    }
  | Block of { statements : statement list; result : expression }

and statement = Expression of expression
