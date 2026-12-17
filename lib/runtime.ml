type panic = { message : string }
type outcome = (Value.value, panic) result

let panic (message : string) : ('a, panic) result = Error { message }
