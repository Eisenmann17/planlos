program erechnung_pruefen;

{ Erzeugt eine Beispielrechnung als XRechnung und als ZUGFeRD-PDF.
  Der Windows-Bau prüft die Dateien mit dem KoSIT-Validator und veraPDF.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  {$IFDEF UNIX}
  cwstring,
  {$ENDIF}
  Classes, SysUtils,
  udatenbank, ubeleg, umaske, ueigenefirma, uerechnung, updfa;

procedure Fehlschlag(const Text: string);
begin
  Writeln(ErrOutput, Text);
  Halt(1);
end;

var
  DB: TPlanlosDatenbank;
  Pfad, Fehler, Xml, Ordner: string;
  Firma: TEigeneFirma;
  Werte: TStringList;
  Kopf: TBelegKopf;
  Positionen: TPosListe;
  Kunde: Int64;
  Roh: RawByteString;
begin
  if ParamCount < 1 then
    Fehlschlag('Aufruf: erechnung_pruefen <ordner>');
  Ordner := IncludeTrailingPathDelimiter(ParamStr(1));
  if not DirectoryExists(Ordner) and not ForceDirectories(Ordner) then
    Fehlschlag('Der Ordner fehlt: ' + Ordner);
  Pfad := Ordner + 'probe.sqlite';
  if FileExists(Pfad) then
    DeleteFile(Pfad);
  DB := TPlanlosDatenbank.Create;
  try
    DB.VerbindenSQLite(Pfad);
    DB.SchemaSicherstellen;
    PlanlosDB := DB;
    Firma := Default(TEigeneFirma);
    Firma.Firmenname := 'Planlos Beispiel GmbH';
    Firma.Inhaber := 'Günther Stadtler';
    Firma.Strasse := 'Musterstraße 1';
    Firma.Plz := '10115';
    Firma.Ort := 'Berlin';
    Firma.Land := 'DE';
    Firma.Steuernummer := '27/123/45678';
    Firma.UstId := 'DE136695976';
    Firma.Telefon := '+49301234567';
    Firma.Email := 'firma@example.com';
    Firma.Iban := 'DE89370400440532013000';
    Firma.Bic := 'COBADEFFXXX';
    Firma.Bank := 'Commerzbank';
    if not EigeneFirmaSpeichern(Firma, Fehler) then
      Fehlschlag(Fehler);
    Werte := TStringList.Create;
    try
      Werte.Values['firma'] := 'Stadtwerke Beispiel';
      Werte.Values['nachname'] := 'Stadtwerke Beispiel';
      Werte.Values['strasse'] := 'Rathausplatz 2';
      Werte.Values['plz'] := '50667';
      Werte.Values['ort'] := 'Köln';
      Werte.Values['land'] := 'DE';
      Werte.Values['email'] := 'info@example.org';
      Werte.Values['rechnung_email'] := 'rechnung@example.org';
      Werte.Values['leitweg_id'] := '991-1234567890-06';
      Kunde := AdresseSpeichern('kunde', 0, Werte, Fehler);
      if Kunde = 0 then
        Fehlschlag(Fehler);
    finally
      Werte.Free;
    end;
    Kopf := Default(TBelegKopf);
    Kopf.Modulart := 'rechnung';
    Kopf.AdresseId := Kunde;
    Kopf.Nummer := '1001';
    Kopf.Erfasst := '2026-12-11';
    Kopf.Bezeichnung := 'Probe';
    SetLength(Positionen, 2);
    Positionen[0] := Default(TBelegPosition);
    Positionen[0].ArtikelName := 'Beratung';
    Positionen[0].Text := 'Beratung vor Ort';
    Positionen[0].MengeMilli := 2000;
    Positionen[0].Einheit := 'Stunde';
    Positionen[0].EinzelpreisCent := 10000;
    Positionen[0].MwstSatz := 19;
    Positionen[1] := Default(TBelegPosition);
    Positionen[1].ArtikelName := 'OPTIONAL-NICHT';
    Positionen[1].Text := 'OPTIONAL-NICHT';
    Positionen[1].MengeMilli := 1000;
    Positionen[1].Einheit := 'Stück';
    Positionen[1].EinzelpreisCent := 5000;
    Positionen[1].MwstSatz := 19;
    Positionen[1].Optional := True;
    if not ERechnungSchreiben(Kopf, Positionen, raXRechnung,
      Ordner + 'RE-1001-xrechnung.xml', Fehler) then
      Fehlschlag(Fehler);
    if not ERechnungSchreiben(Kopf, Positionen, raZugferd,
      Ordner + 'RE-1001.pdf', Fehler) then
      Fehlschlag(Fehler);
    Xml := '';
    with TStringList.Create do
    try
      LoadFromFile(Ordner + 'RE-1001-xrechnung.xml');
      Xml := Text;
    finally
      Free;
    end;
    if Pos('OPTIONAL-NICHT', Xml) > 0 then
      Fehlschlag('Die optionale Position steht in der XRechnung.');
    if Pos('991-1234567890-06', Xml) = 0 then
      Fehlschlag('Die Leitweg-ID fehlt in der XRechnung.');
    if Pos('xrechnung_3.0', Xml) = 0 then
      Fehlschlag('Die XRechnung hat nicht die Leitlinie 3.0.');
    if not FacturXmlAusPdf(Ordner + 'RE-1001.pdf', Roh) then
      Fehlschlag('Im ZUGFeRD-PDF fehlt factur-x.xml.');
    if Pos('OPTIONAL-NICHT', string(Roh)) > 0 then
      Fehlschlag('Die optionale Position steht im ZUGFeRD-XML.');
    if Pos('urn:cen.eu:en16931:2017</', string(Roh)) = 0 then
      Fehlschlag('Das ZUGFeRD-XML hat nicht die EN-16931-Leitlinie.');
    with TFileStream.Create(Ordner + 'factur-x.xml', fmCreate) do
    try
      if Roh <> '' then
        WriteBuffer(Roh[1], Length(Roh));
    finally
      Free;
    end;
    Writeln('XRechnung und ZUGFeRD liegen in ' + Ordner);
  finally
    DB.Free;
  end;
end.
