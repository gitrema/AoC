program Day1;

{ --------------------------------------------------------------------
  Advent of Code 2026, Day 1 - Dusty Shed

  Build:  TPC -B -EBUILD -UBUILD;LIB SRC\DAYX.PAS
          (or IDE: Primary file = this, Compile->Build, Ctrl+F9)
  Input:  INPUT.TXT in the working directory
  Flow:   LoadLines (strings) -> Parse -> SolvePart1/SolvePart2
  -------------------------------------------------------------------- }


uses
    AOC, Crt;
const
     InputFile = 'SRC\INPUT1-2.TXT';
type
     TIDCommon = record
       ID: Integer;
       Count: Integer;
     end;
var
     IDs: TIntArray;
     Count: Integer;

     procedure Parse;
     var
       Lines: PLineArray;   { raw input, one string per line }
       I, Code, ID: Integer;
     begin
       LoadLines(InputFile, Lines, Count);
       if Count = 0 then
       begin
         WriteLn('No data read from ', InputFile);
         Halt(1);
       end;

       for I := 1 to Count do
       begin
           Val(Lines^[I]^, ID, Code);
           if Code <> 0 then
           begin
              WriteLn('Parsing error on line', I);
              Halt(1);
           end;
           IDs[I] := ID;
       end;
       SortInt(IDs, Count);

       FreeLines(Lines, Count);
     end;

     procedure InsertSort(var Vect: Array of TIDCommon; Number: TIDCommon; Asc: Boolean);
     var
       J: Integer;
     begin
       { Array passed to a procedure/function are always zero-based }
       J := 2;
       while (J >= 0) and
          (((Number.Count < Vect[J].Count) and Asc) or
           ((Number.Count > Vect[J].Count) and not Asc))
          do
       begin
         Vect[J + 1] := Vect[J];
         Dec(J);
       end;
       Vect[J + 1].Count := Number.Count;
       Vect[J + 1].ID := Number.ID;
     end;

     function SolvePart1: LongInt;
     var
       I: Integer;
       IDCommon: Array[1..4] of TIDCommon;
       Value: LongInt;
       Common: TIDCommon;
     begin
          IDCommon[1].Count := 0;
          IDCommon[2].Count := 0;
          IDCommon[3].Count := 0;
          Common.ID := IDs[1];
          Common.Count := 1;
          for I := 2 to Count do
          begin
             if Common.ID <> IDs[I] then
             begin
               InsertSort(IDCommon, Common, False);
               Common.ID := IDs[I];
               Common.Count := 1;
             end
             else
               Inc(Common.Count);
          end;
          InsertSort(IDCommon, Common, False);
          Value := 1;
          for I := 1 to 3 do
             Value := Value * IDCommon[I].ID;
          SolvePart1:= Value;
     end;

     function SolvePart2: LongInt;
     const
       MAXINT = 32767;
     var
       I: Integer;
       IDCommon: Array[1..4] of TIDCommon;
       Value: LongInt;
       Common: TIDCommon;
     begin
          IDCommon[1].Count := MAXINT;
          IDCommon[2].Count := MAXINT;
          IDCommon[3].Count := MAXINT;
          Common.ID := IDs[1];
          Common.Count := 1;
          for I := 2 to Count do
          begin
              if Common.ID <> IDs[I] then
              begin
                InsertSort(IDCommon, Common, True);
                Common.ID := IDs[I];
                Common.Count := 1;
              end
              else
                Inc(Common.Count);
          end;
          InsertSort(IDCommon, Common, True);
          Value := 1;
          for I := 1 to 3 do
             Value := Value * IDCommon[I].ID;
          SolvePart2:= Value;
     end;
begin
  ClrScr;

  Parse;

  WriteLn('Part 1: ', SolvePart1);
  WriteLn('Part 2: ', SolvePart2);

  ReadKey;   { hold the DOSBox window }
end.