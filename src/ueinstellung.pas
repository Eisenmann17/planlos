unit ueinstellung;

{ Einstellungen nach Quelle, Belegart und Benutzer.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE.

  Eine Quelle ist eine feste Aufrufstelle im Programm. Die Liste steht
  in docs/einstellungen-quellen.md. Der Datensatz ist Quelle plus
  Belegart plus Benutzer. Außerhalb einer Belegart heißt die Belegart
  hauptfenster. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

const
  BelegartHaupt = 'hauptfenster';
  BenutzerAdmin = 'Admin';

  { Standardlisten und Kontaktlisten }
  QKundeHaupt = 1;
  QLieferantHaupt = 2;
  QKontaktHaupt = 3;
  QMitarbeiterHaupt = 4;
  QArtikelHaupt = 5;
  QArtikelgruppeHaupt = 6;
  QEinheitHaupt = 7;
  QKategorieHaupt = 8;
  QGruppierungHaupt = 9;
  QStueckgruppeHaupt = 10;
  QProjektHaupt = 11;
  QTextbausteinHaupt = 12;
  QBelegartHaupt = 13;
  QKundeProjekt = 14;
  QGruppierungProjekt = 15;
  QMitarbeiterProjekt = 16;
  QArtikelgruppeArtikel = 17;
  QEinheitArtikel = 18;
  QLieferantArtikel = 19;
  QBerechnungGruppe = 20;
  QEinheitGruppe = 21;
  QLieferantGruppe = 22;
  QProjektBeleg = 23;
  QEmpfaengerBeleg = 24;
  QGruppierungBeleg = 25;
  QBearbeiterBeleg = 26;
  QTextbausteinBeleg = 27;
  QEinheitStueck = 28;
  QStueckgruppeStueck = 29;
  QBelegartText = 30;
  QBenutzerText = 31;

  { Sondermasken und eigene Aussuchfenster }
  QBeleg = 40;
  QArtikelMaske = 41;
  QArtikelgruppeMaske = 42;
  QStuecklisteMaske = 43;
  QStueckgruppeMaske = 44;
  QArtikelAussuchen = 45;
  QStueckAussuchen = 46;
  QBriefkopf = 47;
  QGrafik = 48;
  QDbPflege = 49;
  QKontaktMaske = 50;
  QNachlageMaske = 51;
  QProjektMaske = 52;
  QTextMaske = 53;
  QAllgemein = 54;

type
  TEinstellung = record
    Id: Int64;
    QuelleId: Integer;
    Belegart: string;
    Benutzer: string;
    SqlText: string;
    Sortierung: string;
    Filter: string;
    Kaskadiert: Boolean;
    Links: Integer;
    Oben: Integer;
    Breite: Integer;
    Hoehe: Integer;
    Hinweis: string;
    HatSatz: Boolean;
  end;

function QuelleName(Quelle: Integer): string;
function QuelleHinweis(Quelle: Integer): string;
function StandardSql(Quelle: Integer): string;
function SqlPasstZurQuelle(Quelle: Integer; const Sql: string): Boolean;
function StandardSortierung(Quelle: Integer): string;
function QuelleDerMaske(const Kuerzel: string): Integer;
function AktuellerBenutzer: string;
function BelegartOderHaupt(const Belegart: string): string;

function EinstellungLesen(Quelle: Integer; const Belegart, Benutzer: string;
  out Satz: TEinstellung): Boolean;
{ Legt den Admin-Satz der Quelle an, wenn er fehlt, und den aufgerufenen
  Satz als Kopie davon. Neu ist wahr, wenn der aufgerufene Satz eben
  erst entstanden ist. }
function EinstellungBereit(Quelle: Integer; const Belegart, Benutzer: string;
  out Satz: TEinstellung; out Neu: Boolean): Boolean;
function EinstellungSpeichern(var Satz: TEinstellung; out Fehler: string): Boolean;
function EinstellungLoeschen(Id: Int64; out Fehler: string): Boolean;
procedure EinstellungAuflisten(Ziel: TStrings);

function ElementZustand(Quelle: Integer; const Belegart, Benutzer, Element: string): string;
procedure ElementSetzen(Quelle: Integer; const Belegart, Benutzer, Element, Zustand: string);
{ Speichert einen freien Text, zum Beispiel ein Bild oder den Startfokus. }
procedure ElementWertSetzen(Quelle: Integer; const Belegart, Benutzer, Element,
  Wert: string);
procedure ElementeSchreiben(Quelle: Integer; const Belegart, Benutzer: string;
  Elemente: TStrings);
function KnopfAn(Quelle: Integer; const Belegart, Benutzer, Element: string): Boolean;

procedure EinstellungMigrieren;

implementation

uses
  udatenbank, ubenutzer, ufensterprobe;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

function QuelleName(Quelle: Integer): string;
begin
  case Quelle of
    QKundeHaupt: Result := 'Kunde, Hauptfenster';
    QLieferantHaupt: Result := 'Lieferant, Hauptfenster';
    QKontaktHaupt: Result := 'Kontakt, Hauptfenster';
    QMitarbeiterHaupt: Result := 'Mitarbeiter, Hauptfenster';
    QArtikelHaupt: Result := 'Artikel, Hauptfenster';
    QArtikelgruppeHaupt: Result := 'Artikelgruppe, Hauptfenster';
    QEinheitHaupt: Result := 'Einheit, Hauptfenster';
    QKategorieHaupt: Result := 'Kategorie, Hauptfenster';
    QGruppierungHaupt: Result := 'Gruppierung, Hauptfenster';
    QStueckgruppeHaupt: Result := 'Stücklistengruppe, Hauptfenster';
    QProjektHaupt: Result := 'Projektstamm, Hauptfenster';
    QTextbausteinHaupt: Result := 'Textbaustein, Hauptfenster';
    QBelegartHaupt: Result := 'Belegart, Hauptfenster';
    QKundeProjekt: Result := 'Kunde im Projekt';
    QGruppierungProjekt: Result := 'Gruppierung im Projekt';
    QMitarbeiterProjekt: Result := 'Mitarbeiter im Projekt';
    QArtikelgruppeArtikel: Result := 'Artikelgruppe im Artikel';
    QEinheitArtikel: Result := 'Einheit im Artikel';
    QLieferantArtikel: Result := 'Lieferant im Artikel';
    QBerechnungGruppe: Result := 'Berechnungsart in der Artikelgruppe';
    QEinheitGruppe: Result := 'Einheit in der Artikelgruppe';
    QLieferantGruppe: Result := 'Lieferant in der Artikelgruppe';
    QProjektBeleg: Result := 'Projekt im Beleg';
    QEmpfaengerBeleg: Result := 'Empfänger im Beleg';
    QGruppierungBeleg: Result := 'Gruppierung im Beleg';
    QBearbeiterBeleg: Result := 'Bearbeiter im Beleg';
    QTextbausteinBeleg: Result := 'Textbaustein im Beleg';
    QEinheitStueck: Result := 'Einheit in der Stückliste';
    QStueckgruppeStueck: Result := 'Stücklistengruppe in der Stückliste';
    QBelegartText: Result := 'Belegart im Textbaustein';
    QBenutzerText: Result := 'Benutzer im Textbaustein';
    QBeleg: Result := 'Belegfenster';
    QArtikelMaske: Result := 'Artikelmaske';
    QArtikelgruppeMaske: Result := 'Maske Artikelgruppe';
    QStuecklisteMaske: Result := 'Stücklistenmaske';
    QStueckgruppeMaske: Result := 'Maske Stücklistengruppe';
    QArtikelAussuchen: Result := 'Artikel aussuchen';
    QStueckAussuchen: Result := 'Stückliste aussuchen';
    QBriefkopf: Result := 'Briefkopf';
    QGrafik: Result := 'Grafik';
    QDbPflege: Result := 'Datenbankpflege';
    QKontaktMaske: Result := 'Kontaktmaske';
    QNachlageMaske: Result := 'Einfache Nachschlagemaske';
    QProjektMaske: Result := 'Projektmaske';
    QTextMaske: Result := 'Textbausteinmaske';
    QAllgemein: Result := 'Allgemein';
  else
    Result := 'Quelle ' + IntToStr(Quelle);
  end;
end;

function QuelleHinweis(Quelle: Integer): string;
begin
  case Quelle of
    QBerechnungGruppe:
      Result := 'Feldbezeichnungen der Berechnung stehen am Artikel: ' +
        'Menge, EK, Aufschlag. Die Liste selbst hat nur den Namen.';
    QArtikelAussuchen:
      Result := 'Eigenes Fenster: links die Gruppen, rechts die Artikel. ' +
        'Knöpfe Neu, Ändern, Kopieren, Löschen, Gruppen.';
    QStueckAussuchen:
      Result := 'Eigenes Fenster: links die Gruppen, rechts die Stücklisten. ' +
        'Knöpfe Neu, Ändern, Kopieren, Löschen, Gruppen.';
    QAllgemein:
      Result := 'Der Abstand der Kaskade zum letzten Fenster steht hier, ' +
        'nicht im Reiter Fenster einer einzelnen Liste.';
  else
    Result := '';
  end;
end;

function KontaktSql(const Kategorie: string): string;
begin
  Result :=
    'SELECT id, nachname, vorname, firma, ort FROM adresse ' +
    'WHERE kategorie_id = (SELECT id FROM adresskategorie WHERE bezeichnung = ''' +
    Kategorie + ''') ORDER BY nachname, vorname, id';
end;

function StandardSql(Quelle: Integer): string;
begin
  case Quelle of
    QKundeHaupt, QKundeProjekt: Result := KontaktSql('Kunde');
    QLieferantHaupt, QLieferantArtikel, QLieferantGruppe:
      Result := KontaktSql('Lieferant');
    QKontaktHaupt: Result := KontaktSql('Kontakt');
    QMitarbeiterHaupt, QMitarbeiterProjekt, QBearbeiterBeleg:
      Result := KontaktSql('Mitarbeiter');
    QEmpfaengerBeleg: Result := KontaktSql('Kunde');
    QArtikelHaupt:
      Result :=
        'SELECT a.id, COALESCE(g.bezeichnung, ''''), a.bezeichnung, a.ek_cent ' +
        'FROM artikel a LEFT JOIN artikelgruppe g ON g.id = a.gruppe_id ' +
        'ORDER BY g.bezeichnung, a.bezeichnung, a.id';
    QArtikelgruppeHaupt, QArtikelgruppeArtikel:
      Result := 'SELECT id, bezeichnung FROM artikelgruppe ORDER BY bezeichnung, id';
    QEinheitHaupt, QEinheitArtikel, QEinheitGruppe, QEinheitStueck:
      Result := 'SELECT id, bezeichnung FROM nachschlage WHERE art = ''einheit'' ' +
        'ORDER BY bezeichnung, id';
    QKategorieHaupt:
      Result := 'SELECT id, bezeichnung FROM adresskategorie ORDER BY bezeichnung, id';
    QGruppierungHaupt, QGruppierungProjekt, QGruppierungBeleg:
      Result :=
        'SELECT id, bezeichnung FROM nachschlage WHERE art = ''gruppierung'' ' +
        'ORDER BY bezeichnung, id';
    QStueckgruppeHaupt, QStueckgruppeStueck:
      Result := 'SELECT id, bezeichnung FROM stuecklistengruppe ORDER BY bezeichnung, id';
    QProjektHaupt, QProjektBeleg:
      Result := 'SELECT id, bezeichnung FROM projekt ORDER BY bezeichnung, id';
    QTextbausteinHaupt, QTextbausteinBeleg:
      Result := 'SELECT id, beschreibung, textart, modulart FROM textbaustein ' +
        'ORDER BY beschreibung, id';
    QBelegartHaupt, QBelegartText:
      Result :=
        'SELECT id, kuerzel, bezeichnung FROM modulart ORDER BY sortierung, bezeichnung, id';
    QBerechnungGruppe:
      Result := 'SELECT id, bezeichnung FROM berechnungsart ORDER BY bezeichnung, id';
    QBenutzerText:
      Result := 'SELECT id, name FROM benutzer ORDER BY name, id';
  else
    Result := '';
  end;
end;

function SqlPasstZurQuelle(Quelle: Integer; const Sql: string): Boolean;
var
  Soll, Ist: string;
begin
  Soll := LowerCase(StandardSql(Quelle));
  Ist := LowerCase(Sql);
  if (Soll = '') or (Trim(Sql) = '') then
    Exit(True);
  if (Pos('from nachschlage', Soll) > 0) and (Pos('einheit', Soll) > 0) then
    Result := (Pos('from nachschlage', Ist) > 0) and (Pos('einheit', Ist) > 0)
  else if Pos('from adresse', Soll) > 0 then
    Result := Pos('from adresse', Ist) > 0
  else if Pos('from artikelgruppe', Soll) > 0 then
    Result := Pos('artikelgruppe', Ist) > 0
  else if Pos('from artikel', Soll) > 0 then
    Result := (Pos('from artikel', Ist) > 0) and (Pos('from artikelgruppe', Ist) = 0)
  else if Pos('from modulart', Soll) > 0 then
    Result := Pos('from modulart', Ist) > 0
  else if Pos('from benutzer', Soll) > 0 then
    Result := Pos('from benutzer', Ist) > 0
  else if Pos('from projekt', Soll) > 0 then
    Result := Pos('from projekt', Ist) > 0
  else if Pos('from textbaustein', Soll) > 0 then
    Result := Pos('from textbaustein', Ist) > 0
  else if Pos('from stuecklistengruppe', Soll) > 0 then
    Result := Pos('stuecklistengruppe', Ist) > 0
  else if Pos('from nachschlage', Soll) > 0 then
    Result := Pos('from nachschlage', Ist) > 0
  else if Pos('from berechnungsart', Soll) > 0 then
    Result := Pos('berechnungsart', Ist) > 0
  else
    Result := True;
end;

function StandardSortierung(Quelle: Integer): string;
begin
  if (Quelle = QArtikelHaupt) or (Quelle = QKundeHaupt) or (Quelle = QLieferantHaupt) or
     (Quelle = QKontaktHaupt) or (Quelle = QMitarbeiterHaupt) then
    Result := 'name'
  else
    Result := 'id';
end;

function QuelleDerMaske(const Kuerzel: string): Integer;
begin
  if Kuerzel = 'kunde' then Result := QKundeHaupt
  else if Kuerzel = 'lieferant' then Result := QLieferantHaupt
  else if Kuerzel = 'kontakt' then Result := QKontaktHaupt
  else if Kuerzel = 'mitarbeiter' then Result := QMitarbeiterHaupt
  else if Kuerzel = 'artikel' then Result := QArtikelHaupt
  else if Kuerzel = 'artikelgruppe' then Result := QArtikelgruppeHaupt
  else if Kuerzel = 'einheit' then Result := QEinheitHaupt
  else if Kuerzel = 'kategorie' then Result := QKategorieHaupt
  else if Kuerzel = 'gruppierung' then Result := QGruppierungHaupt
  else if Kuerzel = 'stuecklistengruppe' then Result := QStueckgruppeHaupt
  else if Kuerzel = 'projekt' then Result := QProjektHaupt
  else if Kuerzel = 'textbaustein' then Result := QTextbausteinHaupt
  else if Kuerzel = 'modulart' then Result := QBelegartHaupt
  else if Kuerzel = 'berechnungsart' then Result := QBerechnungGruppe
  else if Kuerzel = 'benutzer' then Result := QBenutzerText
  else
    Result := 0;
end;

function AktuellerBenutzer: string;
begin
  Result := Trim(Sitzung.Name);
  if Result = '' then
    Result := BenutzerAdmin;
end;

function BelegartOderHaupt(const Belegart: string): string;
begin
  Result := Trim(Belegart);
  if Result = '' then
    Result := BelegartHaupt;
end;

procedure SatzAusZeile(Zeile: TStrings; out Satz: TEinstellung);
begin
  Satz := Default(TEinstellung);
  Satz.Id := StrToInt64Def(Zeile.Values['id'], 0);
  Satz.QuelleId := StrToIntDef(Zeile.Values['quelle_id'], 0);
  Satz.Belegart := Zeile.Values['belegart'];
  Satz.Benutzer := Zeile.Values['benutzer'];
  Satz.SqlText := Zeile.Values['sql_text'];
  Satz.Sortierung := Zeile.Values['sortierung'];
  Satz.Filter := Zeile.Values['filter'];
  Satz.Kaskadiert := Zeile.Values['kaskadiert'] <> '0';
  Satz.Links := StrToIntDef(Zeile.Values['links'], 0);
  Satz.Oben := StrToIntDef(Zeile.Values['oben'], 0);
  Satz.Breite := StrToIntDef(Zeile.Values['breite'], 0);
  Satz.Hoehe := StrToIntDef(Zeile.Values['hoehe'], 0);
  Satz.Hinweis := Zeile.Values['hinweis'];
  Satz.HatSatz := Satz.Id > 0;
end;

function EinstellungLesen(Quelle: Integer; const Belegart, Benutzer: string;
  out Satz: TEinstellung): Boolean;
var
  Parameter, Zeile: TStringList;
begin
  Result := False;
  Satz := Default(TEinstellung);
  if not Bereit or (Quelle <= 0) then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['quelle'] := IntToStr(Quelle);
    Parameter.Values['art'] := BelegartOderHaupt(Belegart);
    Parameter.Values['wer'] := Benutzer;
    if Benutzer = '' then
      Parameter.Values['wer'] := BenutzerAdmin;
    PlanlosDB.ErsteZeile(
      'SELECT id, quelle_id, belegart, benutzer, sql_text, sortierung, filter, ' +
      'kaskadiert, links, oben, breite, hoehe, hinweis FROM einstellung ' +
      'WHERE quelle_id = :quelle AND belegart = :art AND benutzer = :wer',
      Parameter, Zeile);
    if Zeile.Values['id'] = '' then
      Exit;
    SatzAusZeile(Zeile, Satz);
    Result := True;
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

function EinstellungSpeichern(var Satz: TEinstellung; out Fehler: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  Fehler := '';
  if not Bereit or (Satz.QuelleId <= 0) then
  begin
    Fehler := 'Die Einstellung hat keine Quelle.';
    Exit;
  end;
  Satz.Belegart := BelegartOderHaupt(Satz.Belegart);
  if Trim(Satz.Benutzer) = '' then
    Satz.Benutzer := BenutzerAdmin;
  Parameter := TStringList.Create;
  try
    Parameter.Values['quelle'] := IntToStr(Satz.QuelleId);
    Parameter.Values['art'] := Satz.Belegart;
    Parameter.Values['wer'] := Satz.Benutzer;
    Parameter.Values['sql'] := Satz.SqlText;
    Parameter.Values['sort'] := Satz.Sortierung;
    Parameter.Values['filter'] := Satz.Filter;
    if Satz.Kaskadiert then
      Parameter.Values['kask'] := '1'
    else
      Parameter.Values['kask'] := '0';
    Parameter.Values['links'] := IntToStr(Satz.Links);
    Parameter.Values['oben'] := IntToStr(Satz.Oben);
    Parameter.Values['breite'] := IntToStr(Satz.Breite);
    Parameter.Values['hoehe'] := IntToStr(Satz.Hoehe);
    Parameter.Values['hinweis'] := Satz.Hinweis;
    if Satz.Id = 0 then
    begin
      PlanlosDB.Ausfuehren(
        'INSERT INTO einstellung (quelle_id, belegart, benutzer, sql_text, ' +
        'sortierung, filter, kaskadiert, links, oben, breite, hoehe, hinweis) ' +
        'VALUES (:quelle, :art, :wer, :sql, :sort, :filter, :kask, :links, ' +
        ':oben, :breite, :hoehe, :hinweis)', Parameter);
      Satz.Id := StrToInt64Def(Trim(PlanlosDB.Skalar('SELECT last_insert_rowid()')), 0);
    end
    else
    begin
      Parameter.Clear;
      Parameter.Values['sql'] := Satz.SqlText;
      Parameter.Values['sort'] := Satz.Sortierung;
      Parameter.Values['filter'] := Satz.Filter;
      if Satz.Kaskadiert then
        Parameter.Values['kask'] := '1'
      else
        Parameter.Values['kask'] := '0';
      Parameter.Values['links'] := IntToStr(Satz.Links);
      Parameter.Values['oben'] := IntToStr(Satz.Oben);
      Parameter.Values['breite'] := IntToStr(Satz.Breite);
      Parameter.Values['hoehe'] := IntToStr(Satz.Hoehe);
      Parameter.Values['hinweis'] := Satz.Hinweis;
      Parameter.Values['id'] := IntToStr(Satz.Id);
      if PlanlosDB.Ausfuehren(
        'UPDATE einstellung SET sql_text = :sql, sortierung = :sort, ' +
        'filter = :filter, kaskadiert = :kask, links = :links, oben = :oben, ' +
        'breite = :breite, hoehe = :hoehe, hinweis = :hinweis WHERE id = :id',
        Parameter) < 1 then
      begin
        Fehler := 'Die Einstellung wurde nicht gefunden.';
        Exit;
      end;
    end;
    Satz.HatSatz := Satz.Id > 0;
    Result := Satz.HatSatz;
    if not Result then
      Fehler := 'Die Einstellung wurde nicht gespeichert.';
  finally
    Parameter.Free;
  end;
end;

function EinstellungLoeschen(Id: Int64; out Fehler: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  Fehler := '';
  if not Bereit or (Id <= 0) then
  begin
    Fehler := 'Die Einstellung wurde nicht gefunden.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Id);
    PlanlosDB.Ausfuehren(
      'DELETE FROM einstellung_element WHERE einstellung_id = :id', Parameter);
    Result := PlanlosDB.Ausfuehren(
      'DELETE FROM einstellung WHERE id = :id', Parameter) > 0;
    if not Result then
      Fehler := 'Die Einstellung wurde nicht gefunden.';
  finally
    Parameter.Free;
  end;
end;

procedure EinstellungAuflisten(Ziel: TStrings);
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
      'SELECT id, quelle_id, belegart, benutzer FROM einstellung ' +
      'ORDER BY quelle_id, belegart, benutzer', nil, Spalten, Zeilen);
    Ziel.Assign(Zeilen);
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

function VorlageKopieren(Quelle: Integer; const Belegart, Benutzer: string;
  out Satz: TEinstellung): Boolean;
var
  Fehler: string;
  Vorlage: TEinstellung;
begin
  Satz := Default(TEinstellung);
  Satz.QuelleId := Quelle;
  Satz.Belegart := BelegartOderHaupt(Belegart);
  Satz.Benutzer := Benutzer;
  if Satz.Benutzer = '' then
    Satz.Benutzer := BenutzerAdmin;
  if EinstellungLesen(Quelle, BelegartHaupt, BenutzerAdmin, Vorlage) and
     ((Satz.Belegart <> BelegartHaupt) or (Satz.Benutzer <> BenutzerAdmin)) then
  begin
    Satz.SqlText := Vorlage.SqlText;
    Satz.Sortierung := Vorlage.Sortierung;
    Satz.Filter := Vorlage.Filter;
    Satz.Kaskadiert := Vorlage.Kaskadiert;
    Satz.Hinweis := Vorlage.Hinweis;
  end
  else
  begin
    Satz.SqlText := StandardSql(Quelle);
    Satz.Sortierung := StandardSortierung(Quelle);
    Satz.Kaskadiert := True;
    Satz.Hinweis := QuelleHinweis(Quelle);
  end;
  Result := EinstellungSpeichern(Satz, Fehler);
end;

function EinstellungBereit(Quelle: Integer; const Belegart, Benutzer: string;
  out Satz: TEinstellung; out Neu: Boolean): Boolean;
var
  Wer, Art: string;
begin
  Neu := False;
  Wer := Trim(Benutzer);
  if Wer = '' then
    Wer := AktuellerBenutzer;
  Art := BelegartOderHaupt(Belegart);
  if not EinstellungLesen(Quelle, BelegartHaupt, BenutzerAdmin, Satz) then
  begin
    if FensterTestLaeuft then
      Exit(False);
    VorlageKopieren(Quelle, BelegartHaupt, BenutzerAdmin, Satz);
  end;
  if EinstellungLesen(Quelle, Art, Wer, Satz) then
    Exit(True);
  if FensterTestLaeuft then
    Exit(False);
  Neu := True;
  Result := VorlageKopieren(Quelle, Art, Wer, Satz);
end;

function ElementZustand(Quelle: Integer; const Belegart, Benutzer, Element: string): string;
var
  Satz: TEinstellung;
  Parameter, Zeile: TStringList;
begin
  Result := '';
  if (Element = '') or not EinstellungLesen(Quelle, Belegart, Benutzer, Satz) then
  begin
    if not EinstellungLesen(Quelle, BelegartHaupt, BenutzerAdmin, Satz) then
      Exit;
  end;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Satz.Id);
    Parameter.Values['element'] := Element;
    PlanlosDB.ErsteZeile(
      'SELECT zustand FROM einstellung_element WHERE einstellung_id = :id ' +
      'AND element = :element', Parameter, Zeile);
    Result := Zeile.Values['zustand'];
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

procedure ElementSetzen(Quelle: Integer; const Belegart, Benutzer, Element,
  Zustand: string);
var
  Satz: TEinstellung;
  Neu: Boolean;
  Parameter: TStringList;
  Wert: string;
begin
  if Element = '' then
    Exit;
  Wert := Zustand;
  if (Wert <> 'sichtbar') and (Wert <> 'unsichtbar') and (Wert <> 'ausgegraut') then
    Wert := 'sichtbar';
  if not EinstellungBereit(Quelle, Belegart, Benutzer, Satz, Neu) then
    Exit;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Satz.Id);
    Parameter.Values['element'] := Element;
    Parameter.Values['zustand'] := Wert;
    if PlanlosDB.Ausfuehren(
      'UPDATE einstellung_element SET zustand = :zustand ' +
      'WHERE einstellung_id = :id AND element = :element', Parameter) < 1 then
      PlanlosDB.Ausfuehren(
        'INSERT INTO einstellung_element (einstellung_id, element, zustand) ' +
        'VALUES (:id, :element, :zustand)', Parameter);
  finally
    Parameter.Free;
  end;
