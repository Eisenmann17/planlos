unit uerechnung;

{ XRechnung 3.0 als UN/CEFACT-CII und ZUGFeRD 2.3 / Factur-X EN 16931.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, ubeleg;

type
  TRechnungsArt = (raXRechnung, raZugferd);

function ERechnungPruefen(const Kopf: TBelegKopf;
  const Positionen: array of TBelegPosition; out Fehler: string): Boolean;
function ERechnungSchreiben(const Kopf: TBelegKopf;
  const Positionen: array of TBelegPosition; Art: TRechnungsArt;
  const Datei: string; out Fehler: string): Boolean;
function ERechnungXml(const Kopf: TBelegKopf;
  const Positionen: array of TBelegPosition; Art: TRechnungsArt): string;

implementation

uses
  ueigenefirma, umaske, udruck, updfa;

type
  TKaeufer = record
    Name: string;
    Strasse: string;
    Plz: string;
    Ort: string;
    Land: string;
    Email: string;
    Nummer: string;
    Leitweg: string;
  end;

  TZeile = record
    Name: string;
    MengeMilli: Int64;
    Einheit: string;
    PreisCent: Int64;
    NettoCent: Int64;
    Satz: Integer;
  end;

procedure Fehlt(var Liste: string; const Text: string);
begin
  if Liste <> '' then
    Liste := Liste + LineEnding;
  Liste := Liste + Text;
end;

function Leer(const Text: string): Boolean;
begin
  Result := Trim(Text) = '';
end;

function LandCode(const Text: string): string;
var
  Wert: string;
begin
  Wert := UpperCase(Trim(Text));
  if (Wert = '') or (Wert = 'DEUTSCHLAND') or (Wert = 'GERMANY') or (Wert = 'BRD') then
    Result := 'DE'
  else if Length(Wert) = 2 then
    Result := Wert
  else
    Result := '';
end;

function EinheitCode(const Text: string): string;
var
  Wert: string;
begin
  Wert := LowerCase(Trim(Text));
  if (Wert = '') or (Wert = 'stück') or (Wert = 'stueck') or (Wert = 'stk') or
     (Wert = 'stk.') or (Wert = 'st') or (Wert = 'piece') or (Wert = 'pcs') or
     (Wert = 'pauschale') or (Wert = 'psch') then
    Result := 'C62'
  else if (Wert = 'stunde') or (Wert = 'std') or (Wert = 'std.') or (Wert = 'h') then
    Result := 'HUR'
  else if (Wert = 'tag') or (Wert = 'tage') then
    Result := 'DAY'
  else if (Wert = 'monat') or (Wert = 'monate') then
    Result := 'MON'
  else if (Wert = 'm') or (Wert = 'meter') then
    Result := 'MTR'
  else if (Wert = 'km') then
    Result := 'KMT'
  else if (Wert = 'm2') or (Wert = 'm²') or (Wert = 'qm') then
    Result := 'MTK'
  else if (Wert = 'm3') or (Wert = 'm³') or (Wert = 'cbm') then
    Result := 'MTQ'
  else if (Wert = 'kg') then
    Result := 'KGM'
  else if (Wert = 'g') or (Wert = 'gramm') then
    Result := 'GRM'
  else if (Wert = 't') or (Wert = 'tonne') then
    Result := 'TNE'
  else if (Wert = 'l') or (Wert = 'liter') then
    Result := 'LTR'
  else if (Wert = 'paar') then
    Result := 'PR'
  else if (Wert = 'set') then
    Result := 'SET'
  else if (Wert = '%') or (Wert = 'prozent') then
    Result := 'P1'
  else
    Result := 'C62';
end;

function Xml(const Text: string): string;
begin
  Result := StringReplace(Text, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

function Geld(Cent: Int64): string;
var
  Ganz, Rest: Int64;
  RestText: string;
begin
  if Cent < 0 then
    Exit('-' + Geld(-Cent));
  Ganz := Cent div 100;
  Rest := Cent mod 100;
  RestText := IntToStr(Rest);
  if Length(RestText) < 2 then
    RestText := '0' + RestText;
  Result := IntToStr(Ganz) + '.' + RestText;
end;

function MengeText(Milli: Int64): string;
var
  Ganz, Rest: Int64;
  Bruch: string;
begin
  Ganz := Milli div 1000;
  Rest := Abs(Milli mod 1000);
  Bruch := IntToStr(Rest);
  while Length(Bruch) < 3 do
    Bruch := '0' + Bruch;
  Result := IntToStr(Ganz) + '.' + Bruch;
end;

function Datum102(const Iso: string): string;
var
  Wert: string;
begin
  Wert := Trim(Iso);
  if Length(Wert) >= 10 then
    Result := Copy(Wert, 1, 4) + Copy(Wert, 6, 2) + Copy(Wert, 9, 2)
  else
    Result := '';
end;

function IbanRein(const Text: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(Text) do
    if Text[i] <> ' ' then
      Result := Result + UpCase(Text[i]);
end;

function KaeuferLaden(Id: Int64; out Kaeufer: TKaeufer): Boolean;
var
  Werte: TStringList;
begin
  Kaeufer := Default(TKaeufer);
  Result := False;
  if Id <= 0 then
    Exit;
  Werte := TStringList.Create;
  try
    AdresseLesen(Id, Werte);
    if Werte.Count = 0 then
      Exit;
    if Trim(Werte.Values['firma']) <> '' then
      Kaeufer.Name := Trim(Werte.Values['firma'])
    else
      Kaeufer.Name := Trim(Trim(Werte.Values['vorname']) + ' ' +
        Trim(Werte.Values['nachname']));
    Kaeufer.Strasse := Trim(Werte.Values['strasse']);
    Kaeufer.Plz := Trim(Werte.Values['plz']);
    Kaeufer.Ort := Trim(Werte.Values['ort']);
    Kaeufer.Land := LandCode(Werte.Values['land']);
    if Trim(Werte.Values['rechnung_email']) <> '' then
      Kaeufer.Email := Trim(Werte.Values['rechnung_email'])
    else
      Kaeufer.Email := Trim(Werte.Values['email']);
    Kaeufer.Nummer := IntToStr(Id);
    Kaeufer.Leitweg := Trim(Werte.Values['leitweg_id']);
    Result := True;
  finally
    Werte.Free;
  end;
end;

function ZeilenSammeln(const Positionen: array of TBelegPosition;
  out Zeilen: array of TZeile; out Anzahl: Integer): Boolean;
var
  i: Integer;
begin
  Anzahl := 0;
  for i := 0 to High(Positionen) do
  begin
    if Positionen[i].Optional or PositionLeer(Positionen[i]) then
      Continue;
    if Anzahl > High(Zeilen) then
      Break;
    if Positionen[i].ArtikelName <> '' then
      Zeilen[Anzahl].Name := Positionen[i].ArtikelName
    else
      Zeilen[Anzahl].Name := Positionen[i].Text;
    Zeilen[Anzahl].MengeMilli := Positionen[i].MengeMilli;
    Zeilen[Anzahl].Einheit := Positionen[i].Einheit;
    Zeilen[Anzahl].PreisCent := Positionen[i].EinzelpreisCent;
    Zeilen[Anzahl].NettoCent := PositionNetto(Positionen[i]);
    Zeilen[Anzahl].Satz := Positionen[i].MwstSatz;
    Inc(Anzahl);
  end;
  Result := Anzahl > 0;
end;

function ERechnungPruefen(const Kopf: TBelegKopf;
  const Positionen: array of TBelegPosition; out Fehler: string): Boolean;
var
  Firma: TEigeneFirma;
  Kaeufer: TKaeufer;
  Zeilen: array[0..199] of TZeile;
  Anzahl, i: Integer;
begin
  Fehler := '';
  if not EigeneFirmaLaden(Firma) then
    Fehlt(Fehler, 'Die eigene Firma konnte nicht gelesen werden.');
  if Leer(Firma.Firmenname) then
    Fehlt(Fehler, 'Firmenname der eigenen Firma fehlt');
  if Leer(Firma.Inhaber) then
    Fehlt(Fehler, 'Inhaber der eigenen Firma fehlt');
  if Leer(Firma.Strasse) or Leer(Firma.Plz) or Leer(Firma.Ort) or
     (LandCode(Firma.Land) = '') then
    Fehlt(Fehler, 'Anschrift der eigenen Firma unvollständig');
  if Leer(Firma.UstId) then
    Fehlt(Fehler, 'USt-IdNr. der eigenen Firma fehlt');
  if Leer(Firma.Telefon) then
    Fehlt(Fehler, 'Telefon der eigenen Firma fehlt');
  if (Pos('@', Firma.Email) = 0) then
    Fehlt(Fehler, 'E-Mail der eigenen Firma fehlt');
  if Length(IbanRein(Firma.Iban)) < 15 then
    Fehlt(Fehler, 'IBAN der eigenen Firma fehlt');
  if Leer(Kopf.Nummer) then
    Fehlt(Fehler, 'Die Rechnungsnummer fehlt');
  if Datum102(Kopf.Erfasst) = '' then
    Fehlt(Fehler, 'Das Rechnungsdatum fehlt');
  if not KaeuferLaden(Kopf.AdresseId, Kaeufer) then
    Fehlt(Fehler, 'Der Kunde fehlt')
  else
  begin
    if Leer(Kaeufer.Name) then
      Fehlt(Fehler, 'Der Name des Kunden fehlt');
    if Leer(Kaeufer.Strasse) or Leer(Kaeufer.Plz) or Leer(Kaeufer.Ort) or
       (Kaeufer.Land = '') then
      Fehlt(Fehler, 'Anschrift des Kunden unvollständig');
    if Pos('@', Kaeufer.Email) = 0 then
      Fehlt(Fehler, 'E-Mail für Rechnungen fehlt');
  end;
  if not ZeilenSammeln(Positionen, Zeilen, Anzahl) then
    Fehlt(Fehler, 'Es gibt keine berechenbare Position.')
  else
    for i := 0 to Anzahl - 1 do
    begin
      if Leer(Zeilen[i].Name) then
        Fehlt(Fehler, 'Position ' + IntToStr(i + 1) + ' braucht eine Bezeichnung.');
      if Zeilen[i].MengeMilli <= 0 then
        Fehlt(Fehler, 'Position ' + IntToStr(i + 1) + ' braucht eine Menge.');
    end;
  Result := Fehler = '';
end;

function SteuerKategorie(Satz: Integer): string;
begin
  if Satz = 0 then
    Result := 'Z'
  else
    Result := 'S';
end;

function ERechnungXml(const Kopf: TBelegKopf;
  const Positionen: array of TBelegPosition; Art: TRechnungsArt): string;
var
  Firma: TEigeneFirma;
  Kaeufer: TKaeufer;
  Zeilen: array[0..199] of TZeile;
  Anzahl, i, g, Satz: Integer;
  Bezug, Leitfaden, Datum, Text: string;
  Netto, Steuer, SatzNetto, SatzSteuer: Int64;
  GruppenSatz: array[0..7] of Integer;
  GruppenNetto: array[0..7] of Int64;
  GruppenZahl: Integer;
  Gefunden: Boolean;
begin
  EigeneFirmaLaden(Firma);
  KaeuferLaden(Kopf.AdresseId, Kaeufer);
  ZeilenSammeln(Positionen, Zeilen, Anzahl);
  if Art = raXRechnung then
  begin
    Leitfaden := 'urn:cen.eu:en16931:2017#compliant#urn:xeinkauf.de:kosit:xrechnung_3.0';
    if Kaeufer.Leitweg <> '' then
      Bezug := Kaeufer.Leitweg
    else if Kaeufer.Nummer <> '' then
      Bezug := Kaeufer.Nummer
    else
      Bezug := 'n/a';
  end
  else
  begin
    Leitfaden := 'urn:cen.eu:en16931:2017';
    if Kaeufer.Leitweg <> '' then
      Bezug := Kaeufer.Leitweg
    else
      Bezug := Kaeufer.Nummer;
  end;
  Datum := Datum102(Kopf.Erfasst);
  GruppenZahl := 0;
  Netto := 0;
  for i := 0 to Anzahl - 1 do
  begin
    Netto := Netto + Zeilen[i].NettoCent;
    Satz := Zeilen[i].Satz;
    Gefunden := False;
    for g := 0 to GruppenZahl - 1 do
      if GruppenSatz[g] = Satz then
      begin
        GruppenNetto[g] := GruppenNetto[g] + Zeilen[i].NettoCent;
        Gefunden := True;
      end;
    if not Gefunden and (GruppenZahl <= High(GruppenSatz)) then
    begin
      GruppenSatz[GruppenZahl] := Satz;
      GruppenNetto[GruppenZahl] := Zeilen[i].NettoCent;
      Inc(GruppenZahl);
    end;
  end;
  Steuer := 0;
  for g := 0 to GruppenZahl - 1 do
    Steuer := Steuer + Kaufmaennisch(GruppenNetto[g] * GruppenSatz[g], 100);

  Text :=
    '<?xml version="1.0" encoding="UTF-8"?>' + LineEnding +
    '<rsm:CrossIndustryInvoice xmlns:rsm="urn:un:unece:uncefact:data:standard:CrossIndustryInvoice:100" ' +
    'xmlns:ram="urn:un:unece:uncefact:data:standard:ReusableAggregateBusinessInformationEntity:100" ' +
    'xmlns:udt="urn:un:unece:uncefact:data:standard:UnqualifiedDataType:100">' + LineEnding +
    '<rsm:ExchangedDocumentContext>' + LineEnding;
  if Art = raXRechnung then
    Text := Text +
      '<ram:BusinessProcessSpecifiedDocumentContextParameter><ram:ID>' +
      'urn:fdc:peppol.eu:2017:poacc:billing:01:1.0</ram:ID>' +
      '</ram:BusinessProcessSpecifiedDocumentContextParameter>' + LineEnding;
  Text := Text +
    '<ram:GuidelineSpecifiedDocumentContextParameter><ram:ID>' + Xml(Leitfaden) +
    '</ram:ID></ram:GuidelineSpecifiedDocumentContextParameter>' + LineEnding +
    '</rsm:ExchangedDocumentContext>' + LineEnding +
    '<rsm:ExchangedDocument><ram:ID>' + Xml(Kopf.Nummer) + '</ram:ID>' +
    '<ram:TypeCode>380</ram:TypeCode><ram:IssueDateTime>' +
    '<udt:DateTimeString format="102">' + Datum + '</udt:DateTimeString>' +
    '</ram:IssueDateTime></rsm:ExchangedDocument>' + LineEnding +
    '<rsm:SupplyChainTradeTransaction>' + LineEnding;
  for i := 0 to Anzahl - 1 do
  begin
    Text := Text +
      '<ram:IncludedSupplyChainTradeLineItem>' +
      '<ram:AssociatedDocumentLineDocument><ram:LineID>' + IntToStr(i + 1) +
      '</ram:LineID></ram:AssociatedDocumentLineDocument>' +
      '<ram:SpecifiedTradeProduct><ram:Name>' + Xml(Zeilen[i].Name) +
      '</ram:Name></ram:SpecifiedTradeProduct>' +
      '<ram:SpecifiedLineTradeAgreement><ram:NetPriceProductTradePrice>' +
      '<ram:ChargeAmount>' + Geld(Zeilen[i].PreisCent) + '</ram:ChargeAmount>' +
      '</ram:NetPriceProductTradePrice></ram:SpecifiedLineTradeAgreement>' +
      '<ram:SpecifiedLineTradeDelivery><ram:BilledQuantity unitCode="' +
      EinheitCode(Zeilen[i].Einheit) + '">' + MengeText(Zeilen[i].MengeMilli) +
      '</ram:BilledQuantity></ram:SpecifiedLineTradeDelivery>' +
      '<ram:SpecifiedLineTradeSettlement><ram:ApplicableTradeTax>' +
      '<ram:TypeCode>VAT</ram:TypeCode><ram:CategoryCode>' +
      SteuerKategorie(Zeilen[i].Satz) + '</ram:CategoryCode>' +
      '<ram:RateApplicablePercent>' + IntToStr(Zeilen[i].Satz) + '.00' +
      '</ram:RateApplicablePercent></ram:ApplicableTradeTax>' +
      '<ram:SpecifiedTradeSettlementLineMonetarySummation><ram:LineTotalAmount>' +
      Geld(Zeilen[i].NettoCent) + '</ram:LineTotalAmount>' +
      '</ram:SpecifiedTradeSettlementLineMonetarySummation>' +
      '</ram:SpecifiedLineTradeSettlement></ram:IncludedSupplyChainTradeLineItem>' +
      LineEnding;
  end;
  Text := Text + '<ram:ApplicableHeaderTradeAgreement>';
  if Bezug <> '' then
    Text := Text + '<ram:BuyerReference>' + Xml(Bezug) + '</ram:BuyerReference>';
  Text := Text +
    '<ram:SellerTradeParty><ram:Name>' + Xml(Firma.Firmenname) + '</ram:Name>' +
    '<ram:DefinedTradeContact><ram:PersonName>' + Xml(Firma.Inhaber) +
    '</ram:PersonName><ram:TelephoneUniversalCommunication><ram:CompleteNumber>' +
    Xml(Firma.Telefon) + '</ram:CompleteNumber></ram:TelephoneUniversalCommunication>' +
    '<ram:EmailURIUniversalCommunication><ram:URIID>' + Xml(Firma.Email) +
    '</ram:URIID></ram:EmailURIUniversalCommunication></ram:DefinedTradeContact>' +
    '<ram:PostalTradeAddress><ram:PostcodeCode>' + Xml(Firma.Plz) +
    '</ram:PostcodeCode><ram:LineOne>' + Xml(Firma.Strasse) +
    '</ram:LineOne><ram:CityName>' + Xml(Firma.Ort) +
    '</ram:CityName><ram:CountryID>' + LandCode(Firma.Land) +
    '</ram:CountryID></ram:PostalTradeAddress>' +
    '<ram:URIUniversalCommunication><ram:URIID schemeID="EM">' + Xml(Firma.Email) +
    '</ram:URIID></ram:URIUniversalCommunication>' +
    '<ram:SpecifiedTaxRegistration><ram:ID schemeID="VA">' + Xml(Trim(Firma.UstId)) +
    '</ram:ID></ram:SpecifiedTaxRegistration></ram:SellerTradeParty>' +
    '<ram:BuyerTradeParty><ram:ID>' + Xml(Kaeufer.Nummer) + '</ram:ID><ram:Name>' +
    Xml(Kaeufer.Name) + '</ram:Name><ram:PostalTradeAddress><ram:PostcodeCode>' +
    Xml(Kaeufer.Plz) + '</ram:PostcodeCode><ram:LineOne>' + Xml(Kaeufer.Strasse) +
    '</ram:LineOne><ram:CityName>' + Xml(Kaeufer.Ort) +
    '</ram:CityName><ram:CountryID>' + Kaeufer.Land +
    '</ram:CountryID></ram:PostalTradeAddress>' +
    '<ram:URIUniversalCommunication><ram:URIID schemeID="EM">' + Xml(Kaeufer.Email) +
    '</ram:URIID></ram:URIUniversalCommunication></ram:BuyerTradeParty>' +
    '</ram:ApplicableHeaderTradeAgreement>' + LineEnding +
    '<ram:ApplicableHeaderTradeDelivery><ram:ActualDeliverySupplyChainEvent>' +
    '<ram:OccurrenceDateTime><udt:DateTimeString format="102">' + Datum +
    '</udt:DateTimeString></ram:OccurrenceDateTime>' +
    '</ram:ActualDeliverySupplyChainEvent></ram:ApplicableHeaderTradeDelivery>' +
    LineEnding +
    '<ram:ApplicableHeaderTradeSettlement><ram:InvoiceCurrencyCode>EUR</ram:InvoiceCurrencyCode>' +
    '<ram:SpecifiedTradeSettlementPaymentMeans><ram:TypeCode>58</ram:TypeCode>' +
    '<ram:Information>SEPA-Überweisung</ram:Information>' +
    '<ram:PayeePartyCreditorFinancialAccount><ram:IBANID>' +
    Xml(IbanRein(Firma.Iban)) + '</ram:IBANID>';
  if not Leer(Firma.Bank) then
    Text := Text + '<ram:AccountName>' + Xml(Firma.Bank) + '</ram:AccountName>';
  Text := Text + '</ram:PayeePartyCreditorFinancialAccount>';
  if not Leer(Firma.Bic) then
    Text := Text + '<ram:PayeeSpecifiedCreditorFinancialInstitution><ram:BICID>' +
      Xml(UpperCase(Trim(Firma.Bic))) + '</ram:BICID>' +
      '</ram:PayeeSpecifiedCreditorFinancialInstitution>';
  Text := Text + '</ram:SpecifiedTradeSettlementPaymentMeans>';
  for g := 0 to GruppenZahl - 1 do
  begin
    SatzSteuer := Kaufmaennisch(GruppenNetto[g] * GruppenSatz[g], 100);
    SatzNetto := GruppenNetto[g];
    Text := Text + '<ram:ApplicableTradeTax><ram:CalculatedAmount>' +
      Geld(SatzSteuer) + '</ram:CalculatedAmount><ram:TypeCode>VAT</ram:TypeCode>' +
      '<ram:BasisAmount>' + Geld(SatzNetto) + '</ram:BasisAmount><ram:CategoryCode>' +
      SteuerKategorie(GruppenSatz[g]) + '</ram:CategoryCode><ram:RateApplicablePercent>' +
      IntToStr(GruppenSatz[g]) + '.00</ram:RateApplicablePercent></ram:ApplicableTradeTax>';
  end;
  Text := Text +
    '<ram:SpecifiedTradePaymentTerms><ram:Description>Zahlbar ohne Abzug auf das angegebene Konto.</ram:Description>' +
    '</ram:SpecifiedTradePaymentTerms>' +
    '<ram:SpecifiedTradeSettlementHeaderMonetarySummation>' +
    '<ram:LineTotalAmount>' + Geld(Netto) + '</ram:LineTotalAmount>' +
    '<ram:TaxBasisTotalAmount>' + Geld(Netto) + '</ram:TaxBasisTotalAmount>' +
    '<ram:TaxTotalAmount currencyID="EUR">' + Geld(Steuer) + '</ram:TaxTotalAmount>' +
    '<ram:GrandTotalAmount>' + Geld(Netto + Steuer) + '</ram:GrandTotalAmount>' +
    '<ram:DuePayableAmount>' + Geld(Netto + Steuer) + '</ram:DuePayableAmount>' +
    '</ram:SpecifiedTradeSettlementHeaderMonetarySummation>' +
    '</ram:ApplicableHeaderTradeSettlement></rsm:SupplyChainTradeTransaction>' +
    '</rsm:CrossIndustryInvoice>' + LineEnding;
  Result := Text;
end;

function ERechnungSchreiben(const Kopf: TBelegKopf;
  const Positionen: array of TBelegPosition; Art: TRechnungsArt;
  const Datei: string; out Fehler: string): Boolean;
var
  Xml, PdfFehler: string;
  Seiten: Integer;
  Vorlage: TDruckvorlage;
  ArtName: string;
  Belegart: TBelegart;
begin
  Result := False;
  if not ERechnungPruefen(Kopf, Positionen, Fehler) then
    Exit;
  Xml := ERechnungXml(Kopf, Positionen, Art);
  if Art = raXRechnung then
  begin
    try
      with TStringList.Create do
      try
        Text := Xml;
        SaveToFile(Datei);
      finally
        Free;
      end;
      Result := True;
    except
      on E: Exception do
        Fehler := E.Message;
    end;
    Exit;
  end;
  if not BelegartLaden(Kopf.Modulart, Belegart) then
    ArtName := 'Rechnung'
  else
    ArtName := Belegart.Bezeichnung;
  if not DruckvorlageFuer(Kopf.Modulart, Vorlage) then
  begin
    Fehler := 'Für diese Belegart gibt es keine Druckvorlage.';
    Exit;
  end;
  if not BelegPdfSchreiben(Kopf, Positionen, Vorlage, ArtName, '', Datei, Seiten,
    PdfFehler, True) then
  begin
    Fehler := PdfFehler;
    Exit;
  end;
  if not PdfA3MitRechnung(Datei, Xml, PdfFehler) then
    Fehler := PdfFehler
  else
    Result := True;
end;

end.
