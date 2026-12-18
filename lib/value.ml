type value =
  | Unit
  | Int of Int64.t
  | Float of float
  | Bool of bool
  | String of string

let type_of (value : value) : Types.solas_type =
  match value with
  | Unit -> Types.Unit
  | Int _ -> Types.Int
  | Float _ -> Types.Float
  | Bool _ -> Types.Bool
  | String _ -> Types.String

let to_string (value : value) : string =
  match value with
  | Unit -> "()"
  | Int number -> Int64.to_string number
  | Float number -> string_of_float number
  | Bool boolean -> string_of_bool boolean
  | String text -> text