end;

procedure ElementWertSetzen(Quelle: Integer; const Belegart, Benutzer, Element,
  Wert: string);
var
  Satz: TEinstellung;
  Neu: Boolean;
  Parameter: TStringList;
begin
  if Element = '' then
    Exit;
  if not EinstellungBereit(Quelle, Belegart, Benutzer, Satz, Neu) then
    Exit;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Satz.Id);
    Parameter.Values['element'] := Element;
    if Trim(Wert) = '' then
    begin
      PlanlosDB.Ausfuehren(
        'DELETE FROM einstellung_element WHERE einstellung_id = :id AND element = :element',
        Parameter);
      Exit;
    end;
    Parameter.Values['zustand'] := Trim(Wert);
    if PlanlosDB.Ausfuehren(
      'UPDATE einstellung_element SET zustand = :zustand ' +
      'WHERE einstellung_id = :id AND element = :element', Parameter) < 1 then
      PlanlosDB.Ausfuehren(
        'INSERT INTO einstellung_element (einstellung_id, element, zustand) ' +
        'VALUES (:id, :element, :zustand)', Parameter);
  finally
    Parameter.Free;
  end;
end;

procedure ElementeSchreiben(Quelle: Integer; const Belegart, Benutzer: string;
  Elemente: TStrings);
