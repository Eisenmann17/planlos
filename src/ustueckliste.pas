unit ustueckliste;

{ Stücklisten in den Stammdaten und als Kopie an einer Belegposition.
  Die Kalkulation ist Menge mal EK plus Aufschlag. Die Branche bleibt
  in den Daten.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

type
  TStueckZeile = record
    ArtikelId: Int64;
    Bezeichnung: string;
    MengeMilli: Int64;
    Einheit: string;
    EkCent: Int64;
    AufschlagBp: Integer;
    { Bei einer Zeile ohne Artikel das Gesamtgewicht der Zeile in Tausendstel kg.
      Mit Artikel gilt das Gewicht aus dem Artikel mal Menge. }
    GewichtMilli: Int64;
  end;

  TStueckZeilen = array of TStueckZeile;

  TStueckliste = record
    Id: Int64;
    Bezeichnung: string;
    Gruppe: string;
    Einheit: string;
    Positionstext: string;
    Zeilen: TStueckZeilen;
  end;

function ZeilenVkCent(MengeMilli, EkCent: Int64; AufschlagBp: Integer): Int64;
function SummeVkCent(const Zeilen: array of TStueckZeile): Int64;
function SummeEkCent(const Zeilen: array of TStueckZeile): Int64;
function ZeilenGewichtMilli(const Zeile: TStueckZeile): Int64;
function SummeGewichtMilli(const Zeilen: array of TStueckZeile): Int64;
function SummeStundenMilli(const Zeilen: array of TStueckZeile): Int64;
function IstStundenZeile(const Zeile: TStueckZeile): Boolean;
{ Global in der Fenstereinstellung der Stückliste. Fehlender Satz: Beleg aus, Druck an. }
function StueckZeilenImBeleg: Boolean;
function StueckZeilenImDruck: Boolean;
{ Fehlender Satz: Summen an, Übernahme in den Beleg aus. }
function GewichtSummeAn: Boolean;
function GewichtInBeleg: Boolean;
function StundenSummeAn: Boolean;
function StundenInBeleg: Boolean;
function GruppenFlag(const Gruppe, Spalte: string; StandardAn: Boolean): Boolean;
function StuecklisteSpeichern(var Liste: TStueckliste; out Fehler: string): Boolean;
function StuecklisteLaden(Id: Int64; out Liste: TStueckliste): Boolean;
function StuecklisteLoeschen(Id: Int64; out Fehler: string): Boolean;
procedure StuecklistenHolen(Namen, Nummern: TStrings);
procedure StuecklistenDerGruppe(const Gruppe: string; Alle: Boolean;
  Namen, Nummern: TStrings);
procedure StueckGruppenHolen(Namen: TStrings);
procedure UnterzeilenSpeichern(PositionId: Int64; const Zeilen: array of TStueckZeile);
procedure UnterzeilenLaden(PositionId: Int64; out Zeilen: TStueckZeilen);

implementation

uses
  udatenbank, ufensterdaten, uartikel;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

function ZeilenVkCent(MengeMilli, EkCent: Int64; AufschlagBp: Integer): Int64;
var
  Produkt: Int64;
  Negativ: Boolean;
begin
  if (MengeMilli = 0) or (EkCent = 0) then
    Exit(0);
  Negativ := (MengeMilli < 0) xor (EkCent < 0);
  if MengeMilli < 0 then
    MengeMilli := -MengeMilli;
  if EkCent < 0 then
    EkCent := -EkCent;
  Produkt := MengeMilli * EkCent * (Int64(10000) + AufschlagBp);
  Result := (Produkt + 5000000) div 10000000;
  if Negativ then
    Result := -Result;
end;

function SummeVkCent(const Zeilen: array of TStueckZeile): Int64;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Zeilen) do
    Result := Result + ZeilenVkCent(Zeilen[i].MengeMilli, Zeilen[i].EkCent,
      Zeilen[i].AufschlagBp);
end;

function SummeEkCent(const Zeilen: array of TStueckZeile): Int64;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Zeilen) do
    Result := Result + ZeilenVkCent(Zeilen[i].MengeMilli, Zeilen[i].EkCent, 0);
end;

function IstZeitEinheit(const Einheit: string): Boolean;
var
  Text: string;
begin
  Text := LowerCase(Trim(Einheit));
  Result := (Text = 'h') or (Text = 'std') or (Text = 'stunde') or (Text = 'stunden');
end;

