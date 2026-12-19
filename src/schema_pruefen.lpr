program schema_pruefen;

{ Prüft das erste Planlos-Schema, ohne ein Fenster zu öffnen.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  {$IFDEF UNIX}
  cwstring,
  {$ENDIF}
  Classes, SysUtils,
  udatenbank, umaske, ubeleg, ubenutzer, uartikel, unachschlage, uprojekt,
  utextbaustein, udruck, umodulart, urechner, udatum,   udrucklayout, utestdaten,
  ubelegarttausch, upostfach, uki,
  ufensterdaten, ugrafik, ustueckliste, ueinstellung, FPImage, FPWritePNG;

var
  ImportModus: TBelegartWahl;

function ImportWahl(const Zusammenfassung, Bezeichnung, Kuerzel: string;
  Konflikt: Boolean; var NeuerName, NeuesKuerzel: string): TBelegartWahl;
begin
  if not Konflikt then
  begin
    if (Pos(Bezeichnung, Zusammenfassung) = 0) or (Pos(Kuerzel, Zusammenfassung) = 0) then
      ImportModus := bwAbbrechen;
    Result := bwNeu;
    Exit;
  end;
  Result := ImportModus;
  if Result = bwKopie then
  begin
    NeuerName := Bezeichnung + ' Kopie';
    NeuesKuerzel := Kuerzel + 'x';
  end;
end;

function WinBytes(const Text: string): RawByteString;
var
  Bisher: TSystemCodePage;
  U: UnicodeString;
begin
  U := UTF8Decode(Text);
  Bisher := DefaultSystemCodePage;
  DefaultSystemCodePage := 1252;
  try
    Result := RawByteString(U);
  finally
    DefaultSystemCodePage := Bisher;
  end;
end;

var
  DB: TPlanlosDatenbank;
  Pfad, Id1, Eltern, Name, Fehler, Aktion: string;
  Frisch, Erlaubt: Boolean;
  Werte, Gelesen: TStringList;
  MitarbeiterId, KundeId, AngebotId, RechnungId, ZweitesId, KopieId: Int64;
  Tasten: TTastenListe;
  Positionen: TPosListe;
  Summe: TBelegSumme;
  Kopf: TBelegKopf;
  Art: TBelegart;
  ArtEinstellung: TBelegartEinstellung;
  FolgeFehler, Meldung, Hash, Salz: string;
  FS: TFormatSettings;
  Rabatt: Double;
  Filter: TExplorerFilter;
  Sitz: TSitzung;
  SpaltenX, ZeilenX: TStringList;
  ProjektStamm: TProjekt;
  Baustein: TTextbaustein;
  Vorlage: TDruckvorlage;
  DruckLayout, DruckLayout2: TDruckLayout;
  FensterSatz, FensterSatz2: TFensterSatz;
  ESatz, ESatz2: TEinstellung;
  FensterZeilen: TStringList;
  Sicherung: TSearchRec;
  BildId: Int64;
  Roh: RawByteString;
  Bild: TFPMemoryImage;
  Schreiber: TFPWriterPNG;
  Strom: TStringStream;
  Stueck, StueckGelesen: TStueckliste;
  GruppeProbe, GruppeDoppelt: TStueckGruppe;
  ProbePos: array[0..1] of TBelegPosition;
  OptProbe: TPosListe;
  LayoutHinweis: string;
  SeitenZahl, iPos: Integer;
  DatumJahr, DatumMonat, DatumTag: Word;
  Inhalt: RawByteString;
  FachProbe: TPostfach;
  KiProbe: TKiZugang;
  DruckKopf: TBelegKopf;
  Viele: array of TBelegPosition;

  procedure Fehlschlag(const Text: string);
  begin
    WriteLn(StdErr, 'Fehler: ', Text);
    Halt(1);
  end;

begin
  if Sha256Hex('abc') <>
    'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad' then
    Fehlschlag('SHA-256 von abc stimmt nicht.');
  if Sha256Hex('') <>
    'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855' then
    Fehlschlag('SHA-256 der leeren Zeichenkette stimmt nicht.');

  Frisch := ParamCount = 0;
  if Frisch then
    Pfad := IncludeTrailingPathDelimiter(GetTempDir) + 'planlos-pruefung.sqlite'
  else
    Pfad := ParamStr(1);

  if Frisch and FileExists(Pfad) then
    DeleteFile(Pfad);

  DB := TPlanlosDatenbank.Create;
  PlanlosDB := DB;
  try
    DB.VerbindenSQLite(Pfad);
    DB.SchemaSicherstellen;
    if Frisch then
    begin
      if not DB.FremdschluesselAktiv then
        Fehlschlag('Fremdschlüssel sind aus.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM modulart') <> 5 then
        Fehlschlag('Es sollen 5 Belegarten angelegt sein.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM adresskategorie') <> 4 then
        Fehlschlag('Es sollen 4 Adressarten angelegt sein.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM adresse') <> 1 then
        Fehlschlag('Es soll genau der Mitarbeiter Admin angelegt sein.');
      if DB.Skalar(
        'SELECT nachname FROM adresse a JOIN adresskategorie k ON k.id = a.kategorie_id ' +
        'WHERE k.bezeichnung = ''Mitarbeiter''') <> 'Admin' then
        Fehlschlag('Der erste Mitarbeiter soll Admin heißen.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM benutzer') <> 1 then
        Fehlschlag('Es soll einen Anwender geben.');
      if DB.Skalar(
        'SELECT r.bezeichnung FROM benutzer b JOIN rolle r ON r.id = b.rolle_id ' +
        'WHERE b.name = ''Admin''') <> 'Admin' then
        Fehlschlag('Admin soll die Rolle Admin haben.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM benutzer_rolle br JOIN rolle r ON r.id = br.rolle_id ' +
        'JOIN benutzer b ON b.id = br.benutzer_id WHERE b.name = ''Admin'' AND r.bezeichnung = ''Admin''') <> 1 then
        Fehlschlag('Der Benutzer Admin soll die Rolle Admin zusätzlich tragen.');
      if DB.Skalar('SELECT status FROM benutzer WHERE name = ''Admin''') <> 'aktiv' then
        Fehlschlag('Der Benutzer Admin soll aktiv sein.');
      if DB.Skalar(
        'SELECT a.nachname FROM benutzer b JOIN adresse a ON a.id = b.adresse_id ' +
        'WHERE b.name = ''Admin''') <> 'Admin' then
        Fehlschlag('Der Anwender Admin ist nicht mit dem Mitarbeiter verknüpft.');
      Hash := DB.Skalar('SELECT passwort_hash FROM benutzer WHERE name = ''Admin''');
      Salz := DB.Skalar('SELECT passwort_salz FROM benutzer WHERE name = ''Admin''');
      if (Length(Hash) <> 64) or (Length(Salz) < 16) or (Hash = '0000') then
        Fehlschlag('Das Passwort darf nicht im Klartext liegen.');
      if not Anmelden('Admin', '0000', Meldung) then
        Fehlschlag('Anmeldung Admin/0000: ' + Meldung);
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM rolle WHERE bezeichnung IN ' +
        '(''Admin'', ''DBAdmin'', ''Verkäufer'', ''Einkäufer'', ''Benutzer'')') <> 5 then
        Fehlschlag('Die fünf vorgegebenen Rollen fehlen.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM recht') <> 15 then
        Fehlschlag('Die alten Belegrechte sollen erhalten bleiben.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM rollenrecht') < 5 then
        Fehlschlag('Die neuen Rollenrechte fehlen.');
      Name := DB.Skalar(
        'SELECT bezeichnung FROM modulart WHERE kuerzel = ''auftragsbestaetigung''');
      if Name <> 'Auftragsbestätigung' then
        Fehlschlag('Bezeichnung falsch gelesen: ' + Name);
      Eltern := DB.Skalar(
        'SELECT h.kuerzel FROM modulart m ' +
        'JOIN modulart h ON h.id = m.hauptmodul_id ' +
        'WHERE m.kuerzel = ''rechnung''');
      if Eltern <> 'auftragsbestaetigung' then
        Fehlschlag('Die Rechnung soll auf die Auftragsbestätigung folgen.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM belegtaste WHERE aktion LIKE ''folge:%''') <> 0 then
        Fehlschlag('Die festen Übernahme-Knöpfe sollen weg sein.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM folgebeleg f ' +
        'JOIN modulart v ON v.id = f.von_modulart_id ' +
        'JOIN modulart n ON n.id = f.nach_modulart_id ' +
        'WHERE (v.kuerzel = ''angebot'' AND n.kuerzel = ''auftragsbestaetigung'') ' +
        'OR (v.kuerzel = ''angebot'' AND n.kuerzel = ''rechnung'') ' +
        'OR (v.kuerzel = ''auftragsbestaetigung'' AND n.kuerzel = ''rechnung'')') <> 3 then
        Fehlschlag('Die vorgegebenen Übernahmen fehlen.');
      Id1 := DB.ParameterLesen('installation_id', '');
      if Length(Id1) < 30 then
        Fehlschlag('Die Installationskennung fehlt.');
      DB.ParameterSetzen('kaskade', '0');
      DB.SchemaSicherstellen;
      if DB.ParameterLesen('kaskade', '') <> '0' then
        Fehlschlag('Ein geänderter Parameter wurde vom Schema überschrieben.');
      if DB.ParameterLesen('installation_id', '') <> Id1 then
        Fehlschlag('Die Installationskennung hat sich geändert.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM modulart') <> 5 then
        Fehlschlag('Das Schema hat Belegarten verdoppelt.');
      if DB.Ganzzahl('SELECT version FROM schema_info WHERE id = 1') <> 36 then
        Fehlschlag('Das Schema soll auf Version 36 stehen.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM sqlite_master WHERE type = ''table'' AND name = ''ki_zugang''') <> 1 then
        Fehlschlag('Der KI-Zugang fehlt in der Datenbank.');
      if DB.Skalar('SELECT anbieter FROM ki_zugang WHERE id = 1') <> 'simulation' then
        Fehlschlag('Der KI-Anbieter soll zuerst Simulation sein.');
      if DB.Skalar('SELECT schluessel FROM ki_zugang WHERE id = 1') <> '' then
        Fehlschlag('Der KI-Schlüssel soll anfangs leer sein.');
      if Pos('Simulation: Anweisung „Summe prüfen“ aus Fenster „Beleg“.',
        KiMeldung('simulation', 'Beleg', 'Summe prüfen')) <> 1 then
        Fehlschlag('Die Simulation nennt Anweisung und Fenster nicht.');
      if Pos('Hilfe zum aktuellen Fenster',
        KiMeldung('simulation', 'Angebot > Feld Projekt > Projekt aussuchen',
          'Was mache ich hier?')) = 0 then
        Fehlschlag('Die Hilfe zum aktuellen Fenster fehlt.');
      if Pos('Projekt aussuchen',
        KiMeldung('simulation', 'Angebot > Feld Projekt > Projekt aussuchen',
          'Wofuer ist dieses Fenster?')) = 0 then
        Fehlschlag('Die Fensterhilfe nennt den Weg der Auswahlliste nicht.');
      if Pos('Hilfe zu Tasten und Bedienung',
        KiMeldung('simulation', 'Beleg: Angebot', 'Wie loesche ich?')) = 0 then
        Fehlschlag('Die Hilfe zu den Tasten fehlt.');
      if Pos('F8', KiMeldung('simulation', 'Kunde', 'Welche Tasten gibt es?')) = 0 then
        Fehlschlag('Die Tastenhilfe der Liste nennt F8 nicht.');
      if Pos('Hilfe zu einer Funktion',
        KiMeldung('simulation', 'Hauptfenster', 'Wo stelle ich das Postfach ein?')) = 0 then
        Fehlschlag('Die Hilfe zum Postfach fehlt.');
      if Pos('Opt.', KiMeldung('simulation', 'Kunde',
        'Wie mache ich eine Position optional?')) = 0 then
        Fehlschlag('Die Hilfe zur optionalen Position fehlt.');
      if Pos('Hilfe zu einer Funktion',
        KiMeldung('simulation', 'Beleg', 'Wie ändere ich die Kaskadierung?')) = 0 then
        Fehlschlag('Die Hilfe zur Kaskadierung fehlt.');
      if Pos('Hilfe zum aktuellen Fenster',
        KiMeldung('simulation', 'Hauptfenster', 'Was ist das hier?')) = 0 then
        Fehlschlag('Die Fensterhilfe erkennt die Frage nicht.');
      if KiAnbieterNormal('xai') <> 'xai' then
        Fehlschlag('Der Anbieter xAI wird nicht erkannt.');
      if KiAnbieterNormal('simulation') <> 'simulation' then
        Fehlschlag('Der Anbieter Simulation wird nicht erkannt.');
      if KiMeldung('keiner', 'Beleg', 'Summe prüfen') <>
        'Kein KI-Anbieter ist eingestellt.' then
        Fehlschlag('Ohne Anbieter fehlt die kurze Meldung.');
      if KiMeldung('fremd', 'Hauptfenster', 'Hallo') <>
        'Kein KI-Anbieter ist eingestellt.' then
        Fehlschlag('Ein unbekannter Anbieter darf nichts nach außen schicken.');
      if KiMeldung('simulation', 'Beleg', '   ') <> '' then
        Fehlschlag('Eine leere Anweisung darf keine Meldung erzeugen.');
      if KiAuswahlWeg('Angebot', 'Projekt', 'Projekt aussuchen') <>
        'Angebot > Feld Projekt > Projekt aussuchen' then
        Fehlschlag('Der Weg zur Projektliste stimmt nicht.');
      SetLength(OptProbe, 2);
      OptProbe[0] := Default(TBelegPosition);
      OptProbe[0].ArtikelName := 'Pflicht';
      OptProbe[1] := Default(TBelegPosition);
      OptProbe[1].ArtikelName := 'Wahl';
      OptProbe[1].Optional := True;
      if not OptionaleStehenUnten(OptProbe) then
        Fehlschlag('Eine optionale Position ganz unten soll nicht nach unten gefragt werden.');
      OptProbe[0].Optional := True;
      OptProbe[1].Optional := False;
      if OptionaleStehenUnten(OptProbe) then
        Fehlschlag('Eine optionale Position über einer Pflichtposition soll nach unten gefragt werden.');
      OptProbe[0].Optional := True;
      OptProbe[1].Optional := True;
      if not OptionaleStehenUnten(OptProbe) then
        Fehlschlag('Wenn alle Positionen optional sind, stehen sie schon unten.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM sqlite_master WHERE type = ''table'' AND name = ''postfach''') <> 1 then
        Fehlschlag('Das Postfach fehlt in der Datenbank.');
      if DB.Skalar('SELECT mail_betreff FROM modulart WHERE kuerzel = ''rechnung''') <>
        'Ihre Rechnung {Nummer}' then
        Fehlschlag('Die Rechnung soll den Betreff Ihre Rechnung {Nummer} vorgeben.');
      if PlatzhalterErsetzen('Ihre Rechnung {Nummer} vom {Datum}', 'Rechnung', 'RE-9',
        '11.12.2026', 'Meier', '10,00 €', 'Stadtler') <>
        'Ihre Rechnung RE-9 vom 11.12.2026' then
        Fehlschlag('Die Platzhalter im Betreff werden nicht eingesetzt.');
      DB.Ausfuehren(
        'UPDATE modulart SET mail_betreff = ''Geaendert'' WHERE kuerzel = ''rechnung''', nil);
      DB.SchemaSicherstellen;
      if DB.Skalar('SELECT mail_betreff FROM modulart WHERE kuerzel = ''rechnung''') <>
        'Geaendert' then
        Fehlschlag('Ein geänderter E-Mail-Betreff wurde überschrieben.');
      DB.Ausfuehren(
        'UPDATE modulart SET mail_betreff = ''Ihre Rechnung {Nummer}'' WHERE kuerzel = ''rechnung''',
        nil);
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM sqlite_master WHERE type = ''table'' AND name = ''eigene_firma''') <> 1 then
        Fehlschlag('Die eigene Firma fehlt im Schema.');
      if DB.Ganzzahl('SELECT erechnung FROM modulart WHERE kuerzel = ''rechnung''') <> 1 then
        Fehlschlag('Die Rechnung soll E-Rechnung können.');
      if DB.Ganzzahl('SELECT erechnung FROM modulart WHERE kuerzel = ''angebot''') <> 0 then
        Fehlschlag('Das Angebot soll keine E-Rechnung vorgeben.');
      if DB.Ganzzahl(
        'SELECT textzeilen FROM modulart WHERE kuerzel = ''angebot''') <> 3 then
        Fehlschlag('Die Positionstext-Zeile soll mit 3 Zeilen beginnen.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM sqlite_master WHERE type = ''table'' AND ' +
        'name = ''fenstereinstellung''') <> 0 then
        Fehlschlag('Die alte Tabelle fenstereinstellung muss weg sein.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM einstellung WHERE quelle_id = 1 AND ' +
        'belegart = ''hauptfenster'' AND benutzer = ''Admin''') <> 1 then
        Fehlschlag('Der Admin-Satz für Kunde im Hauptfenster fehlt.');
      TextzeilenSchreiben('beleg', 'angebot', 5);
      if TextzeilenLesen('beleg', 'angebot') <> 5 then
        Fehlschlag('Die Mindesthöhe des Positionstextes bleibt nicht gespeichert.');
      TextzeilenSchreiben('beleg', 'angebot', 3);
      ProbePos[0] := Default(TBelegPosition);
      ProbePos[0].MengeMilli := 1000;
      ProbePos[0].EinzelpreisCent := 1000;
      ProbePos[1] := ProbePos[0];
      ProbePos[1].EinzelpreisCent := 5000;
      ProbePos[1].Optional := True;
      if SummeRechnen(ProbePos, False).NettoCent <> 1000 then
        Fehlschlag('Optionale Positionen zählen in die Summe.');
      Stueck := Default(TStueckliste);
      Stueck.Bezeichnung := 'Prüfungsliste';
      Stueck.Einheit := 'Stück';
      Stueck.Positionstext := 'erste Zeile' + LineEnding + 'zweite Zeile';
      if not StuecklisteSpeichern(Stueck, Fehler) then
        Fehlschlag('Stückliste mit Positionstext: ' + Fehler);
      if not StuecklisteLaden(Stueck.Id, StueckGelesen) or
         (StueckGelesen.Positionstext <> Stueck.Positionstext) then
        Fehlschlag('Der Positionstext der Stückliste bleibt nicht erhalten.');
      StuecklisteLoeschen(Stueck.Id, Fehler);
      if DB.Ganzzahl('SELECT COUNT(*) FROM einstellung WHERE benutzer = ''Admin''') < 40 then
        Fehlschlag('Die Admin-Sätze der Quellen fehlen beim Start.');
      if FensterlageBewusst(50, 50) or FensterlageBewusst(0, 0) or
         FensterlageBewusst(0, 40) then
        Fehlschlag('50/50 und leer sind keine gesetzte Fensterlage.');
      if not FensterlageBewusst(120, 80) then
        Fehlschlag('Eine andere Fensterlage soll gelten.');
      if ZeilenVkCent(8500, 240, 2000) <> 2448 then
        Fehlschlag('8,5 kg mal 2,40 Euro plus 20 Prozent sind nicht 24,48 Euro.');
      if ZeilenVkCent(500, 4500, 0) <> 2250 then
        Fehlschlag('0,5 Stunden mal 45 Euro sind nicht 22,50 Euro.');
      SetLength(Stueck.Zeilen, 2);
      Stueck.Zeilen[0].Bezeichnung := 'Stahl';
      Stueck.Zeilen[0].MengeMilli := 2000;
      Stueck.Zeilen[0].GewichtMilli := 8500;
      Stueck.Zeilen[1].Bezeichnung := 'Schweißen';
      Stueck.Zeilen[1].MengeMilli := 500;
      Stueck.Zeilen[1].Einheit := 'Stunden';
      if SummeGewichtMilli(Stueck.Zeilen) <> 8500 then
        Fehlschlag('Manuelles Gewicht wird nicht summiert.');
      if SummeStundenMilli(Stueck.Zeilen) <> 500 then
        Fehlschlag('Stunden werden nicht summiert.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM briefkopf') < 2 then
        Fehlschlag('Es sollen zwei Briefköpfe angelegt sein.');
      if not RechnerAuswerten('1,5 + 2,5', Rabatt, FolgeFehler) or
         (Abs(Rabatt - 4) > 0.0001) then
        Fehlschlag('1,5 + 2,5 ist nicht 4.');
      if not RechnerAuswerten('10*3', Rabatt, FolgeFehler) or (Abs(Rabatt - 30) > 0.0001) then
        Fehlschlag('10 mal 3 ist nicht 30.');
      if not RechnerAuswerten('100/4', Rabatt, FolgeFehler) or (Abs(Rabatt - 25) > 0.0001) then
        Fehlschlag('100 geteilt durch 4 ist nicht 25.');
      if not RechnerAuswerten('200+10%', Rabatt, FolgeFehler) or
         (Abs(Rabatt - 220) > 0.0001) then
        Fehlschlag('200 plus 10 Prozent sind nicht 220.');
      if not RechnerAuswerten('200-10%', Rabatt, FolgeFehler) or
         (Abs(Rabatt - 180) > 0.0001) then
        Fehlschlag('200 minus 10 Prozent sind nicht 180.');
      if not RechnerAuswerten('50*10%', Rabatt, FolgeFehler) or (Abs(Rabatt - 5) > 0.0001) then
        Fehlschlag('50 mal 10 Prozent sind nicht 5.');
      if RechnerAuswerten('1/0', Rabatt, FolgeFehler) then
        Fehlschlag('Teilen durch null hätte scheitern müssen.');
      if RechnerText(12.5) <> '12,5' then
        Fehlschlag('12,5 wird falsch geschrieben: ' + RechnerText(12.5));
      if RechnerText(-3) <> '-3' then
        Fehlschlag('Minus 3 wird falsch geschrieben.');
      if not DatumLesen('2026-11-26', DatumJahr, DatumMonat, DatumTag) or
         (DatumJahr <> 2026) or (DatumMonat <> 11) or (DatumTag <> 26) then
        Fehlschlag('Das ISO-Datum wird falsch gelesen.');
      if not DatumLesen('26.11.2026', DatumJahr, DatumMonat, DatumTag) or
         (DatumIso(DatumJahr, DatumMonat, DatumTag) <> '2026-11-26') then
        Fehlschlag('Das deutsche Datum wird falsch gelesen.');
      if not DatumLesen('1.2.2024', DatumJahr, DatumMonat, DatumTag) or
         (DatumIso(DatumJahr, DatumMonat, DatumTag) <> '2024-02-01') then
        Fehlschlag('Das kurze deutsche Datum wird falsch gelesen.');
      if not DatumLesen('29.02.2024', DatumJahr, DatumMonat, DatumTag) then
        Fehlschlag('Der 29. Februar 2024 ist ein gültiger Tag.');
      if DatumLesen('29.02.2025', DatumJahr, DatumMonat, DatumTag) then
        Fehlschlag('Der 29. Februar 2025 ist kein gültiger Tag.');
      if DatumLesen('31.04.2026', DatumJahr, DatumMonat, DatumTag) then
        Fehlschlag('Der 31. April ist kein gültiger Tag.');
      if DatumLesen('', DatumJahr, DatumMonat, DatumTag) then
        Fehlschlag('Ein leeres Datum hätte scheitern müssen.');
      if not DatumLesen('2026-11-05T08:00:00', DatumJahr, DatumMonat, DatumTag) or
         (DatumIso(DatumJahr, DatumMonat, DatumTag) <> '2026-11-05') then
        Fehlschlag('Ein Datum mit Uhrzeit wird falsch gelesen.');
      if DatumIso(2026, 11, 5) <> '2026-11-05' then
        Fehlschlag('Das Datum wird falsch geschrieben.');
      DruckLayout := LayoutStandard;
      if not LayoutPruefen(DruckLayout, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if not LayoutAusJson(LayoutAlsJson(DruckLayout), DruckLayout2, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if (DruckLayout2.Version <> 1) or (DruckLayout2.RandLinks <> 25) or
         (DruckLayout2.AnschriftOben <> 45) or (DruckLayout2.TextOben <> 105) or
         (Length(DruckLayout2.Spalten) <> 7) or
         (Length(DruckLayout2.Bereiche) <> 8) then
        Fehlschlag('Die Standardvorlage kommt nicht vollständig zurück.');
      LayoutMitFallback('{"version":9}', DruckLayout2, LayoutHinweis);
      if (DruckLayout2.Version <> 1) or (Pos('Layoutversion', LayoutHinweis) = 0) then
        Fehlschlag('Eine unbekannte Layoutversion soll die Standardvorlage lassen.');
      LayoutMitFallback('', DruckLayout2, LayoutHinweis);
      if (DruckLayout2.RandLinks <> 25) or (LayoutHinweis <> '') then
        Fehlschlag('Ein leeres Layout soll die Standardvorlage sein.');
      if not LayoutSpeichern(GetTempDir + 'planlos-layout.json', DruckLayout,
        FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if not LayoutLaden(GetTempDir + 'planlos-layout.json', DruckLayout2,
        FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if not DruckvorlageFuer('angebot', Vorlage) or (Vorlage.RandLinksMm <> 25) or
         (Vorlage.AnschriftObenMm <> 45) or (Vorlage.TextObenMm <> 105) then
        Fehlschlag('Die Standard-Druckvorlage fehlt oder hat nicht die DIN-Maße.');
      if not LayoutAusJson(Vorlage.LayoutText, DruckLayout, FolgeFehler) then
        Fehlschlag('Das gespeicherte Layout ist ungültig: ' + FolgeFehler);
      if (DruckLayout.Version <> 1) or (Length(DruckLayout.Spalten) <> 7) then
        Fehlschlag('Das gespeicherte Layout ist nicht die Standardvorlage.');
      if not VorlageAnlegen('probe', 'Probe', Vorlage.LayoutText, KopieId,
        FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if not VorlageKopieren(1, 'probekopie', 'Kopie der Standardvorlage',
        Vorlage.LayoutText, ZweitesId, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if (KopieId = 0) or (ZweitesId = 0) or (KopieId = ZweitesId) then
        Fehlschlag('Import und Kopie der Vorlage haben keine eigene Nummer.');
      if DB.Ganzzahl(
        'SELECT druckvorlage_id FROM modulart WHERE kuerzel = ''rechnung''') <> 1 then
        Fehlschlag('Jede Belegart soll die Standardvorlage nutzen.');
      Kopf := Default(TBelegKopf);
      Kopf.Nummer := 'ANG-1';
      Kopf.Bezeichnung := 'Fenstertest';
      Kopf.AdresseText := 'Meier GmbH' + LineEnding + 'Hauptstraße 1' + LineEnding +
        '12345 Musterstadt';
      Kopf.Erfasst := '2026-11-26';
      Kopf.Kopftext := 'Guten Tag';
      Kopf.Fusstext := 'Mit freundlichen Grüßen';
      Kopf.MwstRechnen := True;
      SetLength(Positionen, 40);
      for iPos := 0 to High(Positionen) do
      begin
        Positionen[iPos] := Default(TBelegPosition);
        Positionen[iPos].Text := 'Position ' + IntToStr(iPos + 1);
        Positionen[iPos].MengeMilli := 1000;
        Positionen[iPos].EinzelpreisCent := 100;
        Positionen[iPos].MwstSatz := 19;
        Positionen[iPos].Einheit := 'Stück';
      end;
      if not BelegPdfSchreiben(Kopf, Positionen, Vorlage, 'Angebot', 'Admin',
        GetTempDir + 'planlos-druck.pdf', SeitenZahl, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if SeitenZahl < 2 then
        Fehlschlag('Vierzig Positionen sollen auf mehr als eine Seite.');
      Inhalt := '';
      with TFileStream.Create(GetTempDir + 'planlos-druck.pdf', fmOpenRead) do
      try
        SetLength(Inhalt, Size);
        if Size > 0 then
          ReadBuffer(Inhalt[1], Size);
      finally
        Free;
      end;
      if Copy(Inhalt, 1, 5) <> '%PDF-' then
        Fehlschlag('Die Datei ist kein PDF.');
      if Pos('ANG-1', Inhalt) = 0 then
        Fehlschlag('Die Belegnummer fehlt im PDF.');
      if Pos('bertrag', Inhalt) = 0 then
        Fehlschlag('Der Übertrag auf der Folgeseite fehlt.');
      SetLength(Positionen, 1);
      if not BelegPdfSchreiben(Kopf, Positionen, Vorlage, 'Angebot', 'Admin',
        GetTempDir + 'planlos-druck.pdf', SeitenZahl, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if SeitenZahl <> 1 then
        Fehlschlag('Eine Position soll auf eine Seite passen.');
      SetLength(Positionen, 0);
      if DB.Ganzzahl(
        'SELECT datensatz_kopieren FROM modulart WHERE kuerzel = ''angebot''') <> 1 then
        Fehlschlag('DatensatzKopieren soll für Angebote an sein.');
      if DB.Ganzzahl(
        'SELECT kopieren_an FROM maske WHERE kuerzel = ''kunde''') <> 1 then
        Fehlschlag('KopierenAn soll für Kunden an sein.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM maske') <> 15 then
        Fehlschlag('Es sollen 15 Masken angelegt sein.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM maskenfeld') < 80 then
        Fehlschlag('Die Maskenfelder fehlen.');
      if DB.Skalar(
        'SELECT links || ''/'' || oben || ''/'' || beschriftung FROM maskenfeld f ' +
        'JOIN maske m ON m.id = f.maske_id WHERE m.kuerzel = ''kunde'' AND f.spalte = ''nachname''')
        <> '79/50/Nachname' then
        Fehlschlag('Nachname steht nicht wie in der alten Maske.');
      if DB.Skalar(
        'SELECT feldart || ''/'' || beschriftung FROM maskenfeld f ' +
        'JOIN maske m ON m.id = f.maske_id WHERE m.kuerzel = ''kunde'' AND f.spalte = ''kategorie''')
        <> 'auswahl/Kategorie>' then
        Fehlschlag('Kategorie soll eine Auswahlliste sein.');
      if DB.Skalar(
        'SELECT hintergrund FROM maskenfeld f JOIN maske m ON m.id = f.maske_id ' +
        'WHERE m.kuerzel = ''kunde'' AND f.spalte = ''firma''') <> 'lime' then
        Fehlschlag('Die Firma soll die grüne Hinterlegung haben.');
      if not FeldSichtbar('kunde', 'firma') then
        Fehlschlag('Die Kundenmaske soll die Firma zeigen.');
      if not FeldSichtbar('kunde', 'rabatt_prozent') then
        Fehlschlag('Die Kundenmaske soll den Rabatt zeigen.');
      if FeldSichtbar('mitarbeiter', 'firma') then
        Fehlschlag('Die Mitarbeitermaske soll die Firma verstecken.');
      if FeldSichtbar('mitarbeiter', 'rabatt_prozent') then
        Fehlschlag('Die Mitarbeitermaske soll den Rabatt verstecken.');
      if FeldSichtbar('lieferant', 'rabatt_prozent') then
        Fehlschlag('Die Lieferantenmaske soll den Rabatt verstecken.');
      if not FeldSichtbar('lieferant', 'telefax') then
        Fehlschlag('Die Lieferantenmaske soll das Telefax zeigen.');
      if not MaskenRecht('Administrator', 'mitarbeiter', 'loeschen') then
        Fehlschlag('Die alte Rolle Administrator darf Mitarbeiter löschen.');
      if DB.Skalar(
        'SELECT loeschen FROM rollenrecht t JOIN rolle r ON r.id = t.rolle_id ' +
        'WHERE r.bezeichnung = ''Admin'' AND t.zielart = ''maske'' AND t.ziel = ''mitarbeiter''') <> '1' then
        Fehlschlag('Die Rolle Admin darf Mitarbeiter löschen.');
      if DB.Skalar(
        'SELECT loeschen FROM rollenrecht t JOIN rolle r ON r.id = t.rolle_id ' +
        'WHERE r.bezeichnung = ''Benutzer'' AND t.zielart = ''beleg'' AND t.ziel = ''angebot''') <> '0' then
        Fehlschlag('Die Grundrolle darf nichts löschen.');
      if MaskenRecht('Gruppenleiter', 'kunde', 'loeschen') then
        Fehlschlag('Der Gruppenleiter darf nicht löschen.');
      if not MaskenRecht('Gruppenleiter', 'kunde', 'neu') then
        Fehlschlag('Der Gruppenleiter darf anlegen.');
      if MaskenRecht('Abteilungsleiter', 'kontakt', 'loeschen') then
        Fehlschlag('Der Abteilungsleiter darf nicht löschen.');

      Werte := TStringList.Create;
      Gelesen := TStringList.Create;
      try
        Werte.Values['vorname'] := 'Eva';
        MitarbeiterId := AdresseSpeichern('mitarbeiter', 0, Werte, Fehler);
        if MitarbeiterId <> 0 then
          Fehlschlag('Ohne Nachname darf kein Mitarbeiter entstehen.');
        Werte.Values['nachname'] := 'Meier';
        MitarbeiterId := AdresseSpeichern('mitarbeiter', 0, Werte, Fehler);
        if MitarbeiterId = 0 then
          Fehlschlag(Fehler);
        Werte.Clear;
        Werte.Values['firma'] := 'Müller GmbH';
        Werte.Values['nachname'] := 'Müller';
        Werte.Values['rabatt_prozent'] := '5,5';
        Werte.Values['frei1'] := 'Regal 3';
        Werte.Values['telefon_privat'] := '040-1';
        KundeId := AdresseSpeichern('kunde', 0, Werte, Fehler);
        if KundeId = 0 then
          Fehlschlag(Fehler);
        if TrefferZahl('kunde', 'Meier') <> 0 then
          Fehlschlag('Meier ist als Kunde sichtbar.');
        if TrefferZahl('mitarbeiter', 'Meier') <> 1 then
          Fehlschlag('Meier ist als Mitarbeiter nicht auffindbar.');
        if TrefferZahl('kunde', 'Müller') <> 1 then
          Fehlschlag('Müller ist als Kunde nicht auffindbar.');
        if TrefferZahl('mitarbeiter', 'Müller') <> 0 then
          Fehlschlag('Müller ist als Mitarbeiter sichtbar.');
        if TrefferZahl('lieferant', '') <> 0 then
          Fehlschlag('Die Lieferantensuche ist nicht leer.');
        AdresseLesen(KundeId, Gelesen);
        FS := DefaultFormatSettings;
        FS.DecimalSeparator := '.';
        if not TryStrToFloat(StringReplace(Gelesen.Values['rabatt_prozent'],
          ',', '.', []), Rabatt, FS) then
          Fehlschlag('Rabatt nicht lesbar: ' + Gelesen.Values['rabatt_prozent']);
        if Abs(Rabatt - 5.5) > 0.001 then
          Fehlschlag('Rabatt falsch gespeichert: ' + Gelesen.Values['rabatt_prozent']);
        if Gelesen.Values['frei1'] <> 'Regal 3' then
          Fehlschlag('Frei1 wurde nicht gespeichert.');
        if Gelesen.Values['telefon_privat'] <> '040-1' then
          Fehlschlag('Tel_Privat wurde nicht gespeichert.');
      finally
        Gelesen.Free;
        Werte.Free;
      end;

      Tasten := TastenLaden('kunde', 'suche');
      if not TasteFinden(Tasten, 1, 2, Aktion, Erlaubt) or (Aktion <> 'neu') or
         not Erlaubt then
        Fehlschlag('F2 der Kundensuche soll Neu und freigeschaltet sein.');
      Tasten := TastenLaden('kontakt', 'suche');
      if not TasteFinden(Tasten, 1, 8, Aktion, Erlaubt) or Erlaubt then
        Fehlschlag('Bei Kontakten ist Löschen in der Tastenbelegung aus.');
      Tasten := TastenLaden('kunde', 'eingabe');
      if not TasteFinden(Tasten, 1, 10, Aktion, Erlaubt) or (Aktion <> 'speichern') then
        Fehlschlag('F10 der Eingabe soll Speichern sein.');

      SetLength(Positionen, 2);
      Positionen[0].Text := 'Beratung';
      Positionen[0].MengeMilli := 1000;
      Positionen[0].Einheit := 'Stück';
      Positionen[0].EinzelpreisCent := 1001;
      Positionen[0].MwstSatz := 19;
      Positionen[1].Text := 'Material';
      Positionen[1].MengeMilli := 2500;
      Positionen[1].Einheit := 'Stück';
      Positionen[1].EinzelpreisCent := 333;
      Positionen[1].MwstSatz := 7;
      if PositionNetto(Positionen[0]) <> 1001 then
        Fehlschlag('Netto der ersten Position ist falsch.');
      if PositionNetto(Positionen[1]) <> 833 then
        Fehlschlag('Netto der zweiten Position rundet nicht kaufmännisch.');
      Summe := SummeRechnen(Positionen, True);
      if Summe.NettoCent <> 1834 then
        Fehlschlag('Netto gesamt ist ' + IntToStr(Summe.NettoCent));
      if Summe.SteuerCent <> 248 then
        Fehlschlag('MwSt gesamt ist ' + IntToStr(Summe.SteuerCent));
      if Summe.BruttoCent <> 2082 then
        Fehlschlag('Brutto ist ' + IntToStr(Summe.BruttoCent));
      Kopf.Modulart := 'angebot';
      Kopf.AdresseId := KundeId;
      Kopf.Bezeichnung := 'Testangebot';
      Kopf.Id := 0;
      AngebotId := BelegSpeichern(Kopf, Positionen, FolgeFehler);
      if AngebotId = 0 then
        Fehlschlag(FolgeFehler);
      if BelegNummer(AngebotId) <> 'ANG-1' then
        Fehlschlag('Angebotsnummer ist ' + BelegNummer(AngebotId));
      if BelegartEinstellungLoeschen(1, FolgeFehler) then
        Fehlschlag('Eine benutzte Belegart wurde gelöscht.')
      else if Pos('Belege', FolgeFehler) = 0 then
        Fehlschlag('Die Meldung beim Löschen der Belegart ist unklar: ' + FolgeFehler);
      KopieId := BelegartEinstellungKopieren(1, FolgeFehler);
      if KopieId = 0 then
        Fehlschlag(FolgeFehler);
      if not BelegartEinstellungLoeschen(KopieId, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      RechnungId := FolgebelegErzeugen(AngebotId, 'rechnung', FolgeFehler);
      if RechnungId = 0 then
        Fehlschlag(FolgeFehler);
      if BelegNummer(RechnungId) <> 'RE-1' then
        Fehlschlag('Rechnungsnummer ist ' + BelegNummer(RechnungId));
      if not BelegLaden(RechnungId, Kopf, Positionen) then
        Fehlschlag('Die Rechnung lässt sich nicht lesen.');
      if Kopf.BezugNummer <> 'ANG-1' then
        Fehlschlag('Die Rechnung merkt sich das Angebot nicht.');
      if Length(Positionen) <> 2 then
        Fehlschlag('Die Rechnung hat die Positionen nicht übernommen.');
      Summe := SummeRechnen(Positionen, Kopf.MwstRechnen);
      if Summe.BruttoCent <> 2082 then
        Fehlschlag('Die Rechnungssumme weicht ab.');
      if (Positionen[0].MwstSatz <> 19) or (Positionen[1].MwstSatz <> 7) then
        Fehlschlag('Die Steuersätze wurden nicht kopiert.');
      Kopf.Id := 0;
      Kopf.Modulart := 'angebot';
      Kopf.AdresseId := KundeId;
      Kopf.Bezeichnung := 'Zweites Angebot';
      Kopf.BezugId := 0;
      SetLength(Positionen, 0);
      ZweitesId := BelegSpeichern(Kopf, Positionen, FolgeFehler);
      if ZweitesId = 0 then
        Fehlschlag(FolgeFehler);
      if BelegNummer(ZweitesId) <> 'ANG-2' then
        Fehlschlag('Das zweite Angebot hat die Nummer ' + BelegNummer(ZweitesId));
      KopieId := BelegKopieren(AngebotId, FolgeFehler);
      if KopieId = 0 then
        Fehlschlag(FolgeFehler);
      if BelegNummer(KopieId) <> 'ANG-3' then
        Fehlschlag('Die Kopie hat die Nummer ' + BelegNummer(KopieId));
      if not BelegLaden(KopieId, Kopf, Positionen) then
        Fehlschlag('Die Kopie lässt sich nicht lesen.');
      if (Kopf.Bezeichnung <> 'Testangebot') or (Length(Positionen) <> 2) then
        Fehlschlag('Die Kopie übernimmt Kopf oder Positionen nicht.');
      if not BelegLoeschen(KopieId, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if BelegLaden(KopieId, Kopf, Positionen) then
        Fehlschlag('Der gelöschte Beleg ist noch da.');
      if FolgebelegErzeugen(AngebotId, 'bestellung', FolgeFehler) <> 0 then
        Fehlschlag('Aus einem Angebot darf keine Bestellung entstehen.');
      if not BelegartLaden('bestellung', Art) or (Art.EmpfaengerMaske <> 'lieferant') then
        Fehlschlag('Eine Bestellung sucht den Lieferanten.');
      if not BelegartLaden('projekt', Art) or Art.Summe or Art.Mwst or Art.Positionen then
        Fehlschlag('Ein Projekt hat keine Positionen und keine MwSt.');
      if not Art.Intern then
        Fehlschlag('Ein Projekt zeigt den internen Bereich.');
      if not BelegartLaden('angebot', Art) or (Art.Breite <> 793) or
         (Art.ZeichenText <> 'Ihr Zeichen:') or not Art.ZeigeKopftext then
        Fehlschlag('Die Angebotsmaske hat nicht die alten Maße oder Felder.');
      if BereichHoehe('summe', False) <> 23 then
        Fehlschlag('Zugeklappte Summen dürfen nicht die Fußhöhe bekommen.');
      if BereichHoehe('fuss', False) <> 17 then
        Fehlschlag('Der zugeklappte Fuß ist 17 hoch.');
      if BereichHoehe('summe', True) <> 94 then
        Fehlschlag('Offene Summen sind 94 hoch.');
      if VkCent(1000, 1500, 0) <> 1150 then
        Fehlschlag('15 Prozent auf 10 Euro sind nicht 11,50.');
      if VkCent(1000, 1500, 1000) <> 1035 then
        Fehlschlag('10 Prozent Rabatt auf 11,50 Euro sind nicht 10,35.');
      SetLength(Positionen, 1);
      Positionen[0] := Default(TBelegPosition);
      Positionen[0].MengeMilli := 1000;
      Positionen[0].EkCent := 1000;
      Positionen[0].EinzelpreisCent := 1150;
      if InternRechnen(Positionen).GewinnCent <> 150 then
        Fehlschlag('Der Gewinn aus 10 Euro EK und 11,50 VK ist nicht 1,50.');
      KlappMerken('Admin', 1, 'summe', False);
      if KlappOffen('Admin', 1, 'summe', True) then
        Fehlschlag('Der zugeklappte Bereich wurde nicht gemerkt.');
      if not BelegLaden(AngebotId, Kopf, Positionen) then
        Fehlschlag('Das Angebot lässt sich für den Preis nicht lesen.');
      Positionen[0].EkCent := 2500;
      Positionen[0].AufschlagBp := 1000;
      Positionen[0].RabattBp := 500;
      Kopf.IhrZeichen := 'AZ-9';
      if BelegSpeichern(Kopf, Positionen, FolgeFehler) = 0 then
        Fehlschlag(FolgeFehler);
      if not BelegLaden(AngebotId, Kopf, Positionen) then
        Fehlschlag('Das Angebot lässt sich nach dem Preis nicht lesen.');
      if (Positionen[0].EkCent <> 2500) or (Positionen[0].AufschlagBp <> 1000) or
         (Positionen[0].RabattBp <> 500) or (Kopf.IhrZeichen <> 'AZ-9') then
        Fehlschlag('EK, Aufschlag, Rabatt oder Ihr Zeichen bleiben nicht stehen.');
      if SummeRechnen(Positionen, Kopf.MwstRechnen).BruttoCent <> 2082 then
        Fehlschlag('Der gespeicherte EK darf die VK-Summe nicht ändern.');
      Positionen[0].EkCent := 0;
      Positionen[0].AufschlagBp := 0;
      Positionen[0].RabattBp := 0;
      Kopf.IhrZeichen := '';
      if BelegSpeichern(Kopf, Positionen, FolgeFehler) = 0 then
        Fehlschlag(FolgeFehler);
      SetLength(Positionen, 3);
      Positionen[1].Text := '';
      Positionen[1].ArtikelName := '';
      Positionen[1].Gruppe := '';
      Positionen[1].ArtikelId := 0;
      Positionen[1].EkCent := 0;
      Positionen[1].EinzelpreisCent := 0;
      Positionen[2] := Default(TBelegPosition);
      Positionen[2].ArtikelName := 'Sonderteil';
      Positionen[2].MengeMilli := 1000;
      Positionen[2].EinzelpreisCent := 50;
      Positionen[2].MwstSatz := 19;
      if BelegSpeichern(Kopf, Positionen, FolgeFehler) = 0 then
        Fehlschlag(FolgeFehler);
      if not BelegLaden(AngebotId, Kopf, Positionen) then
        Fehlschlag('Der Beleg lässt sich nach dem Aufräumen nicht lesen.');
      if (Length(Positionen) <> 2) or (Positionen[1].Text <> 'Sonderteil') then
        Fehlschlag('Leere Zeilen bleiben stehen oder der Artikelname wird nicht zum Text.');
      if BelegAnzahl('angebot', 'Meier') <> 0 then
        Fehlschlag('Die Belegsuche findet einen falschen Namen.');
      if BelegAnzahl('angebot', 'ANG-1') <> 1 then
        Fehlschlag('Die Belegsuche findet ANG-1 nicht.');
      if BelegAnzahl('rechnung', '') <> 1 then
        Fehlschlag('Es soll genau eine Rechnung geben.');

      if not Anmelden('Admin', '0000', Meldung) then
        Fehlschlag('Anmeldung Admin/0000: ' + Meldung);
      if not Anmelden('Admin', '9999', Meldung) then
      begin
        if Pos('Passwort', Meldung) = 0 then
          Fehlschlag('Falsches Passwort ohne klare Meldung: ' + Meldung);
      end
      else
        Fehlschlag('Ein falsches Passwort wurde angenommen.');
      if Anmelden('Niemand', '0000', Meldung) then
        Fehlschlag('Einen unbekannten Anwender gibt es nicht.')
      else if Pos('Anwender', Meldung) = 0 then
        Fehlschlag('Unbekannter Anwender ohne klare Meldung: ' + Meldung);
      if not Anmelden('Admin', '0000', Meldung) then
        Fehlschlag('Die zweite Anmeldung schlägt fehl: ' + Meldung);
      if not AktionZulaessig('maske', 'mitarbeiter', 'loeschen', Meldung) then
        Fehlschlag('Admin darf Mitarbeiter löschen: ' + Meldung);
      if not AktionZulaessig('beleg', 'rechnung', 'drucken', Meldung) then
        Fehlschlag('Admin darf drucken: ' + Meldung);
      if not AktionZulaessig('beleg', 'angebot', 'kopieren', Meldung) then
        Fehlschlag('Admin darf Angebote kopieren: ' + Meldung);
      if VerkaufspreisCent(1000, 1500) <> 1150 then
        Fehlschlag('15 Prozent auf 10 Euro sind nicht 11,50.');
      if BruttoCent(1150, 19) <> 1369 then
        Fehlschlag('19 Prozent auf 11,50 Euro sind nicht 13,69.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM einheit') <> 4 then
        Fehlschlag('Die vier alten Einheiten fehlen.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM nachschlage WHERE art = ''einheit'' AND bezeichnung = ''Stück''') <> 1 then
        Fehlschlag('Die Einheit Stück wurde nicht in die gemeinsame Liste übernommen.');
      if not NachschlageLoeschen(DB.Ganzzahl(
        'SELECT id FROM nachschlage WHERE art = ''kategorie'' AND bezeichnung = ''Kunde'''),
        FolgeFehler) then
      begin
        if Pos('fest', FolgeFehler) = 0 then
          Fehlschlag('Kunde soll fest sein: ' + FolgeFehler);
      end
      else
        Fehlschlag('Die feste Kategorie Kunde wurde gelöscht.');
      KopieId := NachschlageSpeichern('einheit', 0, 'Testrolle', FolgeFehler);
      if KopieId = 0 then
        Fehlschlag(FolgeFehler);
      DB.Ausfuehren(
        'INSERT INTO artikel (bezeichnung, einheit_ek) VALUES (''Probe'', ''Testrolle'')', nil);
      if NachschlageLoeschen(KopieId, FolgeFehler) then
        Fehlschlag('Eine benutzte Einheit wurde gelöscht.')
      else if Pos('verwendet', FolgeFehler) = 0 then
        Fehlschlag('Die Meldung beim Löschen ist unklar: ' + FolgeFehler);
      DB.Ausfuehren('DELETE FROM artikel WHERE bezeichnung = ''Probe''', nil);
      if not NachschlageLoeschen(KopieId, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      ProjektStamm := Default(TProjekt);
      ProjektStamm.Bezeichnung := 'Probeprojekt';
      KopieId := ProjektSpeichern(ProjektStamm, FolgeFehler);
      if KopieId = 0 then
        Fehlschlag(FolgeFehler);
      SpaltenX := TStringList.Create;
      ZeilenX := TStringList.Create;
      try
        ProjektLesen('', SpaltenX, ZeilenX);
        if ZeilenX.Count <> 1 then
          Fehlschlag('Das Probeprojekt erscheint nicht in der Liste.');
        ProjektLesen('nichts', SpaltenX, ZeilenX);
        if ZeilenX.Count <> 0 then
          Fehlschlag('Der Projektfilter lässt Unpassendes durch.');
      finally
        ZeilenX.Free;
        SpaltenX.Free;
      end;
      DB.Ausfuehren(
        'UPDATE beleg SET projekt_stamm_id = ' + IntToStr(KopieId) +
        ' WHERE id = ' + IntToStr(AngebotId), nil);
      if ProjektLoeschen(KopieId, FolgeFehler) then
        Fehlschlag('Ein benutztes Projekt wurde gelöscht.')
      else if Pos('Belege', FolgeFehler) = 0 then
        Fehlschlag('Die Meldung beim Projektlöschen ist unklar: ' + FolgeFehler);
      DB.Ausfuehren('UPDATE beleg SET projekt_stamm_id = NULL WHERE id = ' +
        IntToStr(AngebotId), nil);
      if not ProjektLoeschen(KopieId, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      Baustein := Default(TTextbaustein);
      Baustein.Textart := 'Kopftext';
      Baustein.Text := 'Guten Tag';
      Baustein.Beschreibung := 'Gruss';
      if TextbausteinSpeichern(Baustein, FolgeFehler) = 0 then
        Fehlschlag(FolgeFehler);
      SpaltenX := TStringList.Create;
      ZeilenX := TStringList.Create;
      try
        TextbausteinLesen('', 'Kopftext', SpaltenX, ZeilenX);
        if ZeilenX.Count <> 1 then
          Fehlschlag('Der Kopftext wird nicht gefunden.');
        TextbausteinLesen('', 'Fusstext', SpaltenX, ZeilenX);
        if ZeilenX.Count <> 0 then
          Fehlschlag('Ein Kopftext erscheint bei den Fußtexten.');
      finally
        ZeilenX.Free;
        SpaltenX.Free;
      end;
      DB.Ausfuehren(
        'UPDATE beleg SET kopf_baustein_id = ' + IntToStr(Baustein.Id) +
        ' WHERE id = ' + IntToStr(AngebotId), nil);
      if TextbausteinLoeschen(Baustein.Id, FolgeFehler) then
        Fehlschlag('Ein benutzter Textbaustein wurde gelöscht.')
      else if Pos('verwendet', FolgeFehler) = 0 then
        Fehlschlag('Die Meldung beim Textlöschen ist unklar: ' + FolgeFehler);
      DB.Ausfuehren(
        'UPDATE beleg SET kopf_baustein_id = NULL WHERE id = ' +
        IntToStr(AngebotId), nil);
      if not TextbausteinLoeschen(Baustein.Id, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if not AktionZulaessig('maske', 'artikel', 'loeschen', Meldung) then
        Fehlschlag('Admin darf Artikel löschen: ' + Meldung);
      DB.Ausfuehren(
        'UPDATE modulart SET datensatz_kopieren = 0 WHERE kuerzel = ''angebot''', nil);
      if AktionZulaessig('beleg', 'angebot', 'kopieren', Meldung) then
        Fehlschlag('DatensatzKopieren aus schaltet den Knopf nicht ab.');
      DB.Ausfuehren(
        'UPDATE modulart SET datensatz_kopieren = 1 WHERE kuerzel = ''angebot''', nil);
      DB.Ausfuehren(
        'UPDATE maske SET kopieren_an = 0 WHERE kuerzel = ''kunde''', nil);
      if AktionZulaessig('maske', 'kunde', 'kopieren', Meldung) then
        Fehlschlag('KopierenAn aus schaltet die Liste nicht ab.');
      DB.Ausfuehren(
        'UPDATE maske SET kopieren_an = 1 WHERE kuerzel = ''kunde''', nil);
      Sitz := Sitzung;
      Sitz.Rolle := 'Benutzer';
      Sitz.RollenListe := 'Benutzer';
      SitzungSetzen(Sitz);
      if AktionZulaessig('maske', 'mitarbeiter', 'loeschen', Meldung) then
        Fehlschlag('Die Grundrolle darf nicht löschen.');
      if AktionZulaessig('maske', 'kunde', 'neu', Meldung) then
        Fehlschlag('Die Grundrolle darf nicht anlegen.');
      if not AktionZulaessig('beleg', 'angebot', 'sehen', Meldung) then
        Fehlschlag('Die Grundrolle darf ansehen.');
      if not AktionZulaessig('beleg', 'rechnung', 'drucken', Meldung) then
        Fehlschlag('Die Grundrolle darf drucken.');
      if AktionZulaessig('beleg', 'angebot', 'aendern', Meldung) then
        Fehlschlag('Die Grundrolle darf nicht ändern.');
      Sitz.Rolle := 'Verkäufer';
      Sitz.RollenListe := 'Verkäufer';
      SitzungSetzen(Sitz);
      if not AktionZulaessig('beleg', 'angebot', 'neu', Meldung) then
        Fehlschlag('Der Verkäufer darf ein Angebot anlegen.');
      if AktionZulaessig('beleg', 'bestellung', 'neu', Meldung) then
        Fehlschlag('Der Verkäufer darf keine Bestellung anlegen.');
      if FeldRecht('beleg', 'angebot', 'ek') <> 'ausgegraut' then
        Fehlschlag('Der Einkaufspreis des Verkäufers soll ausgegraut sein.');
      Sitz.Rolle := 'Benutzer|Verkäufer';
      Sitz.RollenListe := 'Benutzer|Verkäufer';
      SitzungSetzen(Sitz);
      if not AktionZulaessig('beleg', 'angebot', 'neu', Meldung) then
        Fehlschlag('Mehrere Rollen werden zusammengezählt.');
      if not Anmelden('Admin', '0000', Meldung) then
        Fehlschlag('Zurück zu Admin: ' + Meldung);
      DB.Ausfuehren(
        'INSERT INTO benutzer (name, passwort_salz, passwort_hash, rolle_id, aktiv, status) ' +
        'SELECT ''Gesperrt'', passwort_salz, passwort_hash, rolle_id, 0, ''gesperrt'' ' +
        'FROM benutzer WHERE name = ''Admin'' AND NOT EXISTS ' +
        '(SELECT 1 FROM benutzer WHERE name = ''Gesperrt'')', nil);
      if Anmelden('Gesperrt', '0000', Meldung) then
        Fehlschlag('Ein gesperrter Benutzer darf sich nicht anmelden.');
      DB.Ausfuehren('DELETE FROM benutzer WHERE name = ''Gesperrt''', nil);
      if not Anmelden('Admin', '0000', Meldung) then
        Fehlschlag('Zurück zu Admin nach der Sperre: ' + Meldung);

      Filter := Default(TExplorerFilter);
      Filter.Modulart := 'angebot';
      Filter.ModulFilter := mfBezeichnung;
      Filter.Suchtext := 'Testangebot';
      SpaltenX := TStringList.Create;
      ZeilenX := TStringList.Create;
      try
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if ZeilenX.Count <> 1 then
          Fehlschlag('Der Explorer findet das Testangebot nicht.');
        if Pos('Admin', ZeilenX[0]) = 0 then
          Fehlschlag('Der Bearbeiter Admin fehlt in der Liste.');
        Filter.ModulFilter := mfNummer;
        Filter.Suchtext := 'ANG-1';
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if ZeilenX.Count <> 1 then
          Fehlschlag('Der Explorer findet ANG-1 nicht.');
        Filter := Default(TExplorerFilter);
        Filter.Modulart := 'angebot';
        Filter.Zeitraum := zrJahr;
        Filter.Jahr := StrToIntDef(FormatDateTime('yyyy', Now), 0);
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if ZeilenX.Count < 1 then
          Fehlschlag('Der Jahresfilter findet das Angebot nicht.');
        DB.Ausfuehren('UPDATE beleg SET gruppierung = ''Buero'' WHERE nummer = ''ANG-1''', nil);
        Filter.Sonstiges := soGruppe;
        Filter.Gruppe := 'Buero';
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if ZeilenX.Count <> 1 then
          Fehlschlag('Der Gruppenfilter findet Buero nicht.');
        Filter.Gruppe := 'Andere';
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if ZeilenX.Count <> 0 then
          Fehlschlag('Der Gruppenfilter lässt eine fremde Gruppe durch.');
        DB.Ausfuehren(
          'INSERT INTO projekt (bezeichnung, erfasst, geaendert) ' +
          'SELECT ''Neubau'', ''2026-01-01'', ''2026-01-01'' ' +
          'WHERE NOT EXISTS (SELECT 1 FROM projekt WHERE bezeichnung = ''Neubau'')', nil);
        DB.Ausfuehren(
          'UPDATE beleg SET projekt_stamm_id = ' +
          '(SELECT id FROM projekt WHERE bezeichnung = ''Neubau'') ' +
          'WHERE nummer = ''ANG-1''', nil);
        Filter := Default(TExplorerFilter);
        Filter.Modulart := 'angebot';
        Filter.ModulFilter := mfProjekt;
        Filter.ProjektId := DB.Ganzzahl(
          'SELECT id FROM projekt WHERE bezeichnung = ''Neubau''');
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if ZeilenX.Count <> 1 then
          Fehlschlag('Der Projektfilter findet das verknüpfte Angebot nicht.');
        if Pos('Neubau', ZeilenX[0]) = 0 then
          Fehlschlag('Der Projektname fehlt in der Explorerzeile.');
        Filter.ProjektId := 0;
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if ZeilenX.Count < 1 then
          Fehlschlag('Ohne gewähltes Projekt soll die Liste nicht leer sein.');
        Filter := Default(TExplorerFilter);
        Filter.Modulart := 'angebot';
        Filter.Sortierung := 2;
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if (ZeilenX.Count < 2) or (Pos('ANG-1', ZeilenX[0]) = 0) then
          Fehlschlag('Die Sortierung nach Nummer stellt ANG-1 nicht nach vorn.');
        Filter.Sortierung := 0;
        ExplorerLesen(Filter, SpaltenX, ZeilenX);
        if (ZeilenX.Count < 2) or (Pos('ANG-2', ZeilenX[0]) = 0) then
          Fehlschlag('Die Standardsortierung stellt das neuere Angebot nicht nach vorn.');
      finally
        ZeilenX.Free;
        SpaltenX.Free;
      end;

      DB.SchemaSicherstellen;
      if TrefferZahl('mitarbeiter', 'Meier') <> 1 then
        Fehlschlag('Der Mitarbeiter wurde vom erneuten Schema verändert.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM maske') <> 15 then
        Fehlschlag('Die Masken wurden verdoppelt.');
      if DB.Ganzzahl('SELECT COUNT(*) FROM benutzer') <> 1 then
        Fehlschlag('Der Anwender wurde beim erneuten Schema verdoppelt.');
      if not TestdatenEinfuegen(Meldung) then
        Fehlschlag(Meldung);
      if not TestdatenMaskenPruefen(Meldung) then
        Fehlschlag(Meldung);
      if TestdatenEinfuegen(Meldung) then
        Fehlschlag('Die Testdaten wurden ein zweites Mal eingespielt.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM adresse a JOIN adresskategorie k ON k.id = a.kategorie_id ' +
        'WHERE a.firma = ''Meier GmbH'' AND k.bezeichnung = ''Kunde''') <> 1 then
        Fehlschlag('Der Beispielkunde wurde doppelt angelegt.');
      if DB.Ganzzahl(
        'SELECT gewicht_milli FROM artikel WHERE bezeichnung = ''Eiche gehobelt''') <> 0 then
        Fehlschlag('Ein leeres Zahlenfeld des Artikels ist nicht 0.');
      if DB.Ganzzahl(
        'SELECT gewicht_milli FROM artikel WHERE bezeichnung = ''Flachstahl 40×8''') <> 2512 then
        Fehlschlag('Flachstahl 40×8 wiegt nicht 2,512 kg je Meter.');
      if DB.Ganzzahl(
        'SELECT ek_cent FROM artikel WHERE bezeichnung = ''Flachstahl 40×8''') <> 250 then
        Fehlschlag('Der EK von Flachstahl 40×8 ist nicht 2,50 Euro je kg.');
      if DB.Ganzzahl(
        'SELECT ek_cent FROM artikel WHERE bezeichnung = ''Meisterstunde''') <> 9200 then
        Fehlschlag('Die Meisterstunde hat nicht den Stundensatz 92,00 Euro.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM adresse a JOIN adresskategorie k ON k.id = a.kategorie_id ' +
        'WHERE k.bezeichnung = ''Kunde''') < 10 then
        Fehlschlag('Es sind zu wenige Beispielkunden.');
      if DB.Ganzzahl(
        'SELECT zahl1_milli FROM artikel WHERE bezeichnung = ''Montage''') <> 0 then
        Fehlschlag('Zahl1 der Montage ist nicht 0.');
      BildId := DB.Ganzzahl(
        'SELECT id FROM stueckliste WHERE bezeichnung = ''Geländer Standard''');
      if not StuecklisteLaden(BildId, Stueck) or (Stueck.Einheit <> 'Meter') or
         (Length(Stueck.Zeilen) <> 2) or (SummeVkCent(Stueck.Zeilen) <> 4698) then
        Fehlschlag('Die Beispielstückliste Geländer rechnet nicht auf 46,98 Euro je Meter.');
      AngebotId := DB.Ganzzahl(
        'SELECT b.id FROM beleg b JOIN modulart m ON m.id = b.modulart_id ' +
        'WHERE m.kuerzel = ''angebot'' AND b.bezeichnung = ''Fenster Erdgeschoss''');
      if not BelegLaden(AngebotId, Kopf, Positionen) then
        Fehlschlag('Der Beispielbeleg lässt sich nicht laden.');
      SetLength(Positionen, Length(Positionen) + 1);
      Positionen[High(Positionen)] := Default(TBelegPosition);
      Positionen[High(Positionen)].Text := Stueck.Bezeichnung;
      Positionen[High(Positionen)].MengeMilli := 1000;
      Positionen[High(Positionen)].Einheit := Stueck.Einheit;
      Positionen[High(Positionen)].MwstSatz := 19;
      Positionen[High(Positionen)].Unterzeilen := Stueck.Zeilen;
      Positionen[High(Positionen)].EinzelpreisCent := SummeVkCent(Stueck.Zeilen);
      if BelegSpeichern(Kopf, Positionen, FolgeFehler) = 0 then
        Fehlschlag(FolgeFehler);
      if not BelegLaden(AngebotId, Kopf, Positionen) then
        Fehlschlag('Der Beleg mit Stückliste lässt sich nicht lesen.');
      if (Positionen[High(Positionen)].Text <> 'Geländer Standard') or
         (Length(Positionen[High(Positionen)].Unterzeilen) <> 2) or
         (Positionen[High(Positionen)].EinzelpreisCent <> 4698) then
        Fehlschlag('Die Stückliste wurde nicht als Kopie an die Position gehängt.');
      if not DruckvorlageFuer('angebot', Vorlage) then
        Fehlschlag('Die Druckvorlage für den Beispielbeleg fehlt.');
      if not BelegPdfSchreiben(Kopf, Positionen, Vorlage, 'Angebot', 'Klaus Berger',
        GetTempDir + 'planlos-testdaten.pdf', SeitenZahl, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      Inhalt := '';
      with TFileStream.Create(GetTempDir + 'planlos-testdaten.pdf', fmOpenRead) do
      try
        SetLength(Inhalt, Size);
        if Size > 0 then
          ReadBuffer(Inhalt[1], Size);
      finally
        Free;
      end;
      if (Copy(Inhalt, 1, 5) <> '%PDF-') or (Pos('Meier', Inhalt) = 0) or
         (Pos('Eiche', Inhalt) = 0) or (Pos(WinBytes('Geländer'), Inhalt) = 0) or
         (Pos('Flachstahl', Inhalt) = 0) or (Pos(WinBytes('Geländer'), Inhalt) = 0) then
        Fehlschlag('Der Beispielbeleg soll die Stückliste als Unterzeile drucken.');
      if Pos(UTF8Encode('Geländer'), Inhalt) > 0 then
        Fehlschlag('Der Druck schreibt Umlaute noch als UTF-8.');
      DruckKopf := Kopf;
      DruckKopf.AdresseText := 'Hauptstraße 1';
      DruckKopf.Bezeichnung := 'Geländer Stück';
      DruckKopf.Kopftext := 'Mit • Punkt und – Strich, 12 €';
      DruckKopf.Fusstext := 'Mit freundlichen Grüßen';
      DruckKopf.Nummer := 'RE-1';
      SetLength(Viele, 20);
      for iPos := 0 to 19 do
      begin
        Viele[iPos] := Default(TBelegPosition);
        Viele[iPos].ArtikelName := 'Geländer';
        Viele[iPos].Einheit := 'Stück';
        Viele[iPos].MengeMilli := 1000;
        Viele[iPos].EinzelpreisCent := 1250;
        Viele[iPos].MwstSatz := 19;
        Viele[iPos].Text := 'Geländer an der Hauptstraße' + LineEnding +
          'Stück • Sonder – 12 €' + LineEnding +
          'Zeile mit ß und Ü für den Umbruch';
      end;
      if not BelegPdfSchreiben(DruckKopf, Viele, Vorlage, 'Rechnung', 'Klaus Berger',
        GetTempDir + 'planlos-seiten.pdf', SeitenZahl, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if SeitenZahl < 2 then
        Fehlschlag('Zwanzig Positionen sollen auf mindestens zwei Seiten stehen.');
      Inhalt := '';
      with TFileStream.Create(GetTempDir + 'planlos-seiten.pdf', fmOpenRead) do
      try
        SetLength(Inhalt, Size);
        if Size > 0 then
          ReadBuffer(Inhalt[1], Size);
      finally
        Free;
      end;
      if (Pos('Seite 1 von ' + IntToStr(SeitenZahl), Inhalt) = 0) or
         (Pos('Seite 2 von ' + IntToStr(SeitenZahl), Inhalt) = 0) then
        Fehlschlag('Die Seitenzahl fehlt auf einer Seite.');
      if Pos(WinBytes('Übertrag'), Inhalt) = 0 then
        Fehlschlag('Der Übertrag auf der Folgeseite fehlt.');
      if (Pos(WinBytes('Stück'), Inhalt) = 0) or
         (Pos(WinBytes('Hauptstraße'), Inhalt) = 0) or
         (Pos(WinBytes('Grüßen'), Inhalt) = 0) or
         (Pos(WinBytes('•'), Inhalt) = 0) or
         (Pos(WinBytes('–'), Inhalt) = 0) or
         (Pos(WinBytes('€'), Inhalt) = 0) or
         (Pos(WinBytes('·'), Inhalt) = 0) then
        Fehlschlag('Umlaute oder Sonderzeichen kommen im Druck nicht an.');
      if (Pos(UTF8Encode('Stück'), Inhalt) > 0) or
         (Pos(UTF8Encode('•'), Inhalt) > 0) or
         (Pos(UTF8Encode('€'), Inhalt) > 0) then
        Fehlschlag('Der Druck schreibt Sonderzeichen noch als UTF-8.');
      Bild := TFPMemoryImage.Create(8, 4);
      Schreiber := TFPWriterPNG.Create;
      Strom := TStringStream.Create('');
      try
        Bild.Colors[1, 1] := FPColor($FFFF, 0, 0, $FFFF);
        Bild.SaveToStream(Strom, Schreiber);
        Strom.Position := 0;
        SetLength(Roh, Strom.Size);
        if Strom.Size > 0 then
          Strom.ReadBuffer(Roh[1], Strom.Size);
      finally
        Strom.Free;
        Schreiber.Free;
        Bild.Free;
      end;
      BildId := 0;
      if not GrafikSpeichern(BildId, 'Logo', 'png', Roh, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if not GrafikInhalt(BildId, Meldung, Roh) or (Meldung <> 'png') or (Roh = '') then
        Fehlschlag('Die Grafik kommt nicht wieder aus der Datenbank.');
      if DB.Skalar('SELECT brief_z1 FROM modulart WHERE kuerzel = ''angebot''') <>
        'Planlos · Musterweg 1 · 12345 Musterstadt' then
        Fehlschlag('Der bisherige Briefkopftext fehlt in der Belegart.');
      if (DB.Skalar('SELECT brief_z1_y FROM modulart WHERE kuerzel = ''angebot''') <> '43') or
         (DB.Skalar('SELECT brief_logo_y FROM modulart WHERE kuerzel = ''angebot''') <> '8') or
         (DB.Skalar('SELECT brief_logo_x FROM modulart WHERE kuerzel = ''angebot''') <> '25') then
        Fehlschlag('Logo und Schriftzug sitzen nicht an der bisherigen Stelle.');
      if not BelegartEinstellungLaden(
        DB.Ganzzahl('SELECT id FROM modulart WHERE kuerzel = ''angebot'''),
        ArtEinstellung) then
        Fehlschlag('Die Belegart für den Briefkopf lässt sich nicht laden.');
      ArtEinstellung.Brief.LogoId := BildId;
      ArtEinstellung.Brief.LogoX := 30;
      ArtEinstellung.Brief.LogoY := 6;
      ArtEinstellung.Brief.Zug1.Text := 'Briefprobe';
      ArtEinstellung.Brief.Zug1.X := 40;
      ArtEinstellung.Brief.Zug1.Y := 20;
      ArtEinstellung.Brief.Zug1.Schrift := 'Helvetica|14|1|CC0000';
      ArtEinstellung.Brief.Zug2.Text := 'Zweite Zeile';
      ArtEinstellung.Brief.Zug2.X := 18;
      ArtEinstellung.Brief.Zug2.Y := 12;
      ArtEinstellung.Brief.Zug2.Schrift := 'Times-Roman|11|2|0000AA';
      if BelegartEinstellungSpeichern(ArtEinstellung, FolgeFehler) = 0 then
        Fehlschlag(FolgeFehler);
      if not BelegartEinstellungLaden(ArtEinstellung.Id, ArtEinstellung) or
         (ArtEinstellung.Brief.LogoId <> BildId) or
         (ArtEinstellung.Brief.Zug1.Text <> 'Briefprobe') or
         (ArtEinstellung.Brief.Zug1.X <> 40) or
         (ArtEinstellung.Brief.Zug2.Text <> 'Zweite Zeile') or
         (ArtEinstellung.Brief.Zug2.Y <> 12) then
        Fehlschlag('Der Briefkopf der Belegart bleibt nicht gespeichert.');
      if not BelegPdfSchreiben(Kopf, Positionen, Vorlage, 'Angebot', 'Klaus Berger',
        GetTempDir + 'planlos-grafik.pdf', SeitenZahl, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      Inhalt := '';
      with TFileStream.Create(GetTempDir + 'planlos-grafik.pdf', fmOpenRead) do
      try
        SetLength(Inhalt, Size);
        if Size > 0 then
          ReadBuffer(Inhalt[1], Size);
      finally
        Free;
      end;
      if (Pos('/Image', Inhalt) = 0) or (Pos('Briefprobe', Inhalt) = 0) or
         (Pos('Zweite Zeile', Inhalt) = 0) then
        Fehlschlag('Der Druck enthält Logo oder Schriftzug nicht.');
      if not EinstellungLesen(QKundeHaupt, BelegartHaupt, BenutzerAdmin, ESatz) then
        Fehlschlag('Der Admin-Satz für Kunde fehlt.');
      ESatz.Filter := 'Meier';
      ESatz.Breite := 480;
      ESatz.Hoehe := 320;
      ESatz.Kaskadiert := False;
      if not EinstellungSpeichern(ESatz, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      if not EinstellungLesen(QKundeHaupt, BelegartHaupt, BenutzerAdmin, ESatz2) or
         (ESatz2.Filter <> 'Meier') or (ESatz2.Breite <> 480) then
        Fehlschlag('Die Einstellung bleibt nicht gespeichert.');
      ElementSetzen(QArtikelAussuchen, 'angebot', BenutzerAdmin, 'aendern', 'ausgegraut');
      ElementSetzen(QArtikelAussuchen, 'angebot', BenutzerAdmin, 'gruppen', 'unsichtbar');
      if ElementZustand(QArtikelAussuchen, 'angebot', BenutzerAdmin, 'aendern') <>
         'ausgegraut' then
        Fehlschlag('Der Zustand ausgegraut wurde nicht gespeichert.');
      if KnopfAn(QArtikelAussuchen, 'angebot', BenutzerAdmin, 'gruppen') then
        Fehlschlag('unsichtbar blendet Gruppen nicht aus.');
      if not KnopfAn(QArtikelAussuchen, 'angebot', BenutzerAdmin, 'neu') then
        Fehlschlag('Ein nicht genannter Knopf soll sichtbar bleiben.');
      GruppeProbe := Default(TStueckGruppe);
      GruppeProbe.Bezeichnung := 'Probegruppe';
      GruppeProbe.GewichtSumme := True;
      GruppeProbe.ZeilenDruck := True;
      if StueckgruppeSpeichern(GruppeProbe, FolgeFehler) = 0 then
        Fehlschlag(FolgeFehler);
      SpaltenX := TStringList.Create;
      ZeilenX := TStringList.Create;
      StueckgruppeListe('', SpaltenX, ZeilenX);
      if Pos('Probegruppe', ZeilenX.Text) = 0 then
        Fehlschlag('Die neue Stücklistengruppe erscheint nicht in der Liste.');
      GruppeProbe.Bezeichnung := 'Probegruppe neu';
      if StueckgruppeSpeichern(GruppeProbe, FolgeFehler) = 0 then
        Fehlschlag(FolgeFehler);
      StueckgruppeListe('', SpaltenX, ZeilenX);
      if (Pos('Probegruppe neu', ZeilenX.Text) = 0) or
         (Pos(#9 + 'Probegruppe' + LineEnding, ZeilenX.Text + LineEnding) > 0) then
        Fehlschlag('Die umbenannte Stücklistengruppe steht nicht in der Liste.');
      GruppeDoppelt := GruppeProbe;
      GruppeDoppelt.Id := 0;
      GruppeDoppelt.Bezeichnung := 'Probegruppe neu';
      if StueckgruppeSpeichern(GruppeDoppelt, FolgeFehler) <> 0 then
        Fehlschlag('Ein doppelter Gruppenname hätte scheitern müssen.');
      if FolgeFehler <> 'Diesen Namen gibt es schon.' then
        Fehlschlag('Der doppelte Name meldet: ' + FolgeFehler);
      if not StueckgruppeLoeschen(GruppeProbe.Id, FolgeFehler) then
        Fehlschlag(FolgeFehler);
      StueckgruppeListe('', SpaltenX, ZeilenX);
      if Pos('Probegruppe', ZeilenX.Text) > 0 then
        Fehlschlag('Die gelöschte Stücklistengruppe ist noch in der Liste.');
      SpaltenX.Free;
      ZeilenX.Free;
      DB.Ausfuehren(
        'INSERT INTO nachschlage (art, bezeichnung, nur_lesen) VALUES ' +
        '(''stuecklistengruppe'', ''NurLookup'', 0)', nil);
      DB.ParameterSetzen('stueckgruppe_v28', '');
      DB.Ausfuehren('UPDATE schema_info SET version = 14 WHERE id = 1', nil);
      DB.Ausfuehren(
        'UPDATE ki_zugang SET anbieter = ''keiner'', schluessel = ''KI-BLEIBT-36'', ' +
        'adresse = ''https://lokal.example'', modell = ''spaeter'' WHERE id = 1', nil);
      DB.ParameterSetzen('migrationsprobe', 'bleibt');
      DB.SchemaSicherstellen;
      if DB.Ganzzahl('SELECT version FROM schema_info WHERE id = 1') <> 36 then
        Fehlschlag('Die Migration hat die Schemaversion nicht erhöht.');
      if DB.Skalar('SELECT anbieter FROM ki_zugang WHERE id = 1') <> 'keiner' then
        Fehlschlag('Die Migration hat den KI-Anbieter überschrieben.');
      if DB.Skalar('SELECT schluessel FROM ki_zugang WHERE id = 1') <> 'KI-BLEIBT-36' then
        Fehlschlag('Die Migration hat den KI-Schlüssel verändert.');
      if DB.ParameterLesen('migrationsprobe', '') <> 'bleibt' then
        Fehlschlag('Die Migration hat vorhandene Daten gelöscht.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM stuecklistengruppe WHERE bezeichnung = ''NurLookup''') <> 1 then
        Fehlschlag('Die Stücklistengruppe aus der alten Liste wurde nicht übernommen.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM nachschlage WHERE art = ''stuecklistengruppe''') <> 0 then
        Fehlschlag('Stücklistengruppen liegen noch in der alten Liste.');
      if DB.Ganzzahl(
        'SELECT COUNT(*) FROM stueckliste WHERE bezeichnung = ''Geländer Standard''') <> 1 then
        Fehlschlag('Die Migration hat die Stückliste entfernt.');
      if FindFirst(IncludeTrailingPathDelimiter(ExtractFilePath(Pfad)) +
        'planlos_backup_*_v14.sqlite', faAnyFile, Sicherung) <> 0 then
        Fehlschlag('Vor der Migration fehlt die Sicherungskopie.')
      else
        FindClose(Sicherung);
    end
    else
    begin
      if DB.Ganzzahl('SELECT COUNT(*) FROM schema_info') < 1 then
        Fehlschlag('schema_info fehlt.');
    end;
    ImportModus := bwNeu;
    if not BelegartZusammenfassung('belegarten/eingangsrechnung.planlos-belegart',
      Name, FolgeFehler) then
      Fehlschlag(FolgeFehler);
    if (Pos('Eingangsrechnung', Name) = 0) or (Pos('eingangsrechnung', Name) = 0) then
      Fehlschlag('Die Übersicht der Eingangsrechnung ist unvollständig.');
    if not BelegartImportieren('belegarten/eingangsrechnung.planlos-belegart',
      @ImportWahl, FolgeFehler) then
      Fehlschlag(FolgeFehler);
    if not BelegartImportieren('belegarten/wareneingang.planlos-belegart',
      @ImportWahl, FolgeFehler) then
      Fehlschlag(FolgeFehler);
    if DB.Skalar('SELECT nummernkreis FROM modulart WHERE kuerzel = ''eingangsrechnung''') <> 'ER-' then
      Fehlschlag('Die Eingangsrechnung hat den falschen Nummernkreis.');
    if DB.Skalar('SELECT nummernkreis FROM modulart WHERE kuerzel = ''wareneingang''') <> 'WE-' then
      Fehlschlag('Der Wareneingang hat den falschen Nummernkreis.');
    if DB.Skalar('SELECT empfaenger_maske FROM modulart WHERE kuerzel = ''eingangsrechnung''') <> 'lieferant' then
      Fehlschlag('Die Eingangsrechnung soll Lieferanten ansprechen.');
    if DB.Skalar('SELECT fremd_nr_text FROM modulart WHERE kuerzel = ''eingangsrechnung''') <>
      'Rechnungs-Nr. des Lieferanten' then
      Fehlschlag('Die Beschriftung der Lieferantenrechnung fehlt.');
    if DB.Skalar('SELECT fremd_datum_text FROM modulart WHERE kuerzel = ''wareneingang''') <>
      'Lieferdatum' then
      Fehlschlag('Die Beschriftung des Wareneingangs fehlt.');
    if DB.Ganzzahl('SELECT fremdbeleg_an FROM modulart WHERE kuerzel = ''wareneingang''') <> 1 then
      Fehlschlag('Der Wareneingang soll Fremdbeleg-Nr. und Datum anzeigen.');
    if DB.Ganzzahl('SELECT fremd_druck FROM modulart WHERE kuerzel = ''eingangsrechnung''') <> 0 then
      Fehlschlag('Fremdbeleg soll im Druck aus bleiben.');
    if DB.Ganzzahl('SELECT nummer_naechste FROM modulart WHERE kuerzel = ''eingangsrechnung''') <> 1 then
      Fehlschlag('Eine neue Belegart soll bei Nummer 1 beginnen.');
    if DB.Skalar('SELECT uuid FROM modulart WHERE kuerzel = ''eingangsrechnung''') <>
      '6f0e2b14-9c3a-4d77-a1e8-0b5c7d9e1a01' then
      Fehlschlag('Die Eingangsrechnung behält ihre Kennung nicht.');
    if DB.Ganzzahl(
      'SELECT loeschen FROM rollenrecht t JOIN rolle r ON r.id = t.rolle_id ' +
      'WHERE r.bezeichnung = ''Einkäufer'' AND t.zielart = ''beleg'' AND t.ziel = ''eingangsrechnung''') <> 0 then
      Fehlschlag('Der Einkäufer darf die Eingangsrechnung nicht löschen.');
    if DB.Ganzzahl(
      'SELECT sehen FROM rollenrecht t JOIN rolle r ON r.id = t.rolle_id ' +
      'WHERE r.bezeichnung = ''DBAdmin'' AND t.zielart = ''beleg'' AND t.ziel = ''wareneingang''') <> 1 then
      Fehlschlag('DBAdmin soll den Wareneingang sehen.');
    if DB.Ganzzahl('SELECT COUNT(*) FROM rolle WHERE bezeichnung = ''Einkäufer''') <> 1 then
      Fehlschlag('Die Rolle Einkäufer wurde doppelt angelegt.');
    DB.Ausfuehren(
      'UPDATE modulart SET nummer_naechste = 9 WHERE kuerzel = ''eingangsrechnung''', nil);
    ImportModus := bwErsetzen;
    if not BelegartImportieren('belegarten/eingangsrechnung.planlos-belegart',
      @ImportWahl, FolgeFehler) then
      Fehlschlag(FolgeFehler);
    if DB.Ganzzahl('SELECT nummer_naechste FROM modulart WHERE kuerzel = ''eingangsrechnung''') <> 9 then
      Fehlschlag('Beim Ersetzen soll die nächste Nummer bleiben.');
    if DB.Ganzzahl('SELECT COUNT(*) FROM modulart WHERE uuid = ''6f0e2b14-9c3a-4d77-a1e8-0b5c7d9e1a01''') <> 1 then
      Fehlschlag('Die ersetzte Belegart ist nicht mehr eindeutig.');
    Eltern := DB.Skalar('SELECT uuid FROM modulart WHERE kuerzel = ''angebot''');
    if Length(Eltern) < 30 then
      Fehlschlag('Bestehende Belegarten haben keine Kennung.');
    Id1 := IntToStr(BelegartEinstellungKopieren(
      DB.Ganzzahl('SELECT id FROM modulart WHERE kuerzel = ''angebot'''), FolgeFehler));
    if Id1 = '0' then
      Fehlschlag(FolgeFehler);
    if DB.Skalar('SELECT uuid FROM modulart WHERE id = ' + Id1) = Eltern then
      Fehlschlag('Eine kopierte Belegart braucht eine neue Kennung.');
    DB.Ausfuehren(
      'INSERT INTO beleg (modulart_id, nummer, bezeichnung, kopftext, fremd_nr, uuid, angelegt, geaendert) ' +
      'SELECT id, ''GEHEIM-77'', ''GEHEIM-MARKER-77'', ''GEHEIM-MARKER-77'', ''GEHEIM-77'', ' +
      '''geheim-beleg-uuid'', ''2026-01-01T00:00:00'', ''2026-01-01T00:00:00'' ' +
      'FROM modulart WHERE kuerzel = ''angebot''', nil);
    DB.Ausfuehren(
      'UPDATE eigene_firma SET firmenname = ''FIRMA-GEHEIM-88'', iban = ''DE89370400440532013000'' ' +
      'WHERE id = 1', nil);
    DB.Ausfuehren(
      'UPDATE modulart SET mail_betreff = ''Betreff-Vorlage-Probe'', ' +
      'mail_text = ''Text-Vorlage-Probe'' WHERE kuerzel = ''angebot''', nil);
    FachProbe.Adresse := 'planlos@stadtler.eu';
    FachProbe.Anzeigename := 'Planlos';
    FachProbe.SmtpServer := 'smtp.example.test';
    FachProbe.SmtpPort := 587;
    FachProbe.SmtpSicherheit := 'starttls';
    FachProbe.ImapServer := 'imap.example.test';
    FachProbe.ImapPort := 993;
    FachProbe.ImapSicherheit := 'ssl';
    FachProbe.Benutzer := 'PLANLOS-USER-99';
    FachProbe.Passwort := 'POSTFACH-GEHEIM-99';
    if not PostfachSpeichern(FachProbe, FolgeFehler) then
      Fehlschlag(FolgeFehler);
    KiProbe.Anbieter := 'simulation';
    KiProbe.Adresse := 'https://ki-geheim.example';
    KiProbe.Modell := 'modell-geheim';
    KiProbe.Schluessel := 'KI-GEHEIM-42';
    if not KiZugangSpeichern(KiProbe, FolgeFehler) then
      Fehlschlag(FolgeFehler);
    Name := GetTempDir + 'planlos-belegart-export.json';
    if not BelegartExportieren(DB.Ganzzahl('SELECT id FROM modulart WHERE kuerzel = ''angebot'''),
      Name, FolgeFehler) then
      Fehlschlag(FolgeFehler);
    Inhalt := '';
    with TFileStream.Create(Name, fmOpenRead) do
    try
      SetLength(Inhalt, Size);
      if Size > 0 then
        ReadBuffer(Inhalt[1], Size);
    finally
      Free;
    end;
    if (Pos('passwort', LowerCase(Inhalt)) > 0) or
       (Pos('GEHEIM-MARKER-77', Inhalt) > 0) or
       (Pos('geheim-beleg-uuid', Inhalt) > 0) or
       (Pos('FIRMA-GEHEIM-88', Inhalt) > 0) or
       (Pos('DE89370400440532013000', Inhalt) > 0) or
       (Pos('Meier', Inhalt) > 0) or
       (Pos('Hauptstraße', Inhalt) > 0) then
      Fehlschlag('Der Export enthält Daten, die nicht zur Belegart gehören.');
    Hash := DB.Skalar('SELECT passwort_hash FROM benutzer WHERE name = ''Admin''');
    if (Hash <> '') and (Pos(Hash, Inhalt) > 0) then
      Fehlschlag('Der Export enthält ein Passwort.');
    Salz := DB.Skalar('SELECT passwort_salz FROM benutzer WHERE name = ''Admin''');
    if (Length(Salz) > 4) and (Pos(Salz, Inhalt) > 0) then
      Fehlschlag('Der Export enthält ein Passwort.');
    if Pos('6f0e2b14-9c3a-4d77-a1e8-0b5c7d9e1a01', Inhalt) > 0 then
      Fehlschlag('Der Export der Angebotsart enthält eine fremde Kennung.');
    if (Pos('uebernahme', Inhalt) = 0) or
       (Pos('auftragsbestaetigung', Inhalt) = 0) or
       (Pos('rechnung', Inhalt) = 0) then
      Fehlschlag('Der Export soll die möglichen Übernahmen nennen.');
    if (Pos('Betreff-Vorlage-Probe', string(Inhalt)) = 0) or
       (Pos('Text-Vorlage-Probe', string(Inhalt)) = 0) then
      Fehlschlag('Der Export soll die E-Mail-Vorlagen der Belegart enthalten.');
    if (Pos('POSTFACH-GEHEIM-99', string(Inhalt)) > 0) or
       (Pos('PLANLOS-USER-99', string(Inhalt)) > 0) then
      Fehlschlag('Der Export enthält Postfach-Zugangsdaten.');
    if (Pos('KI-GEHEIM-42', string(Inhalt)) > 0) or
       (Pos('ki-geheim.example', string(Inhalt)) > 0) or
       (Pos('modell-geheim', string(Inhalt)) > 0) or
       (Pos('KI-BLEIBT-36', string(Inhalt)) > 0) then
      Fehlschlag('Der Export enthält den KI-Zugang.');
    Name := GetTempDir + 'planlos-uebernahme.planlos-belegart';
    with TStringList.Create do
    try
      Text := '{"format":1,"spalten":{"kuerzel":"probeueber","bezeichnung":"Probe Über",' +
        '"nummernkreis":"PX-"},"uebernahme":["rechnung","gibt-es-nicht"]}';
      SaveToFile(Name);
    finally
      Free;
    end;
    ImportModus := bwNeu;
    if not BelegartImportieren(Name, @ImportWahl, FolgeFehler) then
      Fehlschlag(FolgeFehler);
    if DB.Ganzzahl(
      'SELECT COUNT(*) FROM folgebeleg f JOIN modulart v ON v.id = f.von_modulart_id ' +
      'JOIN modulart n ON n.id = f.nach_modulart_id ' +
      'WHERE v.kuerzel = ''probeueber'' AND n.kuerzel = ''rechnung''') <> 1 then
      Fehlschlag('Die vorhandene Zielart soll übernommen werden.');
    if DB.Ganzzahl(
      'SELECT COUNT(*) FROM folgebeleg f JOIN modulart v ON v.id = f.von_modulart_id ' +
      'WHERE v.kuerzel = ''probeueber''') <> 1 then
      Fehlschlag('Eine unbekannte Zielart darf nicht angelegt werden.');
    if DB.Skalar(
      'SELECT uuid FROM beleg WHERE nummer = ''GEHEIM-77''') = '' then
      Fehlschlag('Der Beleg hat keine Kennung.');
    WriteLn(DB.Bericht);
    WriteLn('OK');
  finally
    PlanlosDB := nil;
    DB.Free;
  end;
end.
