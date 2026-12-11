unit updfa;

{ Hängt factur-x.xml an ein von fpPDF erzeugtes PDF und macht daraus
  PDF/A-3b mit den Factur-X-Angaben. Die Schrift muss schon eingebettet sein.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

function PdfA3MitRechnung(const PdfDatei, Xml: string; out Fehler: string): Boolean;
function FacturXmlAusPdf(const PdfDatei: string; out Xml: RawByteString): Boolean;

implementation

function DateiLesen(const Name: string; out Daten: RawByteString): Boolean;
var
  Datei: TFileStream;
begin
  Result := False;
  Daten := '';
  if not FileExists(Name) then
    Exit;
  Datei := TFileStream.Create(Name, fmOpenRead or fmShareDenyNone);
  try
    if Datei.Size > 0 then
    begin
      SetLength(Daten, Datei.Size);
      Datei.ReadBuffer(Daten[1], Datei.Size);
    end;
    Result := True;
  finally
    Datei.Free;
  end;
end;

function FacturXmlAusPdf(const PdfDatei: string; out Xml: RawByteString): Boolean;
var
  Daten: RawByteString;
  Start, Ende: Integer;
  Anfang, Schluss: RawByteString;
begin
  Xml := '';
  Result := False;
  if not DateiLesen(PdfDatei, Daten) then
    Exit;
  Anfang := '<rsm:CrossIndustryInvoice';
  Schluss := '</rsm:CrossIndustryInvoice>';
  Start := Pos(Anfang, Daten);
  Ende := Pos(Schluss, Daten);
  if (Start < 1) or (Ende < Start) then
    Exit;
  Xml := Copy(Daten, Start, Ende - Start + Length(Schluss));
  Result := Xml <> '';
end;

function Letztes(const Text, Muster: RawByteString): Integer;
var
  Ab, Gefunden: Integer;
begin
  Result := 0;
  Ab := 1;
  repeat
    Gefunden := Pos(Muster, Copy(Text, Ab, MaxInt));
    if Gefunden = 0 then
      Break;
    Result := Ab + Gefunden - 1;
    Ab := Result + 1;
  until False;
end;

function DictText(const Objekt, Schluessel: RawByteString): string;
var
  p, i: Integer;
  Rest: RawByteString;
begin
  Result := '';
  p := Pos('/' + Schluessel, Objekt);
  if p = 0 then
    Exit;
  Rest := Copy(Objekt, p + Length(Schluessel) + 1, MaxInt);
  while (Rest <> '') and (Rest[1] in [' ', #10, #13]) do
    Delete(Rest, 1, 1);
  if (Rest = '') or (Rest[1] <> '(') then
    Exit;
  Delete(Rest, 1, 1);
  i := 1;
  while i <= Length(Rest) do
  begin
    if Rest[i] = '\' then
      Inc(i)
    else if Rest[i] = ')' then
      Break;
    Inc(i);
  end;
  Result := string(Copy(Rest, 1, i - 1));
end;

function PdfDatumNachIso(const PdfDatum: string): string;
var
  Kern, Zone: string;
begin
  Kern := PdfDatum;
  if Copy(Kern, 1, 2) = 'D:' then
    Delete(Kern, 1, 2);
  if Length(Kern) < 14 then
    Exit('');
  Zone := '';
  if (Length(Kern) >= 17) and (Kern[15] in ['+', '-', 'Z']) then
  begin
    if Kern[15] = 'Z' then
      Zone := 'Z'
    else
      Zone := Kern[15] + Copy(Kern, 16, 2) + ':' +
        Copy(StringReplace(Copy(Kern, 18, 2), '''', '', [rfReplaceAll]), 1, 2);
  end;
  Result := Copy(Kern, 1, 4) + '-' + Copy(Kern, 5, 2) + '-' + Copy(Kern, 7, 2) +
    'T' + Copy(Kern, 9, 2) + ':' + Copy(Kern, 11, 2) + ':' + Copy(Kern, 13, 2) + Zone;
end;

function XmlText(const Text: string): string;
begin
  Result := StringReplace(Text, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
end;

function XmpBauen(const Titel, Erzeuger, Erstellt: string): RawByteString;
var
  Datum: string;
begin
  Datum := PdfDatumNachIso(Erstellt);
  if Datum = '' then
    Datum := '2026-01-01T00:00:00Z';
  Result :=
    '<?xpacket begin="' + #$EF#$BB#$BF + '" id="W5M0MpCehiHzreSzNTczkc9d"?>' + LineEnding +
    '<x:xmpmeta xmlns:x="adobe:ns:meta/">' + LineEnding +
    '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">' + LineEnding +
    '<rdf:Description rdf:about="" xmlns:pdfaid="http://www.aiim.org/pdfa/ns/id/" ' +
    'xmlns:pdfaExtension="http://www.aiim.org/pdfa/ns/extension/" ' +
    'xmlns:pdfaSchema="http://www.aiim.org/pdfa/ns/schema#" ' +
    'xmlns:pdfaProperty="http://www.aiim.org/pdfa/ns/property#">' + LineEnding +
    '<pdfaid:part>3</pdfaid:part>' + LineEnding +
    '<pdfaid:conformance>B</pdfaid:conformance>' + LineEnding +
    '<pdfaExtension:schemas><rdf:Bag><rdf:li rdf:parseType="Resource">' +
    '<pdfaSchema:schema>Factur-X PDFA Extension Schema</pdfaSchema:schema>' +
    '<pdfaSchema:namespaceURI>urn:factur-x:pdfa:CrossIndustryDocument:invoice:1p0#</pdfaSchema:namespaceURI>' +
    '<pdfaSchema:prefix>fx</pdfaSchema:prefix>' +
    '<pdfaSchema:property><rdf:Seq>' +
    '<rdf:li rdf:parseType="Resource"><pdfaProperty:name>DocumentFileName</pdfaProperty:name>' +
    '<pdfaProperty:valueType>Text</pdfaProperty:valueType><pdfaProperty:category>external</pdfaProperty:category>' +
    '<pdfaProperty:description>name of the embedded XML invoice file</pdfaProperty:description></rdf:li>' +
    '<rdf:li rdf:parseType="Resource"><pdfaProperty:name>DocumentType</pdfaProperty:name>' +
    '<pdfaProperty:valueType>Text</pdfaProperty:valueType><pdfaProperty:category>external</pdfaProperty:category>' +
    '<pdfaProperty:description>INVOICE</pdfaProperty:description></rdf:li>' +
    '<rdf:li rdf:parseType="Resource"><pdfaProperty:name>Version</pdfaProperty:name>' +
    '<pdfaProperty:valueType>Text</pdfaProperty:valueType><pdfaProperty:category>external</pdfaProperty:category>' +
    '<pdfaProperty:description>The version of the Factur-X XML schema</pdfaProperty:description></rdf:li>' +
    '<rdf:li rdf:parseType="Resource"><pdfaProperty:name>ConformanceLevel</pdfaProperty:name>' +
    '<pdfaProperty:valueType>Text</pdfaProperty:valueType><pdfaProperty:category>external</pdfaProperty:category>' +
    '<pdfaProperty:description>The conformance level of the embedded Factur-X data</pdfaProperty:description></rdf:li>' +
    '</rdf:Seq></pdfaSchema:property></rdf:li></rdf:Bag></pdfaExtension:schemas>' +
    '</rdf:Description>' + LineEnding +
    '<rdf:Description rdf:about="" xmlns:dc="http://purl.org/dc/elements/1.1/">' +
    '<dc:title><rdf:Alt><rdf:li xml:lang="x-default">' + XmlText(Titel) +
    '</rdf:li></rdf:Alt></dc:title>' +
    '<dc:creator><rdf:Seq><rdf:li>Planlos</rdf:li></rdf:Seq></dc:creator>' +
    '</rdf:Description>' + LineEnding +
    '<rdf:Description rdf:about="" xmlns:pdf="http://ns.adobe.com/pdf/1.3/">' +
    '<pdf:Producer>' + XmlText(Erzeuger) + '</pdf:Producer></rdf:Description>' + LineEnding +
    '<rdf:Description rdf:about="" xmlns:xmp="http://ns.adobe.com/xap/1.0/">' +
    '<xmp:CreatorTool>Planlos</xmp:CreatorTool>' +
    '<xmp:CreateDate>' + Datum + '</xmp:CreateDate>' +
    '<xmp:ModifyDate>' + Datum + '</xmp:ModifyDate></rdf:Description>' + LineEnding +
    '<rdf:Description rdf:about="" xmlns:fx="urn:factur-x:pdfa:CrossIndustryDocument:invoice:1p0#">' +
    '<fx:DocumentType>INVOICE</fx:DocumentType>' +
    '<fx:DocumentFileName>factur-x.xml</fx:DocumentFileName>' +
    '<fx:Version>1.0</fx:Version>' +
    '<fx:ConformanceLevel>EN 16931</fx:ConformanceLevel></rdf:Description>' + LineEnding +
    '</rdf:RDF></x:xmpmeta>' + LineEnding +
    '<?xpacket end="w"?>' + LineEnding;
end;

function ZahlNach(const Text, Schluessel: string): Integer;
var
  p: Integer;
  Ziffern: string;
begin
  p := Pos(Schluessel, Text);
  if p = 0 then
    Exit(0);
  Inc(p, Length(Schluessel));
  while (p <= Length(Text)) and (Text[p] in [' ', #10, #13]) do
    Inc(p);
  Ziffern := '';
  while (p <= Length(Text)) and (Text[p] in ['0'..'9']) do
  begin
    Ziffern := Ziffern + Text[p];
    Inc(p);
  end;
  Result := StrToIntDef(Ziffern, 0);
end;

function Zehn(Zahl: Integer): string;
begin
  Result := IntToStr(Zahl);
  while Length(Result) < 10 do
    Result := '0' + Result;
end;

function ObjektRoh(const Daten: RawByteString; const Versatz: array of Integer;
  Nr, XrefBei: Integer): RawByteString;
var
  Start, Ende, i: Integer;
begin
  Start := Versatz[Nr] + 1;
  Ende := XrefBei + 1;
  for i := 0 to High(Versatz) do
    if (Versatz[i] > Versatz[Nr]) and (Versatz[i] + 1 < Ende) then
      Ende := Versatz[i] + 1;
  if Ende <= Start then
    Result := ''
  else
    Result := Copy(Daten, Start, Ende - Start);
end;

function PdfA3MitRechnung(const PdfDatei, Xml: string; out Fehler: string): Boolean;
var
  Daten, Neu, Trailer, Kopf, Info, Xmp, Stueck, Meta, DateiObjekt, SpecObjekt, Strom: RawByteString;
  AltVersatz, NeuVersatz: array of Integer;
  Start, XrefBei, Groesse, i, Wurzel, InfoNr, MetaNr, Einbettung, Spec, Naechste: Integer;
  Zeile: string;
  Ausgabe: TFileStream;
  p: Integer;
begin
  Result := False;
  Fehler := '';
  if not DateiLesen(PdfDatei, Daten) then
  begin
    Fehler := 'Die PDF-Datei wurde nicht gefunden.';
    Exit;
  end;
  Start := Letztes(Daten, 'startxref');
  if Start = 0 then
  begin
    Fehler := 'Das PDF hat kein Inhaltsverzeichnis.';
    Exit;
  end;
  Zeile := Trim(Copy(Daten, Start + 9, 30));
  p := 1;
  while (p <= Length(Zeile)) and (Zeile[p] in ['0'..'9']) do
    Inc(p);
  XrefBei := StrToIntDef(Copy(Zeile, 1, p - 1), -1);
  { PDF-Versätze zählen ab 0, Pascal-Zeichenketten ab 1. }
  if (XrefBei < 0) or (Copy(Daten, XrefBei + 1, 4) <> 'xref') then
  begin
    Fehler := 'Das PDF lässt sich nicht für die E-Rechnung erweitern.';
    Exit;
  end;
  i := XrefBei + 5;
  while (i <= Length(Daten)) and (Daten[i] in [#10, #13]) do
    Inc(i);
  Zeile := '';
  while (i <= Length(Daten)) and not (Daten[i] in [#10, #13]) do
  begin
    Zeile := Zeile + Chr(Ord(Daten[i]));
    Inc(i);
  end;
  Groesse := StrToIntDef(Copy(Zeile, Pos(' ', Zeile) + 1, 20), 0);
  if Groesse < 3 then
  begin
    Fehler := 'Das PDF-Inhaltsverzeichnis ist unvollständig.';
    Exit;
  end;
  SetLength(AltVersatz, Groesse);
  while (i <= Length(Daten)) and (Daten[i] in [#10, #13]) do
    Inc(i);
  for p := 0 to Groesse - 1 do
  begin
    Zeile := '';
    while (i <= Length(Daten)) and not (Daten[i] in [#10, #13]) do
    begin
      Zeile := Zeile + Chr(Ord(Daten[i]));
      Inc(i);
    end;
    while (i <= Length(Daten)) and (Daten[i] in [#10, #13]) do
      Inc(i);
    AltVersatz[p] := StrToIntDef(Copy(Zeile, 1, 10), 0);
    if Pos('f', Zeile) > 0 then
      AltVersatz[p] := 0;
  end;
  p := Pos('trailer', string(Copy(Daten, i, 8000)));
  if p = 0 then
  begin
    Fehler := 'Dem PDF fehlt der Abschluss.';
    Exit;
  end;
  Trailer := Copy(Daten, i + p + 6, Start - (i + p + 6));
  Wurzel := ZahlNach(string(Trailer), '/Root');
  InfoNr := ZahlNach(string(Trailer), '/Info');
  if (Wurzel < 1) or (Wurzel >= Groesse) or (AltVersatz[Wurzel] < 1) then
  begin
    Fehler := 'Dem PDF fehlt der Katalog.';
    Exit;
  end;
  Kopf := ObjektRoh(Daten, AltVersatz, Wurzel, XrefBei);
  if Kopf = '' then
  begin
    Fehler := 'Der PDF-Katalog ist unlesbar.';
    Exit;
  end;
  MetaNr := ZahlNach(string(Kopf), '/Metadata');
  if (InfoNr > 0) and (InfoNr < Groesse) and (AltVersatz[InfoNr] > 0) then
    Info := ObjektRoh(Daten, AltVersatz, InfoNr, XrefBei)
  else
    Info := '';
  if DictText(Info, 'Title') = '' then
    Xmp := XmpBauen('Rechnung', 'Planlos', DictText(Info, 'CreationDate'))
  else
    Xmp := XmpBauen(DictText(Info, 'Title'), DictText(Info, 'Producer'),
      DictText(Info, 'CreationDate'));
  Einbettung := Groesse;
  Spec := Groesse + 1;
  Strom := Xml;
  if (Strom = '') or (Strom[Length(Strom)] <> #10) then
    Strom := Strom + LineEnding;
  p := Letztes(Kopf, '>>');
  if p = 0 then
  begin
    Fehler := 'Der PDF-Katalog ist unlesbar.';
    Exit;
  end;
  Kopf := Copy(Kopf, 1, p - 1) + ' /AF [ ' + IntToStr(Spec) +
    ' 0 R ] /Names << /EmbeddedFiles << /Names [ (factur-x.xml) ' +
    IntToStr(Spec) + ' 0 R ] >> >> ' + Copy(Kopf, p, MaxInt) + LineEnding;
  Meta := IntToStr(MetaNr) + ' 0 obj' + LineEnding +
    '<< /Type /Metadata /Subtype /XML /Length ' + IntToStr(Length(Xmp)) + ' >>' +
    LineEnding + 'stream' + LineEnding + Xmp + 'endstream' + LineEnding + 'endobj' +
    LineEnding;
  if MetaNr <= 0 then
  begin
    Fehler := 'Dem PDF fehlen die Beschreibungsdaten.';
    Exit;
  end;
  DateiObjekt := IntToStr(Einbettung) + ' 0 obj' + LineEnding +
    '<< /Type /EmbeddedFile /Subtype /text#2Fxml /Params << /Size ' +
    IntToStr(Length(Strom)) + ' >> /Length ' + IntToStr(Length(Strom)) + ' >>' +
    LineEnding + 'stream' + LineEnding + Strom + 'endstream' + LineEnding +
    'endobj' + LineEnding;
  SpecObjekt := IntToStr(Spec) + ' 0 obj' + LineEnding +
    '<< /Type /Filespec /F (factur-x.xml) /UF (factur-x.xml) /AFRelationship /Alternative ' +
    '/Desc (Factur-X invoice) /EF << /F ' + IntToStr(Einbettung) + ' 0 R /UF ' +
    IntToStr(Einbettung) + ' 0 R >> >>' + LineEnding + 'endobj' + LineEnding;

  Neu := '%PDF-1.7' + LineEnding + '%'#$E2#$E3#$CF#$D3 + LineEnding;
  Naechste := Groesse + 2;
  SetLength(NeuVersatz, Naechste);
  for i := 1 to Groesse - 1 do
  begin
    if (AltVersatz[i] = 0) or (i = Wurzel) or (i = MetaNr) then
      Continue;
    NeuVersatz[i] := Length(Neu);
    Stueck := ObjektRoh(Daten, AltVersatz, i, XrefBei);
    if Stueck = '' then
    begin
      Fehler := 'Ein PDF-Objekt ließ sich nicht lesen.';
      Exit;
    end;
    Neu := Neu + Stueck + LineEnding;
  end;
  if MetaNr > 0 then
  begin
    NeuVersatz[MetaNr] := Length(Neu);
    Neu := Neu + Meta;
  end;
  NeuVersatz[Einbettung] := Length(Neu);
  Neu := Neu + DateiObjekt;
  NeuVersatz[Spec] := Length(Neu);
  Neu := Neu + SpecObjekt;
  NeuVersatz[Wurzel] := Length(Neu);
  Neu := Neu + Kopf;
  XrefBei := Length(Neu);
  Neu := Neu + 'xref' + LineEnding + '0 ' + IntToStr(Naechste) + LineEnding +
    '0000000000 65535 f ' + LineEnding;
  for i := 1 to Naechste - 1 do
    if NeuVersatz[i] = 0 then
      Neu := Neu + '0000000000 00000 f ' + LineEnding
    else
      Neu := Neu + Zehn(NeuVersatz[i]) + ' 00000 n ' + LineEnding;
  Zeile := string(Trailer);
  i := Pos('/Size', Zeile);
  if i > 0 then
  begin
    p := i + 5;
    while (p <= Length(Zeile)) and (Zeile[p] = ' ') do
      Inc(p);
    while (p <= Length(Zeile)) and (Zeile[p] in ['0'..'9']) do
      Delete(Zeile, p, 1);
    Insert(IntToStr(Naechste), Zeile, p);
  end;
  Neu := Neu + 'trailer' + LineEnding + RawByteString(Zeile);
  if (Neu <> '') and (Neu[Length(Neu)] <> #10) then
    Neu := Neu + LineEnding;
  Neu := Neu + 'startxref' + LineEnding + IntToStr(XrefBei) + LineEnding + '%%EOF' + LineEnding;
  if Neu = '' then
  begin
    Fehler := 'Die PDF-Erweiterung ist unvollständig.';
    Exit;
  end;
  Ausgabe := TFileStream.Create(PdfDatei, fmCreate);
  try
    Ausgabe.WriteBuffer(Neu[1], Length(Neu));
    Result := True;
    Fehler := '';
  finally
    Ausgabe.Free;
  end;
end;

end.