function ZeilenGewichtMilli(const Zeile: TStueckZeile): Int64;
var
  Artikel: TArtikel;
begin
  if (Zeile.ArtikelId > 0) and ArtikelLaden(Zeile.ArtikelId, Artikel) and
     (Artikel.GewichtMilli <> 0) and (Zeile.MengeMilli <> 0) then
    Result := (Abs(Zeile.MengeMilli) * Artikel.GewichtMilli + 500) div 1000
  else if Zeile.ArtikelId > 0 then
    Result := 0
  else
    Result := Zeile.GewichtMilli;
end;

function SummeGewichtMilli(const Zeilen: array of TStueckZeile): Int64;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Zeilen) do
    Result := Result + ZeilenGewichtMilli(Zeilen[i]);
end;

function IstStundenZeile(const Zeile: TStueckZeile): Boolean;
var
  Artikel: TArtikel;
begin
  if IstZeitEinheit(Zeile.Einheit) then
    Exit(True);
  Result := (Zeile.ArtikelId > 0) and ArtikelLaden(Zeile.ArtikelId, Artikel) and
    (Artikel.Kostenart = 'D') and IstZeitEinheit(Artikel.EinheitMenge);
end;

function SummeStundenMilli(const Zeilen: array of TStueckZeile): Int64;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(Zeilen) do
    if IstStundenZeile(Zeilen[i]) then
      Result := Result + Zeilen[i].MengeMilli;
end;

function Schalter(const Element: string; StandardAn: Boolean): Boolean;
var
  Zustand: string;
begin
  Zustand := ufensterdaten.ElementZustand('stueckliste', '', Element);
  if Zustand = 'sichtbar' then
    Result := True
  else if Zustand = 'unsichtbar' then
    Result := False
  else
    Result := StandardAn;
end;

function GewichtSummeAn: Boolean;
begin
  Result := Schalter('gewicht_summe', True);
end;

function GewichtInBeleg: Boolean;
begin
  Result := Schalter('gewicht_beleg', False);
end;

function StundenSummeAn: Boolean;
begin
  Result := Schalter('stunden_summe', True);
end;

function StundenInBeleg: Boolean;
begin
  Result := Schalter('stunden_beleg', False);
end;

function GruppenFlag(const Gruppe, Spalte: string; StandardAn: Boolean): Boolean;
var
  Parameter, Zeile: TStringList;
  Wert: string;
begin
  Result := StandardAn;
  if (Trim(Gruppe) = '') or not Bereit then
    Exit;
  if (Spalte <> 'gewicht_summe') and (Spalte <> 'gewicht_beleg') and
     (Spalte <> 'stunden_summe') and (Spalte <> 'stunden_beleg') and
     (Spalte <> 'zeilen_beleg') and (Spalte <> 'zeilen_druck') then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['name'] := Trim(Gruppe);
    PlanlosDB.ErsteZeile(
      'SELECT ' + Spalte + ' AS wert FROM stuecklistengruppe WHERE bezeichnung = :name',
      Parameter, Zeile);
    Wert := Zeile.Values['wert'];
    if Wert <> '' then
      Result := Wert <> '0';
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

function StueckZeilenImBeleg: Boolean;
begin
  Result := ufensterdaten.ElementZustand('stueckliste', '', 'zeilen_beleg') = 'sichtbar';
end;

function StueckZeilenImDruck: Boolean;
var
  Zustand: string;
begin
  Zustand := ufensterdaten.ElementZustand('stueckliste', '', 'zeilen_druck');
  Result := Zustand <> 'unsichtbar';
end;

procedure ZeilenLesen(const SQL: string; const Schluessel: string; Id: Int64;
  out Zeilen: TStueckZeilen);
var
  Parameter, Spalten, ZeilenText, Teile: TStringList;
  i, Tab: Integer;
  Rest: string;