var
  Satz: TEinstellung;
  Neu: Boolean;
  Parameter: TStringList;
  i, Gleich: Integer;
  Paar, Name, Wert: string;
begin
  if not EinstellungBereit(Quelle, Belegart, Benutzer, Satz, Neu) then
    Exit;
  Parameter := TStringList.Create;
  try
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
      PlanlosDB.Ausfuehren(
        'DELETE FROM einstellung_element WHERE einstellung_id = :id AND element = :element',
        Parameter);
      Parameter.Values['zustand'] := Wert;
      PlanlosDB.Ausfuehren(
        'INSERT INTO einstellung_element (einstellung_id, element, zustand) ' +
        'VALUES (:id, :element, :zustand)', Parameter);
    end;
  finally
    Parameter.Free;
  end;
end;

function KnopfAn(Quelle: Integer; const Belegart, Benutzer, Element: string): Boolean;
var
  Zustand: string;
begin
  Zustand := ElementZustand(Quelle, Belegart, Benutzer, Element);
  Result := Zustand <> 'unsichtbar';
end;

function TabelleDa(const Name: string): Boolean;
begin
  Result := Bereit and (PlanlosDB.Ganzzahl(
    'SELECT COUNT(*) FROM sqlite_master WHERE type = ''table'' AND name = ' +
    QuotedStr(Name)) > 0);
