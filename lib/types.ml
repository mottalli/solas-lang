type solas_type = Int | Float | Bool | String

type function_signature = {
  parameter_types : solas_type list;
  return_type : solas_type;
}

let to_string (value_type : solas_type) : string =
  match value_type with
  | Int -> "Int"
  | Float -> "Float"
  | Bool -> "Bool"
  | String -> "String"
