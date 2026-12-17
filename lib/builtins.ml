open Native

let equal_int : native_function =
  builtin "equal" (int @-> int @-> returning bool) Int64.equal

let checked_add_int (left : Int64.t) (right : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if
    (right > 0L && left > Int64.sub Int64.max_int right)
    || (right < 0L && left < Int64.sub Int64.min_int right)
  then Runtime.panic "Integer overflow"
  else Ok (Int64.add left right)

let add_int : native_function =
  builtin "add" (int @-> int @-> returning_or_panic int) checked_add_int

let checked_subtract_int (left : Int64.t) (right : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if
    (right > 0L && left < Int64.add Int64.min_int right)
    || (right < 0L && left > Int64.add Int64.max_int right)
  then Runtime.panic "Integer overflow"
  else Ok (Int64.sub left right)

let subtract_int : native_function =
  builtin "subtract"
    (int @-> int @-> returning_or_panic int)
    checked_subtract_int

let checked_multiply_int (left : Int64.t) (right : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if left = 0L || right = 0L then Ok 0L
  else if left = Int64.min_int && right = -1L then
    Runtime.panic "Integer overflow"
  else
    let product : Int64.t = Int64.mul left right in
    if Int64.div product right <> left then Runtime.panic "Integer overflow"
    else Ok product

let multiply_int : native_function =
  builtin "multiply"
    (int @-> int @-> returning_or_panic int)
    checked_multiply_int

let checked_negate_int (number : Int64.t) : (Int64.t, Runtime.panic) result =
  if number = Int64.min_int then Runtime.panic "Integer overflow"
  else Ok (Int64.neg number)

let negate_int : native_function =
  builtin "negate" (int @-> returning_or_panic int) checked_negate_int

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

let divide_int : native_function =
  builtin "divide" (int @-> int @-> returning_or_panic int) checked_divide_int

(** Returns the remainder of integer division. A nonzero remainder has the same
    sign as the dividend. For example, [-7 % 3] produces [-1].

    Panics if the divisor is zero. *)
let checked_remainder_int (dividend : Int64.t) (divisor : Int64.t) :
    (Int64.t, Runtime.panic) result =
  if divisor = 0L then Runtime.panic "Integer remainder by zero"
  else Ok (Int64.rem dividend divisor)

let remainder_int : native_function =
  builtin "remainder"
    (int @-> int @-> returning_or_panic int)
    checked_remainder_int

(** Floating-point arithmetic follows IEEE 754. Overflow and division by zero
    produce floating-point values such as infinity or NaN instead of runtime
    panics. *)
let add_float : native_function =
  builtin "add" (float @-> float @-> returning float) Float.add

let subtract_float : native_function =
  builtin "subtract" (float @-> float @-> returning float) Float.sub

let multiply_float : native_function =
  builtin "multiply" (float @-> float @-> returning float) Float.mul

let divide_float : native_function =
  builtin "divide" (float @-> float @-> returning float) Float.div

let negate_float : native_function =
  builtin "negate" (float @-> returning float) Float.neg

let native_functions : native_function list =
  [
    equal_int;
    add_int;
    add_float;
    subtract_int;
    subtract_float;
    multiply_int;
    multiply_float;
    divide_int;
    divide_float;
    remainder_int;
    negate_int;
    negate_float;
  ]

let resolve_native_function (name : string)
    (argument_types : Types.solas_type list) : native_function option =
  List.find_opt
    (fun (candidate : native_function) ->
      candidate.name = name
      && candidate.signature.parameter_types = argument_types)
    native_functions