end;

procedure AltenSatzKopieren(Quelle: Integer; const AltesFenster, AlterKontext, NeueArt: string);
var
  Parameter, Zeile, Elemente, Spalten: TStringList;
  Satz: TEinstellung;
  Fehler, Rest: string;
  i, Tab: Integer;
  Neu: Boolean;
begin
  if not TabelleDa('fenstereinstellung') then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  Elemente := TStringList.Create;
  Spalten := TStringList.Create;
  try
    Parameter.Values['fenster'] := AltesFenster;
    Parameter.Values['kontext'] := AlterKontext;
    PlanlosDB.ErsteZeile(
      'SELECT id, sql_text, sortierung, filter, links, oben, breite, hoehe ' +
      'FROM fenstereinstellung WHERE fenster = :fenster AND kontext = :kontext',
      Parameter, Zeile);
    if Zeile.Values['id'] = '' then
      Exit;
    if not EinstellungBereit(Quelle, NeueArt, BenutzerAdmin, Satz, Neu) then
      Exit;
    if (Trim(Zeile.Values['sql_text']) <> '') and (Satz.SqlText = StandardSql(Quelle)) then
      Satz.SqlText := Zeile.Values['sql_text'];
    if Zeile.Values['sortierung'] <> '' then
      Satz.Sortierung := Zeile.Values['sortierung'];
    if Zeile.Values['filter'] <> '' then
      Satz.Filter := Zeile.Values['filter'];
    if StrToIntDef(Zeile.Values['breite'], 0) > 40 then
    begin
      Satz.Kaskadiert := False;
      Satz.Links := StrToIntDef(Zeile.Values['links'], 0);
      Satz.Oben := StrToIntDef(Zeile.Values['oben'], 0);
      Satz.Breite := StrToIntDef(Zeile.Values['breite'], 0);
      Satz.Hoehe := StrToIntDef(Zeile.Values['hoehe'], 0);
    end;
    EinstellungSpeichern(Satz, Fehler);
    if TabelleDa('fensterelement') then
    begin
      Parameter.Clear;
      Parameter.Values['id'] := Zeile.Values['id'];
      PlanlosDB.AlleZeilen(
        'SELECT element, zustand FROM fensterelement WHERE einstellung_id = :id',
        Parameter, Spalten, Elemente);
      for i := 0 to Elemente.Count - 1 do
      begin
        Tab := Pos(#9, Elemente[i]);
        if Tab < 2 then
          Continue;
        Rest := Copy(Elemente[i], Tab + 1, MaxInt);
        ElementSetzen(Quelle, NeueArt, BenutzerAdmin, Copy(Elemente[i], 1, Tab - 1), Rest);
      end;
    end;
  finally
    Spalten.Free;
    Elemente.Free;
    Zeile.Free;
    Parameter.Free;
  end;
end;

procedure QuelleAnlegen(Quelle: Integer);
var
  Satz: TEinstellung;
  Neu: Boolean;
begin
  if not EinstellungBereit(Quelle, BelegartHaupt, BenutzerAdmin, Satz, Neu) then
    Exit;
end;

procedure BelegartenKopieren;
var
  Spalten, Zeilen: TStringList;
  i: Integer;
  Art: string;
begin
  if not TabelleDa('modulart') or not TabelleDa('fenstereinstellung') then
    Exit;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen('SELECT kuerzel FROM modulart ORDER BY id', nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Art := Zeilen[i];
      AltenSatzKopieren(QArtikelAussuchen, 'artikelwahl', Art, Art);
      AltenSatzKopieren(QStueckAussuchen, 'stuecklistewahl', Art, Art);
      AltenSatzKopieren(QBeleg, 'beleg', Art, Art);
    end;
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure LeistenbildNachAllgemein; forward;
procedure OptikVorgabe; forward;

procedure EinstellungMigrieren;
const
  Masken: array[1..13] of string = (
    'kunde', 'lieferant', 'kontakt', 'mitarbeiter', 'artikel', 'artikelgruppe',
    'einheit', 'kategorie', 'gruppierung', 'stuecklistengruppe', 'projekt',
    'textbaustein', 'modulart');
var
  i: Integer;
begin
  if not Bereit then
    Exit;
  if PlanlosDB.ParameterLesen('einstellung_v24', '') = '' then
  begin
    for i := 1 to 13 do
      AltenSatzKopieren(i, 'suche', Masken[i], BelegartHaupt);
    AltenSatzKopieren(QArtikelAussuchen, 'artikelwahl', '', BelegartHaupt);
    AltenSatzKopieren(QStueckAussuchen, 'stuecklistewahl', '', BelegartHaupt);
    BelegartenKopieren;
    PlanlosDB.ParameterSetzen('einstellung_v24', '1');
  end;
  for i := QKundeHaupt to QBenutzerText do
    QuelleAnlegen(i);
  for i := QBeleg to QAllgemein do
    QuelleAnlegen(i);
  if TabelleDa('fensterelement') then
    PlanlosDB.Ausfuehren('DROP TABLE fensterelement', nil);
  if TabelleDa('fenstereinstellung') then
    PlanlosDB.Ausfuehren('DROP TABLE fenstereinstellung', nil);
  LeistenbildNachAllgemein;
  OptikVorgabe;
  { textbaustein hat beschreibung und textart. Gespeicherte Listen,
    die noch bezeichnung abfragen, werden auf die echten Spalten gesetzt.
    Die Bausteine selbst bleiben. }
  if TabelleDa('einstellung') then
    PlanlosDB.Ausfuehren(
      'UPDATE einstellung SET sql_text = ' +
      QuotedStr('SELECT id, beschreibung, textart, modulart FROM textbaustein ' +
      'ORDER BY beschreibung, id') +
      ' WHERE INSTR(LOWER(sql_text), ''from textbaustein'') > 0' +
      ' AND INSTR(LOWER(sql_text), ''bezeichnung'') > 0', nil);
end;

procedure OptikVorgabe;

  function ElementDa(const Benutzer, Element: string): Boolean;
  var
    Satz: TEinstellung;
    Parameter: TStringList;
  begin
    Result := False;
    if not EinstellungLesen(QAllgemein, BelegartHaupt, Benutzer, Satz) then
      Exit;
    Parameter := TStringList.Create;
    try
      Parameter.Values['id'] := IntToStr(Satz.Id);
      Parameter.Values['element'] := Element;
      Result := PlanlosDB.SkalarMit(
        'SELECT COUNT(*) FROM einstellung_element WHERE einstellung_id = :id ' +
        'AND element = :element', Parameter) <> '0';
    finally
      Parameter.Free;
    end;
  end;

  procedure Fuer(const Benutzer: string);
  begin
    if Trim(Benutzer) = '' then
      Exit;
    if not ElementDa(Benutzer, 'titel_farbe') then
      ElementWertSetzen(QAllgemein, BelegartHaupt, Benutzer, 'titel_farbe', 'B7B73E');
    if not ElementDa(Benutzer, 'hintergrund') then
    begin
      ElementWertSetzen(QAllgemein, BelegartHaupt, Benutzer, 'hintergrund',
        'Tastaturblau1');
      if not ElementDa(Benutzer, 'hintergrund_art') then
        ElementWertSetzen(QAllgemein, BelegartHaupt, Benutzer, 'hintergrund_art',
          'kachel');
    end;
  end;

var
  Spalten, Zeilen: TStringList;
  i: Integer;
begin
  if not Bereit then
    Exit;
  if PlanlosDB.ParameterLesen('optik_vorgabe', '') <> '' then
    Exit;
  Fuer(BenutzerAdmin);
  if TabelleDa('benutzer') then
  begin
    Spalten := TStringList.Create;
    Zeilen := TStringList.Create;
    try
      PlanlosDB.AlleZeilen('SELECT name FROM benutzer', nil, Spalten, Zeilen);
      for i := 0 to Zeilen.Count - 1 do
        Fuer(Zeilen[i]);
    finally
      Zeilen.Free;
      Spalten.Free;
    end;
  end;
  PlanlosDB.ParameterSetzen('optik_vorgabe', '1');
end;

procedure LeistenbildNachAllgemein;
var
  Spalten, Zeilen: TStringList;
  i, Tab: Integer;
  Benutzer, Name, Art, Bisher: string;
  Gesehen: TStringList;
begin
  if not Bereit then
    Exit;
  if PlanlosDB.ParameterLesen('leistenbild_allgemein', '') <> '' then
    Exit;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Gesehen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT e.benutzer, el.zustand, ' +
      '(SELECT el2.zustand FROM einstellung_element el2 ' +
      'WHERE el2.einstellung_id = e.id AND el2.element = ''hintergrund_art'') ' +
      'FROM einstellung e JOIN einstellung_element el ON el.einstellung_id = e.id ' +
      'WHERE e.quelle_id <> ' + IntToStr(QAllgemein) +
      ' AND el.element = ''hintergrund'' AND TRIM(el.zustand) <> '''' ' +
      'AND el.zustand <> ''kein'' ORDER BY e.id', nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Tab := Pos(#9, Zeilen[i]);
      if Tab < 2 then
        Continue;
      Benutzer := Copy(Zeilen[i], 1, Tab - 1);
      if Gesehen.IndexOf(Benutzer) >= 0 then
        Continue;
      Gesehen.Add(Benutzer);
      Bisher := ElementZustand(QAllgemein, BelegartHaupt, Benutzer, 'hintergrund');
      if (Bisher <> '') and (Bisher <> 'kein') then
        Continue;
      Name := Copy(Zeilen[i], Tab + 1, MaxInt);
      Tab := Pos(#9, Name);
      Art := '';
      if Tab > 0 then
      begin
        Art := Copy(Name, Tab + 1, MaxInt);
        Name := Copy(Name, 1, Tab - 1);
      end;
      ElementWertSetzen(QAllgemein, BelegartHaupt, Benutzer, 'hintergrund', Name);
      if Art = 'einpassen' then
        ElementWertSetzen(QAllgemein, BelegartHaupt, Benutzer, 'hintergrund_art',
          'einpassen')
      else if Art <> '' then
        ElementWertSetzen(QAllgemein, BelegartHaupt, Benutzer, 'hintergrund_art',
          'kachel');
    end;
    PlanlosDB.ParameterSetzen('leistenbild_allgemein', '1');
  finally
    Gesehen.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
end;

end.
