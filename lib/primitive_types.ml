(** Describes a primitive Solas type and provides conversions
    between its OCaml representation and its runtime value. *)
type 'a type_descriptor = {
  solas_type : Types.solas_type;
  wrap : 'a -> Value.value;
  unwrap : Value.value -> 'a;
}

let int : Int64.t type_descriptor =
  {
    solas_type = Types.Int;
    wrap = (fun (number : Int64.t) -> Value.Int number);
    unwrap =
      (fun (value : Value.value) ->
        match value with
        | Value.Int number -> number
        | _ -> invalid_arg "Expected an Int value");
  }

let float : float type_descriptor =
  {
    solas_type = Types.Float;
    wrap = (fun (number : float) -> Value.Float number);
    unwrap =
      (fun (value : Value.value) ->
        match value with
        | Value.Float number -> number
        | _ -> invalid_arg "Expected a Float value");
  }

let bool : bool type_descriptor =
  {
    solas_type = Types.Bool;
    wrap = (fun (boolean : bool) -> Value.Bool boolean);
    unwrap =
      (fun (value : Value.value) ->
        match value with
        | Value.Bool boolean -> boolean
        | _ -> invalid_arg "Expected a Bool value");
  }

let string : string type_descriptor =
  {
    solas_type = Types.String;
    wrap = (fun (text : string) -> Value.String text);
    unwrap =
      (fun (value : Value.value) ->
        match value with
        | Value.String text -> text
        | _ -> invalid_arg "Expected a String value");
  }
