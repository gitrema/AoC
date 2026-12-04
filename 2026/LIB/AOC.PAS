unit AOC;

{ --------------------------------------------------------------------
  AOC.TPU - reusable helpers for Advent of Code in Turbo Pascal 7.0
  Compile this unit first (F10/C/Make or Alt+F9 in the IDE).
  -------------------------------------------------------------------- }

interface

const
  MaxN = 5000;   { max elements per list; 2 arrays = 40 KB of data segment }
  MaxBuffer = 4096;
type
  TIntArray = array[1..MaxN] of Integer;

  { Heap-allocated list of text lines. 256 bytes/line; 5000 lines = 1.25 MB
    of heap, which is fine in DOSBox. Caller owns it: FreeMem(Lines,
    Count * SizeOf(string)) when done. }
  PLineArray = ^TLineArray;
  PString = ^string;
  TLineArray = array[1..MaxN] of PString;

  TCharBuffer = array[1..MaxBuffer] of Char;
  TReader = record
    F: File;
    Buffer: TCharBuffer;
    Pos: Word;
    DataSize: Word;
    FileEOF: Boolean;
  end;

{ Load a text file into memory, one string per line.
  Allocates Lines on the heap; returns the line count in Count.
  Lines are max 255 chars (TP string limit; longer lines get split). }
procedure LoadLines(const FileName: string;
                    var Lines: PLineArray; var Count: Integer);

procedure FreeLines(var Lines: PLineArray; Count: Integer);
procedure LoadALongLine(const Filename: string;
          var Line: TCharBuffer; MaxLineLen: Word; var Count: Integer);

{ Extract the next integer (optional leading '-') from S, starting at
  Pos; advances Pos past it. Returns False when no number remains. }
function NextInt(var S: string; var Pos: Integer; var Value: Integer): Boolean;
function NextIntSep(var S: string; var Pos: Integer; Sep: Char; var Value: Integer): Boolean;
procedure StringSplit(S: String; Sep: Char; var Left: String; var Right: String);

{ In-place shell sort, ascending. Predictable, no recursion, TP7-safe. }
procedure SortInt(var A: TIntArray; N: Integer);

{ How many times does Value occur in A[1..N]? (useful for part 2s) }
function CountValue(const A: TIntArray; N: Integer; Value: LongInt): LongInt;

procedure OpenTextFile(const FileName: string; var F: Text);

procedure ReadLongLine(var F: Text;
          var Line: TCharBuffer;
          MaxLineLen: Word;
          var Count: Integer);

function Sum(Values: Array of LongInt; Count: Integer): LongInt;

{ Long Line in File
function ReaderInit: TReader;
function ReaderLineChunk(var R: TReader; var B: TCharBuffer; var Count: Integer): TReaderStatus;
function ReaderDone(var R: TReader);
}

function MatchAt(Buffer: TCharBuffer; Pos: Integer; Sub: string): Boolean;

implementation

uses
  Crt;   { for the error halt path }

procedure OpenTextFile(const FileName: string; var F: Text);
begin
  Assign(F, FileName);
  {$I-}
  Reset(F);
  {$I+}
  if IOResult <> 0 then
  begin
    WriteLn('Cannot open ', FileName);
    Halt(1);
  end;
end;

procedure ReadLongLine(var F: Text;
          var Line: TCharBuffer;
          MaxLineLen: Word;
          var Count: Integer);
var
  I: Integer;
  ch: Char;
begin
    Count := 0;
    I:= 1;
    while not Eoln(F) and not Eof(F) and (I < MaxLineLen) do
    begin
      Read(F, ch);
      Line[I]:= ch;
      Inc(I);
    end;
    Count:= I;
    if not Eof(F) then
      ReadLn(F);
end;

procedure LoadALongLine(const Filename: string;
          var Line: TCharBuffer;
          MaxLineLen: Word;
          var Count: Integer);
var
  F: Text;
  I: Integer;
  ch: Char;
begin
  Assign(F, FileName);
  {$I-}
  Reset(F);
  {$I+}
  if IOResult <> 0 then
  begin
    WriteLn('Cannot open ', FileName);
    Halt(1);
  end;
    Count := 0;
    I:= 1;
    while not Eoln(F) and not Eof(F) and (I < MaxLineLen) do
    begin
      Read(F, ch);
      Line[I]:= ch;
      Inc(I);
    end;
    Count:= I;
    if not Eof(F) then
      ReadLn(F);
    Close(F);
end;

procedure LoadLines(const FileName: string;
                    var Lines: PLineArray; var Count: Integer);
var
  F: Text;
  I, Dummy: Integer;
