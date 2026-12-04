program Day2;

{ --------------------------------------------------------------------
  Advent of Code 2026, Day 2 - Fulminating Farmland

  Build:  TPC -B -EBUILD -UBUILD;LIB SRC\DAYX.PAS
          (or IDE: Primary file = this, Compile->Build, Ctrl+F9)
  Input:  INPUT.TXT in the working directory
  Flow:   LoadLines (strings) -> Parse -> SolvePart1/SolvePart2
  -------------------------------------------------------------------- }


uses
    AOC, Crt;
const
     { InputFile = 'SRC\2026\INPUT2.TXT'; }
     InputFile = 'SRC\2026\INPUT2.TXT';
type
   TColorFreq = array[1..6] of Integer;
var
     { TODO: Replace Dummy with your global vars }
     RobotProgram: TCharBuffer;
     ProgramLen: Integer;

     procedure Parse;
     begin
       LoadALongLine(InputFile, RobotProgram, MaxBuffer, ProgramLen);
       if ProgramLen = 0 then
       begin
         WriteLn('No data read from ', InputFile);
         Halt(1);
       end;
       Dec(ProgramLen);
     end;

    function Distance(startChar, stopChar: Char): Integer;
    begin
      Distance := -1; { Carattere non valido o non presente in 'roygbv' }
      case startChar of
        'r': case stopChar of
               'o': Distance := 1;
               'y': Distance := 2;
               'g': Distance := 3;
               'b': Distance := 4;
               'v': Distance := 5;
               'r': Distance := 6;
             end;
        'o': case stopChar of
               'y': Distance := 1;
               'g': Distance := 2;
               'b': Distance := 3;
               'v': Distance := 4;
               'r': Distance := 5;
               'o': Distance := 6;
             end;
        'y': case stopChar of
               'g': Distance := 1;
               'b': Distance := 2;
               'v': Distance := 3;
               'r': Distance := 4;
               'o': Distance := 5;
               'y': Distance := 6;
             end;
        'g': case stopChar of
               'b': Distance := 1;
               'v': Distance := 2;
               'r': Distance := 3;
               'o': Distance := 4;
               'y': Distance := 5;
               'g': Distance := 6;
             end;
        'b': case stopChar of
               'v': Distance := 1;
               'r': Distance := 2;
               'o': Distance := 3;
               'y': Distance := 4;
               'g': Distance := 5;
               'b': Distance := 6;
             end;
        'v': case stopChar of
               'r': Distance := 1;
               'o': Distance := 2;
               'y': Distance := 3;
               'g': Distance := 4;
               'b': Distance := 5;
               'v': Distance := 6;
             end;
      end;
    end;

     function SolvePart1: LongInt;
     var
       I: Integer;
       Walked: LongInt;
     begin
          Walked := Distance('r', RobotProgram[1]);
          for I := 2 to ProgramLen - 1 do
          begin
              Walked := Walked + Distance(RobotProgram[I], RobotProgram[I+1]);
          end;
          SolvePart1:= Walked;
     end;

    function PrgMap(ch: Char): Integer;
    begin
      case ch of
        'r': PrgMap := 1;
        'o': PrgMap := 2;
        'y': PrgMap := 3;
        'g': PrgMap := 4;
        'b': PrgMap := 5;
        'v': PrgMap := 6;
      else
        PrgMap := 0
      end
    end;

    function MaxDistance(Curr: Char; var Freq: TColorFreq): Char;
    var
      I, D, MaxD: Integer;
      C: Char;
    begin
      MaxD := -1;
      MaxDistance := #0;

      for I := 1 to 6 do
      begin
        case I of
          1: C := 'r';
          2: C := 'o';
          3: C := 'y';
          4: C := 'g';
          5: C := 'b';
          6: C := 'v';
        end;

        if Freq[I] > 0 then
        begin
          D := Distance(Curr, C);
          if D > MaxD then
          begin
            MaxD := D;
            MaxDistance := C;
          end
        end
      end
    end;

    { 5935 }
    function SolvePart2: LongInt;
    var
      Freq: TColorFreq;
      I: Integer;
      Walked: LongInt;
      Curr, Next: Char;
    begin
      FillChar(Freq, SizeOf(Freq), 0);
      for I := 1 to ProgramLen do
        Inc(Freq[PrgMap(RobotProgram[I])]);

      Walked := 0;
      Curr := 'r';
      repeat
        Next := MaxDistance(Curr, Freq);
        if Next <> #0 then
        begin
          Walked := Walked + Distance(Curr, Next);
          Dec(Freq[PrgMap(Next)]);
          Curr := Next;
        end
      until Next = #0;
      SolvePart2 := Walked;
    end;
begin
  ClrScr;

  Parse;

  WriteLn('Part 1: ', SolvePart1);
  WriteLn('Part 2: ', SolvePart2);

  ReadKey;   { hold the DOSBox window }
end.
