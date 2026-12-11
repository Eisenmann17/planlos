program tls_gruss;

{ Prüft nur den TLS-Gruß eines Mailservers, ohne Anmeldung und ohne Versand.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  SysUtils, umail;

var
  Port: Integer;
  Art: TMailSicherheit;
  Gruss, Fehler: string;
begin
  if ParamCount < 3 then
  begin
    WriteLn('Aufruf: tls_gruss Host Port ssl|starttls');
    Halt(1);
  end;
  Port := StrToIntDef(ParamStr(2), 0);
  if ParamStr(3) = 'starttls' then
    Art := msStartTls
  else if ParamStr(3) = 'ssl' then
    Art := msSsl
  else
  begin
    WriteLn('Die Verschlüsselung muss ssl oder starttls sein.');
    Halt(1);
  end;
  if not MailGruss(ParamStr(1), Port, Art, Gruss, Fehler) then
  begin
    if Fehler = '' then
      Fehler := 'Der Server hat keinen Gruß geschickt.';
    WriteLn(Fehler);
    Halt(1);
  end;
  if Art = msSsl then
  begin
    if (Port = 993) and (Pos('*', Gruss) <> 1) then
    begin
      WriteLn('IMAP-Gruß fehlt: ' + Gruss);
      Halt(1);
    end;
    if (Port = 465) and (Pos('220', Gruss) <> 1) then
    begin
      WriteLn('SMTP-Gruß fehlt: ' + Gruss);
      Halt(1);
    end;
  end;
  WriteLn('GRUSS=OK ' + Copy(Gruss, 1, 80));
end.
