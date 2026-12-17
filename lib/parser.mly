%{
  open Ast
%}

%token <string> INT FLOAT
%token <bool> BOOL
%token NOT AND OR
%token EQUAL NOT_EQUAL
%token LESS LESS_EQUAL GREATER GREATER_EQUAL
%token PLUS MINUS STAR SLASH PERCENT
%token LPAREN RPAREN
%token EOF

%left OR
%left AND
%nonassoc EQUAL NOT_EQUAL
%nonassoc LESS LESS_EQUAL GREATER GREATER_EQUAL
%left PLUS MINUS
%left STAR SLASH PERCENT
%right UNARY

%start <Ast.expression> program
%type <Ast.expression> expr
%type <Ast.unary_operator> unary_operator
%type <Ast.binary_operator> binary_operator

%%

program:
  | expression = expr EOF { expression }

expr:
  | number = INT {
      {
        kind = Int number;
        span = Source.make_span $startpos $endpos;
      }
    }
  | number = FLOAT {
      {
        kind = Float number;
        span = Source.make_span $startpos $endpos;
      }
    }
  | value = BOOL {
      {
        kind = Bool value;
        span = Source.make_span $startpos $endpos;
      }
    }
  | operator = unary_operator operand = expr %prec UNARY {
      {
        kind = Unary {
          operator;
          operator_span = Source.make_span
            $startpos(operator) $endpos(operator);
          operand;
        };
        span = Source.make_span $startpos $endpos;
      }
    }
  | left = expr operator = binary_operator right = expr {
      {
        kind = Binary {
          operator;
          operator_span = Source.make_span
            $startpos(operator) $endpos(operator);
          left;
          right;
        };
        span = Source.make_span $startpos $endpos;
      }
    }
  | LPAREN expression = expr RPAREN {
      {
        expression with
        span = Source.make_span $startpos $endpos;
      }
    }

%inline unary_operator:
  | MINUS { Negate }
  | NOT   { Not }

%inline binary_operator:
  | PLUS      { Add }
  | MINUS     { Subtract }
  | STAR      { Multiply }
  | SLASH     { Divide }
  | PERCENT   { Remainder }
  | EQUAL     { Equal }
  | NOT_EQUAL { NotEqual }
  | LESS          { Less }
  | LESS_EQUAL    { LessEqual }
  | GREATER       { Greater }
  | GREATER_EQUAL { GreaterEqual }
  | AND       { And }
  | OR        { Or }
