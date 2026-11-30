unit ufensterdaten;

{ Gespeicherte Fensterstellung je Fenster und Aufrufkontext.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

type
  TFensterSatz = record
    Id: Int64;
    Fenster: string;
    Kontext: string;
    Links: Integer;
    Oben: Integer;
    Breite: Integer;
    Hoehe: Integer;
    Spalten: string;
    Sortierung: string;
    Filter: string;
    SqlText: string;
    { name=0 blendet einen Knopf aus. Leer heißt: alle Knöpfe sichtbar. }
    Knoepfe: string;
    HatSatz: Boolean;
  end;

function FensterLesen(const Fenster, Kontext: string; out Satz: TFensterSatz): Boolean;
function FensterWirksam(const Fenster, Kontext: string; out Satz: TFensterSatz): Boolean;
function FensterSpeichern(var Satz: TFensterSatz; out Fehler: string;
  PruefeSql: Boolean = True): Boolean;
{ Legt den Satz an, wenn er fehlt. Übernimmt dann Spalten, Sortierung,
  Filter und Abfrage aus der allgemeinen Vorgabe des Fensters. }
function FensterMitVorgabe(const Fenster, Kontext: string;
  Links, Oben, Breite, Hoehe: Integer; out Satz: TFensterSatz;
  out Fehler: string): Boolean;
procedure FensterAlle(Ziel: TStrings);
function FensterLoeschen(Id: Int64; out Fehler: string): Boolean;
{ Standard ist sichtbar. Nur ein Eintrag name=0 in knoepfe blendet aus. }
function KnopfSichtbar(const Fenster, Kontext, Name: string): Boolean;
{ '', sichtbar, unsichtbar oder ausgegraut. Leer heißt: kein Eintrag. }
function ElementZustand(const Fenster, Kontext, Element: string): string;
procedure ElementeSchreiben(const Fenster, Kontext: string; Elemente: TStrings);
{ Eine Zeile setzen, ohne die übrigen Elemente zu löschen. auf/zu für Klappen. }
procedure ElementSetzen(const Fenster, Kontext, Element, Zustand: string);
{ Mindesthöhe der Positionstext-Zeile im Beleg. Standard ist 3. }
function TextzeilenLesen(const Fenster, Kontext: string): Integer;
procedure TextzeilenSchreiben(const Fenster, Kontext: string; Zeilen: Integer);
procedure FensterSicher(const Fenster, Kontext: string);
function BriefkopfStandard: Int64;
function BriefkopfLesen(Id: Int64; out Absender, Fusszeile: string): Boolean;
function BriefkopfDaten(Id: Int64; out Bezeichnung, Absender, Fusszeile: string;
  out GrafikId: Int64; out IstStandard: Boolean): Boolean;
function BriefkopfSpeichern(var Id: Int64; const Bezeichnung, Absender,
  Fusszeile: string; GrafikId: Int64; IstStandard: Boolean;
  out Fehler: string): Boolean;
function BriefkopfLoeschen(Id: Int64; out Fehler: string): Boolean;
procedure BriefkoepfeHolen(Namen, Nummern: TStrings);

implementation

uses
  udatenbank;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

procedure ZeileLesen(Zeile: TStrings; out Satz: TFensterSatz);
begin
  Satz := Default(TFensterSatz);
  Satz.Id := StrToInt64Def(Zeile.Values['id'], 0);
  Satz.Fenster := Zeile.Values['fenster'];
  Satz.Kontext := Zeile.Values['kontext'];
  Satz.Links := StrToIntDef(Zeile.Values['links'], 0);
  Satz.Oben := StrToIntDef(Zeile.Values['oben'], 0);
  Satz.Breite := StrToIntDef(Zeile.Values['breite'], 0);
  Satz.Hoehe := StrToIntDef(Zeile.Values['hoehe'], 0);
  Satz.Spalten := Zeile.Values['spalten'];
  Satz.Sortierung := Zeile.Values['sortierung'];
  Satz.Filter := Zeile.Values['filter'];
  Satz.SqlText := Zeile.Values['sql_text'];
  Satz.Knoepfe := Zeile.Values['knoepfe'];
  Satz.HatSatz := Satz.Id > 0;
end;

function FensterLesen(const Fenster, Kontext: string; out Satz: TFensterSatz): Boolean;
var
  Parameter, Zeile: TStringList;
begin
  Result := False;
  Satz := Default(TFensterSatz);
  Satz.Fenster := Fenster;
  Satz.Kontext := Kontext;
  if not Bereit then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['fenster'] := Fenster;
    Parameter.Values['kontext'] := Kontext;
    PlanlosDB.ErsteZeile(
      'SELECT id, fenster, kontext, links, oben, breite, hoehe, spalten, ' +
      'sortierung, filter, sql_text, knoepfe FROM fenstereinstellung ' +
      'WHERE fenster = :fenster AND kontext = :kontext', Parameter, Zeile);
    if Zeile.Values['id'] = '' then
      Exit;
    ZeileLesen(Zeile, Satz);
    Result := True;
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

function FensterWirksam(const Fenster, Kontext: string; out Satz: TFensterSatz): Boolean;
var
  Allgemein: TFensterSatz;
begin
  Result := FensterLesen(Fenster, Kontext, Satz);
  if Result then
    Exit;
  if (Kontext <> '') and FensterLesen(Fenster, '', Allgemein) then
  begin
    Satz := Allgemein;
    Satz.Kontext := Kontext;
    Satz.HatSatz := False;
    Satz.Id := 0;
    Result := True;
  end;
end;

function FensterSpeichern(var Satz: TFensterSatz; out Fehler: string;
  PruefeSql: Boolean): Boolean;
var
  Parameter: TStringList;
  Bisher: TFensterSatz;
begin
  Result := False;
  Fehler := '';
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  if PruefeSql and (Trim(Satz.SqlText) <> '') then
    if not PlanlosDB.AbfragePruefen(Satz.SqlText, Fehler) then
    begin
      Fehler := 'Die Abfrage gilt nicht. Es bleibt die eingebaute Vorgabe.' +
        LineEnding + Fehler;
      Exit;
    end;
  if Trim(Satz.Fenster) = '' then
  begin
    Fehler := 'Das Fenster hat keinen Namen.';
    Exit;
  end;
  if FensterLesen(Satz.Fenster, Satz.Kontext, Bisher) then
  begin
    Satz.Id := Bisher.Id;
    if not PruefeSql then
      Satz.SqlText := Bisher.SqlText;
  end
  else
    Satz.Id := 0;
  Parameter := TStringList.Create;
  try
    try
      if Satz.Id > 0 then
      begin
        Parameter.Values['links'] := IntToStr(Satz.Links);
        Parameter.Values['oben'] := IntToStr(Satz.Oben);
        Parameter.Values['breite'] := IntToStr(Satz.Breite);
        Parameter.Values['hoehe'] := IntToStr(Satz.Hoehe);
        Parameter.Values['spalten'] := Satz.Spalten;
        Parameter.Values['sortierung'] := Satz.Sortierung;
        Parameter.Values['filter'] := Satz.Filter;
        Parameter.Values['sql'] := Satz.SqlText;
        Parameter.Values['knoepfe'] := Satz.Knoepfe;
        Parameter.Values['id'] := IntToStr(Satz.Id);
        if PlanlosDB.Ausfuehren(
          'UPDATE fenstereinstellung SET links = :links, oben = :oben, ' +
          'breite = :breite, hoehe = :hoehe, spalten = :spalten, ' +
          'sortierung = :sortierung, filter = :filter, sql_text = :sql, ' +
          'knoepfe = :knoepfe WHERE id = :id',
          Parameter) < 1 then
          Satz.Id := 0;
      end;
      if Satz.Id = 0 then
      begin
        Parameter.Clear;
        Parameter.Values['fenster'] := Satz.Fenster;
        Parameter.Values['kontext'] := Satz.Kontext;
        Parameter.Values['links'] := IntToStr(Satz.Links);
        Parameter.Values['oben'] := IntToStr(Satz.Oben);
        Parameter.Values['breite'] := IntToStr(Satz.Breite);
        Parameter.Values['hoehe'] := IntToStr(Satz.Hoehe);
        Parameter.Values['spalten'] := Satz.Spalten;
        Parameter.Values['sortierung'] := Satz.Sortierung;
        Parameter.Values['filter'] := Satz.Filter;
        Parameter.Values['sql'] := Satz.SqlText;
        Parameter.Values['knoepfe'] := Satz.Knoepfe;
        PlanlosDB.Ausfuehren(
          'INSERT INTO fenstereinstellung (fenster, kontext, links, oben, breite, ' +
          'hoehe, spalten, sortierung, filter, sql_text, knoepfe) VALUES (:fenster, ' +
          ':kontext, :links, :oben, :breite, :hoehe, :spalten, :sortierung, :filter, ' +
          ':sql, :knoepfe)',
          Parameter);
        Satz.Id := StrToInt64Def(PlanlosDB.Skalar('SELECT last_insert_rowid()'), 0);
      end;
      Satz.HatSatz := Satz.Id > 0;
      Result := Satz.HatSatz;
      if not Result then
        Fehler := 'Die Fenstereinstellung wurde nicht gespeichert.';
    except
      on E: Exception do
      begin
        PlanlosDB.TransaktionAbbrechen;
        if Pos('not found', LowerCase(E.Message)) > 0 then
          Fehler := 'Die Fenstereinstellung wurde nicht gefunden.'
        else
          Fehler := E.Message;
        Result := False;
      end;
    end;
  finally
    Parameter.Free;
  end;
end;

function FensterMitVorgabe(const Fenster, Kontext: string;
  Links, Oben, Breite, Hoehe: Integer; out Satz: TFensterSatz;
  out Fehler: string): Boolean;
var
  Allgemein: TFensterSatz;
begin
  Fehler := '';
  if FensterLesen(Fenster, Kontext, Satz) then
  begin
    Satz.Links := Links;
    Satz.Oben := Oben;
    Satz.Breite := Breite;
    Satz.Hoehe := Hoehe;
    Result := FensterSpeichern(Satz, Fehler, False);
    Exit;
  end;
  Satz := Default(TFensterSatz);
  Satz.Fenster := Fenster;
  Satz.Kontext := Kontext;
  Satz.Links := Links;
  Satz.Oben := Oben;
  Satz.Breite := Breite;
  Satz.Hoehe := Hoehe;
  if (Kontext <> '') and FensterLesen(Fenster, '', Allgemein) then
  begin
    Satz.Spalten := Allgemein.Spalten;
    Satz.Sortierung := Allgemein.Sortierung;
    Satz.Filter := Allgemein.Filter;
    Satz.SqlText := Allgemein.SqlText;
    Satz.Knoepfe := Allgemein.Knoepfe;
  end;
  Result := FensterSpeichern(Satz, Fehler, False);
end;

procedure FensterAlle(Ziel: TStrings);
var
  Spalten, Zeilen: TStringList;
begin
  Ziel.Clear;
  if not Bereit then
    Exit;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT id, fenster, kontext, sql_text FROM fenstereinstellung ' +
      'ORDER BY fenster, kontext, id', nil, Spalten, Zeilen);
    Ziel.Assign(Zeilen);
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

