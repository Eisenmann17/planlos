unit ueingang;

{ E-Rechnungen aus ZUGFeRD/Factur-X und XRechnung (CII und UBL)
  in eine Eingangsrechnung übernehmen.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

type
  TEingangPosition = record
    Text: string;
    MengeMilli: Int64;
    Einheit: string;
    PreisCent: Int64;
    Satz: Integer;
  end;

  TEingangRechnung = record
    Nummer: string;
    Datum: string;
    Faellig: string;
    Lieferant: string;
    UstId: string;
    Strasse: string;
    Plz: string;
    Ort: string;
    Land: string;
    Positionen: array of TEingangPosition;
    BruttoCent: Int64;
    SteuerCent: Int64;
    SummeWeichtAb: Boolean;
  end;

  TLieferantEntscheidung = (leNeu, leBestehend, leAbbrechen);
  TLieferantFrage = function(const Name, UstId: string; var AdresseId: Int64): TLieferantEntscheidung;
  TEingangErgebnis = (eeEingelesen, eeUebersprungen, eeFehler, eeAbbruch);

function EingangAusInhalt(const Dateiname: string; const Inhalt: RawByteString;
  out Rechnung: TEingangRechnung; out Fehler: string): Boolean;
function EingangAusDatei(const Datei: string; out Rechnung: TEingangRechnung;
  out Fehler: string): Boolean;
function EingangSpeichern(const Rechnung: TEingangRechnung; const Dateiname: string;
  const Inhalt: RawByteString; Frage: TLieferantFrage; out Ergebnis: TEingangErgebnis;
  out Meldung: string): Boolean;
function PostfachAbholen(Frage: TLieferantFrage; out Zusammenfassung: string): Boolean;
function DateiEinlesen(const Datei: string; Frage: TLieferantFrage;
  out Zusammenfassung: string): Boolean;
function OriginalPfad(BelegId: Int64): string;

implementation

uses
  DOM, XMLRead, base64, zstream, udatenbank, ubeleg, umaske, umail, upostfach;

function RohAlsText(const Daten: RawByteString): string; forward;

function MailSicherheitAus(const Wert: string): TMailSicherheit;
begin
  if LowerCase(Trim(Wert)) = 'starttls' then
    Result := msStartTls
  else
    Result := msSsl;
end;

function Lokal(Knoten: TDOMNode): string;
var
  Name: string;
  Trennung: Integer;
begin
  Result := '';
  if not (Knoten is TDOMElement) then
    Exit;
  Name := TDOMElement(Knoten).NodeName;
  Trennung := Pos(':', Name);
  if Trennung > 0 then
    Result := Copy(Name, Trennung + 1, MaxInt)
  else
    Result := Name;
end;

function Erstes(Knoten: TDOMNode; const Name: string): TDOMNode;
var
  i: Integer;
begin
  Result := nil;
  if Knoten = nil then
    Exit;
  for i := 0 to Knoten.ChildNodes.Count - 1 do
  begin
    if Lokal(Knoten.ChildNodes[i]) = Name then
      Exit(Knoten.ChildNodes[i]);
    Result := Erstes(Knoten.ChildNodes[i], Name);
    if Result <> nil then
      Exit;
  end;
end;

function TextIn(Knoten: TDOMNode; const Name: string): string;
var
  Gefunden: TDOMNode;
begin
  Gefunden := Erstes(Knoten, Name);
  if Gefunden = nil then
    Result := ''
  else
    Result := Trim(Gefunden.TextContent);
end;

function Attribut(Knoten: TDOMNode; const Name: string): string;
begin
  Result := '';
  if Knoten is TDOMElement then
    Result := Trim(TDOMElement(Knoten).AttribStrings[Name]);
end;

function CentAus(const Text: string): Int64;
var
  Normal: string;
  Zahl: Double;
  Form: TFormatSettings;
begin
  Result := 0;
  Normal := StringReplace(Trim(Text), ',', '.', [rfReplaceAll]);
  if Normal = '' then
    Exit;
  Form := DefaultFormatSettings;
  Form.DecimalSeparator := '.';
  if TryStrToFloat(Normal, Zahl, Form) then
    Result := Round(Zahl * 100);
end;

function MilliAus(const Text: string): Int64;
var
  Normal: string;
  Zahl: Double;
  Form: TFormatSettings;
begin
  Result := 1000;
  Normal := StringReplace(Trim(Text), ',', '.', [rfReplaceAll]);
  Form := DefaultFormatSettings;
  Form.DecimalSeparator := '.';
  if (Normal <> '') and TryStrToFloat(Normal, Zahl, Form) then
    Result := Round(Zahl * 1000);
  if Result < 0 then
    Result := 0;
end;

function DatumAus(const Text: string): string;
var
  Wert: string;
begin
  Wert := Trim(Text);
  if (Length(Wert) = 8) and (Pos('-', Wert) = 0) then
    Result := Copy(Wert, 1, 4) + '-' + Copy(Wert, 5, 2) + '-' + Copy(Wert, 7, 2)
  else if Length(Wert) >= 10 then
    Result := Copy(Wert, 1, 10)
  else
    Result := Wert;
end;

function DatumDeutsch(const Iso: string): string;
begin
  if Length(Iso) >= 10 then
    Result := Copy(Iso, 9, 2) + '.' + Copy(Iso, 6, 2) + '.' + Copy(Iso, 1, 4)
  else
    Result := Iso;
end;

function SatzAus(const Text: string): Integer;
var
  Cent: Int64;
begin
  Cent := CentAus(Text);
  if Abs(Cent - 1900) <= 2 then
    Result := 19
  else if Abs(Cent - 700) <= 2 then
    Result := 7
  else
    Result := 0;
end;

function EinheitAus(const Code: string): string;
begin
  if (Code = '') or (Code = 'C62') or (Code = 'XPP') then
    Result := 'Stk'
  else if Code = 'HUR' then
    Result := 'Std'
  else if Code = 'DAY' then
    Result := 'Tag'
  else if Code = 'MON' then
    Result := 'Monat'
  else if Code = 'MTR' then
    Result := 'm'
  else if Code = 'KGM' then
    Result := 'kg'
  else
    Result := Code;
end;

procedure ZeilenSammeln(Eltern: TDOMNode; const Name: string; Liste: TList);
var
  i: Integer;
begin
  if Eltern = nil then
    Exit;
  if Lokal(Eltern) = Name then
    Liste.Add(Eltern);
  for i := 0 to Eltern.ChildNodes.Count - 1 do
    ZeilenSammeln(Eltern.ChildNodes[i], Name, Liste);
end;

function RechnungAusXml(const Xml: RawByteString; out Rechnung: TEingangRechnung;
  out Fehler: string): Boolean;
var
  Dokument: TXMLDocument;
  Strom: TStringStream;
  Wurzel, Partei, Zeile, Menge: TDOMNode;
  Liste: TList;
  i: Integer;
  Cii: Boolean;
  Position: TEingangPosition;
  Summe: TBelegSumme;
  Probe: array of TBelegPosition;
begin
  Result := False;
  Fehler := '';
  Rechnung := Default(TEingangRechnung);
  if Trim(string(Xml)) = '' then
  begin
    Fehler := 'Die Datei enthält keine E-Rechnung.';
    Exit;
  end;
  Strom := TStringStream.Create(string(Xml));
  Dokument := nil;
  Liste := TList.Create;
  try
    try
      ReadXMLFile(Dokument, Strom);
    except
      on E: Exception do
      begin
        Fehler := 'Die E-Rechnung lässt sich nicht lesen.';
        Exit;
      end;
    end;
    Wurzel := Dokument.DocumentElement;
    if Wurzel = nil then
    begin
      Fehler := 'Die Datei enthält keine E-Rechnung.';
      Exit;
    end;
    Cii := (Lokal(Wurzel) = 'CrossIndustryInvoice') or
      (Erstes(Wurzel, 'IncludedSupplyChainTradeLineItem') <> nil);
    if Cii then
      Partei := Erstes(Wurzel, 'SellerTradeParty')
    else
      Partei := Erstes(Wurzel, 'AccountingSupplierParty');
    Rechnung.Lieferant := TextIn(Partei, 'Name');
    if Cii then
      Rechnung.UstId := TextIn(Partei, 'ID')
    else
      Rechnung.UstId := TextIn(Partei, 'CompanyID');
    if (not Cii) and (Rechnung.UstId = Rechnung.Lieferant) then
      Rechnung.UstId := '';
    Rechnung.Strasse := TextIn(Partei, 'LineOne');
    if Rechnung.Strasse = '' then
      Rechnung.Strasse := TextIn(Partei, 'StreetName');
    Rechnung.Plz := TextIn(Partei, 'PostcodeCode');
    if Rechnung.Plz = '' then
      Rechnung.Plz := TextIn(Partei, 'PostalZone');
    Rechnung.Ort := TextIn(Partei, 'CityName');
    Rechnung.Land := TextIn(Partei, 'CountryID');
    if Rechnung.Land = '' then
      Rechnung.Land := TextIn(Partei, 'IdentificationCode');
    Rechnung.Nummer := TextIn(Wurzel, 'ID');
    if Cii then
      Rechnung.Datum := DatumAus(TextIn(Erstes(Wurzel, 'ExchangedDocument'), 'DateTimeString'))
    else
      Rechnung.Datum := DatumAus(TextIn(Wurzel, 'IssueDate'));
    if Cii then
      Rechnung.Faellig := DatumAus(TextIn(Erstes(Wurzel, 'SpecifiedTradePaymentTerms'),
        'DateTimeString'))
    else
      Rechnung.Faellig := DatumAus(TextIn(Wurzel, 'DueDate'));
    if Cii then
      ZeilenSammeln(Wurzel, 'IncludedSupplyChainTradeLineItem', Liste)
    else
      ZeilenSammeln(Wurzel, 'InvoiceLine', Liste);
    SetLength(Rechnung.Positionen, 0);
    for i := 0 to Liste.Count - 1 do
    begin
      Zeile := TDOMNode(Liste[i]);
      Position := Default(TEingangPosition);
      Position.Text := TextIn(Zeile, 'Name');
      if Cii then
        Menge := Erstes(Zeile, 'BilledQuantity')
      else
        Menge := Erstes(Zeile, 'InvoicedQuantity');
      if Menge = nil then
        Position.MengeMilli := 1000
      else
      begin
        Position.MengeMilli := MilliAus(Menge.TextContent);
        Position.Einheit := EinheitAus(Attribut(Menge, 'unitCode'));
      end;
      if Cii then
        Position.PreisCent := CentAus(TextIn(Zeile, 'ChargeAmount'))
      else
        Position.PreisCent := CentAus(TextIn(Zeile, 'PriceAmount'));
      if Cii then
        Position.Satz := SatzAus(TextIn(Zeile, 'RateApplicablePercent'))
      else
        Position.Satz := SatzAus(TextIn(Zeile, 'Percent'));
      if Position.Text = '' then
        Continue;
      SetLength(Rechnung.Positionen, Length(Rechnung.Positionen) + 1);
      Rechnung.Positionen[High(Rechnung.Positionen)] := Position;
    end;
    if Cii then
    begin
      Rechnung.BruttoCent := CentAus(TextIn(Wurzel, 'GrandTotalAmount'));
      Rechnung.SteuerCent := CentAus(TextIn(Wurzel, 'TaxTotalAmount'));
    end
    else
    begin
      Rechnung.BruttoCent := CentAus(TextIn(Wurzel, 'PayableAmount'));
      Rechnung.SteuerCent := CentAus(TextIn(Erstes(Wurzel, 'TaxTotal'), 'TaxAmount'));
    end;
    if Rechnung.Nummer = '' then
    begin
      Fehler := 'Die Rechnung hat keine Nummer.';
      Exit;
    end;
    if Length(Rechnung.Positionen) = 0 then
    begin
      Fehler := 'Die Rechnung hat keine Positionen.';
      Exit;
    end;
    SetLength(Probe, Length(Rechnung.Positionen));
    for i := 0 to High(Probe) do
    begin
      Probe[i].MengeMilli := Rechnung.Positionen[i].MengeMilli;
      Probe[i].EinzelpreisCent := Rechnung.Positionen[i].PreisCent;
      Probe[i].MwstSatz := Rechnung.Positionen[i].Satz;
    end;
    Summe := SummeRechnen(Probe, True);
    Rechnung.SummeWeichtAb := (Rechnung.BruttoCent > 0) and
      (Abs(Summe.BruttoCent - Rechnung.BruttoCent) > 1);
    Result := True;
  finally
    Liste.Free;
    Dokument.Free;
    Strom.Free;
  end;
end;

function XmlSuchen(const Daten: RawByteString): RawByteString;
const
  Anfaenge: array[0..2] of RawByteString = (
    '<rsm:CrossIndustryInvoice', '<Invoice', '<ubl:Invoice');
  Enden: array[0..2] of RawByteString = (
    '</rsm:CrossIndustryInvoice>', '</Invoice>', '</ubl:Invoice>');
var
  i, Anfang, Ende: Integer;
begin
  Result := '';
  for i := 0 to High(Anfaenge) do
  begin
    Anfang := Pos(Anfaenge[i], Daten);
    if Anfang = 0 then
      Continue;
    Ende := Pos(Enden[i], Daten);
    if Ende < Anfang then
      Continue;
    Result := Copy(Daten, Anfang, Ende - Anfang + Length(Enden[i]));
    Exit;
  end;
end;

function Aufblasen(const Daten: RawByteString): RawByteString;
var
  Quelle: TMemoryStream;
  Ziel: TStringStream;
  Entpacker: TDecompressionStream;
begin
  Result := '';
  if Daten = '' then
    Exit;
  Quelle := TMemoryStream.Create;
  Ziel := TStringStream.Create('');
  try
    Quelle.WriteBuffer(Daten[1], Length(Daten));
    Quelle.Position := 0;
    try
      Entpacker := TDecompressionStream.Create(Quelle);
      try
        Ziel.CopyFrom(Entpacker, 0);
        Result := Ziel.DataString;
      finally
        Entpacker.Free;
      end;
    except
      Result := '';
    end;
  finally
    Ziel.Free;
    Quelle.Free;
  end;
end;

function XmlAusPdf(const Pdf: RawByteString): RawByteString;
var
  Fund, Strom, Klar: RawByteString;
  Stelle, Start, Schluss: Integer;
  Dict: RawByteString;
begin
  Result := XmlSuchen(Pdf);
  if Result <> '' then
    Exit;
  Stelle := 1;
  while True do
  begin
    Fund := Copy(Pdf, Stelle, MaxInt);
    Start := Pos('stream', Fund);
    if Start = 0 then
      Exit;
    Start := Stelle + Start - 1;
    Dict := Copy(Pdf, Stelle, Start - Stelle);
    if (Start + 5 <= Length(Pdf)) and (Pdf[Start + 6] = #13) then
      Start := Start + 8
    else
      Start := Start + 7;
    Fund := Copy(Pdf, Start, MaxInt);
    Schluss := Pos('endstream', Fund);
    if Schluss <= 1 then
      Exit;
    Strom := Copy(Pdf, Start, Schluss - 1);
    if (Strom <> '') and (Strom[Length(Strom)] = #10) then
      SetLength(Strom, Length(Strom) - 1);
    if (Strom <> '') and (Strom[Length(Strom)] = #13) then
      SetLength(Strom, Length(Strom) - 1);
    if Pos('FlateDecode', Dict) > 0 then
    begin
      Klar := Aufblasen(Strom);
      Result := XmlSuchen(Klar);
      if Result <> '' then
        Exit;
    end;
    Stelle := Start + Schluss;
  end;
end;

function Base64Weg(const Daten: RawByteString): RawByteString;
var
  Ein, Aus: TMemoryStream;
  Leser: TBase64DecodingStream;
begin
  Result := '';
  Ein := TMemoryStream.Create;
  Aus := TMemoryStream.Create;
  try
    if Daten <> '' then
      Ein.WriteBuffer(Daten[1], Length(Daten));
    Ein.Position := 0;
    Leser := TBase64DecodingStream.Create(Ein, bdmMIME);
    try
      Aus.CopyFrom(Leser, 0);
    finally
      Leser.Free;
    end;
    SetLength(Result, Aus.Size);
    if Aus.Size > 0 then
      Move(Aus.Memory^, Result[1], Aus.Size);
  finally
    Aus.Free;
    Ein.Free;
  end;
end;

function KopfZeile(const Kopf, Name: string): string;
var
  Zeilen: TStringList;
  i: Integer;
begin
  Result := '';
  Zeilen := TStringList.Create;
  try
    Zeilen.Text := Kopf;
    for i := 0 to Zeilen.Count - 1 do
      if LowerCase(Copy(Trim(Zeilen[i]), 1, Length(Name) + 1)) = LowerCase(Name) + ':' then
        Result := Trim(Copy(Trim(Zeilen[i]), Length(Name) + 2, MaxInt));
  finally
    Zeilen.Free;
  end;
end;

function DateinameAus(const Kopf, Vorgabe: string): string;
var
  Text: string;
  Anfang, Ende: Integer;
begin
  Result := Vorgabe;
  Text := KopfZeile(Kopf, 'Content-Disposition') + ' ' + KopfZeile(Kopf, 'Content-Type');
  Anfang := Pos('filename="', LowerCase(Text));
  if Anfang > 0 then
  begin
    Anfang := Anfang + 10;
    Ende := Pos('"', Copy(Text, Anfang, MaxInt));
    if Ende > 1 then
      Result := Copy(Text, Anfang, Ende - 1);
  end;
end;

function EingangAusInhalt(const Dateiname: string; const Inhalt: RawByteString;
  out Rechnung: TEingangRechnung; out Fehler: string): Boolean;
var
  Xml: RawByteString;
  Endung: string;
begin
  Fehler := '';
  Endung := LowerCase(ExtractFileExt(Dateiname));
  if (Endung = '.pdf') or (Copy(Inhalt, 1, 5) = '%PDF-') then
    Xml := XmlAusPdf(Inhalt)
  else
    Xml := Inhalt;
  if Xml = '' then
  begin
    Fehler := 'Die Datei enthält keine E-Rechnung.';
    Exit(False);
  end;
  Result := RechnungAusXml(Xml, Rechnung, Fehler);
end;

function EingangAusDatei(const Datei: string; out Rechnung: TEingangRechnung;
  out Fehler: string): Boolean;
var
  Strom: TFileStream;
  Inhalt: RawByteString;
begin
  Result := False;
  try
    Strom := TFileStream.Create(Datei, fmOpenRead or fmShareDenyNone);
  except
    Fehler := 'Die Datei lässt sich nicht öffnen.';
    Exit;
  end;
  try
    SetLength(Inhalt, Strom.Size);
    if Strom.Size > 0 then
      Strom.ReadBuffer(Inhalt[1], Strom.Size);
  finally
    Strom.Free;
  end;
  Result := EingangAusInhalt(ExtractFileName(Datei), Inhalt, Rechnung, Fehler);
end;

function SichererName(const Name: string): string;
var
  i: Integer;
  Basis: string;
begin
  Basis := ExtractFileName(Name);
  Result := '';
  for i := 1 to Length(Basis) do
    if Basis[i] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.'] then
      Result := Result + Basis[i];
  if Result = '' then
    Result := 'rechnung.pdf';
end;

function LieferantSuchen(const Name, UstId: string): Int64;
var
  Parameter, Zeile: TStringList;
begin
  Result := 0;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    if Trim(UstId) <> '' then
    begin
      Parameter.Values['ust'] := Trim(UstId);
      PlanlosDB.ErsteZeile(
        'SELECT id FROM adresse WHERE ust_id = :ust ORDER BY id', Parameter, Zeile);
      Result := StrToInt64Def(Zeile.Values['id'], 0);
      if Result > 0 then
        Exit;
    end;
    if Trim(Name) = '' then
      Exit;
    Parameter.Clear;
    Zeile.Clear;
    Parameter.Values['name'] := LowerCase(Trim(Name));
    PlanlosDB.ErsteZeile(
      'SELECT id FROM adresse WHERE lower(firma) = :name OR lower(nachname) = :name ' +
      'ORDER BY id', Parameter, Zeile);
    Result := StrToInt64Def(Zeile.Values['id'], 0);
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

function LieferantAnlegen(const Rechnung: TEingangRechnung; out Fehler: string): Int64;
var
  Werte: TStringList;
begin
  Werte := TStringList.Create;
  try
    Werte.Values['firma'] := Rechnung.Lieferant;
    Werte.Values['nachname'] := Rechnung.Lieferant;
    Werte.Values['strasse'] := Rechnung.Strasse;
    Werte.Values['plz'] := Rechnung.Plz;
    Werte.Values['ort'] := Rechnung.Ort;
    if Rechnung.Land = '' then
      Werte.Values['land'] := 'DE'
    else
      Werte.Values['land'] := Rechnung.Land;
    Werte.Values['ust_id'] := Rechnung.UstId;
    Result := AdresseSpeichern('lieferant', 0, Werte, Fehler);
  finally
    Werte.Free;
  end;
end;

function Doppelt(AdresseId: Int64; const Nummer: string): Boolean;
var
  Parameter: TStringList;
begin
  Parameter := TStringList.Create;
  try
    Parameter.Values['adresse'] := IntToStr(AdresseId);
    Parameter.Values['nr'] := Nummer;
    Result := StrToIntDef(PlanlosDB.SkalarMit(
      'SELECT COUNT(*) FROM beleg b JOIN modulart m ON m.id = b.modulart_id ' +
      'WHERE m.kuerzel = ''eingangsrechnung'' AND b.adresse_id = :adresse ' +
      'AND b.fremd_nr = :nr', Parameter), 0) > 0;
  finally
    Parameter.Free;
  end;
end;

function OriginalMerken(BelegId: Int64; const Dateiname: string;
  const Inhalt: RawByteString; out Fehler: string): Boolean;
var
  Ordner, Relativ, Voll: string;
  Strom: TFileStream;
  Parameter: TStringList;
begin
  Result := False;
  Ordner := IncludeTrailingPathDelimiter(ExtractFilePath(PlanlosDB.Pfad)) +
    'belege' + PathDelim + IntToStr(BelegId);
  if not ForceDirectories(Ordner) then
  begin
    Fehler := 'Der Ordner für die Rechnung konnte nicht angelegt werden.';
    Exit;
  end;
  Relativ := 'belege' + PathDelim + IntToStr(BelegId) + PathDelim + SichererName(Dateiname);
  Voll := IncludeTrailingPathDelimiter(ExtractFilePath(PlanlosDB.Pfad)) + Relativ;
  try
    Strom := TFileStream.Create(Voll, fmCreate);
    try
      if Inhalt <> '' then
        Strom.WriteBuffer(Inhalt[1], Length(Inhalt));
    finally
      Strom.Free;
    end;
  except
    Fehler := 'Die Originaldatei konnte nicht gespeichert werden.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(BelegId);
    Parameter.Values['pfad'] := Relativ;
    Result := PlanlosDB.Ausfuehren(
      'UPDATE beleg SET original_datei = :pfad WHERE id = :id', Parameter) > 0;
    if not Result then
      Fehler := 'Die Originaldatei konnte nicht am Beleg vermerkt werden.';
  finally
    Parameter.Free;
  end;
end;

function EingangSpeichern(const Rechnung: TEingangRechnung; const Dateiname: string;
  const Inhalt: RawByteString; Frage: TLieferantFrage; out Ergebnis: TEingangErgebnis;
  out Meldung: string): Boolean;
var
  Art: TBelegart;
  Kopf: TBelegKopf;
  Positionen: array of TBelegPosition;
  AdresseId: Int64;
  i: Integer;
  Fehler: string;
  Entscheidung: TLieferantEntscheidung;
begin
  Result := False;
  Meldung := '';
  Ergebnis := eeFehler;
  if not BelegartLaden('eingangsrechnung', Art) then
  begin
    Meldung := 'Die Belegart Eingangsrechnung fehlt. Bitte über F4 importieren.';
    Exit;
  end;
  AdresseId := LieferantSuchen(Rechnung.Lieferant, Rechnung.UstId);
  if AdresseId = 0 then
  begin
    if not Assigned(Frage) then
    begin
      Meldung := 'Der Lieferant ' + Rechnung.Lieferant + ' ist nicht angelegt.';
      Exit;
    end;
    Entscheidung := Frage(Rechnung.Lieferant, Rechnung.UstId, AdresseId);
    if Entscheidung = leAbbrechen then
    begin
      Ergebnis := eeAbbruch;
      Meldung := 'Abgebrochen.';
      Exit;
    end;
    if Entscheidung = leNeu then
    begin
      AdresseId := LieferantAnlegen(Rechnung, Fehler);
      if AdresseId = 0 then
      begin
        Meldung := Fehler;
        Exit;
      end;
    end
    else if AdresseId = 0 then
    begin
      Ergebnis := eeAbbruch;
      Meldung := 'Abgebrochen.';
      Exit;
    end;
  end;
  if Doppelt(AdresseId, Rechnung.Nummer) then
  begin
    Ergebnis := eeUebersprungen;
    Meldung := 'Die Rechnung ' + Rechnung.Nummer + ' von ' + Rechnung.Lieferant +
      ' ist schon vorhanden.';
    Exit;
  end;
  Kopf := Default(TBelegKopf);
  Kopf.Modulart := 'eingangsrechnung';
  Kopf.AdresseId := AdresseId;
  Kopf.FremdNr := Rechnung.Nummer;
  Kopf.FremdDatum := Rechnung.Datum;
  Kopf.Erfasst := Rechnung.Datum;
  Kopf.Bezeichnung := Rechnung.Lieferant;
  Kopf.AdresseText := Rechnung.Lieferant;
  if Rechnung.Strasse <> '' then
    Kopf.AdresseText := Kopf.AdresseText + LineEnding + Rechnung.Strasse;
  if (Rechnung.Plz <> '') or (Rechnung.Ort <> '') then
    Kopf.AdresseText := Kopf.AdresseText + LineEnding +
      Trim(Rechnung.Plz + ' ' + Rechnung.Ort);
  if Rechnung.Faellig <> '' then
    Kopf.Kopftext := 'Fällig am ' + DatumDeutsch(Rechnung.Faellig);
  SetLength(Positionen, Length(Rechnung.Positionen));
  for i := 0 to High(Rechnung.Positionen) do
  begin
    Positionen[i] := Default(TBelegPosition);
    Positionen[i].ArtikelName := Rechnung.Positionen[i].Text;
    Positionen[i].Text := Rechnung.Positionen[i].Text;
    Positionen[i].MengeMilli := Rechnung.Positionen[i].MengeMilli;
    Positionen[i].Einheit := Rechnung.Positionen[i].Einheit;
    Positionen[i].EinzelpreisCent := Rechnung.Positionen[i].PreisCent;
    Positionen[i].MwstSatz := Rechnung.Positionen[i].Satz;
  end;
  if BelegSpeichern(Kopf, Positionen, Fehler) = 0 then
  begin
    Meldung := Fehler;
    Exit;
  end;
  if not OriginalMerken(Kopf.Id, Dateiname, Inhalt, Fehler) then
  begin
    Meldung := Fehler;
    Exit;
  end;
  Ergebnis := eeEingelesen;
  Meldung := 'Rechnung ' + Rechnung.Nummer + ' eingelesen.';
  if Rechnung.SummeWeichtAb then
    Meldung := Meldung + ' Die Summe der Positionen weicht von der Rechnungssumme ab.';
  Result := True;
end;

procedure MailMerken(const Id, Art: string);
var
  Parameter: TStringList;
begin
  if Trim(Id) = '' then
    Exit;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := Id;
    Parameter.Values['art'] := Art;
    Parameter.Values['wann'] := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now);
    PlanlosDB.Ausfuehren(
      'INSERT OR IGNORE INTO postfach_mail (message_id, wann, art) VALUES (:id, :wann, :art)',
      Parameter);
  finally
    Parameter.Free;
  end;
end;

function BekannteMails: TStringList;
var
  Spalten, Zeilen: TStringList;
  i: Integer;
begin
  Result := TStringList.Create;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen('SELECT message_id FROM postfach_mail', nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
      Result.Add(Zeilen[i]);
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

function GrenzeAus(const Kopf: string): string;
var
  Text: string;
  Anfang: Integer;
begin
  Result := '';
  Text := KopfZeile(Kopf, 'Content-Type');
  Anfang := Pos('boundary="', LowerCase(Text));
  if Anfang > 0 then
  begin
    Anfang := Pos('boundary="', LowerCase(Text)) + 10;
    Result := Copy(Text, Anfang, Pos('"', Copy(Text, Anfang, MaxInt)) - 1);
    Exit;
  end;
  Anfang := Pos('boundary=', LowerCase(Text));
  if Anfang > 0 then
  begin
    Result := Trim(Copy(Text, Anfang + 9, MaxInt));
    if Pos(';', Result) > 0 then
      Result := Copy(Result, 1, Pos(';', Result) - 1);
  end;
end;

procedure AnhangeSammeln(const Nachricht: RawByteString; Namen: TStringList;
  Inhalte: TList);

  procedure Merken(const Name: string; const Daten: RawByteString);
  var
    Kopie: ^RawByteString;
  begin
    New(Kopie);
    Kopie^ := Daten;
    Namen.Add(Name);
    Inhalte.Add(Kopie);
  end;

var
  Text, Kopf, Grenze, Teil, Codierung: string;
  Roh: RawByteString;
  Anfang, Ende: Integer;
begin
  Anfang := Pos(#13#10#13#10, Nachricht);
  if Anfang = 0 then
    Anfang := Pos(#10#10, Nachricht);
  if Anfang = 0 then
  begin
    Merken('rechnung.xml', Nachricht);
    Exit;
  end;
  if Nachricht[Anfang] = #13 then
  begin
    Kopf := RohAlsText(Copy(Nachricht, 1, Anfang - 1));
    Roh := Copy(Nachricht, Anfang + 4, MaxInt);
  end
  else
  begin
    Kopf := RohAlsText(Copy(Nachricht, 1, Anfang - 1));
    Roh := Copy(Nachricht, Anfang + 2, MaxInt);
  end;
  Grenze := GrenzeAus(Kopf);
  if Grenze = '' then
  begin
    Codierung := LowerCase(KopfZeile(Kopf, 'Content-Transfer-Encoding'));
    if Pos('base64', Codierung) > 0 then
      Roh := Base64Weg(Roh);
    Merken(DateinameAus(Kopf, 'rechnung.xml'), Roh);
    Exit;
  end;
  Text := RohAlsText(Roh);
  Anfang := 1;
  while True do
  begin
    Ende := Pos('--' + Grenze, Copy(Text, Anfang, MaxInt));
    if Ende = 0 then
      Break;
    Teil := Copy(Text, Anfang, Ende - 1);
    Anfang := Anfang + Ende + 1 + Length(Grenze);
    if Copy(Text, Anfang, 2) = #13#10 then
      Inc(Anfang, 2)
    else if Copy(Text, Anfang, 1) = #10 then
      Inc(Anfang);
    if Trim(Teil) = '' then
      Continue;
    if Pos(#13#10#13#10, Teil) > 0 then
    begin
      Kopf := Copy(Teil, 1, Pos(#13#10#13#10, Teil) - 1);
      Roh := Copy(Teil, Pos(#13#10#13#10, Teil) + 4, MaxInt);
    end
    else if Pos(#10#10, Teil) > 0 then
    begin
      Kopf := Copy(Teil, 1, Pos(#10#10, Teil) - 1);
      Roh := Copy(Teil, Pos(#10#10, Teil) + 2, MaxInt);
    end
    else
      Continue;
    Codierung := LowerCase(KopfZeile(Kopf, 'Content-Transfer-Encoding'));
    if Pos('base64', Codierung) > 0 then
      Roh := Base64Weg(RawByteString(Roh))
    else
      Roh := RawByteString(Roh);
    if (DateinameAus(Kopf, '') <> '') or
      (Pos('pdf', LowerCase(KopfZeile(Kopf, 'Content-Type'))) > 0) or
      (Pos('xml', LowerCase(KopfZeile(Kopf, 'Content-Type'))) > 0) then
      Merken(DateinameAus(Kopf, 'anhang'), Roh);
  end;
end;

function RohAlsText(const Daten: RawByteString): string;
var
  Kopie: RawByteString;
begin
  Kopie := Daten;
  SetCodePage(Kopie, CP_UTF8, False);
  Result := Kopie;
end;

function ZusammenfassungText(Eingelesen, Uebersprungen: Integer;
  const FehlerText: string): string;
begin
  Result := IntToStr(Eingelesen) + ' Rechnungen eingelesen, ' +
    IntToStr(Uebersprungen) + ' übersprungen.';
  if FehlerText <> '' then
    Result := Result + LineEnding + FehlerText;
end;

function PostfachAbholen(Frage: TLieferantFrage; out Zusammenfassung: string): Boolean;
var
  Fach: TPostfach;
  Art: TBelegart;
  Bekannt: TStringList;
  Briefe: TMailRohListe;
  Namen: TStringList;
  Inhalte: TList;
  Rechnung: TEingangRechnung;
  Fehler: string;
  i, a, Eingelesen, Uebersprungen: Integer;
  Ergebnis: TEingangErgebnis;
  Meldung, FehlerText: string;
  Kopie: ^RawByteString;
  HatteRechnung: Boolean;
begin
  Result := False;
  Zusammenfassung := '';
  if not BelegartLaden('eingangsrechnung', Art) then
  begin
    Zusammenfassung := 'Die Belegart Eingangsrechnung fehlt. Bitte über F4 importieren.';
    Exit;
  end;
  if not PostfachLaden(Fach) or (Trim(Fach.ImapServer) = '') or (Fach.Passwort = '') then
  begin
    Zusammenfassung := 'Das Postfach ist nicht eingerichtet. Bitte unter Einstellungen das Postfach eintragen.';
    Exit;
  end;
  Bekannt := BekannteMails;
  Namen := TStringList.Create;
  Inhalte := TList.Create;
  Eingelesen := 0;
  Uebersprungen := 0;
  FehlerText := '';
  try
    if not ImapBriefe(Trim(Fach.ImapServer), Fach.ImapPort,
      MailSicherheitAus(Fach.ImapSicherheit), Fach.Benutzer, Fach.Passwort, Bekannt,
      Briefe, Fehler) then
    begin
      Zusammenfassung := Fehler;
      Exit;
    end;
    for i := 0 to High(Briefe) do
    begin
      Namen.Clear;
      for a := 0 to Inhalte.Count - 1 do
      begin
        Kopie := Inhalte[a];
        if Kopie <> nil then
          Dispose(Kopie);
      end;
      Inhalte.Clear;
      AnhangeSammeln(Briefe[i].Inhalt, Namen, Inhalte);
      HatteRechnung := False;
      for a := 0 to Namen.Count - 1 do
      begin
        Kopie := Inhalte[a];
        if not EingangAusInhalt(Namen[a], Kopie^, Rechnung, Fehler) then
          Continue;
        HatteRechnung := True;
        if not EingangSpeichern(Rechnung, Namen[a], Kopie^, Frage, Ergebnis, Meldung) then
        begin
          if Ergebnis = eeAbbruch then
          begin
            Zusammenfassung := ZusammenfassungText(Eingelesen, Uebersprungen, FehlerText);
            if Meldung <> '' then
              Zusammenfassung := Zusammenfassung + LineEnding + Meldung;
            Exit;
          end;
          if Ergebnis = eeUebersprungen then
            Inc(Uebersprungen)
          else
            FehlerText := FehlerText + Meldung + LineEnding;
          if (Ergebnis = eeUebersprungen) or (Ergebnis = eeFehler) then
            if Pos(Rechnung.Nummer, Meldung) > 0 then
              { schon gezählt };
        end
        else
        begin
          Inc(Eingelesen);
          if Rechnung.SummeWeichtAb then
            FehlerText := FehlerText + 'Rechnung ' + Rechnung.Nummer +
              ': die Summe der Positionen weicht ab.' + LineEnding;
        end;
      end;
      if HatteRechnung then
        MailMerken(Briefe[i].Id, 'rechnung')
      else
        MailMerken(Briefe[i].Id, 'keine');
    end;
    Zusammenfassung := ZusammenfassungText(Eingelesen, Uebersprungen, FehlerText);
    Result := True;
  finally
    for a := 0 to Inhalte.Count - 1 do
    begin
      Kopie := Inhalte[a];
      if Kopie <> nil then
        Dispose(Kopie);
    end;
    Inhalte.Free;
    Namen.Free;
    Bekannt.Free;
  end;
end;

function DateiEinlesen(const Datei: string; Frage: TLieferantFrage;
  out Zusammenfassung: string): Boolean;
var
  Rechnung: TEingangRechnung;
  Strom: TFileStream;
  Inhalt: RawByteString;
  Ergebnis: TEingangErgebnis;
  Fehler: string;
  Art: TBelegart;
begin
  Result := False;
  if not BelegartLaden('eingangsrechnung', Art) then
  begin
    Zusammenfassung := 'Die Belegart Eingangsrechnung fehlt. Bitte über F4 importieren.';
    Exit;
  end;
  try
    Strom := TFileStream.Create(Datei, fmOpenRead or fmShareDenyNone);
  except
    Zusammenfassung := 'Die Datei lässt sich nicht öffnen.';
    Exit;
  end;
  try
    SetLength(Inhalt, Strom.Size);
    if Strom.Size > 0 then
      Strom.ReadBuffer(Inhalt[1], Strom.Size);
  finally
    Strom.Free;
  end;
  if not EingangAusInhalt(ExtractFileName(Datei), Inhalt, Rechnung, Fehler) then
  begin
    Zusammenfassung := Fehler;
    Exit;
  end;
  Result := EingangSpeichern(Rechnung, ExtractFileName(Datei), Inhalt, Frage,
    Ergebnis, Zusammenfassung);
  if (not Result) and (Zusammenfassung = '') then
    Zusammenfassung := 'Die Rechnung wurde nicht eingelesen.';
end;

function OriginalPfad(BelegId: Int64): string;
var
  Parameter, Zeile: TStringList;
begin
  Result := '';
  if (BelegId <= 0) or (PlanlosDB = nil) then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(BelegId);
    PlanlosDB.ErsteZeile(
      'SELECT original_datei FROM beleg WHERE id = :id', Parameter, Zeile);
    if Zeile.Values['original_datei'] = '' then
      Exit;
    Result := IncludeTrailingPathDelimiter(ExtractFilePath(PlanlosDB.Pfad)) +
      Zeile.Values['original_datei'];
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

end.
