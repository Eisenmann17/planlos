program menge_pruefen;

{ Prüft, dass Mengenangaben und die Positionszeile im Beleg stimmen.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  SysUtils, ubeleg;

procedure Erwarte(const Name, Ist, Soll: string);
begin
  if Ist <> Soll then
  begin
    WriteLn(Name, ': "', Ist, '" statt "', Soll, '"');
    Halt(1);
  end;
end;

procedure Menge(const Text, Anzeige: string; Milli: Int64);
var
  Wert: Int64;
begin
  if not MilliAusText(Text, Wert) then
  begin
    WriteLn('Menge nicht gelesen: ', Text);
    Halt(1);
  end;
  if Wert <> Milli then
  begin
    WriteLn('Menge ', Text, ' = ', Wert, ' statt ', Milli);
    Halt(1);
  end;
  Erwarte(Text, Tausenderpunkte(MilliAlsText(Wert)), Anzeige);
end;

procedure Preis(const Text, Anzeige: string; Cent: Int64);
var
  Wert: Int64;
begin
  if not CentAusText(Text, Wert) then
  begin
    WriteLn('Preis nicht gelesen: ', Text);
    Halt(1);
  end;
  if Wert <> Cent then
  begin
    WriteLn('Preis ', Text, ' = ', Wert, ' statt ', Cent);
    Halt(1);
  end;
  Erwarte(Text, Tausenderpunkte(CentAlsText(Wert)), Anzeige);
end;

var
  i: Integer;
begin
  if PositionsDatenzeile(0) <> 1 then
    Halt(1);
  if PositionsDatenzeile(1) <> 3 then
    Halt(1);
  if PositionsDatenzeile(4) <> 9 then
    Halt(1);
  for i := 0 to 20 do
    if PositionsDatenzeile(i) <> i * 2 + 1 then
      Halt(1);
  Menge('3', '3', 3000);
  Menge('8,5', '8,5', 8500);
  Menge('0,25', '0,25', 250);
  Menge('1.000,5', '1.000,5', 1000500);
  Menge('1.000', '1.000', 1000000);
  Preis('12,5', '12,50', 1250);
  Preis('1.234,50', '1.234,50', 123450);
  WriteLn('Mengen ok');
end.
