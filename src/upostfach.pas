unit upostfach;

{ Postfach und E-Mail-Vorlagen.
  Zugangsdaten liegen nur in der lokalen Datenbank, nie im Belegart-Export
  und nie in einer Meldung.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, umail, ubeleg;

const
  BetreffRechnung = 'Ihre Rechnung {Nummer}';
  TextMailStandard = 'Guten Tag {Kunde},'#10#10 +
    'anbei erhalten Sie {Belegart} {Nummer} vom {Datum} über {Betrag}.'#10#10 +
    '{Firma}';
  VorschlagAdresse = 'planlos@stadtler.eu';

type
  TPostfach = record
    Adresse: string;
    Anzeigename: string;
    SmtpServer: string;
    SmtpPort: Integer;
    SmtpSicherheit: string;
    ImapServer: string;
    ImapPort: Integer;
    ImapSicherheit: string;
    Benutzer: string;
    Passwort: string;
  end;

function PostfachLaden(out Fach: TPostfach): Boolean;
function PostfachSpeichern(const Fach: TPostfach; out Fehler: string): Boolean;
function PostfachSmtpBereit(const Fach: TPostfach; out Fehler: string): Boolean;
function PostfachTesten(const Fach: TPostfach; out Bericht: string): Boolean;
function PostfachSenden(const Fach: TPostfach; const An, Betreff, Text, AnhangName: string;
  const Anhang: RawByteString; out Fehler: string): Boolean;
function PlatzhalterErsetzen(const Vorlage, Belegart, Nummer, Datum, Kunde, Betrag,
  Firma: string): string;
function BelegPlatzhalter(const Vorlage: string; const Kopf: TBelegKopf;
  const Positionen: array of TBelegPosition; const BelegartName: string): string;
procedure MailVorlage(const Kuerzel: string; out Betreff, Text: string);
function EmpfaengerMail(AdresseId: Int64): string;

implementation

uses
  udatenbank, umaske, ueigenefirma;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

function LeerFach: TPostfach;
begin
  Result := Default(TPostfach);
  Result.SmtpPort := 587;
  Result.SmtpSicherheit := 'starttls';
  Result.ImapPort := 993;
  Result.ImapSicherheit := 'ssl';
end;

function Sicherheit(const Wert: string): TMailSicherheit;
begin
  if LowerCase(Trim(Wert)) = 'ssl' then
    Result := msSsl
  else
    Result := msStartTls;
end;

function PostfachLaden(out Fach: TPostfach): Boolean;
var
  Zeile: TStringList;
begin
  Fach := LeerFach;
  Result := False;
  if not Bereit then
    Exit;
  Zeile := TStringList.Create;
  try
    PlanlosDB.ErsteZeile(
      'SELECT adresse, anzeigename, smtp_server, smtp_port, smtp_sicherheit, ' +
      'imap_server, imap_port, imap_sicherheit, benutzer, passwort ' +
      'FROM postfach WHERE id = 1', nil, Zeile);
    if Zeile.Count = 0 then
      Exit;
    Fach.Adresse := Zeile.Values['adresse'];
    Fach.Anzeigename := Zeile.Values['anzeigename'];
    Fach.SmtpServer := Zeile.Values['smtp_server'];
    Fach.SmtpPort := StrToIntDef(Zeile.Values['smtp_port'], 587);
    Fach.SmtpSicherheit := Zeile.Values['smtp_sicherheit'];
    if Fach.SmtpSicherheit = '' then
      Fach.SmtpSicherheit := 'starttls';
    Fach.ImapServer := Zeile.Values['imap_server'];
    Fach.ImapPort := StrToIntDef(Zeile.Values['imap_port'], 993);
    Fach.ImapSicherheit := Zeile.Values['imap_sicherheit'];
    if Fach.ImapSicherheit = '' then
      Fach.ImapSicherheit := 'ssl';
    Fach.Benutzer := Zeile.Values['benutzer'];
    Fach.Passwort := Zeile.Values['passwort'];
    Result := True;
  finally
    Zeile.Free;
  end;
end;

function PostfachSpeichern(const Fach: TPostfach; out Fehler: string): Boolean;
var
  Parameter: TStringList;
  PortS, PortI: Integer;
begin
  Result := False;
  Fehler := '';
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  PortS := Fach.SmtpPort;
  PortI := Fach.ImapPort;
  if (PortS < 1) or (PortS > 65535) or (PortI < 1) or (PortI > 65535) then
  begin
    Fehler := 'Der Port ist ungültig.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['adresse'] := Trim(Fach.Adresse);
    Parameter.Values['name'] := Trim(Fach.Anzeigename);
    Parameter.Values['smtp'] := Trim(Fach.SmtpServer);
    Parameter.Values['sport'] := IntToStr(PortS);
    if LowerCase(Fach.SmtpSicherheit) = 'ssl' then
      Parameter.Values['ssich'] := 'ssl'
    else
      Parameter.Values['ssich'] := 'starttls';
    Parameter.Values['imap'] := Trim(Fach.ImapServer);
    Parameter.Values['iport'] := IntToStr(PortI);
    if LowerCase(Fach.ImapSicherheit) = 'starttls' then
      Parameter.Values['isich'] := 'starttls'
    else
      Parameter.Values['isich'] := 'ssl';
    Parameter.Values['benutzer'] := Fach.Benutzer;
    Parameter.Values['passwort'] := Fach.Passwort;
    if PlanlosDB.Ausfuehren(
      'UPDATE postfach SET adresse = :adresse, anzeigename = :name, ' +
      'smtp_server = :smtp, smtp_port = :sport, smtp_sicherheit = :ssich, ' +
      'imap_server = :imap, imap_port = :iport, imap_sicherheit = :isich, ' +
      'benutzer = :benutzer, passwort = :passwort WHERE id = 1', Parameter) < 1 then
      Fehler := 'Das Postfach wurde nicht gespeichert.'
    else
      Result := True;
  finally
    Parameter.Free;
  end;
end;

function PostfachSmtpBereit(const Fach: TPostfach; out Fehler: string): Boolean;
begin
  Fehler := '';
  Result := False;
  if (Trim(Fach.Adresse) = '') or (Trim(Fach.SmtpServer) = '') or
    (Trim(Fach.Benutzer) = '') or (Fach.Passwort = '') or
    (Fach.SmtpPort < 1) then
  begin
    Fehler := 'Das Postfach ist nicht eingerichtet. Bitte unter Einstellungen das Postfach eintragen.';
    Exit;
  end;
  Result := True;
end;

function Zeile(const Name, Text: string; OK: Boolean): string;
begin
  if OK then
    Result := Name + ': Die Verbindung steht.'
  else if Text = '' then
    Result := Name + ': Die Verbindung ist fehlgeschlagen.'
  else
    Result := Name + ': ' + Text;
end;

function PostfachTesten(const Fach: TPostfach; out Bericht: string): Boolean;
var
  SmtpOk, ImapOk: Boolean;
  SmtpFehler, ImapFehler: string;
begin
  SmtpFehler := '';
  ImapFehler := '';
  SmtpOk := False;
  ImapOk := False;
  if (Trim(Fach.SmtpServer) = '') or (Fach.SmtpPort < 1) or
    (Trim(Fach.Benutzer) = '') or (Fach.Passwort = '') then
    SmtpFehler := 'Bitte Server, Port, Benutzer und Passwort eintragen.'
  else
    SmtpOk := SmtpPruefen(Trim(Fach.SmtpServer), Fach.SmtpPort,
      Sicherheit(Fach.SmtpSicherheit), Fach.Benutzer, Fach.Passwort, SmtpFehler);
  if (Trim(Fach.ImapServer) = '') or (Fach.ImapPort < 1) or
    (Trim(Fach.Benutzer) = '') or (Fach.Passwort = '') then
    ImapFehler := 'Bitte Server, Port, Benutzer und Passwort eintragen.'
  else
    ImapOk := ImapPruefen(Trim(Fach.ImapServer), Fach.ImapPort,
      Sicherheit(Fach.ImapSicherheit), Fach.Benutzer, Fach.Passwort, ImapFehler);
  Bericht := Zeile('SMTP', SmtpFehler, SmtpOk) + LineEnding +
    Zeile('IMAP', ImapFehler, ImapOk);
  Result := SmtpOk and ImapOk;
end;

function PostfachSenden(const Fach: TPostfach; const An, Betreff, Text, AnhangName: string;
  const Anhang: RawByteString; out Fehler: string): Boolean;
begin
  Result := False;
  if not PostfachSmtpBereit(Fach, Fehler) then
    Exit;
  Result := SmtpSenden(Trim(Fach.SmtpServer), Fach.SmtpPort,
    Sicherheit(Fach.SmtpSicherheit), Fach.Benutzer, Fach.Passwort,
    Trim(Fach.Adresse), Trim(Fach.Anzeigename), An, Betreff, Text, AnhangName,
    Anhang, Fehler);
end;

function PlatzhalterErsetzen(const Vorlage, Belegart, Nummer, Datum, Kunde, Betrag,
  Firma: string): string;
begin
  Result := Vorlage;
  Result := StringReplace(Result, '{Belegart}', Belegart, [rfReplaceAll]);
  Result := StringReplace(Result, '{Nummer}', Nummer, [rfReplaceAll]);
  Result := StringReplace(Result, '{Datum}', Datum, [rfReplaceAll]);
  Result := StringReplace(Result, '{Kunde}', Kunde, [rfReplaceAll]);
  Result := StringReplace(Result, '{Betrag}', Betrag, [rfReplaceAll]);
  Result := StringReplace(Result, '{Firma}', Firma, [rfReplaceAll]);
end;

function DatumDeutsch(const Iso: string): string;
begin
  if (Length(Iso) >= 10) and (Iso[5] = '-') and (Iso[8] = '-') then
    Result := Copy(Iso, 9, 2) + '.' + Copy(Iso, 6, 2) + '.' + Copy(Iso, 1, 4)
  else
    Result := Trim(Iso);
end;

function KundenName(AdresseId: Int64; const AdresseText: string): string;
var
  Werte: TStringList;
begin
  Result := '';
  if AdresseId > 0 then
  begin
    Werte := TStringList.Create;
    try
      AdresseLesen(AdresseId, Werte);
      if Trim(Werte.Values['firma']) <> '' then
        Result := Trim(Werte.Values['firma'])
      else
        Result := Trim(Trim(Werte.Values['vorname']) + ' ' + Trim(Werte.Values['nachname']));
    finally
      Werte.Free;
    end;
  end;
  if Result = '' then
  begin
    Werte := TStringList.Create;
    try
      Werte.Text := AdresseText;
      if Werte.Count > 0 then
        Result := Trim(Werte[0]);
    finally
      Werte.Free;
    end;
  end;
end;

function BelegPlatzhalter(const Vorlage: string; const Kopf: TBelegKopf;
  const Positionen: array of TBelegPosition; const BelegartName: string): string;
var
  Firma: TEigeneFirma;
  Summe: TBelegSumme;
  Firmenname: string;
begin
  Firmenname := '';
  if EigeneFirmaLaden(Firma) then
    Firmenname := Trim(Firma.Firmenname);
  Summe := SummeRechnen(Positionen, Kopf.MwstRechnen);
  Result := PlatzhalterErsetzen(Vorlage, BelegartName, Kopf.Nummer,
    DatumDeutsch(Kopf.Erfasst), KundenName(Kopf.AdresseId, Kopf.AdresseText),
    CentAlsText(Summe.BruttoCent) + ' €', Firmenname);
end;

procedure MailVorlage(const Kuerzel: string; out Betreff, Text: string);
var
  Parameter, Zeile: TStringList;
begin
  Betreff := '';
  Text := '';
  if not Bereit or (Trim(Kuerzel) = '') then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['kuerzel'] := Kuerzel;
    PlanlosDB.ErsteZeile(
      'SELECT mail_betreff, mail_text FROM modulart WHERE kuerzel = :kuerzel',
      Parameter, Zeile);
    Betreff := Zeile.Values['mail_betreff'];
    Text := Zeile.Values['mail_text'];
  finally
    Zeile.Free;
    Parameter.Free;
  end;
  if Trim(Betreff) = '' then
  begin
    if LowerCase(Kuerzel) = 'rechnung' then
      Betreff := BetreffRechnung
    else
      Betreff := '{Belegart} {Nummer}';
  end;
  if Trim(Text) = '' then
    Text := TextMailStandard;
end;

function EmpfaengerMail(AdresseId: Int64): string;
var
  Werte: TStringList;
begin
  Result := '';
  if AdresseId <= 0 then
    Exit;
  Werte := TStringList.Create;
  try
    AdresseLesen(AdresseId, Werte);
    if Trim(Werte.Values['rechnung_email']) <> '' then
      Result := Trim(Werte.Values['rechnung_email'])
    else
      Result := Trim(Werte.Values['email']);
  finally
    Werte.Free;
  end;
end;

end.