function FensterLoeschen(Id: Int64; out Fehler: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  Fehler := '';
  if not Bereit or (Id <= 0) then
  begin
    Fehler := 'Die Fenstereinstellung wurde nicht gefunden.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Id);
    Result := PlanlosDB.Ausfuehren(
      'DELETE FROM fenstereinstellung WHERE id = :id', Parameter) > 0;
    if not Result then
      Fehler := 'Die Fenstereinstellung wurde nicht gefunden.';
  finally
    Parameter.Free;
  end;
end;

function ElementZustand(const Fenster, Kontext, Element: string): string;
var
  Satz: TFensterSatz;
  Parameter, Zeile: TStringList;
begin
  Result := '';
  if (Element = '') or not FensterLesen(Fenster, Kontext, Satz) then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Satz.Id);
    Parameter.Values['element'] := Element;
    PlanlosDB.ErsteZeile(
      'SELECT zustand FROM fensterelement WHERE einstellung_id = :id ' +
      'AND element = :element', Parameter, Zeile);
    Result := Zeile.Values['zustand'];
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

function TextzeilenLesen(const Fenster, Kontext: string): Integer;
var
  Parameter, Zeile: TStringList;
begin
  Result := 3;
  if not Bereit then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['fenster'] := Fenster;
    Parameter.Values['kontext'] := Kontext;
    PlanlosDB.ErsteZeile(
      'SELECT textzeilen FROM fenstereinstellung ' +
      'WHERE fenster = :fenster AND kontext = :kontext', Parameter, Zeile);
    Result := StrToIntDef(Zeile.Values['textzeilen'], 3);
  finally
    Zeile.Free;
    Parameter.Free;
  end;
  if Result < 1 then
    Result := 3;
