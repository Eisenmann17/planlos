unit uki;

{ KI-Zugang. Der Schlüssel liegt nur in der lokalen Datenbank,
  nie im Belegart-Export und nie in einer Meldung.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

const
  KiSimulation = 'simulation';
  KiKeiner = 'keiner';

type
  TKiZugang = record
    Anbieter: string;
    Adresse: string;
    Modell: string;
    Schluessel: string;
  end;

function KiAnbieterNormal(const Wert: string): string;
function KiZugangLaden(out Zugang: TKiZugang): Boolean;
function KiZugangSpeichern(const Zugang: TKiZugang; out Fehler: string): Boolean;
{ Leere Anweisung ergibt keinen Text. Die Simulation beantwortet Hilfe-Fragen
  und nennt sonst Anweisung und Fenster. Jeder andere Anbieter bleibt lokal. }
function KiMeldung(const Anbieter, Herkunft, Anweisung: string): string;
{ Weg einer Auswahlliste, zum Beispiel Angebot > Feld Projekt > Projekt aussuchen. }
function KiAuswahlWeg(const Ort, Feld, Liste: string): string;

implementation

uses
  udatenbank, ukihilfe;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

function LeerZugang: TKiZugang;
begin
  Result := Default(TKiZugang);
  Result.Anbieter := KiSimulation;
end;

function KiAnbieterNormal(const Wert: string): string;
begin
  if LowerCase(Trim(Wert)) = KiSimulation then
    Result := KiSimulation
  else
    Result := KiKeiner;
end;

function KiZugangLaden(out Zugang: TKiZugang): Boolean;
var
  Zeile: TStringList;
begin
  Zugang := LeerZugang;
  Result := False;
  if not Bereit then
    Exit;
  Zeile := TStringList.Create;
  try
    PlanlosDB.ErsteZeile(
      'SELECT anbieter, adresse, modell, schluessel FROM ki_zugang WHERE id = 1',
      nil, Zeile);
    if Zeile.Count = 0 then
      Exit;
    Zugang.Anbieter := KiAnbieterNormal(Zeile.Values['anbieter']);
    Zugang.Adresse := Zeile.Values['adresse'];
    Zugang.Modell := Zeile.Values['modell'];
    Zugang.Schluessel := Zeile.Values['schluessel'];
    Result := True;
  finally
    Zeile.Free;
  end;
end;

function KiZugangSpeichern(const Zugang: TKiZugang; out Fehler: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  Fehler := '';
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['anbieter'] := KiAnbieterNormal(Zugang.Anbieter);
    Parameter.Values['adresse'] := Trim(Zugang.Adresse);
    Parameter.Values['modell'] := Trim(Zugang.Modell);
    Parameter.Values['schluessel'] := Zugang.Schluessel;
    if PlanlosDB.Ausfuehren(
      'UPDATE ki_zugang SET anbieter = :anbieter, adresse = :adresse, ' +
      'modell = :modell, schluessel = :schluessel WHERE id = 1', Parameter) < 1 then
      Fehler := 'Der KI-Zugang wurde nicht gespeichert.'
    else
      Result := True;
  finally
    Parameter.Free;
  end;
end;

function KiAuswahlWeg(const Ort, Feld, Liste: string): string;
begin
  Result := Trim(Ort);
  if Trim(Feld) <> '' then
  begin
    if Result <> '' then
      Result := Result + ' > ';
    Result := Result + 'Feld ' + Trim(Feld);
  end;
  if Trim(Liste) <> '' then
  begin
    if Result <> '' then
      Result := Result + ' > ';
    Result := Result + Trim(Liste);
  end;
end;

function KiMeldung(const Anbieter, Herkunft, Anweisung: string): string;
var
  Text: string;
begin
  Text := Trim(Anweisung);
  if Text = '' then
    Exit('');
  if KiAnbieterNormal(Anbieter) = KiSimulation then
  begin
    Result := KiHilfeAntwort(Herkunft, Text);
    if Result = '' then
      Result := 'Simulation: Anweisung „' + Text + '“ aus Fenster „' + Herkunft + '“.' +
        LineEnding + KiHilfeHinweis;
  end
  else
    Result := 'Kein KI-Anbieter ist eingestellt.';
end;

end.
