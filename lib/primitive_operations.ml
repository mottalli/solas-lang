open Primitive_types

(** Describes the operand types accepted by a primitive operation and the type
    of its result. *)
type primitive_signature = {
  operand_types : Types.solas_type list;
  result_type : Types.solas_type;
}

(** A primitive operation provided directly by the interpreter. It has no name
    and cannot be referenced as a Solas function. *)
type primitive_operation = {
  signature : primitive_signature;
  invoke : Value.value list -> Runtime.outcome;
}

type 'a signature_builder = {
  signature : primitive_signature;
  invoke : 'a -> Value.value list -> Runtime.outcome;
}

(** Starts building the signature of a primitive operation that may produce a
    runtime panic. *)
let returning_or_panic (descriptor : 'a type_descriptor) :
    ('a, Runtime.panic) result signature_builder =
  let invoke (result : ('a, Runtime.panic) result) (operands : Value.value list)
      : Runtime.outcome =
    match operands with
    | [] -> Result.map descriptor.wrap result
    | _ -> invalid_arg "Unexpected operands"
  in
  {
    signature = { operand_types = []; result_type = descriptor.solas_type };
    invoke;
  }

(** Starts building the signature of a primitive operation that always produces
    a result without panicking. *)
let returning (descriptor : 'a type_descriptor) : 'a signature_builder =
  let base : ('a, Runtime.panic) result signature_builder =
    returning_or_panic descriptor
  in
  {
    signature = base.signature;
    invoke =
      (fun (result : 'a) (operands : Value.value list) ->
        base.invoke (Ok result) operands);
  }

(** Adds an operand to the beginning of a primitive signature. During execution,
    unwraps the operand, applies the OCaml operation to it and passes the result
    to the remaining builder. *)
let operand (descriptor : 'a type_descriptor) (remaining : 'b signature_builder)
    : ('a -> 'b) signature_builder =
  let invoke (operation : 'a -> 'b) (operands : Value.value list) :
      Runtime.outcome =
    match operands with
    | first :: rest ->
        let value : 'a = descriptor.unwrap first in
        let result : 'b = operation value in
        remaining.invoke result rest
    | [] -> invalid_arg "Missing operand"
  in
  {
    signature =
      {
        operand_types =
          descriptor.solas_type :: remaining.signature.operand_types;
        result_type = remaining.signature.result_type;
      };
    invoke;
  }

(** Infix shorthand for adding an operand to a signature. For example,
    [int @-> int @-> returning bool] describes an operation that accepts two
    integers and produces a Boolean. *)
let ( @-> ) (descriptor : 'a type_descriptor) (remaining : 'b signature_builder)
    : ('a -> 'b) signature_builder =
  operand descriptor remaining

(** Creates a primitive operation from a signature builder and an OCaml
    implementation whose type matches the signature.

    For example: [make (float @-> float @-> returning float) Float.add] *)
let make (builder : 'a signature_builder) (implementation : 'a) :
    primitive_operation =
  { signature = builder.signature; invoke = builder.invoke implementation }

(** Returns true when both integers are equal. *)
let equal_int : primitive_operation =
  make (int @-> int @-> returning bool) Int64.equal

(** Uses IEEE 754 equality, where NaN is unequal to itself and positive and
    negative zero are equal. *)
let equal_float : primitive_operation =
  make (float @-> float @-> returning bool) ( = )

(** Returns true when both Boolean values are the same. *)
let equal_bool : primitive_operation =
  make (bool @-> bool @-> returning bool) Bool.equal

let less_int : primitive_operation =
  make (int @-> int @-> returning bool) ( < )

let less_equal_int : primitive_operation =
  make (int @-> int @-> returning bool) ( <= )

let greater_int : primitive_operation =
  make (int @-> int @-> returning bool) ( > )

let greater_equal_int : primitive_operation =
  make (int @-> int @-> returning bool) ( >= )

(** Floating-point comparisons follow IEEE 754.
    All ordering comparisons involving NaN return false. *)
let less_float : primitive_operation =
  make (float @-> float @-> returning bool) ( < )

let less_equal_float : primitive_operation =
  make (float @-> float @-> returning bool) ( <= )

let greater_float : primitive_operation =
  make (float @-> float @-> returning bool) ( > )

let greater_equal_float : primitive_operation =
  make (float @-> float @-> returning bool) ( >= )

let checked_add_int (left : Int64.t) (right : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if
    (right > 0L && left > Int64.sub Int64.max_int right)
    || (right < 0L && left < Int64.sub Int64.min_int right)
  then Runtime.panic "Integer overflow"
  else Ok (Int64.add left right)

let add_int : primitive_operation =
  make (int @-> int @-> returning_or_panic int) checked_add_int

let checked_subtract_int (left : Int64.t) (right : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if
    (right > 0L && left < Int64.add Int64.min_int right)
    || (right < 0L && left > Int64.add Int64.max_int right)
  then Runtime.panic "Integer overflow"
  else Ok (Int64.sub left right)

let subtract_int : primitive_operation =
  make (int @-> int @-> returning_or_panic int) checked_subtract_int

let checked_multiply_int (left : Int64.t) (right : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if left = 0L || right = 0L then Ok 0L
  else if left = Int64.min_int && right = -1L then
    Runtime.panic "Integer overflow"
  else
    let product : Int64.t = Int64.mul left right in
    if Int64.div product right <> left then Runtime.panic "Integer overflow"
    else Ok product

let multiply_int : primitive_operation =
  make (int @-> int @-> returning_or_panic int) checked_multiply_int

let checked_negate_int (number : Int64.t) : (Int64.t, Runtime.panic) result =
  if number = Int64.min_int then Runtime.panic "Integer overflow"
  else Ok (Int64.neg number)

let negate_int : primitive_operation =
  make (int @-> returning_or_panic int) checked_negate_int

(** Divides two integers, discarding the fractional part toward zero. For
    example, [-7 / 3] produces [-2].

    Panics if the divisor is zero or the result exceeds the range of a signed
    64-bit integer. *)
let checked_divide_int (dividend : Int64.t) (divisor : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if divisor = 0L then Runtime.panic "Integer division by zero"
  else if dividend = Int64.min_int && divisor = -1L then
    Runtime.panic "Integer overflow"
  else Ok (Int64.div dividend divisor)

let divide_int : primitive_operation =
  make (int @-> int @-> returning_or_panic int) checked_divide_int

(** Returns the remainder of integer division. A nonzero remainder has the same
    sign as the dividend. For example, [-7 % 3] produces [-1].

    Panics if the divisor is zero. *)
let checked_remainder_int (dividend : Int64.t) (divisor : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if divisor = 0L then Runtime.panic "Integer remainder by zero"
  else Ok (Int64.rem dividend divisor)

let remainder_int : primitive_operation =
  make (int @-> int @-> returning_or_panic int) checked_remainder_int

(** Floating-point arithmetic follows IEEE 754. Overflow and division by zero
    produce floating-point values such as infinity or NaN instead of runtime
    panics. *)
let add_float : primitive_operation =
  make (float @-> float @-> returning float) Float.add

let subtract_float : primitive_operation =
  make (float @-> float @-> returning float) Float.sub

let multiply_float : primitive_operation =
  make (float @-> float @-> returning float) Float.mul

let divide_float : primitive_operation =
  make (float @-> float @-> returning float) Float.div

let negate_float : primitive_operation =
  make (float @-> returning float) Float.neg

(** Returns the opposite of a Boolean value. Used by both [not] and inequality
    expressions. *)
let negate_bool : primitive_operation = make (bool @-> returning bool) not

(** Finds the primitive operation whose operand types match the supplied types.
    Returns [None] if no operation matches.

    Multiple matches indicate an internal interpreter error. *)
let resolve (operations : primitive_operation list)
    (operand_types : Types.solas_type list) : primitive_operation option =
  let matches : primitive_operation list =
    List.filter
      (fun (operation : primitive_operation) ->
        operation.signature.operand_types = operand_types)
      operations
  in
  match matches with
  | [] -> None
  | [ operation ] -> Some operation
  | _ ->
      let types : string =
        String.concat ", " (List.map Types.to_string operand_types)
      in
      failwith
        (Printf.sprintf
           "Internal error: multiple primitive operations match (%s)" types)

(** Returns the primitive operations supported by a unary operator. *)
let unary_operations (operator : Ast.unary_operator) : primitive_operation list =
  match operator with
  | Ast.Negate -> [ negate_int; negate_float ]
  | Ast.Not -> [ negate_bool ]

(** Returns the primitive operations supported by a binary operator.
    Operators lowered to other expressions have no direct implementation. *)
let binary_operations (operator : Ast.binary_operator) :
    primitive_operation list =
  match operator with
  | Ast.Add -> [ add_int; add_float ]
  | Ast.Subtract -> [ subtract_int; subtract_float ]
  | Ast.Multiply -> [ multiply_int; multiply_float ]
  | Ast.Divide -> [ divide_int; divide_float ]
  | Ast.Remainder -> [ remainder_int ]
  | Ast.Equal -> [ equal_int; equal_float; equal_bool ]
  | Ast.Less -> [ less_int; less_float ]
  | Ast.LessEqual -> [ less_equal_int; less_equal_float ]
  | Ast.Greater -> [ greater_int; greater_float ]
  | Ast.GreaterEqual -> [ greater_equal_int; greater_equal_float ]
  | Ast.NotEqual | Ast.And | Ast.Or -> []