end;

procedure TextzeilenSchreiben(const Fenster, Kontext: string; Zeilen: Integer);
var
  Parameter: TStringList;
begin
  if not Bereit then
    Exit;
  if Zeilen < 1 then
    Zeilen := 3;
  if Zeilen > 30 then
    Zeilen := 30;
  FensterSicher(Fenster, Kontext);
  Parameter := TStringList.Create;
  try
    Parameter.Values['zeilen'] := IntToStr(Zeilen);
    Parameter.Values['fenster'] := Fenster;
    Parameter.Values['kontext'] := Kontext;
    PlanlosDB.Ausfuehren(
      'UPDATE fenstereinstellung SET textzeilen = :zeilen ' +
      'WHERE fenster = :fenster AND kontext = :kontext', Parameter);
  finally
    Parameter.Free;
  end;
end;

procedure ElementSetzen(const Fenster, Kontext, Element, Zustand: string);
var
  Satz: TFensterSatz;
  Fehler: string;
  Parameter: TStringList;
begin
  if (Element = '') or ((Zustand <> 'auf') and (Zustand <> 'zu') and
     (Zustand <> 'sichtbar') and (Zustand <> 'unsichtbar') and
     (Zustand <> 'ausgegraut')) then
    Exit;
  FensterSicher(Fenster, Kontext);
  if not FensterLesen(Fenster, Kontext, Satz) then
  begin
    if not FensterMitVorgabe(Fenster, Kontext, 0, 0, 0, 0, Satz, Fehler) then
      Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Satz.Id);
    Parameter.Values['element'] := Element;
    Parameter.Values['zustand'] := Zustand;
    if PlanlosDB.Ausfuehren(
      'UPDATE fensterelement SET zustand = :zustand WHERE einstellung_id = :id ' +
      'AND element = :element', Parameter) < 1 then
      PlanlosDB.Ausfuehren(
        'INSERT INTO fensterelement (einstellung_id, element, zustand) ' +
        'VALUES (:id, :element, :zustand)', Parameter);
  finally
    Parameter.Free;
  end;
