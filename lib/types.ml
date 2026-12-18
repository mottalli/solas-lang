type solas_type = Unit | Int | Float | Bool | String

let to_string (value_type : solas_type) : string =
  match value_type with
  | Unit -> "Unit"
  | Int -> "Int"
  | Float -> "Float"
  | Bool -> "Bool"
  | String -> "String"