begin
  SetLength(Zeilen, 0);
  if not Bereit or (Id <= 0) then
    Exit;
  Parameter := TStringList.Create;
  Spalten := TStringList.Create;
  ZeilenText := TStringList.Create;
  Teile := TStringList.Create;
  try
    Parameter.Values[Schluessel] := IntToStr(Id);
    PlanlosDB.AlleZeilen(SQL, Parameter, Spalten, ZeilenText);
    SetLength(Zeilen, ZeilenText.Count);
    for i := 0 to ZeilenText.Count - 1 do
    begin
      Teile.Clear;
      Rest := ZeilenText[i];
      repeat
        Tab := Pos(#9, Rest);
        if Tab = 0 then
        begin
          Teile.Add(Rest);
          Break;
        end;
        Teile.Add(Copy(Rest, 1, Tab - 1));
        Delete(Rest, 1, Tab);
      until False;
      if Teile.Count < 5 then
        Continue;
      Zeilen[i].Bezeichnung := Teile[0];
      Zeilen[i].MengeMilli := StrToInt64Def(Teile[1], 0);
      Zeilen[i].Einheit := Teile[2];
      Zeilen[i].EkCent := StrToInt64Def(Teile[3], 0);
      Zeilen[i].AufschlagBp := StrToIntDef(Teile[4], 0);
      if Teile.Count > 5 then
        Zeilen[i].ArtikelId := StrToInt64Def(Teile[5], 0);
      if Teile.Count > 6 then
        Zeilen[i].GewichtMilli := StrToInt64Def(Teile[6], 0);
    end;
  finally
    Teile.Free;
    ZeilenText.Free;
    Spalten.Free;
    Parameter.Free;
  end;
end;

procedure ZeilenSchreiben(const Tabelle, Spalte: string; Id: Int64;
  const Zeilen: array of TStueckZeile);
var
  Parameter: TStringList;
  i: Integer;
begin
  if not Bereit or (Id <= 0) then
    Exit;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Id);
    PlanlosDB.Ausfuehren('DELETE FROM ' + Tabelle + ' WHERE ' + Spalte + ' = :id',
      Parameter);
    for i := 0 to High(Zeilen) do
    begin
      if Trim(Zeilen[i].Bezeichnung) = '' then
        Continue;
      Parameter.Clear;
      Parameter.Values['id'] := IntToStr(Id);
      Parameter.Values['nr'] := IntToStr(i + 1);
      Parameter.Values['name'] := Zeilen[i].Bezeichnung;
      Parameter.Values['menge'] := IntToStr(Zeilen[i].MengeMilli);
      Parameter.Values['einheit'] := Zeilen[i].Einheit;
      Parameter.Values['ek'] := IntToStr(Zeilen[i].EkCent);
      Parameter.Values['auf'] := IntToStr(Zeilen[i].AufschlagBp);
      if Zeilen[i].ArtikelId > 0 then
        Parameter.Values['artikel'] := IntToStr(Zeilen[i].ArtikelId)
      else
        Parameter.Values['artikel'] := '';
      Parameter.Values['gewicht'] := IntToStr(Zeilen[i].GewichtMilli);
      PlanlosDB.Ausfuehren(
        'INSERT INTO ' + Tabelle + ' (' + Spalte + ', position_nr, bezeichnung, ' +
        'menge_milli, einheit, ek_cent, aufschlag_bp, artikel_id, gewicht_milli) ' +
        'VALUES (:id, :nr, :name, :menge, :einheit, :ek, :auf, ' +
        'NULLIF(:artikel, ''''), :gewicht)', Parameter);
    end;
  finally
    Parameter.Free;
  end;
end;

function StuecklisteSpeichern(var Liste: TStueckliste; out Fehler: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  Fehler := '';
  if Trim(Liste.Bezeichnung) = '' then
  begin
    Fehler := 'Die Stückliste braucht einen Namen.';
    Exit;
  end;
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['name'] := Trim(Liste.Bezeichnung);
    Parameter.Values['gruppe'] := Trim(Liste.Gruppe);
    Parameter.Values['einheit'] := Trim(Liste.Einheit);
    Parameter.Values['text'] := Liste.Positionstext;
    if Liste.Id = 0 then
    begin
      PlanlosDB.Ausfuehren(
        'INSERT INTO stueckliste (bezeichnung, gruppe, einheit, positionstext) ' +
        'VALUES (:name, :gruppe, :einheit, :text)', Parameter);
      Liste.Id := StrToInt64Def(PlanlosDB.Skalar('SELECT last_insert_rowid()'), 0);
    end
    else
    begin
      Parameter.Values['id'] := IntToStr(Liste.Id);
      if PlanlosDB.Ausfuehren(
        'UPDATE stueckliste SET bezeichnung = :name, gruppe = :gruppe, ' +
        'einheit = :einheit, positionstext = :text WHERE id = :id', Parameter) < 1 then
      begin
        Fehler := 'Die Stückliste wurde nicht gefunden.';
        Exit;
      end;
    end;
    ZeilenSchreiben('stuecklistenposition', 'stueckliste_id', Liste.Id, Liste.Zeilen);
    Result := Liste.Id > 0;
  finally
    Parameter.Free;
  end;
end;

function StuecklisteLaden(Id: Int64; out Liste: TStueckliste): Boolean;
var
  Parameter, Zeile: TStringList;
begin
  Result := False;
  Liste := Default(TStueckliste);
  if not Bereit or (Id <= 0) then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Id);
    PlanlosDB.ErsteZeile(
      'SELECT id, bezeichnung, gruppe, einheit, positionstext FROM stueckliste WHERE id = :id',
      Parameter, Zeile);
    if Zeile.Values['id'] = '' then
      Exit;
    Liste.Id := Id;
    Liste.Bezeichnung := Zeile.Values['bezeichnung'];
    Liste.Gruppe := Zeile.Values['gruppe'];
    Liste.Einheit := Zeile.Values['einheit'];
    Liste.Positionstext := Zeile.Values['positionstext'];
    ZeilenLesen(
      'SELECT bezeichnung, menge_milli, einheit, ek_cent, aufschlag_bp, artikel_id, ' +
      'gewicht_milli FROM stuecklistenposition WHERE stueckliste_id = :id ' +
      'ORDER BY position_nr, id',
      'id', Id, Liste.Zeilen);
    Result := True;
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

function StuecklisteLoeschen(Id: Int64; out Fehler: string): Boolean;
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
    PlanlosDB.Ausfuehren(
      'DELETE FROM stuecklistenposition WHERE stueckliste_id = :id', Parameter);
    Result := PlanlosDB.Ausfuehren(
      'DELETE FROM stueckliste WHERE id = :id', Parameter) > 0;
    if not Result then
      Fehler := 'Die Stückliste wurde nicht gefunden.';
  finally
    Parameter.Free;
  end;
end;

procedure StuecklistenHolen(Namen, Nummern: TStrings);
begin
  StuecklistenDerGruppe('', True, Namen, Nummern);
end;

procedure StuecklistenDerGruppe(const Gruppe: string; Alle: Boolean;
  Namen, Nummern: TStrings);
var
  Spalten, Zeilen, Parameter: TStringList;
  i, Tab: Integer;
begin
  Namen.Clear;
  Nummern.Clear;
  if not Bereit then
    Exit;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Parameter := TStringList.Create;
  try
    if Alle then
      PlanlosDB.AlleZeilen(
        'SELECT id, bezeichnung FROM stueckliste ORDER BY bezeichnung',
        nil, Spalten, Zeilen)
    else
    begin
      Parameter.Values['gruppe'] := Gruppe;
      PlanlosDB.AlleZeilen(
        'SELECT id, bezeichnung FROM stueckliste WHERE gruppe = :gruppe ' +
        'ORDER BY bezeichnung', Parameter, Spalten, Zeilen);
    end;
    for i := 0 to Zeilen.Count - 1 do
    begin
      Tab := Pos(#9, Zeilen[i]);
      if Tab > 0 then
      begin
        Nummern.Add(Copy(Zeilen[i], 1, Tab - 1));
        Namen.Add(Copy(Zeilen[i], Tab + 1, MaxInt));
      end;
    end;
  finally
    Parameter.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure StueckGruppenHolen(Namen: TStrings);
var
  Spalten, Zeilen: TStringList;
  i: Integer;
begin
  Namen.Clear;
  if not Bereit then
    Exit;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT bezeichnung FROM stuecklistengruppe ' +
      'UNION SELECT bezeichnung FROM nachschlage WHERE art = ''stuecklistengruppe'' ' +
      'ORDER BY 1', nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
      Namen.Add(Zeilen[i]);
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure UnterzeilenSpeichern(PositionId: Int64; const Zeilen: array of TStueckZeile);
begin
  ZeilenSchreiben('belegstueckliste', 'belegposition_id', PositionId, Zeilen);
end;

procedure UnterzeilenLaden(PositionId: Int64; out Zeilen: TStueckZeilen);
begin
  ZeilenLesen(
    'SELECT bezeichnung, menge_milli, einheit, ek_cent, aufschlag_bp, artikel_id, ' +
    'gewicht_milli FROM belegstueckliste WHERE belegposition_id = :id ' +
    'ORDER BY position_nr, id',
    'id', PositionId, Zeilen);
end;

end.