end;

procedure ElementeSchreiben(const Fenster, Kontext: string; Elemente: TStrings);
var
  Satz: TFensterSatz;
  Fehler: string;
  Parameter: TStringList;
  i, Gleich: Integer;
  Paar, Name, Wert: string;
begin
  FensterSicher(Fenster, Kontext);
  if not FensterLesen(Fenster, Kontext, Satz) then
  begin
    if not FensterMitVorgabe(Fenster, Kontext, 0, 0, 0, 0, Satz, Fehler) then
      Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Satz.Id);
    PlanlosDB.Ausfuehren(
      'DELETE FROM fensterelement WHERE einstellung_id = :id ' +
      'AND zustand NOT IN (''auf'', ''zu'')', Parameter);
    if Elemente = nil then
      Exit;
    for i := 0 to Elemente.Count - 1 do
    begin
      Paar := Elemente[i];
      Gleich := Pos('=', Paar);
      if Gleich < 2 then
        Continue;
      Name := Copy(Paar, 1, Gleich - 1);
      Wert := Copy(Paar, Gleich + 1, MaxInt);
      if (Wert <> 'sichtbar') and (Wert <> 'unsichtbar') and
         (Wert <> 'ausgegraut') then
        Wert := 'sichtbar';
      Parameter.Clear;
      Parameter.Values['id'] := IntToStr(Satz.Id);
      Parameter.Values['element'] := Name;
      Parameter.Values['zustand'] := Wert;
      PlanlosDB.Ausfuehren(
        'INSERT INTO fensterelement (einstellung_id, element, zustand) ' +
        'VALUES (:id, :element, :zustand)', Parameter);
    end;
  finally
    Parameter.Free;
  end;
