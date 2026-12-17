type native_function = {
  name : string;
  signature : Types.function_signature;
  implementation : Value.value list -> Runtime.outcome;
}

type 'a type_descriptor = {
  solas_type : Types.solas_type;
  wrap : 'a -> Value.value;
  unwrap : Value.value -> 'a;
}

type 'a native_signature = {
  signature : Types.function_signature;
  invoke : 'a -> Value.value list -> Runtime.outcome;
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

(* A native function that might fail *)
let returning_or_panic (descriptor : 'a type_descriptor) :
    ('a, Runtime.panic) result native_signature =
  let invoke (result : ('a, Runtime.panic) result)
      (arguments : Value.value list) : Runtime.outcome =
    match arguments with
    | [] -> Result.map descriptor.wrap result
    | _ -> invalid_arg "Unexpected arguments"
  in
  {
    signature = { parameter_types = []; return_type = descriptor.solas_type };
    invoke;
  }

(* A native function that always succeeds *)
let returning (descriptor : 'a type_descriptor) : 'a native_signature =
  let base : ('a, Runtime.panic) result native_signature =
    returning_or_panic descriptor
  in
  {
    signature = base.signature;
    invoke =
      (fun (result : 'a) (arguments : Value.value list) ->
        base.invoke (Ok result) arguments);
  }

let argument (descriptor : 'a type_descriptor) (remaining : 'b native_signature)
    : ('a -> 'b) native_signature =
  let invoke (operation : 'a -> 'b) (arguments : Value.value list) :
      Runtime.outcome =
    match arguments with
    | first :: rest ->
        let value : 'a = descriptor.unwrap first in
        let result : 'b = operation value in
        remaining.invoke result rest
    | [] -> invalid_arg "Missing argument"
  in
  {
    signature =
      {
        parameter_types =
          descriptor.solas_type :: remaining.signature.parameter_types;
        return_type = remaining.signature.return_type;
      };
    invoke;
  }

let ( @-> ) (descriptor : 'a type_descriptor) (remaining : 'b native_signature)
    : ('a -> 'b) native_signature =
  argument descriptor remaining

let builtin (name : string) (native_signature : 'a native_signature)
    (implementation : 'a) : native_function =
  {
    name;
    signature = native_signature.signature;
    implementation = native_signature.invoke implementation;
  }