begin
  Assign(F, FileName);
  {$I-}
  Reset(F);
  {$I+}
  if IOResult <> 0 then
  begin
    WriteLn('Cannot open ', FileName);
    Halt(1);
  end;

  { pass 1: count lines, so we allocate exactly what is needed }
  Count := 0;
  while not Eof(F) do
  begin
    Inc(Count);
    if Count > MaxN then
    begin
      WriteLn('Input too large: raise MaxN in AOC.PAS');
      Halt(1);
    end;
    ReadLn(F);
  end;
  Close(F);

  GetMem(Lines, Count * SizeOf(PString));

  { pass 2: read them for real }
  Reset(F);
  for I := 1 to Count do
  begin
    New(Lines^[i]);
    ReadLn(F, Lines^[I]^);
  end;
  Close(F);
  {$I-}
  Dummy := IOResult;   { clear any trailing read error }
  {$I+}
end;

function NextInt(var S: string; var Pos: Integer; var Value: Integer): Boolean;
var
  StartPos, Code: Integer;
begin
  NextInt := False;
  Value := 0;
  { skip anything that is not a digit or a sign }
  while (Pos <= Length(S)) and not (S[Pos] in ['0'..'9', '-']) do
    Inc(Pos);
  if Pos > Length(S) then Exit;
  StartPos := Pos;
  if S[Pos] = '-' then Inc(Pos);
  while (Pos <= Length(S)) and (S[Pos] in ['0'..'9']) do
    Inc(Pos);
  Val(Copy(S, StartPos, Pos - StartPos), Value, Code);
  NextInt := (Code = 0);
end;

function NextIntSep(var S: string; var Pos: Integer; Sep: Char; var Value: Integer): Boolean;
var
  StartPos, Code: Integer;
begin
  NextIntSep := False;
  Value := 0;
  if S[Pos] = Sep then Inc(Pos);
  { skip anything that is not a digit or a sign }
  while (Pos <= Length(S)) and not (S[Pos] in ['0'..'9']) do
    Inc(Pos);
  if Pos > Length(S) then Exit;
  StartPos := Pos;
  while (Pos <= Length(S)) and (S[Pos] in ['0'..'9']) do
    Inc(Pos);
  Val(Copy(S, StartPos, Pos - StartPos), Value, Code);
  NextIntSep := (Code = 0);
end;

procedure StringSplit(S: String; Sep: Char; var Left: String; var Right: String);
var
  Pos: Integer;
begin
  Left:= '';
  Right:= '';
  Pos:= 1;
  { Find the first Sep char }
  while (Pos <= Length(S)) and (S[Pos] <> Sep) do
    Inc(Pos);
  Left:= Copy(S, 1, Pos - 1);
  Right:= Copy(S, Pos + 1, Length(S) - Pos);
end;

procedure FreeLines(var Lines: PLineArray; Count: Integer);
var
   I: Integer;
begin
     if Lines = nil then Exit;
     for I:=1 to Count do
         Dispose(Lines^[i]);
     FreeMem(Lines, Count * sizeof(PString));
     Lines:= nil
end;

procedure SortInt(var A: TIntArray; N: Integer);
var
  Gap, I, J: Integer;
  Tmp: LongInt;
begin
  Gap := N;
  while Gap > 1 do
  begin
    Gap := Gap * 10 div 13;      { Combsort-style gap sequence }
    if Gap = 9 then Gap := 11;
    if Gap < 1 then Gap := 1;
    I := 1;
    while I + Gap <= N do
    begin
      if A[I] > A[I + Gap] then
      begin
        Tmp := A[I]; A[I] := A[I + Gap]; A[I + Gap] := Tmp;
      end;
      Inc(I);
    end;
  end;
  { one final insertion pass to guarantee sortedness }
  for I := 2 to N do
  begin
    Tmp := A[I];
    J := I - 1;
    while (J >= 1) and (A[J] > Tmp) do
    begin
      A[J + 1] := A[J];
      Dec(J);
    end;
    A[J + 1] := Tmp;
  end;
end;

function CountValue(const A: TIntArray; N: Integer; Value: LongInt): LongInt;
var
  I: Integer;
  C: LongInt;
begin
  C := 0;
  for I := 1 to N do
    if A[I] = Value then Inc(C);
  CountValue := C;
end;

function MatchAt(Buffer: TCharBuffer; Pos: Integer; Sub: string): Boolean;
var
   i, len: Integer;
begin
     MatchAt:= false;
     len:= Length(Sub);
     for i:= 1 to len do
     begin
          if (Buffer[i + Pos - 1] <> Sub[i]) then
             Exit;
     end;
     MatchAt:= true;
end;

function Sum(Values: Array of LongInt; Count: Integer): LongInt;
var
  I: Integer;
  Result: LongInt;
begin
    Result:= 0;
    for I:= 0 to Count-1 do
      Inc(Result, Values[i]);
    Sum:= Result;
end;

end.