end;

procedure FensterSicher(const Fenster, Kontext: string);
var
  Satz: TFensterSatz;
  Fehler: string;
begin
  if FensterLesen(Fenster, Kontext, Satz) then
    Exit;
  FensterMitVorgabe(Fenster, Kontext, 0, 0, 0, 0, Satz, Fehler);
end;

function KnopfSichtbar(const Fenster, Kontext, Name: string): Boolean;
var
  Satz: TFensterSatz;
  Liste: TStringList;
  i: Integer;
  Zustand: string;
begin
  Result := True;
  if Name = '' then
    Exit;
  Zustand := ElementZustand(Fenster, Kontext, Name);
  if Zustand = 'unsichtbar' then
    Exit(False);
  if (Zustand = 'sichtbar') or (Zustand = 'ausgegraut') then
    Exit(True);
  if not FensterWirksam(Fenster, Kontext, Satz) then
    Exit;
  if Trim(Satz.Knoepfe) = '' then
    Exit;
  Liste := TStringList.Create;
  try
    Liste.StrictDelimiter := True;
    Liste.Delimiter := ';';
    Liste.DelimitedText := Satz.Knoepfe;
    for i := 0 to Liste.Count - 1 do
      if CompareText(Liste.Names[i], Name) = 0 then
        Exit(Liste.ValueFromIndex[i] <> '0');
  finally
    Liste.Free;
  end;
end;

function BriefkopfStandard: Int64;
begin
  Result := 0;
  if not Bereit then
    Exit;
  Result := PlanlosDB.Ganzzahl(
    'SELECT id FROM briefkopf WHERE standard = 1 ORDER BY id LIMIT 1');
  if Result = 0 then
    Result := PlanlosDB.Ganzzahl('SELECT id FROM briefkopf ORDER BY id LIMIT 1');
end;

function BriefkopfLesen(Id: Int64; out Absender, Fusszeile: string): Boolean;
var
  Parameter, Zeile: TStringList;
begin
  Result := False;
  Absender := '';
  Fusszeile := '';
  if not Bereit or (Id <= 0) then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Id);
    PlanlosDB.ErsteZeile(
      'SELECT absender, fusszeile FROM briefkopf WHERE id = :id', Parameter, Zeile);
    if Zeile.Count = 0 then
      Exit;
    Absender := Zeile.Values['absender'];
    Fusszeile := Zeile.Values['fusszeile'];
    Result := True;
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

function BriefkopfDaten(Id: Int64; out Bezeichnung, Absender, Fusszeile: string;
  out GrafikId: Int64; out IstStandard: Boolean): Boolean;
var
  Parameter, Zeile: TStringList;
begin
  Result := False;
  Bezeichnung := '';
  Absender := '';
  Fusszeile := '';
  GrafikId := 0;
  IstStandard := False;
  if not Bereit or (Id <= 0) then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Id);
    PlanlosDB.ErsteZeile(
      'SELECT bezeichnung, absender, fusszeile, grafik_id, standard ' +
      'FROM briefkopf WHERE id = :id', Parameter, Zeile);
    if Zeile.Count = 0 then
      Exit;
    Bezeichnung := Zeile.Values['bezeichnung'];
    Absender := Zeile.Values['absender'];
    Fusszeile := Zeile.Values['fusszeile'];
    GrafikId := StrToInt64Def(Zeile.Values['grafik_id'], 0);
    IstStandard := Zeile.Values['standard'] = '1';
    Result := True;
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

