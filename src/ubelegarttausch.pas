unit ubelegarttausch;

{ Eine Belegart als Datei. Ohne Passwörter, Benutzer, Adressen und Belege.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

const
  BelegartFormat = 1;
  PlanlosFassung = '0.26.0';

type
  TBelegartWahl = (bwAbbrechen, bwNeu, bwErsetzen, bwKopie);

  { Konflikt ist falsch bei der kurzen Übersicht. bwNeu heißt dann: weiter.
    Bei einem Konflikt fragt die Funktion nach ersetzen oder Kopie.
    NeuerName und NeuesKuerzel gelten nur für die Kopie. }
  TBelegartFrage = function(const Zusammenfassung, Bezeichnung, Kuerzel: string;
    Konflikt: Boolean; var NeuerName, NeuesKuerzel: string): TBelegartWahl;

function BelegartZusammenfassung(const Datei: string; out Text, Fehler: string): Boolean;
function BelegartExportieren(Id: Int64; const Datei: string; out Fehler: string): Boolean;
function BelegartImportieren(const Datei: string; Frage: TBelegartFrage;
  out Fehler: string): Boolean;

implementation

uses
  fpjson, jsonparser, base64, udatenbank, ugrafik;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

function KuerzelGueltig(const Wert: string): Boolean;
var
  i: Integer;
begin
  Result := Wert <> '';
  for i := 1 to Length(Wert) do
    if Pos(Wert[i], 'abcdefghijklmnopqrstuvwxyz0123456789_-') = 0 then
      Exit(False);
end;

function SpalteFrei(const Name: string): Boolean;
begin
  Result := (Name <> 'id') and (Name <> 'uuid') and (Name <> 'brief_logo_id') and
    (Name <> 'druckvorlage_id') and (Name <> 'hauptmodul_id') and
    (Name <> 'nummer_naechste');
end;

function NameSicher(const Name: string): Boolean;
var
  i: Integer;
begin
  Result := Name <> '';
  for i := 1 to Length(Name) do
    if Pos(Name[i], 'abcdefghijklmnopqrstuvwxyz0123456789_') = 0 then
      Exit(False);
end;

function JsonText(Data: TJSONData): string;
begin
  if Data = nil then
    Result := ''
  else if Data.JSONType = jtNull then
    Result := ''
  else if Data.JSONType = jtBoolean then
  begin
    if Data.AsBoolean then
      Result := '1'
    else
      Result := '0';
  end
  else
    Result := Data.AsString;
end;

function DateiText(const Datei: string; out Text, Fehler: string): Boolean;
var
  Strom: TFileStream;
  Roh: RawByteString;
begin
  Result := False;
  Text := '';
  Fehler := '';
  if not FileExists(Datei) then
  begin
    Fehler := 'Die Datei wurde nicht gefunden.';
    Exit;
  end;
  try
    Strom := TFileStream.Create(Datei, fmOpenRead or fmShareDenyNone);
    try
      if Strom.Size > 8 * 1024 * 1024 then
      begin
        Fehler := 'Die Datei ist zu groß für eine Belegart.';
        Exit;
      end;
      SetLength(Roh, Strom.Size);
      if Strom.Size > 0 then
        Strom.ReadBuffer(Roh[1], Strom.Size);
    finally
      Strom.Free;
    end;
    SetCodePage(Roh, CP_UTF8, False);
    Text := Roh;
    Result := True;
  except
    Fehler := 'Die Datei ließ sich nicht lesen.';
  end;
end;

function TextSpeichern(const Datei, Text: string; out Fehler: string): Boolean;
var
  Strom: TFileStream;
  Roh: RawByteString;
begin
  Result := False;
  Fehler := '';
  try
    Roh := Text;
    SetCodePage(Roh, CP_UTF8, False);
    Strom := TFileStream.Create(Datei, fmCreate);
    try
      if Length(Roh) > 0 then
        Strom.WriteBuffer(Roh[1], Length(Roh));
    finally
      Strom.Free;
    end;
    Result := True;
  except
    Fehler := 'Die Datei konnte nicht geschrieben werden.';
  end;
end;

function WurzelLesen(const Datei: string; out Wurzel: TJSONObject;
  out Fehler: string): Boolean;
var
  Text: string;
  Daten: TJSONData;
begin
  Result := False;
  Wurzel := nil;
  if not DateiText(Datei, Text, Fehler) then
    Exit;
  Daten := nil;
  try
    Daten := GetJSON(Text);
    if (Daten = nil) or (Daten.JSONType <> jtObject) then
    begin
      Fehler := 'Das ist keine Belegart-Datei.';
      Daten.Free;
      Exit;
    end;
    Wurzel := TJSONObject(Daten);
    if Wurzel.Get('format', 0) <> BelegartFormat then
    begin
      if Wurzel.Get('format', 0) > BelegartFormat then
        Fehler := 'Diese Datei kommt aus einer neueren Planlos-Fassung.'
      else
        Fehler := 'Das ist keine Belegart-Datei.';
      Wurzel.Free;
      Wurzel := nil;
      Exit;
    end;
    Result := True;
  except
    Daten.Free;
    Wurzel := nil;
    Fehler := 'Das ist keine Belegart-Datei.';
  end;
end;

function Objekt(Wurzel: TJSONObject; const Name: string): TJSONObject;
var
  Daten: TJSONData;
begin
  Result := nil;
  if Wurzel.Find(Name, Daten) and (Daten.JSONType = jtObject) then
    Result := TJSONObject(Daten);
end;

function Liste(Wurzel: TJSONObject; const Name: string): TJSONArray;
var
  Daten: TJSONData;
begin
  Result := nil;
  if Wurzel.Find(Name, Daten) and (Daten.JSONType = jtArray) then
    Result := TJSONArray(Daten);
end;

function Feld(Obj: TJSONObject; const Name, Vorgabe: string): string;
var
  Daten: TJSONData;
begin
  Result := Vorgabe;
  if (Obj <> nil) and Obj.Find(Name, Daten) then
    Result := JsonText(Daten);
end;

function Uebersicht(Wurzel: TJSONObject; out Text: string): Boolean;
var
  Spalten, Logo: TJSONObject;
  Teile: string;

  procedure Dazu(const Teil: string);
  begin
    if Teile <> '' then
      Teile := Teile + ', ';
    Teile := Teile + Teil;
  end;

begin
  Result := False;
  Text := '';
  Spalten := Objekt(Wurzel, 'spalten');
  if Spalten = nil then
    Exit;
  if Trim(Feld(Spalten, 'kuerzel', '')) = '' then
    Exit;
  if Trim(Feld(Spalten, 'bezeichnung', '')) = '' then
    Exit;
  Teile := 'Einstellungen';
  if Liste(Wurzel, 'rechte') <> nil then
    Dazu('Rechte');
  if Liste(Wurzel, 'felder') <> nil then
    Dazu('Felder');
  if Liste(Wurzel, 'fenster') <> nil then
    Dazu('Fenster');
  if Liste(Wurzel, 'uebernahme') <> nil then
    Dazu('Übernahme');
  if Objekt(Wurzel, 'druckvorlage') <> nil then
    Dazu('Druckvorlage');
  Dazu('Briefkopf');
  Logo := Objekt(Wurzel, 'logo');
  if (Logo <> nil) and (Trim(Feld(Logo, 'name', '')) <> '') then
    Dazu('Logo');
  Text := 'Bezeichnung: ' + Trim(Feld(Spalten, 'bezeichnung', '')) + LineEnding +
    'Kürzel: ' + Trim(Feld(Spalten, 'kuerzel', '')) + LineEnding +
    'Übernommen werden: ' + Teile + '.';
  Result := True;
end;

function BelegartZusammenfassung(const Datei: string; out Text, Fehler: string): Boolean;
var
  Wurzel: TJSONObject;
begin
  Result := False;
  Text := '';
  Fehler := '';
  if not WurzelLesen(Datei, Wurzel, Fehler) then
    Exit;
  try
    if not Uebersicht(Wurzel, Text) then
    begin
      Fehler := 'In der Datei fehlt die Belegart.';
      Exit;
    end;
    Result := True;
  finally
    Wurzel.Free;
  end;
end;

function SicherungAnlegen(out Ziel, Fehler: string): Boolean;
var
  Quelle, Kopie: TFileStream;
  Ordner, Datei: string;
begin
  Result := False;
  Ziel := '';
  Fehler := '';
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  if PlanlosDB.Art <> daSQLite then
  begin
    Fehler := 'Vor dem Import braucht es eine Sicherung. Das geht hier nur bei einer Datei auf diesem Rechner.';
    Exit;
  end;
  Datei := PlanlosDB.Pfad;
  if (Datei = '') or not FileExists(Datei) then
  begin
    Fehler := 'Die Datenbankdatei wurde nicht gefunden.';
    Exit;
  end;
  Ordner := IncludeTrailingPathDelimiter(ExtractFilePath(Datei)) + 'sicherung';
  if not DirectoryExists(Ordner) and not ForceDirectories(Ordner) then
  begin
    Fehler := 'Der Ordner für die Sicherung fehlt.';
    Exit;
  end;
  Ziel := IncludeTrailingPathDelimiter(Ordner) + 'planlos-vor-belegart-' +
    FormatDateTime('yyyymmddhhnnss', Now) + '.sqlite';
  try
    Quelle := TFileStream.Create(Datei, fmOpenRead or fmShareDenyNone);
    try
      Kopie := TFileStream.Create(Ziel, fmCreate);
      try
        Kopie.CopyFrom(Quelle, Quelle.Size);
      finally
        Kopie.Free;
      end;
    finally
      Quelle.Free;
    end;
    Result := FileExists(Ziel);
    if not Result then
      Fehler := 'Die Sicherung ist nicht angelegt worden.';
  except
    Fehler := 'Die Sicherung vor dem Import ist fehlgeschlagen.';
  end;
end;

procedure TabTeilen(const Wert: string; Ziel: TStrings);
var
  Rest, Stueck: string;
  PosTab: Integer;
begin
  Ziel.Clear;
  Rest := Wert;
  repeat
    PosTab := Pos(#9, Rest);
    if PosTab = 0 then
    begin
      Ziel.Add(Rest);
      Break;
    end;
    Stueck := Copy(Rest, 1, PosTab - 1);
    Ziel.Add(Stueck);
    Delete(Rest, 1, PosTab);
  until False;
end;

procedure ZeileAlsObjekt(const SQL: string; Parameter: TStrings; Ziel: TJSONObject);
var
  Zeile: TStringList;
  i: Integer;
begin
  Zeile := TStringList.Create;
  try
    PlanlosDB.ErsteZeile(SQL, Parameter, Zeile);
    for i := 0 to Zeile.Count - 1 do
      Ziel.Add(Zeile.Names[i], Zeile.ValueFromIndex[i]);
  finally
    Zeile.Free;
  end;
end;

function BelegartExportieren(Id: Int64; const Datei: string; out Fehler: string): Boolean;
var
  Wurzel, Spalten, Vorlage, Logo, Fenster, Element: TJSONObject;
  Rechte, Felder, FensterListe, Elemente, Ziele: TJSONArray;
  Parameter, Zeile, SpaltenNamen, Zeilen, Innen: TStringList;
  i, k: Integer;
  Kuerzel, LogoId, Daten, Art: string;
  Roh: RawByteString;
begin
  Result := False;
  Fehler := '';
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  if Id <= 0 then
  begin
    Fehler := 'Bitte zuerst eine Belegart auswählen.';
    Exit;
  end;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  SpaltenNamen := TStringList.Create;
  Zeilen := TStringList.Create;
  Innen := TStringList.Create;
  Wurzel := TJSONObject.Create;
  try
    try
      Parameter.Values['id'] := IntToStr(Id);
      PlanlosDB.ErsteZeile('SELECT kuerzel FROM modulart WHERE id = :id', Parameter, Zeile);
      Kuerzel := Zeile.Values['kuerzel'];
      if Kuerzel = '' then
      begin
        Fehler := 'Die Belegart wurde nicht gefunden.';
        Exit;
      end;
      Wurzel.Add('format', BelegartFormat);
      Wurzel.Add('programm', PlanlosFassung);
      Wurzel.Add('exportiert', FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now));
      Spalten := TJSONObject.Create;
      ZeileAlsObjekt('SELECT * FROM modulart WHERE id = :id', Parameter, Spalten);
      Wurzel.Add('uuid', Spalten.Get('uuid', ''));
      Wurzel.Add('spalten', Spalten);
      Parameter.Values['kuerzel'] := Kuerzel;
      Rechte := TJSONArray.Create;
      PlanlosDB.AlleZeilen(
        'SELECT r.bezeichnung, t.sehen, t.neu, t.aendern, t.kopieren, t.loeschen, t.drucken ' +
        'FROM rollenrecht t JOIN rolle r ON r.id = t.rolle_id ' +
        'WHERE t.zielart = ''beleg'' AND t.ziel = :kuerzel ORDER BY r.bezeichnung',
        Parameter, SpaltenNamen, Zeilen);
      for i := 0 to Zeilen.Count - 1 do
      begin
        TabTeilen(Zeilen[i], Zeile);
        if Zeile.Count < 7 then
          Continue;
        Element := TJSONObject.Create;
        Element.Add('rolle', Zeile[0]);
        Element.Add('sehen', Zeile[1]);
        Element.Add('neu', Zeile[2]);
        Element.Add('aendern', Zeile[3]);
        Element.Add('kopieren', Zeile[4]);
        Element.Add('loeschen', Zeile[5]);
        Element.Add('drucken', Zeile[6]);
        Rechte.Add(Element);
      end;
      Wurzel.Add('rechte', Rechte);
      Felder := TJSONArray.Create;
      Zeilen.Clear;
      PlanlosDB.AlleZeilen(
        'SELECT r.bezeichnung, f.element, f.zustand FROM rollenfeld f ' +
        'JOIN rolle r ON r.id = f.rolle_id WHERE f.zielart = ''beleg'' AND f.ziel = :kuerzel ' +
        'ORDER BY r.bezeichnung, f.element', Parameter, SpaltenNamen, Zeilen);
      for i := 0 to Zeilen.Count - 1 do
      begin
        TabTeilen(Zeilen[i], Zeile);
        if Zeile.Count < 3 then
          Continue;
        Element := TJSONObject.Create;
        Element.Add('rolle', Zeile[0]);
        Element.Add('element', Zeile[1]);
        Element.Add('zustand', Zeile[2]);
        Felder.Add(Element);
      end;
      Wurzel.Add('felder', Felder);
      FensterListe := TJSONArray.Create;
      Zeilen.Clear;
      PlanlosDB.AlleZeilen(
        'SELECT id, quelle_id, sql_text, sortierung, filter, kaskadiert, links, oben, ' +
        'breite, hoehe, hinweis FROM einstellung WHERE belegart = :kuerzel AND ' +
        'benutzer = ''Admin'' ORDER BY quelle_id', Parameter, SpaltenNamen, Zeilen);
      for i := 0 to Zeilen.Count - 1 do
      begin
        TabTeilen(Zeilen[i], Zeile);
        if Zeile.Count < 11 then
          Continue;
        Fenster := TJSONObject.Create;
        Fenster.Add('quelle', Zeile[1]);
        Fenster.Add('sql', Zeile[2]);
        Fenster.Add('sortierung', Zeile[3]);
        Fenster.Add('filter', Zeile[4]);
        Fenster.Add('kaskadiert', Zeile[5]);
        Fenster.Add('links', Zeile[6]);
        Fenster.Add('oben', Zeile[7]);
        Fenster.Add('breite', Zeile[8]);
        Fenster.Add('hoehe', Zeile[9]);
        Fenster.Add('hinweis', Zeile[10]);
        Elemente := TJSONArray.Create;
        Innen.Clear;
        SpaltenNamen.Clear;
        PlanlosDB.AlleZeilen(
          'SELECT element, zustand FROM einstellung_element WHERE einstellung_id = ' +
          Zeile[0] + ' ORDER BY element', nil, SpaltenNamen, Innen);
        for k := 0 to Innen.Count - 1 do
        begin
          TabTeilen(Innen[k], SpaltenNamen);
          if SpaltenNamen.Count < 2 then
            Continue;
          Element := TJSONObject.Create;
          Element.Add('element', SpaltenNamen[0]);
          Element.Add('zustand', SpaltenNamen[1]);
          Elemente.Add(Element);
        end;
        Fenster.Add('elemente', Elemente);
        FensterListe.Add(Fenster);
      end;
      Wurzel.Add('fenster', FensterListe);
      Vorlage := TJSONObject.Create;
      ZeileAlsObjekt(
        'SELECT d.kuerzel, d.bezeichnung, d.absender, d.fusszeile, d.rand_links_mm, ' +
        'd.rand_rechts_mm, d.anschrift_oben_mm, d.text_oben_mm, d.rand_unten_mm, d.layout ' +
        'FROM druckvorlage d JOIN modulart m ON m.druckvorlage_id = d.id WHERE m.id = :id',
        Parameter, Vorlage);
      if Vorlage.Count = 0 then
        Wurzel.Add('druckvorlage', TJSONNull.Create)
      else
        Wurzel.Add('druckvorlage', Vorlage);
      if Vorlage.Count = 0 then
        Vorlage.Free;
      Ziele := TJSONArray.Create;
      Zeilen.Clear;
      PlanlosDB.AlleZeilen(
        'SELECT m.kuerzel FROM folgebeleg f ' +
        'JOIN modulart m ON m.id = f.nach_modulart_id ' +
        'WHERE f.von_modulart_id = :id ORDER BY m.sortierung, m.kuerzel',
        Parameter, SpaltenNamen, Zeilen);
      for i := 0 to Zeilen.Count - 1 do
        Ziele.Add(Zeilen[i]);
      Wurzel.Add('uebernahme', Ziele);
      LogoId := Trim(PlanlosDB.SkalarMit(
        'SELECT COALESCE(brief_logo_id, 0) FROM modulart WHERE id = :id', Parameter));
      if (LogoId <> '') and (LogoId <> '0') and
         GrafikInhalt(StrToInt64Def(LogoId, 0), Art, Roh) then
      begin
        Zeile.Clear;
        Parameter.Values['logo'] := LogoId;
        PlanlosDB.ErsteZeile(
          'SELECT bezeichnung, zweck FROM grafik WHERE id = :logo', Parameter, Zeile);
        Daten := EncodeStringBase64(Roh);
        Logo := TJSONObject.Create;
        Logo.Add('name', Zeile.Values['bezeichnung']);
        Logo.Add('art', Art);
        Logo.Add('zweck', Zeile.Values['zweck']);
        Logo.Add('daten', Daten);
        Wurzel.Add('logo', Logo);
      end
      else
        Wurzel.Add('logo', TJSONNull.Create);
      Result := TextSpeichern(Datei, Wurzel.FormatJSON([], 2), Fehler);
    except
      Fehler := 'Die Belegart konnte nicht exportiert werden.';
      Result := False;
    end;
  finally
    Wurzel.Free;
    Innen.Free;
    Zeilen.Free;
    SpaltenNamen.Free;
    Zeile.Free;
    Parameter.Free;
  end;
end;

function RolleSicher(const Name: string; out Id: Int64; out Fehler: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  Id := 0;
  Fehler := '';
  if Trim(Name) = '' then
  begin
    Fehler := 'Eine Rolle in der Datei hat keinen Namen.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    try
      Parameter.Values['name'] := Trim(Name);
      Id := StrToInt64Def(PlanlosDB.SkalarMit(
        'SELECT id FROM rolle WHERE bezeichnung = :name', Parameter), 0);
      if Id > 0 then
        Exit(True);
      PlanlosDB.Ausfuehren(
        'INSERT INTO rolle (bezeichnung, beschreibung) VALUES (:name, ' +
        '''Angelegt mit einer Belegart.'')', Parameter);
      Id := StrToInt64Def(PlanlosDB.Skalar('SELECT last_insert_rowid()'), 0);
      Result := Id > 0;
      if not Result then
        Fehler := 'Die Rolle ' + Trim(Name) + ' konnte nicht angelegt werden.';
    except
      Fehler := 'Die Rolle ' + Trim(Name) + ' konnte nicht angelegt werden.';
    end;
  finally
    Parameter.Free;
  end;
end;

function BitAus(Obj: TJSONObject; const Name: string): string;
begin
  if Feld(Obj, Name, '0') = '1' then
    Result := '1'
  else
    Result := '0';
end;

procedure RechteWeg(const Kuerzel: string; ArtId: Int64);
var
  Parameter: TStringList;
begin
  Parameter := TStringList.Create;
  try
    Parameter.Values['kuerzel'] := Kuerzel;
    Parameter.Values['id'] := IntToStr(ArtId);
    PlanlosDB.Ausfuehren(
      'DELETE FROM rollenrecht WHERE zielart = ''beleg'' AND ziel = :kuerzel', Parameter);
    PlanlosDB.Ausfuehren(
      'DELETE FROM rollenfeld WHERE zielart = ''beleg'' AND ziel = :kuerzel', Parameter);
    if ArtId > 0 then
      PlanlosDB.Ausfuehren('DELETE FROM recht WHERE modulart_id = :id', Parameter);
  finally
    Parameter.Free;
  end;
end;

function RechteUebernehmen(Wurzel: TJSONObject; const Kuerzel: string; ArtId: Int64;
  out Fehler: string): Boolean;
var
  Rechte, Felder: TJSONArray;
  Eintrag: TJSONObject;
  Parameter: TStringList;
  i: Integer;
  Rolle: Int64;
  Daten: TJSONData;
begin
  Result := True;
  Fehler := '';
  Parameter := TStringList.Create;
  try
    try
      if Wurzel.Find('rechte', Daten) and (Daten.JSONType = jtArray) then
      begin
        Rechte := TJSONArray(Daten);
        for i := 0 to Rechte.Count - 1 do
        begin
          if Rechte.Items[i].JSONType <> jtObject then
            Continue;
          Eintrag := TJSONObject(Rechte.Items[i]);
          if not RolleSicher(Feld(Eintrag, 'rolle', ''), Rolle, Fehler) then
            Exit(False);
          Parameter.Clear;
          Parameter.Values['rolle'] := IntToStr(Rolle);
          Parameter.Values['kuerzel'] := Kuerzel;
          Parameter.Values['art'] := IntToStr(ArtId);
          Parameter.Values['sehen'] := BitAus(Eintrag, 'sehen');
          Parameter.Values['neu'] := BitAus(Eintrag, 'neu');
          Parameter.Values['aendern'] := BitAus(Eintrag, 'aendern');
          Parameter.Values['kopieren'] := BitAus(Eintrag, 'kopieren');
          Parameter.Values['loeschen'] := BitAus(Eintrag, 'loeschen');
          Parameter.Values['drucken'] := BitAus(Eintrag, 'drucken');
          PlanlosDB.Ausfuehren(
            'INSERT INTO rollenrecht (rolle_id, zielart, ziel, sehen, neu, aendern, ' +
            'kopieren, loeschen, drucken) VALUES (:rolle, ''beleg'', :kuerzel, :sehen, ' +
            ':neu, :aendern, :kopieren, :loeschen, :drucken)', Parameter);
          PlanlosDB.Ausfuehren(
            'INSERT INTO recht (rolle_id, modulart_id, sehen, neu, aendern, loeschen, ' +
            'drucken, kopieren) VALUES (:rolle, :art, :sehen, :neu, :aendern, :loeschen, ' +
            ':drucken, :kopieren)', Parameter);
        end;
      end;
      if Wurzel.Find('felder', Daten) and (Daten.JSONType = jtArray) then
      begin
        Felder := TJSONArray(Daten);
        for i := 0 to Felder.Count - 1 do
        begin
          if Felder.Items[i].JSONType <> jtObject then
            Continue;
          Eintrag := TJSONObject(Felder.Items[i]);
          if Trim(Feld(Eintrag, 'element', '')) = '' then
            Continue;
          if not RolleSicher(Feld(Eintrag, 'rolle', ''), Rolle, Fehler) then
            Exit(False);
          Parameter.Clear;
          Parameter.Values['rolle'] := IntToStr(Rolle);
          Parameter.Values['kuerzel'] := Kuerzel;
          Parameter.Values['element'] := Feld(Eintrag, 'element', '');
          Parameter.Values['zustand'] := Feld(Eintrag, 'zustand', 'sichtbar');
          PlanlosDB.Ausfuehren(
            'INSERT INTO rollenfeld (rolle_id, zielart, ziel, element, zustand) ' +
            'VALUES (:rolle, ''beleg'', :kuerzel, :element, :zustand)', Parameter);
        end;
      end;
    except
      Fehler := 'Die Rechte konnten nicht übernommen werden.';
      Result := False;
    end;
  finally
    Parameter.Free;
  end;
end;

function VorlageUebernehmen(Vorlage: TJSONObject; out Id: Int64; out Fehler: string): Boolean;
var
  Parameter: TStringList;
  Kuerzel: string;
begin
  Result := False;
  Id := 0;
  Fehler := '';
  Kuerzel := Trim(Feld(Vorlage, 'kuerzel', ''));
  if not KuerzelGueltig(Kuerzel) then
  begin
    Fehler := 'Die Druckvorlage hat kein gültiges Kürzel.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    try
      Parameter.Values['kuerzel'] := Kuerzel;
      Id := StrToInt64Def(PlanlosDB.SkalarMit(
        'SELECT id FROM druckvorlage WHERE kuerzel = :kuerzel', Parameter), 0);
      if (Id > 0) and (Kuerzel = 'standard') then
        Exit(True);
      Parameter.Values['id'] := IntToStr(Id);
      Parameter.Values['name'] := Feld(Vorlage, 'bezeichnung', Kuerzel);
      Parameter.Values['absender'] := Feld(Vorlage, 'absender', '');
      Parameter.Values['fuss'] := Feld(Vorlage, 'fusszeile', '');
      Parameter.Values['links'] := Feld(Vorlage, 'rand_links_mm', '25');
      Parameter.Values['rechts'] := Feld(Vorlage, 'rand_rechts_mm', '20');
      Parameter.Values['anschrift'] := Feld(Vorlage, 'anschrift_oben_mm', '45');
      Parameter.Values['text'] := Feld(Vorlage, 'text_oben_mm', '105');
      Parameter.Values['unten'] := Feld(Vorlage, 'rand_unten_mm', '20');
      Parameter.Values['layout'] := Feld(Vorlage, 'layout', '');
      if Id = 0 then
      begin
        PlanlosDB.Ausfuehren(
          'INSERT INTO druckvorlage (kuerzel, bezeichnung, absender, fusszeile, ' +
          'rand_links_mm, rand_rechts_mm, anschrift_oben_mm, text_oben_mm, ' +
          'rand_unten_mm, layout) VALUES (:kuerzel, :name, :absender, :fuss, :links, ' +
          ':rechts, :anschrift, :text, :unten, :layout)', Parameter);
        Id := StrToInt64Def(PlanlosDB.Skalar('SELECT last_insert_rowid()'), 0);
      end
      else
        PlanlosDB.Ausfuehren(
          'UPDATE druckvorlage SET bezeichnung = :name, absender = :absender, ' +
          'fusszeile = :fuss, rand_links_mm = :links, rand_rechts_mm = :rechts, ' +
          'anschrift_oben_mm = :anschrift, text_oben_mm = :text, rand_unten_mm = :unten, ' +
          'layout = :layout WHERE id = :id', Parameter);
      Result := Id > 0;
      if not Result then
        Fehler := 'Die Druckvorlage konnte nicht übernommen werden.';
    except
      Fehler := 'Die Druckvorlage konnte nicht übernommen werden.';
    end;
  finally
    Parameter.Free;
  end;
end;

function LogoUebernehmen(Logo: TJSONObject; out Id: Int64; out Fehler: string): Boolean;
var
  Parameter: TStringList;
  Name, Art, Zweck: string;
  Roh: RawByteString;
begin
  Result := False;
  Id := 0;
  Fehler := '';
  Name := Trim(Feld(Logo, 'name', ''));
  if Name = '' then
    Exit(True);
  Parameter := TStringList.Create;
  try
    Parameter.Values['name'] := Name;
    Id := StrToInt64Def(PlanlosDB.SkalarMit(
      'SELECT id FROM grafik WHERE bezeichnung = :name', Parameter), 0);
    if Id > 0 then
      Exit(True);
    Zweck := Feld(Logo, 'zweck', 'logo');
    if LowerCase(Zweck) = 'leiste' then
    begin
      Fehler := 'Das Bild gehört zur Knopfleiste, nicht zum Briefkopf.';
      Exit;
    end;
    Roh := DecodeStringBase64(Feld(Logo, 'daten', ''));
    Art := Feld(Logo, 'art', '');
    if Art = '' then
      Art := GrafikArtErkennen(Roh);
    if not GrafikSpeichern(Id, Name, Art, Roh, Fehler, 'logo') then
    begin
      if Fehler = '' then
        Fehler := 'Das Logo konnte nicht übernommen werden.';
      Exit;
    end;
    Result := True;
  finally
    Parameter.Free;
  end;
end;

procedure FensterWeg(const Kuerzel: string);
var
  Parameter: TStringList;
begin
  Parameter := TStringList.Create;
  try
    Parameter.Values['kuerzel'] := Kuerzel;
    PlanlosDB.Ausfuehren(
      'DELETE FROM einstellung_element WHERE einstellung_id IN ' +
      '(SELECT id FROM einstellung WHERE belegart = :kuerzel AND benutzer = ''Admin'')',
      Parameter);
    PlanlosDB.Ausfuehren(
      'DELETE FROM einstellung WHERE belegart = :kuerzel AND benutzer = ''Admin''',
      Parameter);
  finally
    Parameter.Free;
  end;
end;

function FensterUebernehmen(Fenster: TJSONArray; const Kuerzel: string;
  out Fehler: string): Boolean;
var
  Satz, Element: TJSONObject;
  Elemente: TJSONArray;
  Parameter: TStringList;
  i, k, Einstellung: Integer;
  Daten: TJSONData;
begin
  Result := False;
  Fehler := '';
  Parameter := TStringList.Create;
  try
    try
      FensterWeg(Kuerzel);
      for i := 0 to Fenster.Count - 1 do
      begin
        if Fenster.Items[i].JSONType <> jtObject then
          Continue;
        Satz := TJSONObject(Fenster.Items[i]);
        Parameter.Clear;
        Parameter.Values['quelle'] := Feld(Satz, 'quelle', '0');
        Parameter.Values['kuerzel'] := Kuerzel;
        Parameter.Values['sql'] := Feld(Satz, 'sql', '');
        Parameter.Values['sortierung'] := Feld(Satz, 'sortierung', '');
        Parameter.Values['filter'] := Feld(Satz, 'filter', '');
        Parameter.Values['kaskade'] := BitAus(Satz, 'kaskadiert');
        Parameter.Values['links'] := Feld(Satz, 'links', '0');
        Parameter.Values['oben'] := Feld(Satz, 'oben', '0');
        Parameter.Values['breite'] := Feld(Satz, 'breite', '0');
        Parameter.Values['hoehe'] := Feld(Satz, 'hoehe', '0');
        Parameter.Values['hinweis'] := Feld(Satz, 'hinweis', '');
        PlanlosDB.Ausfuehren(
          'INSERT INTO einstellung (quelle_id, belegart, benutzer, sql_text, sortierung, ' +
          'filter, kaskadiert, links, oben, breite, hoehe, hinweis) VALUES (:quelle, ' +
          ':kuerzel, ''Admin'', :sql, :sortierung, :filter, :kaskade, :links, :oben, ' +
          ':breite, :hoehe, :hinweis)', Parameter);
        Einstellung := StrToIntDef(PlanlosDB.Skalar('SELECT last_insert_rowid()'), 0);
        if (Einstellung > 0) and Satz.Find('elemente', Daten) and (Daten.JSONType = jtArray) then
        begin
          Elemente := TJSONArray(Daten);
          for k := 0 to Elemente.Count - 1 do
          begin
            if Elemente.Items[k].JSONType <> jtObject then
              Continue;
            Element := TJSONObject(Elemente.Items[k]);
            if Trim(Feld(Element, 'element', '')) = '' then
              Continue;
            Parameter.Clear;
            Parameter.Values['id'] := IntToStr(Einstellung);
            Parameter.Values['element'] := Feld(Element, 'element', '');
            Parameter.Values['zustand'] := Feld(Element, 'zustand', 'sichtbar');
            PlanlosDB.Ausfuehren(
              'INSERT INTO einstellung_element (einstellung_id, element, zustand) ' +
              'VALUES (:id, :element, :zustand)', Parameter);
          end;
        end;
      end;
      Result := True;
    except
      Fehler := 'Die Fenstereinstellungen konnten nicht übernommen werden.';
    end;
  finally
    Parameter.Free;
  end;
end;

function ArtSchreiben(Spalten: TJSONObject; const Uuid, Kuerzel, Bezeichnung: string;
  Vorhanden: Int64; out NeuId: Int64; out Fehler: string): Boolean;
var
  Erlaubt, Zeilen: TStringList;
  Parameter: TStringList;
  i: Integer;
  Name, Setzen, Werte, Sql: string;
  Daten: TJSONData;
begin
  Result := False;
  NeuId := 0;
  Fehler := '';
  Erlaubt := TStringList.Create;
  Zeilen := TStringList.Create;
  Parameter := TStringList.Create;
  try
    try
      PlanlosDB.AlleZeilen(
        'SELECT name FROM pragma_table_info(''modulart'')', nil, Zeilen, Erlaubt);
      Setzen := '';
      Werte := '';
      for i := 0 to Erlaubt.Count - 1 do
      begin
        Name := Erlaubt[i];
        if not NameSicher(Name) or not SpalteFrei(Name) then
          Continue;
        if not Spalten.Find(Name, Daten) then
          Continue;
        if Setzen <> '' then
        begin
          Setzen := Setzen + ', ';
          Werte := Werte + ', ';
        end;
        Setzen := Setzen + Name + ' = :' + Name;
        Werte := Werte + ':' + Name;
        if (Name = 'kuerzel') or (Name = 'bezeichnung') or (Name = 'nummernkreis') then
          Parameter.Values[Name] := Trim(JsonText(Daten))
        else
          Parameter.Values[Name] := JsonText(Daten);
      end;
      Parameter.Values['kuerzel'] := Kuerzel;
      Parameter.Values['bezeichnung'] := Bezeichnung;
      if Pos('kuerzel =', Setzen) = 0 then
      begin
        Fehler := 'In der Datei fehlt das Kürzel.';
        Exit;
      end;
      if Vorhanden > 0 then
      begin
        Parameter.Values['id'] := IntToStr(Vorhanden);
        Parameter.Values['uuid'] := Uuid;
        Sql := 'UPDATE modulart SET ' + Setzen;
        if Uuid <> '' then
          Sql := Sql + ', uuid = :uuid';
        Sql := Sql + ' WHERE id = :id';
        if PlanlosDB.Ausfuehren(Sql, Parameter) < 1 then
        begin
          Fehler := 'Die Belegart wurde nicht gespeichert.';
          Exit;
        end;
        NeuId := Vorhanden;
      end
      else
      begin
        if Uuid = '' then
          Parameter.Values['uuid'] := NeueUuid
        else
          Parameter.Values['uuid'] := Uuid;
        Werte := '';
        Setzen := '';
        for i := 0 to Erlaubt.Count - 1 do
        begin
          Name := Erlaubt[i];
          if not NameSicher(Name) or not SpalteFrei(Name) then
            Continue;
          if not Spalten.Find(Name, Daten) then
            Continue;
          if Setzen <> '' then
          begin
            Setzen := Setzen + ', ';
            Werte := Werte + ', ';
          end;
          Setzen := Setzen + Name;
          Werte := Werte + ':' + Name;
        end;
        Sql := 'INSERT INTO modulart (' + Setzen + ', uuid, nummer_naechste) VALUES (' +
          Werte + ', :uuid, 1)';
        PlanlosDB.Ausfuehren(Sql, Parameter);
        NeuId := StrToInt64Def(PlanlosDB.Skalar('SELECT last_insert_rowid()'), 0);
        if NeuId = 0 then
        begin
          Fehler := 'Die Belegart wurde nicht gespeichert.';
          Exit;
        end;
      end;
      Result := True;
    except
      Fehler := 'Die Belegart konnte nicht übernommen werden.';
    end;
  finally
    Parameter.Free;
    Zeilen.Free;
    Erlaubt.Free;
  end;
end;

function BelegartImportieren(const Datei: string; Frage: TBelegartFrage;
  out Fehler: string): Boolean;
var
  Wurzel, Spalten, Vorlage, Logo: TJSONObject;
  Fenster: TJSONArray;
  Text, Uuid, Kuerzel, Bezeichnung, Kreis, Sicherung, AltKuerzel: string;
  Wahl: TBelegartWahl;
  NameKopie, KuerzelKopie: string;
  Parameter: TStringList;
  IdNachUuid, IdNachKuerzel, Ziel, Neu, LogoId, VorlageId: Int64;
  Daten: TJSONData;
  Ersetzen: Boolean;
  i: Integer;
begin
  Result := False;
  Fehler := '';
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  if not WurzelLesen(Datei, Wurzel, Fehler) then
    Exit;
  Parameter := TStringList.Create;
  try
    try
      if not Uebersicht(Wurzel, Text) then
      begin
        Fehler := 'In der Datei fehlt die Belegart.';
        Exit;
      end;
      Spalten := Objekt(Wurzel, 'spalten');
      Kuerzel := LowerCase(Trim(Feld(Spalten, 'kuerzel', '')));
      Bezeichnung := Trim(Feld(Spalten, 'bezeichnung', ''));
      Kreis := Trim(Feld(Spalten, 'nummernkreis', ''));
      Uuid := Trim(Feld(Wurzel, 'uuid', ''));
      if Uuid = '' then
        Uuid := Trim(Feld(Spalten, 'uuid', ''));
      if not KuerzelGueltig(Kuerzel) then
      begin
        Fehler := 'Das Kürzel darf nur Kleinbuchstaben, Ziffern, Minus und Unterstrich enthalten.';
        Exit;
      end;
      if Bezeichnung = '' then
      begin
        Fehler := 'Die Belegart braucht eine Bezeichnung.';
        Exit;
      end;
      if Kreis = '' then
      begin
        Fehler := 'Die Belegart braucht einen Nummernkreis.';
        Exit;
      end;
      NameKopie := Bezeichnung + ' Kopie';
      KuerzelKopie := Kuerzel + '-kopie';
      if Assigned(Frage) then
        Wahl := Frage(Text, Bezeichnung, Kuerzel, False, NameKopie, KuerzelKopie)
      else
        Wahl := bwNeu;
      if Wahl = bwAbbrechen then
      begin
        Fehler := 'Der Import wurde abgebrochen.';
        Exit;
      end;
      Parameter.Values['uuid'] := Uuid;
      Parameter.Values['kuerzel'] := Kuerzel;
      if Uuid = '' then
        IdNachUuid := 0
      else
        IdNachUuid := StrToInt64Def(PlanlosDB.SkalarMit(
          'SELECT id FROM modulart WHERE uuid = :uuid', Parameter), 0);
      IdNachKuerzel := StrToInt64Def(PlanlosDB.SkalarMit(
        'SELECT id FROM modulart WHERE kuerzel = :kuerzel', Parameter), 0);
      if (IdNachUuid > 0) and (IdNachKuerzel > 0) and (IdNachUuid <> IdNachKuerzel) then
      begin
        Fehler := 'Die Kennung und das Kürzel gehören zu zwei verschiedenen Belegarten.';
        Exit;
      end;
      if IdNachUuid > 0 then
        Ziel := IdNachUuid
      else
        Ziel := IdNachKuerzel;
      Ersetzen := False;
      if Ziel > 0 then
      begin
        NameKopie := Bezeichnung + ' Kopie';
        KuerzelKopie := Kuerzel + '-kopie';
        if Assigned(Frage) then
          Wahl := Frage(Text, Bezeichnung, Kuerzel, True, NameKopie, KuerzelKopie)
        else
          Wahl := bwAbbrechen;
        if Wahl = bwAbbrechen then
        begin
          Fehler := 'Der Import wurde abgebrochen.';
          Exit;
        end;
        if Wahl = bwKopie then
        begin
          Bezeichnung := Trim(NameKopie);
          Kuerzel := LowerCase(Trim(KuerzelKopie));
          Uuid := NeueUuid;
          Ziel := 0;
          if not KuerzelGueltig(Kuerzel) then
          begin
            Fehler := 'Das Kürzel darf nur Kleinbuchstaben, Ziffern, Minus und Unterstrich enthalten.';
            Exit;
          end;
          if Bezeichnung = '' then
          begin
            Fehler := 'Die Belegart braucht eine Bezeichnung.';
            Exit;
          end;
          Parameter.Values['kuerzel'] := Kuerzel;
          if StrToInt64Def(PlanlosDB.SkalarMit(
            'SELECT id FROM modulart WHERE kuerzel = :kuerzel', Parameter), 0) > 0 then
          begin
            Fehler := 'Dieses Kürzel gibt es schon.';
            Exit;
          end;
        end
        else
          Ersetzen := True;
      end;
      if not SicherungAnlegen(Sicherung, Fehler) then
        Exit;
      AltKuerzel := '';
      if Ersetzen then
      begin
        Parameter.Values['id'] := IntToStr(Ziel);
        AltKuerzel := PlanlosDB.SkalarMit(
          'SELECT kuerzel FROM modulart WHERE id = :id', Parameter);
      end;
      if not ArtSchreiben(Spalten, Uuid, Kuerzel, Bezeichnung, Ziel, Neu, Fehler) then
        Exit;
      Ziel := Neu;
      Parameter.Values['id'] := IntToStr(Ziel);
      RechteWeg(Kuerzel, Ziel);
      if (AltKuerzel <> '') and (AltKuerzel <> Kuerzel) then
        RechteWeg(AltKuerzel, 0);
      if not RechteUebernehmen(Wurzel, Kuerzel, Ziel, Fehler) then
        Exit;
      if Wurzel.Find('fenster', Daten) and (Daten.JSONType = jtArray) then
      begin
        Fenster := TJSONArray(Daten);
        if (AltKuerzel <> '') and (AltKuerzel <> Kuerzel) then
          FensterWeg(AltKuerzel);
        if not FensterUebernehmen(Fenster, Kuerzel, Fehler) then
          Exit;
      end;
      if Wurzel.Find('druckvorlage', Daten) and (Daten.JSONType = jtObject) then
      begin
        Vorlage := TJSONObject(Daten);
        if not VorlageUebernehmen(Vorlage, VorlageId, Fehler) then
          Exit;
        Parameter.Values['vorlage'] := IntToStr(VorlageId);
        Parameter.Values['id'] := IntToStr(Ziel);
        PlanlosDB.Ausfuehren(
          'UPDATE modulart SET druckvorlage_id = :vorlage WHERE id = :id', Parameter);
      end;
      if Wurzel.Find('logo', Daten) then
      begin
        Parameter.Values['id'] := IntToStr(Ziel);
        if Daten.JSONType = jtObject then
        begin
          Logo := TJSONObject(Daten);
          if not LogoUebernehmen(Logo, LogoId, Fehler) then
            Exit;
          if LogoId > 0 then
          begin
            Parameter.Values['logo'] := IntToStr(LogoId);
            PlanlosDB.Ausfuehren(
              'UPDATE modulart SET brief_logo_id = :logo WHERE id = :id', Parameter);
          end;
        end
        else if Daten.JSONType = jtNull then
          PlanlosDB.Ausfuehren(
            'UPDATE modulart SET brief_logo_id = NULL WHERE id = :id', Parameter);
      end;
      if Wurzel.Find('uebernahme', Daten) and (Daten.JSONType = jtArray) then
      begin
        PlanlosDB.Ausfuehren(
          'DELETE FROM folgebeleg WHERE von_modulart_id = :id', Parameter);
        Fenster := TJSONArray(Daten);
        for i := 0 to Fenster.Count - 1 do
        begin
          Parameter.Values['ziel'] := Trim(JsonText(Fenster.Items[i]));
          if (Parameter.Values['ziel'] = '') or
             (Parameter.Values['ziel'] = Kuerzel) then
            Continue;
          PlanlosDB.Ausfuehren(
            'INSERT INTO folgebeleg (von_modulart_id, nach_modulart_id) ' +
            'SELECT :id, m.id FROM modulart m WHERE m.kuerzel = :ziel AND m.id <> :id ' +
            'AND NOT EXISTS (SELECT 1 FROM folgebeleg f WHERE f.von_modulart_id = :id ' +
            'AND f.nach_modulart_id = m.id)', Parameter);
        end;
      end;
      Result := True;
      Fehler := '';
    except
      if Sicherung <> '' then
        Fehler := 'Die Belegart konnte nicht übernommen werden. Die Sicherung liegt in ' +
          Sicherung + '.'
      else
        Fehler := 'Die Belegart konnte nicht übernommen werden.';
      Result := False;
    end;
  finally
    Parameter.Free;
    Wurzel.Free;
  end;
end;

end.
