program mail_pruefen;

{ Prüft SMTP und IMAP gegen den lokalen Testserver.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  SysUtils, Classes, umail;

const
  Benutzer = 'planlos-test';
  Passwort = 'PostfachGeheim99';
  AnhangText = 'Planlos-Anhang';

procedure Fehlschlag(const Text: string);
begin
  WriteLn(Text);
  Halt(1);
end;

function DateiText(const Pfad: string): RawByteString;
var
  Datei: TFileStream;
begin
  Result := '';
  Datei := TFileStream.Create(Pfad, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, Datei.Size);
    if Datei.Size > 0 then
      Datei.ReadBuffer(Result[1], Datei.Size);
  finally
    Datei.Free;
  end;
end;

var
  Fehler, Host, Empfangen: string;
  Roh: RawByteString;
  SmtpStart, SmtpSsl, ImapSsl, ImapStart: Integer;
  Briefe: TMailRohListe;
  Bekannt: TStringList;
begin
  if ParamCount < 6 then
    Fehlschlag('Aufruf: mail_pruefen Host SmtpStart SmtpSsl ImapSsl ImapStart Datei');
  Host := ParamStr(1);
  SmtpStart := StrToInt(ParamStr(2));
  SmtpSsl := StrToInt(ParamStr(3));
  ImapSsl := StrToInt(ParamStr(4));
  ImapStart := StrToInt(ParamStr(5));
  MailZertifikatPruefen(False);
  if not SmtpPruefen(Host, SmtpStart, msStartTls, Benutzer, Passwort, Fehler) then
    Fehlschlag('SMTP STARTTLS: ' + Fehler);
  if Pos(Passwort, Fehler) > 0 then
    Fehlschlag('Die Fehlermeldung enthält das Passwort.');
  if SmtpPruefen(Host, SmtpStart, msStartTls, Benutzer, 'falsch-und-lang', Fehler) then
    Fehlschlag('Ein falsches Passwort wurde angenommen.');
  if Pos('falsch-und-lang', Fehler) > 0 then
    Fehlschlag('Die Fehlermeldung enthält das Passwort.');
  if Fehler = '' then
    Fehlschlag('Ein falsches Passwort soll eine Meldung ergeben.');
  if not SmtpSenden(Host, SmtpStart, msStartTls, Benutzer, Passwort,
    'planlos@stadtler.eu', 'Planlos', 'kunde@example.test',
    'Ihre Rechnung RE-1', 'Guten Tag Meier', 'RE-1.pdf', AnhangText, Fehler) then
    Fehlschlag('Senden: ' + Fehler);
  if not SmtpPruefen(Host, SmtpSsl, msSsl, Benutzer, Passwort, Fehler) then
    Fehlschlag('SMTP SSL: ' + Fehler);
  if not ImapPruefen(Host, ImapSsl, msSsl, Benutzer, Passwort, Fehler) then
    Fehlschlag('IMAP SSL: ' + Fehler);
  if not ImapPruefen(Host, ImapStart, msStartTls, Benutzer, Passwort, Fehler) then
    Fehlschlag('IMAP STARTTLS: ' + Fehler);
  if ImapPruefen(Host, ImapSsl, msSsl, Benutzer, 'falsch-und-lang', Fehler) then
    Fehlschlag('IMAP hat ein falsches Passwort angenommen.');
  if Pos('falsch-und-lang', Fehler) > 0 then
    Fehlschlag('Die IMAP-Meldung enthält das Passwort.');
  if not ImapBriefe(Host, ImapSsl, msSsl, Benutzer, Passwort, nil, Briefe, Fehler) then
    Fehlschlag('IMAP-Abruf: ' + Fehler);
  if Length(Briefe) <> 1 then
    Fehlschlag('IMAP soll genau eine neue Nachricht liefern.');
  if Briefe[0].Id <> 'rechnung-test@planlos.test' then
    Fehlschlag('Die Message-ID wurde nicht gelesen.');
  if Pos('Muster GmbH', string(Briefe[0].Inhalt)) = 0 then
    Fehlschlag('Der IMAP-Abruf enthält die Rechnung nicht.');
  Bekannt := TStringList.Create;
  try
    Bekannt.Add(Briefe[0].Id);
    if not ImapBriefe(Host, ImapSsl, msSsl, Benutzer, Passwort, Bekannt, Briefe, Fehler) then
      Fehlschlag('IMAP-Abruf bekannt: ' + Fehler);
  finally
    Bekannt.Free;
  end;
  if Length(Briefe) <> 0 then
    Fehlschlag('Eine bekannte Nachricht wurde erneut geholt.');
  Roh := DateiText(ParamStr(6));
  Empfangen := string(Roh);
  if Pos('Ihre Rechnung RE-1', Empfangen) = 0 then
    Fehlschlag('Der Betreff fehlt in der Nachricht.');
  if Pos('kunde@example.test', Empfangen) = 0 then
    Fehlschlag('Der Empfänger fehlt in der Nachricht.');
  if Pos('RE-1.pdf', Empfangen) = 0 then
    Fehlschlag('Der Anhangsname fehlt in der Nachricht.');
  if Pos('UGxhbmxvcy1Bbmhhbmc=', Empfangen) = 0 then
    Fehlschlag('Der Anhang fehlt in der Nachricht.');
  if Pos(Passwort, Empfangen) > 0 then
    Fehlschlag('Die Nachricht enthält das Passwort.');
  WriteLn('MAIL=OK');
end.