function BriefkopfSpeichern(var Id: Int64; const Bezeichnung, Absender,
  Fusszeile: string; GrafikId: Int64; IstStandard: Boolean;
  out Fehler: string): Boolean;
var
  Parameter: TStringList;
  Name: string;
begin
  Result := False;
  Fehler := '';
  Name := Trim(Bezeichnung);
  if Name = '' then
  begin
    Fehler := 'Der Briefkopf braucht einen Namen.';
    Exit;
  end;
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    try
      if IstStandard then
        PlanlosDB.Ausfuehren('UPDATE briefkopf SET standard = 0', nil);
      Parameter.Values['name'] := Name;
      Parameter.Values['absender'] := Absender;
      Parameter.Values['fuss'] := Fusszeile;
      if GrafikId > 0 then
        Parameter.Values['grafik'] := IntToStr(GrafikId)
      else
        Parameter.Values['grafik'] := '0';
      if IstStandard then
        Parameter.Values['standard'] := '1'
      else
        Parameter.Values['standard'] := '0';
      if Id = 0 then
      begin
        PlanlosDB.Ausfuehren(
          'INSERT INTO briefkopf (bezeichnung, absender, fusszeile, grafik_id, standard) ' +
          'VALUES (:name, :absender, :fuss, NULLIF(:grafik, ''0''), :standard)',
          Parameter);
        Id := StrToInt64Def(PlanlosDB.Skalar('SELECT last_insert_rowid()'), 0);
      end
      else
      begin
        Parameter.Values['id'] := IntToStr(Id);
        if PlanlosDB.Ausfuehren(
          'UPDATE briefkopf SET bezeichnung = :name, absender = :absender, ' +
          'fusszeile = :fuss, grafik_id = NULLIF(:grafik, ''0''), standard = :standard ' +
          'WHERE id = :id', Parameter) < 1 then
        begin
          Fehler := 'Der Briefkopf wurde nicht gefunden.';
          Exit;
        end;
      end;
      Result := Id > 0;
      if not Result then
        Fehler := 'Der Briefkopf wurde nicht gespeichert.';
    except
      on E: Exception do
      begin
        PlanlosDB.TransaktionAbbrechen;
        if Pos('UNIQUE', UpperCase(E.Message)) > 0 then
          Fehler := 'Diesen Namen gibt es schon.'
        else
          Fehler := E.Message;
      end;
    end;
  finally
    Parameter.Free;
  end;
end;

function BriefkopfLoeschen(Id: Int64; out Fehler: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  Fehler := '';
  if not Bereit or (Id <= 0) then
    Exit;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Id);
    if PlanlosDB.Ganzzahl(
      'SELECT COUNT(*) FROM beleg WHERE briefkopf_id = ' + IntToStr(Id)) > 0 then
    begin
      Fehler := 'Der Briefkopf wird von Belegen verwendet.';
      Exit;
    end;
    Result := PlanlosDB.Ausfuehren('DELETE FROM briefkopf WHERE id = :id', Parameter) > 0;
    if not Result then
      Fehler := 'Der Briefkopf wurde nicht gefunden.';
  finally
    Parameter.Free;
  end;
end;

procedure BriefkoepfeHolen(Namen, Nummern: TStrings);
var
  Spalten, Zeilen, Teile: TStringList;
  i, Tab: Integer;
begin
  Namen.Clear;
  Nummern.Clear;
  if not Bereit then
    Exit;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Teile := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT id, bezeichnung FROM briefkopf ORDER BY standard DESC, bezeichnung',
      nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Teile.StrictDelimiter := True;
      Teile.Delimiter := #9;
      Teile.DelimitedText := Zeilen[i];
      Tab := Pos(#9, Zeilen[i]);
      if Tab > 0 then
      begin
        Nummern.Add(Copy(Zeilen[i], 1, Tab - 1));
        Namen.Add(Copy(Zeilen[i], Tab + 1, MaxInt));
      end;
    end;
  finally
    Teile.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
end;

end.
