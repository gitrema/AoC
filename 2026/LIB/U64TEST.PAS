program UInt64Test;

uses Crt, UInt64s;

var
  TestsRun, TestsFailed: Integer;
  A, B, Q, R: UInt64;

procedure Check(const Name: string; Condition: Boolean);
begin
  Inc(TestsRun);
  if not Condition then
  begin
    Inc(TestsFailed);
    WriteLn('FAIL: ', Name);
  end;
end;

procedure CheckString(const Name, Expected, Actual: string);
begin
  Inc(TestsRun);
  if Expected <> Actual then
  begin
    Inc(TestsFailed);
    WriteLn('FAIL: ', Name);
    WriteLn('  expected: ', Expected);
    WriteLn('  actual:   ', Actual);
  end;
end;

procedure CheckLongInt(const Name: string; Expected, Actual: LongInt);
begin
  Inc(TestsRun);
  if Expected <> Actual then
  begin
    Inc(TestsFailed);
    WriteLn('FAIL: ', Name);
    WriteLn('  expected: ', Expected);
    WriteLn('  actual:   ', Actual);
  end;
end;

begin
  ClrScr;
  TestsRun := 0;
  TestsFailed := 0;

  { Construction and decimal formatting }
  A.Init;
  Check('Init produces zero', A.IsZero);
  CheckString('Zero to string', '0', A.ToString);

  A.FromByte(255);
  CheckString('FromByte', '255', A.ToString);
  A.FromWord(65535);
  CheckString('FromWord', '65535', A.ToString);
  A.FromShortInt(-1);
  CheckString('FromShortInt negative', '18446744073709551615', A.ToString);
  A.FromInteger(-32768);
  CheckString('FromInteger negative', '18446744073709518848', A.ToString);
  A.FromLongInt(2147483647);
  CheckString('FromLongInt positive', '2147483647', A.ToString);
  A.FromLongInt(-2147483647 - 1);
  CheckString('FromLongInt minimum', '18446744071562067968', A.ToString);

  { Decimal parsing, including overflow and preservation after failure }
  Check('Parse zero', A.FromString('0'));
  CheckString('Parsed zero', '0', A.ToString);
  Check('Parse leading zeroes', A.FromString('0000012345'));
  CheckString('Leading zeroes removed', '12345', A.ToString);
  Check('Parse maximum UInt64', A.FromString('18446744073709551615'));
  CheckString('Maximum round trip', '18446744073709551615', A.ToString);
  Check('Reject UInt64 overflow', not A.FromString('18446744073709551616'));
  CheckString('Overflow leaves value unchanged',
              '18446744073709551615', A.ToString);
  Check('Reject empty string', not A.FromString(''));
  Check('Reject sign', not A.FromString('-1'));
  Check('Reject whitespace', not A.FromString(' 1'));
  Check('Reject non-digit', not A.FromString('12x3'));
  CheckString('Invalid input leaves value unchanged',
              '18446744073709551615', A.ToString);

  { Addition and subtraction, including modulo-2^64 boundaries }
  Check('Addition operands parse',
        A.FromString('18446744073709551600') and B.FromString('10'));
  A.Add(B);
  CheckString('Addition without overflow', '18446744073709551610', A.ToString);

  Check('Maximum operands parse',
        A.FromString('18446744073709551615') and B.FromString('1'));
  A.Add(B);
  CheckString('Addition wraps modulo 2^64', '0', A.ToString);

  Check('Subtraction operands parse', A.FromString('1000') and B.FromString('7'));
  A.Subtract(B);
  CheckString('Subtraction without underflow', '993', A.ToString);

  Check('Underflow operands parse', A.FromString('0') and B.FromString('1'));
  A.Subtract(B);
  CheckString('Subtraction wraps modulo 2^64',
              '18446744073709551615', A.ToString);

  { Multiplication, including a discarded high carry }
  Check('Multiplication operands parse',
        A.FromString('123456789') and B.FromString('987654321'));
  A.Multiply(B);
  CheckString('Multiplication', '121932631112635269', A.ToString);

  Check('Multiplication overflow operands parse',
        A.FromString('4294967296') and B.FromString('4294967295'));
  A.Multiply(B);
  CheckString('Multiplication keeps low 64 bits',
              '18446744069414584320', A.ToString);

  Check('High-word multiplication operands parse',
        A.FromString('4294967296') and B.FromString('4294967296'));
  A.Multiply(B);
  CheckString('2^32 times 2^32 wraps to zero', '0', A.ToString);

  { Division and remainder }
  Check('Division operands parse', A.FromString('1000') and B.FromString('7'));
  A.DivMod(B, Q, R);
  CheckString('Division quotient', '142', Q.ToString);
  CheckString('Division remainder', '6', R.ToString);

  Check('Large division operands parse',
        A.FromString('18446744073709551615') and B.FromString('10'));
  A.DivMod(B, Q, R);
  CheckString('Maximum divided by ten quotient',
              '1844674407370955161', Q.ToString);
  CheckString('Maximum divided by ten remainder', '5', R.ToString);

  Check('Power-of-two division operands parse',
        A.FromString('18446744073709551615') and B.FromString('4294967296'));
  A.DivMod(B, Q, R);
  CheckString('Maximum divided by 2^32 quotient', '4294967295', Q.ToString);
  CheckString('Maximum divided by 2^32 remainder', '4294967295', R.ToString);

  Check('Equal-divisor operands parse',
        A.FromString('18446744073709551615') and
        B.FromString('18446744073709551615'));
  A.DivMod(B, Q, R);
  CheckString('Equal operands quotient', '1', Q.ToString);
  CheckString('Equal operands remainder', '0', R.ToString);

  Check('Zero dividend operands parse', A.FromString('0') and B.FromString('5'));
  A.DivMod(B, Q, R);
  CheckString('Zero dividend quotient', '0', Q.ToString);
  CheckString('Zero dividend remainder', '0', R.ToString);

  Check('Divide operands parse', A.FromString('1000') and B.FromString('7'));
  A.Divide(B);
  CheckString('Divide modifies receiver', '142', A.ToString);

  { Comparisons }
  Check('Comparison operands parse', A.FromString('5') and B.FromString('10'));
  Check('LessThan true', A.LessThan(B));
  Check('GreaterThan false', not A.GreaterThan(B));
  Check('Equal false', not A.Equal(B));
  Check('GreaterThan reversed', B.GreaterThan(A));
  Check('LessThan reversed false', not B.LessThan(A));
  Check('Equal after copy by parsing', B.FromString('5') and A.Equal(B));
  Check('LessThan false when equal', not A.LessThan(B));
  Check('GreaterThan false when equal', not A.GreaterThan(B));

  { Narrowing casts: low bits retained, signed targets interpreted as 2^c }
  Check('Cast maximum parses', A.FromString('18446744073709551615'));
  CheckLongInt('Maximum to Byte', 255, A.ToByte);
  CheckLongInt('Maximum to Word', 65535, A.ToWord);
  CheckLongInt('Maximum to Integer', -1, A.ToInteger);
  CheckLongInt('Maximum to LongInt', -1, A.ToLongInt);

  Check('Cast 256 parses', A.FromString('256'));
  CheckLongInt('256 to Byte', 0, A.ToByte);
  CheckLongInt('256 to Word', 256, A.ToWord);
  CheckLongInt('256 to Integer', 256, A.ToInteger);
  CheckLongInt('256 to LongInt', 256, A.ToLongInt);

  Check('Cast 65535 parses', A.FromString('65535'));
  CheckLongInt('65535 to Byte', 255, A.ToByte);
  CheckLongInt('65535 to Word', 65535, A.ToWord);
  CheckLongInt('65535 to Integer', -1, A.ToInteger);

  Check('Cast 32768 parses', A.FromString('32768'));
  CheckLongInt('32768 to Integer', -32768, A.ToInteger);
  CheckLongInt('32768 to LongInt', 32768, A.ToLongInt);

  Check('Cast signed 32-bit boundary parses', A.FromString('2147483648'));
  CheckLongInt('2^31 to LongInt', -2147483647 - 1, A.ToLongInt);

  Check('Cast low-32 maximum parses', A.FromString('4294967295'));
  CheckLongInt('2^32-1 to LongInt', -1, A.ToLongInt);

  Check('Cast 2^32 parses', A.FromString('4294967296'));
  CheckLongInt('2^32 to LongInt', 0, A.ToLongInt);
  CheckLongInt('2^32 to Word', 0, A.ToWord);
  CheckLongInt('2^32 to Integer', 0, A.ToInteger);

  WriteLn;
  WriteLn('Tests run: ', TestsRun);
  WriteLn('Failures:  ', TestsFailed);
  if TestsFailed = 0 then
    WriteLn('PASS')
  else
  begin
    WriteLn('FAIL');
    Halt(1);
  end;
end.
