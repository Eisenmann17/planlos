unit ukihttp;

{ HTTPS für den KI-Anschluss. Unter Windows über WinHTTP, ohne OpenSSL.
  Der Zugangsschlüssel wird nicht in eine Meldung geschrieben.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

{ Leerer Fehler heißt: Antwort enthält den Antworttext. }
function KiHttpPost(const Adresse, Schluessel, Rumpf: string;
  out Antwort, Fehler: string): Boolean;

implementation

uses
  SysUtils
  {$IFDEF MSWINDOWS}
  , Windows, dynlibs
  {$ENDIF}
  ;

{$IFDEF MSWINDOWS}
const
  WinHttpDll = 'winhttp.dll';
  ZugriffStandardProxy = 0;
  FlagSicher = $00800000;
  AbfrageStatus = 19;
  AbfrageZahl = $20000000;
  ZeitAufloesen = 15000;
  ZeitVerbinden = 15000;
  ZeitSenden = 30000;
  ZeitLesen = 60000;
  FehlerZeit = 12002;

type
  HInternet = Pointer;

function OhneSchluessel(const Text, Schluessel: string): string;
begin
  Result := Text;
  if Trim(Schluessel) <> '' then
    Result := StringReplace(Result, Schluessel, '***', [rfReplaceAll]);
end;

function Kopfzeilen(const Schluessel: string): UnicodeString;
begin
  Result := UnicodeString('Content-Type: application/json'#13#10 +
    'Authorization: Bearer ' + Schluessel);
end;

function KiHttpPost(const Adresse, Schluessel, Rumpf: string;
  out Antwort, Fehler: string): Boolean;
var
  Lib: TLibHandle;
  Offen: function(Agent: PWideChar; Zugriff: DWord; Proxy, Umgehung: PWideChar;
    Flags: DWord): HInternet; stdcall;
  Verbinden: function(Sitzung: HInternet; Host: PWideChar; Port: Word;
    Reserviert: DWord): HInternet; stdcall;
  Anfrage: function(Verbindung: HInternet; Verb, Pfad, Version, Verweis: PWideChar;
    Arten: Pointer; Flags: DWord): HInternet; stdcall;
  Senden: function(Ruf: HInternet; Kopf: PWideChar; KopfLaenge: DWord;
    Daten: Pointer; DatenLaenge, Gesamt: DWord; Kontext: DWord): LongBool; stdcall;
  Empfangen: function(Ruf: HInternet; Reserviert: Pointer): LongBool; stdcall;
  KopfLesen: function(Ruf: HInternet; Art: DWord; Name: PWideChar; Puffer: Pointer;
    var Laenge: DWord; var Index: DWord): LongBool; stdcall;
  Lesen: function(Ruf: HInternet; Puffer: Pointer; Soll: DWord;
    var Gelesen: DWord): LongBool; stdcall;
  Schliessen: function(Griff: HInternet): LongBool; stdcall;
  Zeiten: function(Griff: HInternet; Aufloesen, Verbinden, Senden,
    Lesen: Integer): LongBool; stdcall;
  Sitzung, Verbindung, Ruf: HInternet;
  Host, Pfad, Rest, Schema: string;
  Port: Integer;
  Sicher: Boolean;
  P: Integer;
  HostW, PfadW, KopfW, VerbW, AgentW: UnicodeString;
  Status, Laenge, Index, Gelesen: DWord;
  Puffer: array[0..4095] of Byte;
  Roh: RawByteString;
  Letzter: DWord;
begin
  Result := False;
  Antwort := '';
  Fehler := '';
  Lib := LoadLibrary(WinHttpDll);
  if Lib = NilHandle then
  begin
    Fehler := 'Windows kann die sichere Verbindung nicht öffnen.';
    Exit;
  end;
  Sitzung := nil;
  Verbindung := nil;
  Ruf := nil;
  try
    Pointer(Offen) := GetProcAddress(Lib, 'WinHttpOpen');
    Pointer(Verbinden) := GetProcAddress(Lib, 'WinHttpConnect');
    Pointer(Anfrage) := GetProcAddress(Lib, 'WinHttpOpenRequest');
    Pointer(Senden) := GetProcAddress(Lib, 'WinHttpSendRequest');
    Pointer(Empfangen) := GetProcAddress(Lib, 'WinHttpReceiveResponse');
    Pointer(KopfLesen) := GetProcAddress(Lib, 'WinHttpQueryHeaders');
    Pointer(Lesen) := GetProcAddress(Lib, 'WinHttpReadData');
    Pointer(Schliessen) := GetProcAddress(Lib, 'WinHttpCloseHandle');
    Pointer(Zeiten) := GetProcAddress(Lib, 'WinHttpSetTimeouts');
    if not Assigned(Offen) or not Assigned(Verbinden) or not Assigned(Anfrage) or
       not Assigned(Senden) or not Assigned(Empfangen) or not Assigned(KopfLesen) or
       not Assigned(Lesen) or not Assigned(Schliessen) or not Assigned(Zeiten) then
    begin
      Fehler := 'Windows kann die sichere Verbindung nicht öffnen.';
      Exit;
    end;
    Rest := Trim(Adresse);
    Schema := LowerCase(Copy(Rest, 1, 8));
    Sicher := True;
    Port := 443;
    if Copy(LowerCase(Rest), 1, 8) = 'https://' then
      Delete(Rest, 1, 8)
    else if Copy(LowerCase(Rest), 1, 7) = 'http://' then
    begin
      Delete(Rest, 1, 7);
      Sicher := False;
      Port := 80;
    end
    else
    begin
      Fehler := 'Die Adresse des Dienstes muss mit https:// beginnen.';
      Exit;
    end;
    P := Pos('/', Rest);
    if P = 0 then
    begin
      Host := Rest;
      Pfad := '/';
    end
    else
    begin
      Host := Copy(Rest, 1, P - 1);
      Pfad := Copy(Rest, P, MaxInt);
    end;
    P := Pos(':', Host);
    if P > 0 then
    begin
      Port := StrToIntDef(Copy(Host, P + 1, MaxInt), Port);
      Host := Copy(Host, 1, P - 1);
    end;
    if Host = '' then
    begin
      Fehler := 'Die Adresse des Dienstes ist unvollständig.';
      Exit;
    end;
    AgentW := 'Planlos';
    Sitzung := Offen(PWideChar(AgentW), ZugriffStandardProxy, nil, nil, 0);
    if Sitzung = nil then
    begin
      Fehler := 'Die Verbindung zum KI-Dienst ist nicht zustande gekommen. Bitte das Internet prüfen.';
      Exit;
    end;
    Zeiten(Sitzung, ZeitAufloesen, ZeitVerbinden, ZeitSenden, ZeitLesen);
    HostW := UnicodeString(Host);
    Verbindung := Verbinden(Sitzung, PWideChar(HostW), Port, 0);
    if Verbindung = nil then
    begin
      Fehler := 'Die Verbindung zum KI-Dienst ist nicht zustande gekommen. Bitte das Internet prüfen.';
      Exit;
    end;
    PfadW := UnicodeString(Pfad);
    VerbW := 'POST';
    if Sicher then
      Ruf := Anfrage(Verbindung, PWideChar(VerbW), PWideChar(PfadW), nil, nil, nil, FlagSicher)
    else
      Ruf := Anfrage(Verbindung, PWideChar(VerbW), PWideChar(PfadW), nil, nil, nil, 0);
    if Ruf = nil then
    begin
      Fehler := 'Die Anfrage an den KI-Dienst konnte nicht geöffnet werden.';
      Exit;
    end;
    KopfW := Kopfzeilen(Schluessel);
    Roh := UTF8Encode(Rumpf);
    if not Senden(Ruf, PWideChar(KopfW), DWord(-1), PChar(Roh), Length(Roh),
      Length(Roh), 0) then
    begin
      Letzter := GetLastError;
      if Letzter = FehlerZeit then
        Fehler := 'Der KI-Dienst hat nicht rechtzeitig geantwortet.'
      else
        Fehler := 'Die Verbindung zum KI-Dienst ist nicht zustande gekommen. Bitte das Internet prüfen.';
      Exit;
    end;
    if not Empfangen(Ruf, nil) then
    begin
      Letzter := GetLastError;
      if Letzter = FehlerZeit then
        Fehler := 'Der KI-Dienst hat nicht rechtzeitig geantwortet.'
      else
        Fehler := 'Der KI-Dienst hat nicht geantwortet. Bitte das Internet prüfen.';
      Exit;
    end;
    Status := 0;
    Laenge := SizeOf(Status);
    Index := 0;
    if not KopfLesen(Ruf, AbfrageStatus or AbfrageZahl, nil, @Status, Laenge, Index) then
    begin
      Fehler := 'Die Antwort des KI-Dienstes war nicht lesbar.';
      Exit;
    end;
    Antwort := '';
    repeat
      Gelesen := 0;
      if not Lesen(Ruf, @Puffer[0], SizeOf(Puffer), Gelesen) then
      begin
        Fehler := 'Die Antwort des KI-Dienstes war nicht lesbar.';
        Exit;
      end;
      if Gelesen > 0 then
        Antwort := Antwort + Copy(PAnsiChar(@Puffer[0]), 1, Gelesen);
    until Gelesen = 0;
    Antwort := OhneSchluessel(Antwort, Schluessel);
    if (Status = 401) or (Status = 403) then
    begin
      Fehler := 'Der Zugangsschlüssel wurde nicht angenommen.';
      Antwort := '';
      Exit;
    end;
    if Status <> 200 then
    begin
      Fehler := 'Der KI-Dienst hat mit dem Fehlercode ' + IntToStr(Status) + ' geantwortet.';
      Antwort := '';
      Exit;
    end;
    Result := True;
  finally
    if (Ruf <> nil) and Assigned(Schliessen) then
      Schliessen(Ruf);
    if (Verbindung <> nil) and Assigned(Schliessen) then
      Schliessen(Verbindung);
    if (Sitzung <> nil) and Assigned(Schliessen) then
      Schliessen(Sitzung);
    FreeLibrary(Lib);
  end;
end;
{$ELSE}
function KiHttpPost(const Adresse, Schluessel, Rumpf: string;
  out Antwort, Fehler: string): Boolean;
begin
  Antwort := '';
  Fehler := 'Der KI-Anschluss braucht Windows.';
  Result := False;
  if (Adresse = '') or (Schluessel = '') or (Rumpf = '') then
    Exit;
end;
{$ENDIF}

end.
