unit ubrief;

{ Briefkopf einer Belegart: Logo und zwei Schriftzüge, in Millimetern
  von der linken oberen Ecke der Seite.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

const
  { Der Briefkopf ist der Streifen oben auf der A4-Seite, bis zum
    Adressfeld, das bei 51 mm beginnt. }
  BriefSeiteMm = 210;
  BriefKopfMm = 50;
  BriefLogoXmm = 25;
  BriefLogoYmm = 8;
  BriefLogoHmm = 18;
  BriefLogoBmax = 70;
  BriefZug1Xmm = 25;
  BriefZug1Ymm = 43;
  BriefZug2Xmm = 120;
  BriefZug2Ymm = 8;
  BriefSchrift1 = 'Helvetica|7|4|000000';
  BriefSchrift2 = 'Helvetica|11|0|000000';
  BriefText1 = 'Planlos · Musterweg 1 · 12345 Musterstadt';

type
  TSchriftzug = record
    Text: string;
    X: Integer;
    Y: Integer;
    Schrift: string;
  end;

  TBriefkopf = record
    LogoId: Int64;
    LogoX: Integer;
    LogoY: Integer;
    Zug1: TSchriftzug;
    Zug2: TSchriftzug;
  end;

function BriefkopfVorgabe: TBriefkopf;
procedure LogoMass(PixelBreit, PixelHoch: Integer; out BreiteMm, HoeheMm: Single);
procedure SchriftTeile(const Schrift: string; out Name: string;
  out Groesse, Stil, Rot, Gruen, Blau: Integer);
function PdfSchriftname(const Name: string; Stil: Integer): string;
function SchriftZeilen(const Text: string): Integer;
function ZeilenAbstandMm(Groesse: Integer): Single;

implementation

function BriefkopfVorgabe: TBriefkopf;
begin
  Result := Default(TBriefkopf);
  Result.LogoX := BriefLogoXmm;
  Result.LogoY := BriefLogoYmm;
  Result.Zug1.Text := BriefText1;
  Result.Zug1.X := BriefZug1Xmm;
  Result.Zug1.Y := BriefZug1Ymm;
  Result.Zug1.Schrift := BriefSchrift1;
  Result.Zug2.X := BriefZug2Xmm;
  Result.Zug2.Y := BriefZug2Ymm;
  Result.Zug2.Schrift := BriefSchrift2;
end;

procedure LogoMass(PixelBreit, PixelHoch: Integer; out BreiteMm, HoeheMm: Single);
begin
  HoeheMm := BriefLogoHmm;
  if (PixelHoch > 0) and (PixelBreit > 0) then
    BreiteMm := HoeheMm * PixelBreit / PixelHoch
  else
    BreiteMm := HoeheMm;
  if BreiteMm > BriefLogoBmax then
  begin
    HoeheMm := HoeheMm * BriefLogoBmax / BreiteMm;
    BreiteMm := BriefLogoBmax;
  end;
end;

function Feld(const Text: string; Nummer: Integer): string;
var
  Rest, Teil: string;
  i, Nr: Integer;
begin
  Rest := Text;
  Nr := 0;
  Result := '';
  while Rest <> '' do
  begin
    i := Pos('|', Rest);
    if i = 0 then
    begin
      Teil := Rest;
      Rest := '';
    end
    else
    begin
      Teil := Copy(Rest, 1, i - 1);
      Delete(Rest, 1, i);
    end;
    if Nr = Nummer then
      Exit(Teil);
    Inc(Nr);
  end;
end;

function HexZeichen(C: Char): Integer;
begin
  case C of
    '0'..'9': Result := Ord(C) - Ord('0');
    'a'..'f': Result := Ord(C) - Ord('a') + 10;
    'A'..'F': Result := Ord(C) - Ord('A') + 10;
  else
    Result := -1;
  end;
end;

function HexByte(const Paar: string): Integer;
var
  Hoch, Tief: Integer;
begin
  Result := 0;
  if Length(Paar) < 2 then
    Exit;
  Hoch := HexZeichen(Paar[1]);
  Tief := HexZeichen(Paar[2]);
  if (Hoch < 0) or (Tief < 0) then
    Exit;
  Result := Hoch * 16 + Tief;
end;

procedure SchriftTeile(const Schrift: string; out Name: string;
  out Groesse, Stil, Rot, Gruen, Blau: Integer);
var
  Farbe: string;
begin
  Name := Trim(Feld(Schrift, 0));
  if Name = '' then
    Name := 'Helvetica';
  Groesse := StrToIntDef(Trim(Feld(Schrift, 1)), 7);
  if Groesse < 6 then
    Groesse := 6;
  if Groesse > 72 then
    Groesse := 72;
  Stil := StrToIntDef(Trim(Feld(Schrift, 2)), 0);
  Farbe := Trim(Feld(Schrift, 3));
  if Length(Farbe) < 6 then
    Farbe := '000000';
  Rot := HexByte(Copy(Farbe, 1, 2));
  Gruen := HexByte(Copy(Farbe, 3, 2));
  Blau := HexByte(Copy(Farbe, 5, 2));
end;

function PdfSchriftname(const Name: string; Stil: Integer): string;
var
  N: string;
  Fett, Kursiv: Boolean;
begin
  N := LowerCase(Name);
  Fett := (Stil and 1) <> 0;
  Kursiv := (Stil and 2) <> 0;
  if (Pos('courier', N) > 0) or (Pos('mono', N) > 0) or (Pos('consol', N) > 0) then
  begin
    if Fett and Kursiv then
      Result := 'Courier-BoldOblique'
    else if Fett then
      Result := 'Courier-Bold'
    else if Kursiv then
      Result := 'Courier-Oblique'
    else
      Result := 'Courier';
  end
  else if (Pos('times', N) > 0) or (Pos('roman', N) > 0) or (Pos('serif', N) > 0) or
    (Pos('georgia', N) > 0) or (Pos('cambria', N) > 0) or (Pos('liberation serif', N) > 0) then
  begin
    if Fett and Kursiv then
      Result := 'Times-BoldItalic'
    else if Fett then
      Result := 'Times-Bold'
    else if Kursiv then
      Result := 'Times-Italic'
    else
      Result := 'Times-Roman';
  end
  else
  begin
    if Fett and Kursiv then
      Result := 'Helvetica-BoldOblique'
    else if Fett then
      Result := 'Helvetica-Bold'
    else if Kursiv then
      Result := 'Helvetica-Oblique'
    else
      Result := 'Helvetica';
  end;
end;

function SchriftZeilen(const Text: string): Integer;
var
  i: Integer;
begin
  Result := 1;
  if Text = '' then
    Exit;
  for i := 1 to Length(Text) do
    if Text[i] = #10 then
      Inc(Result);
end;

function ZeilenAbstandMm(Groesse: Integer): Single;
begin
  Result := Groesse * 25.4 / 72 * 1.15;
  if Result < 2 then
    Result := 2;
end;

end.
