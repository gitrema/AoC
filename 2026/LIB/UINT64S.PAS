unit UInt64s;

interface

type
  UInt64 = object
  private
    { Little-endian base-256 limbs: D[0] is the least significant byte. }
    D: array[0..7] of Byte;
    procedure ShiftLeftOne;
    function GetBit(BitNo: Integer): Boolean;
    procedure SetBit(BitNo: Integer);
    function Compare(const B: UInt64): Integer;
    function MulAddSmall(Multiplier, Addend: Byte): Boolean;
    function DivModSmall(Divisor: Byte): Byte;
  public
    procedure Init;                         { Set to zero }
    procedure FromByte(V: Byte);
    procedure FromWord(V: Word);
    procedure FromShortInt(V: ShortInt);
    procedure FromInteger(V: Integer);
    procedure FromLongInt(V: LongInt);
    function FromString(const S: string): Boolean;
    function ToString: string;

    { Explicit-cast semantics: retain low bits, then interpret as target type. }
    function ToByte: Byte;
    function ToWord: Word;
    function ToInteger: Integer;
    function ToLongInt: LongInt;

    { Arithmetic modifies the receiver. Overflow wraps modulo 2^64. }
    procedure Add(const B: UInt64);
    procedure Subtract(const B: UInt64);
    procedure Multiply(const B: UInt64);
    procedure Divide(const B: UInt64);
    procedure DivMod(const B: UInt64; var Quotient, Remainder: UInt64);

    function IsZero: Boolean;
    function Equal(const B: UInt64): Boolean;
    function LessThan(const B: UInt64): Boolean;
    function GreaterThan(const B: UInt64): Boolean;
  end;

implementation

procedure UInt64.Init;
begin
  FillChar(D, SizeOf(D), 0);
end;

procedure UInt64.FromByte(V: Byte);
begin
  Init;
  D[0] := V;
end;

procedure UInt64.FromWord(V: Word);
begin
  Init;
  D[0] := Lo(V);
  D[1] := Hi(V);
end;

procedure UInt64.FromLongInt(V: LongInt);
var
  I: Integer;
