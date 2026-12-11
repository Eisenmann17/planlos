program eingang_pruefen;

{ Prüft das Einlesen von ZUGFeRD und XRechnung.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  SysUtils, ueingang, udatenbank, ubelegarttausch;

procedure Fehlschlag(const Text: string);
begin
  WriteLn(Text);
  Halt(1);
end;

procedure Pruefen(const Datei, Nummer, Lieferant, Position: string; Menge: Int64;
  Preis, Satz: Integer);
var
  Rechnung: TEingangRechnung;
  Fehler: string;
begin
  if not EingangAusDatei(Datei, Rechnung, Fehler) then
    Fehlschlag(Datei + ': ' + Fehler);
  if Rechnung.Nummer <> Nummer then
    Fehlschlag(Datei + ': Nummer ' + Rechnung.Nummer);
  if Rechnung.Lieferant <> Lieferant then
    Fehlschlag(Datei + ': Lieferant ' + Rechnung.Lieferant);
  if Length(Rechnung.Positionen) < 1 then
    Fehlschlag(Datei + ': keine Position');
  if Rechnung.Positionen[0].Text <> Position then
    Fehlschlag(Datei + ': Position ' + Rechnung.Positionen[0].Text);
  if Rechnung.Positionen[0].MengeMilli <> Menge then
    Fehlschlag(Datei + ': Menge ' + IntToStr(Rechnung.Positionen[0].MengeMilli));
  if Rechnung.Positionen[0].PreisCent <> Preis then
    Fehlschlag(Datei + ': Preis ' + IntToStr(Rechnung.Positionen[0].PreisCent));
  if Rechnung.Positionen[0].Satz <> Satz then
    Fehlschlag(Datei + ': Satz ' + IntToStr(Rechnung.Positionen[0].Satz));
end;

function Wahl(const Zusammenfassung, Bezeichnung, Kuerzel: string; Konflikt: Boolean;
  var NeuerName, NeuesKuerzel: string): TBelegartWahl;
begin
  Result := bwNeu;
end;

function Frage(const Name, UstId: string; var AdresseId: Int64): TLieferantEntscheidung;
begin
  Result := leNeu;
end;

procedure DbPruefen(const Datei: string);
var
  DB: TPlanlosDatenbank;
  Pfad, Text, Fehler: string;
  Rechnung: TEingangRechnung;
  Id: Int64;
begin
  Pfad := IncludeTrailingPathDelimiter(GetTempDir) + 'planlos-eingang.sqlite';
  if FileExists(Pfad) then
    DeleteFile(Pfad);
  DB := TPlanlosDatenbank.Create;
  PlanlosDB := DB;
  try
    DB.VerbindenSQLite(Pfad);
    DB.SchemaSicherstellen;
    if DateiEinlesen(Datei, @Frage, Text) then
      Fehlschlag('Ohne Belegart hätte der Import scheitern müssen.');
    if Pos('F4', Text) = 0 then
      Fehlschlag(Text);
    if not BelegartImportieren('belegarten/eingangsrechnung.planlos-belegart', @Wahl, Fehler) then
      Fehlschlag(Fehler);
    if not DateiEinlesen(Datei, @Frage, Text) then
      Fehlschlag(Text);
    if Pos('eingelesen', Text) = 0 then
      Fehlschlag(Text);
    Id := DB.Ganzzahl('SELECT id FROM beleg ORDER BY id DESC');
    if not FileExists(OriginalPfad(Id)) then
      Fehlschlag('Die Originaldatei fehlt am Beleg.');
    if DateiEinlesen(Datei, @Frage, Text) then
      Fehlschlag('Eine doppelte Rechnung wurde noch einmal angelegt.');
    if Pos('schon vorhanden', Text) = 0 then
      Fehlschlag(Text);
    if not EingangAusDatei(Datei, Rechnung, Fehler) then
      Fehlschlag(Fehler);
    if Rechnung.UstId <> 'DE136695976' then
      Fehlschlag('USt-IdNr. ' + Rechnung.UstId);
    if Rechnung.Faellig <> '2026-12-15' then
      Fehlschlag('Fällig ' + Rechnung.Faellig);
    if DB.Skalar('SELECT ust_id FROM adresse WHERE firma = ''Muster GmbH''') <>
      'DE136695976' then
      Fehlschlag('Die USt-IdNr. wurde nicht am Lieferanten gespeichert.');
  finally
    PlanlosDB := nil;
    DB.Free;
  end;
end;

begin
  if ParamCount < 1 then
    Fehlschlag('Aufruf: eingang_pruefen Ordner');
  Pruefen(IncludeTrailingPathDelimiter(ParamStr(1)) + 'rechnung-cii.xml',
    'ER-100', 'Muster GmbH', 'Beratung', 2000, 1000, 19);
  Pruefen(IncludeTrailingPathDelimiter(ParamStr(1)) + 'rechnung-ubl.xml',
    'UBL-200', 'Nordlicht AG', 'Kabel', 3000, 500, 19);
  Pruefen(IncludeTrailingPathDelimiter(ParamStr(1)) + 'rechnung-zugferd.pdf',
    'ER-100', 'Muster GmbH', 'Beratung', 2000, 1000, 19);
  DbPruefen(IncludeTrailingPathDelimiter(ParamStr(1)) + 'rechnung-cii.xml');
  WriteLn('EINGANG=OK');
end.
