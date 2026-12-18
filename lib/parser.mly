%{
  open Ast
%}

%token <string> INT FLOAT
%token <bool> BOOL
%token <Identifier.value_identifier> VALUE_IDENTIFIER
%token <Identifier.type_identifier> TYPE_IDENTIFIER
%token LET VAR
%token NOT AND OR
%token EQUAL NOT_EQUAL
%token LESS LESS_EQUAL GREATER GREATER_EQUAL
%token PLUS MINUS STAR SLASH PERCENT
%token LPAREN RPAREN
%token LBRACE RBRACE
%token SEMICOLON
%token EOF

%nonassoc SEMICOLON
%left OR
%left AND
%nonassoc EQUAL NOT_EQUAL
%nonassoc LESS LESS_EQUAL GREATER GREATER_EQUAL
%left PLUS MINUS
%left STAR SLASH PERCENT
%right UNARY
%nonassoc BLOCK_EXPRESSION

%start <Ast.expression> program
%type <Ast.expression> expr
%type <Ast.value_identifier> value_identifier
%type <Ast.unary_operator> unary_operator
%type <Ast.binary_operator> binary_operator
%type <Ast.statement> statement
%type <Ast.expression> block
%type <Ast.statement list * Ast.expression option> block_contents nonempty_contents

%%

program:
  | contents = block_contents EOF {
      match contents with
      | [], Some expression -> expression
      | statements, result ->
          {
            kind = Block { statements; result };
            span = Source.make_span $startpos $endpos(contents);
          }
    }

block_contents:
  | /* empty */ { ([], None) }
  | contents = nonempty_contents { contents }

/* A bare block is a statement only when more input follows in this
   sequence. Otherwise it supplies the result, as in `{ { 42 } }`. */
nonempty_contents:
  | expression = expr { ([], Some expression) }
  | first = statement rest = block_contents {
      let statements, result = rest in
      (first :: statements, result)
    }
  | first = block rest = nonempty_contents {
      let statements, result = rest in
      (Expression first :: statements, result)
    }

statement:
  | SEMICOLON { Empty }
  | expression = expr SEMICOLON {
      Expression expression
    }

value_identifier:
  | value = VALUE_IDENTIFIER {
      {
        Source.value = value;
        span = Source.make_span $startpos $endpos;
      }
    }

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
  | identifier = value_identifier {
      {
        kind = Reference identifier;
        span = identifier.span;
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
  | LPAREN RPAREN {
      {
        kind = Unit;
        span = Source.make_span $startpos $endpos;
      }
    }
  | LPAREN expression = expr RPAREN {
      {
        expression with
        span = Source.make_span $startpos $endpos;
      }
    }
  /* Prefer reducing a block to an expression over starting a new
     statement with `-` or `;`. Thus `{ 10 } -2` is subtraction, and
     `{ 10 }; -2` has an explicit terminator followed by negation. */
  | value = block %prec BLOCK_EXPRESSION { value }

block:
  | LBRACE contents = block_contents RBRACE {
      let statements, result = contents in
      {
        kind = Block { statements; result };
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