begin
  { Signed inputs use two's-complement modulo 2^64 conversion. }
  if V < 0 then
    FillChar(D, SizeOf(D), $FF)
  else
    FillChar(D, SizeOf(D), 0);

  for I := 0 to 3 do
  begin
    D[I] := V and $FF;
    V := V shr 8;
  end;
end;

procedure UInt64.FromShortInt(V: ShortInt);
begin
  FromLongInt(V);
end;

procedure UInt64.FromInteger(V: Integer);
begin
  FromLongInt(V);
end;

function UInt64.MulAddSmall(Multiplier, Addend: Byte): Boolean;
var
  I, Carry, T: Integer;
begin
  { Self := Self * Multiplier + Addend; False on 64-bit overflow. }
  Carry := Addend;
  for I := 0 to 7 do
  begin
    T := D[I] * Multiplier + Carry;
    D[I] := T and $FF;
    Carry := T shr 8;
  end;
  MulAddSmall := Carry = 0;
end;

function UInt64.DivModSmall(Divisor: Byte): Byte;
var
  I, R, T: Integer;
begin
  { Divide Self by a small positive integer; return the remainder. }
  R := 0;
  for I := 7 downto 0 do
  begin
    T := R * 256 + D[I];
    D[I] := T div Divisor;
    R := T mod Divisor;
  end;
  DivModSmall := R;
end;

function UInt64.FromString(const S: string): Boolean;
var
  T: UInt64;
  I, Digit: Integer;
begin
  { Strict decimal input: digits only, no sign or whitespace.
    Leading zeroes are accepted. The receiver is unchanged on failure. }
  FromString := False;
  if Length(S) = 0 then
    Exit;

  T.Init;
  for I := 1 to Length(S) do
  begin
    if (S[I] < '0') or (S[I] > '9') then
      Exit;
    Digit := Ord(S[I]) - Ord('0');
    if not T.MulAddSmall(10, Digit) then
      Exit;                         { Greater than 2^64 - 1 }
  end;

  for I := 0 to 7 do
    D[I] := T.D[I];
  FromString := True;
end;

function UInt64.ToString: string;
var
  T: UInt64;
  S: string;
  I, Digit: Integer;
begin
  if IsZero then
  begin
    ToString := '0';
    Exit;
  end;

  for I := 0 to 7 do
    T.D[I] := D[I];

  S := '';
  while not T.IsZero do
  begin
    Digit := T.DivModSmall(10);
    S := Chr(Ord('0') + Digit) + S;
  end;
  ToString := S;
end;

function UInt64.ToByte: Byte;
begin
  ToByte := D[0];
end;

function UInt64.ToWord: Word;
begin
  ToWord := D[0] + LongInt(D[1]) * 256;
end;

function UInt64.ToInteger: Integer;
var
  W: Word;
begin
  W := ToWord;
  if W >= $8000 then
    ToInteger := LongInt(W) - 65536
  else
    ToInteger := W;
end;

function UInt64.ToLongInt: LongInt;
var
  LoPart, HiPart: Word;
  PositivePart: LongInt;
begin
  LoPart := D[0] + LongInt(D[1]) * 256;
  HiPart := D[2] + LongInt(D[3]) * 256;

  { Build the signed 32-bit result without an out-of-range intermediate. }
  PositivePart := LongInt(HiPart and $7FFF) * 65536 + LoPart;
  if HiPart >= $8000 then
    ToLongInt := PositivePart - 2147483647 - 1
  else
    ToLongInt := PositivePart;
end;

procedure UInt64.Add(const B: UInt64);
var
  I, Carry, T: Integer;
begin
  Carry := 0;
  for I := 0 to 7 do
  begin
    T := D[I] + B.D[I] + Carry;
    D[I] := T and $FF;
    Carry := T shr 8;
  end;
  { Final carry is discarded: arithmetic is modulo 2^64. }
end;

procedure UInt64.Subtract(const B: UInt64);
var
  I, Borrow, T: Integer;
begin
  Borrow := 0;
  for I := 0 to 7 do
  begin
    T := D[I] - B.D[I] - Borrow;
    if T < 0 then
    begin
      T := T + 256;
      Borrow := 1;
    end
    else
      Borrow := 0;
    D[I] := T;
  end;
  { If B > Self, the result wraps modulo 2^64. }
end;

procedure UInt64.Multiply(const B: UInt64);
var
  R: UInt64;
  I, J, K: Integer;
  Carry: LongInt;
  T: LongInt;
begin
  R.Init;
  for I := 0 to 7 do
  begin
    Carry := 0;
    for J := 0 to 7 - I do
    begin
      K := I + J;
      { Maximum T: 255*255 + 255 + 255 = 65535. }
      T := LongInt(R.D[K]) + LongInt(D[I]) * B.D[J] + Carry;
      R.D[K] := T and $FF;
      Carry := T shr 8;
    end;
    { Carry beyond bit 63 is intentionally discarded. }
  end;
  for I := 0 to 7 do
    D[I] := R.D[I];
end;

function UInt64.IsZero: Boolean;
var
  I: Integer;
begin
  for I := 0 to 7 do
    if D[I] <> 0 then
    begin
      IsZero := False;
      Exit;
    end;
  IsZero := True;
end;

function UInt64.Compare(const B: UInt64): Integer;
var
  I: Integer;
begin
  for I := 7 downto 0 do
  begin
    if D[I] < B.D[I] then
    begin
      Compare := -1;
      Exit;
    end;
    if D[I] > B.D[I] then
    begin
      Compare := 1;
      Exit;
    end;
  end;
  Compare := 0;
end;

function UInt64.Equal(const B: UInt64): Boolean;
begin
  Equal := Compare(B) = 0;
end;

function UInt64.LessThan(const B: UInt64): Boolean;
begin
  LessThan := Compare(B) < 0;
end;

function UInt64.GreaterThan(const B: UInt64): Boolean;
begin
  GreaterThan := Compare(B) > 0;
end;

procedure UInt64.ShiftLeftOne;
var
  I, Carry, NextCarry: Integer;
begin
  Carry := 0;
  for I := 0 to 7 do
  begin
    NextCarry := D[I] shr 7;
    D[I] := ((D[I] shl 1) and $FF) or Carry;
    Carry := NextCarry;
  end;
end;

function UInt64.GetBit(BitNo: Integer): Boolean;
begin
  GetBit := (D[BitNo div 8] and (1 shl (BitNo mod 8))) <> 0;
end;

procedure UInt64.SetBit(BitNo: Integer);
begin
  D[BitNo div 8] := D[BitNo div 8] or (1 shl (BitNo mod 8));
end;

procedure UInt64.DivMod(const B: UInt64; var Quotient, Remainder: UInt64);
var
  Q, R: UInt64;
  I: Integer;
begin
  if B.IsZero then
    RunError(200);                 { Same runtime error as native division by zero }

  Q.Init;
  R.Init;

  { Restoring binary long division, most significant bit first. }
  for I := 63 downto 0 do
  begin
    R.ShiftLeftOne;
    if GetBit(I) then
      R.D[0] := R.D[0] or 1;

    if not R.LessThan(B) then
    begin
      R.Subtract(B);
      Q.SetBit(I);
    end;
  end;

  for I := 0 to 7 do
  begin
    Quotient.D[I] := Q.D[I];
    Remainder.D[I] := R.D[I];
  end;
end;

procedure UInt64.Divide(const B: UInt64);
var
  Q, R: UInt64;
  I: Integer;
begin
  DivMod(B, Q, R);
  for I := 0 to 7 do
    D[I] := Q.D[I];
end;

end.
