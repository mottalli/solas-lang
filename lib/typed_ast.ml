type expression = {
  kind : expression_kind;
  solas_type : Types.solas_type;
  span : Source.source_span;
}

and expression_kind =
  | Literal of Value.value
  | Call of {
      function_definition : Native.native_function;
      arguments : expression list;
      call_span : Source.source_span;
    }
