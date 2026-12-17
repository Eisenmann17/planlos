unit umail;

{ SMTP und IMAP für das lokale Postfach.
  Das Passwort wird nur an den Server geschickt und nirgends protokolliert.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

type
  TMailSicherheit = (msSsl, msStartTls);

{ Nur das Prüfprogramm schaltet die Zertifikatsprüfung aus.
  Das Programm selbst lässt sie an. }
procedure MailZertifikatPruefen(An: Boolean);

{ Nur der Gruß des Servers, ohne Anmeldung und ohne Versand. }
function MailGruss(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  out Gruss, Fehler: string): Boolean;

function SmtpPruefen(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort: string; out Fehler: string): Boolean;
function ImapPruefen(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort: string; out Fehler: string): Boolean;
function SmtpSenden(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort, VonAdresse, VonName, An, Betreff, Text, AnhangName: string;
  const Anhang: RawByteString; out Fehler: string): Boolean;

type
  TMailRoh = record
    Id: string;
    Inhalt: RawByteString;
  end;
  TMailRohListe = array of TMailRoh;

{ Holt höchstens die neuesten 40 Briefe, deren Message-ID nicht in Bekannt steht.
  Bekannt darf nil sein. Die Nachrichten bleiben auf dem Server ungelesen. }
function ImapBriefe(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort: string; Bekannt: TStrings; out Briefe: TMailRohListe;
  out Fehler: string): Boolean;

implementation

uses
  sockets, ssockets
  {$IFDEF MSWINDOWS}{$ELSE}, DynLibs{$ENDIF};

const
  WarteMs = 25000;

var
  ZertifikatPruefen: Boolean = True;

procedure MailZertifikatPruefen(An: Boolean);
begin
  ZertifikatPruefen := An;
end;

function GeheimRaus(const Text, Geheim: string): string;
begin
  Result := Text;
  if Length(Geheim) >= 1 then
    Result := StringReplace(Result, Geheim, '***', [rfReplaceAll]);
end;

function Utf8(const Text: string): RawByteString;
begin
  Result := UTF8Encode(Text);
end;

function KopfRein(const Text: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(Text) do
    if (Text[i] <> #10) and (Text[i] <> #13) then
      Result := Result + Text[i];
end;

function NurAscii(const Text: string): Boolean;
var
  i: Integer;
begin
  Result := True;
  for i := 1 to Length(Text) do
    if Ord(Text[i]) > 126 then
      Exit(False);
end;

function Base64(const Daten: RawByteString): RawByteString;
const
  Tabelle = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
var
  i, n, p: Integer;
  A, B, C: Byte;
begin
  n := Length(Daten);
  SetLength(Result, ((n + 2) div 3) * 4);
  i := 1;
  p := 1;
  while i <= n do
  begin
    A := Ord(Daten[i]);
    if i + 1 <= n then
      B := Ord(Daten[i + 1])
    else
      B := 0;
    if i + 2 <= n then
      C := Ord(Daten[i + 2])
    else
      C := 0;
    Result[p] := Tabelle[(A shr 2) + 1];
    Result[p + 1] := Tabelle[(((A and 3) shl 4) or (B shr 4)) + 1];
    if i + 1 <= n then
      Result[p + 2] := Tabelle[(((B and 15) shl 2) or (C shr 6)) + 1]
    else
      Result[p + 2] := '=';
    if i + 2 <= n then
      Result[p + 3] := Tabelle[(C and 63) + 1]
    else
      Result[p + 3] := '=';
    Inc(p, 4);
    Inc(i, 3);
  end;
end;

function Base64Zeilen(const Daten: RawByteString): RawByteString;
var
  Flach: RawByteString;
  i: Integer;
begin
  Flach := Base64(Daten);
  Result := '';
  i := 1;
  while i <= Length(Flach) do
  begin
    Result := Result + Copy(Flach, i, 76) + #13#10;
    Inc(i, 76);
  end;
end;

function KodiereKopf(const Text: string): string;
var
  Rein: string;
  Bytes, Teil: RawByteString;
  i: Integer;
begin
  Rein := KopfRein(Text);
  if NurAscii(Rein) then
    Exit(Rein);
  Bytes := Utf8(Rein);
  Result := '';
  i := 1;
  while i <= Length(Bytes) do
  begin
    Teil := Base64(Copy(Bytes, i, 45));
    if Result <> '' then
      Result := Result + ' ';
    Result := Result + '=?UTF-8?B?' + string(Teil) + '?=';
    Inc(i, 45);
  end;
end;

function MailDatum: string;
const
  Tage: array[1..7] of string = ('Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat');
  Monate: array[1..12] of string = (
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec');
var
  Jahr, Monat, Tag, Stunde, Minute, Sekunde, Ms, Ost: Word;
  Verschiebung: Integer;
  Zeichen: string;
begin
  DecodeDate(Date, Jahr, Monat, Tag);
  DecodeTime(Time, Stunde, Minute, Sekunde, Ms);
  Verschiebung := -GetLocalTimeOffset;
  if Verschiebung < 0 then
  begin
    Zeichen := '-';
    Verschiebung := -Verschiebung;
  end
  else
    Zeichen := '+';
  Ost := Verschiebung;
  Result := Tage[DayOfWeek(Date)] + ', ' +
    Format('%.2d %s %d %.2d:%.2d:%.2d ', [Tag, Monate[Monat], Jahr, Stunde, Minute, Sekunde]) +
    Zeichen + Format('%.2d%.2d', [Ost div 60, Ost mod 60]);
end;

function AdresseGueltig(const Wert: string): Boolean;
begin
  Result := (Pos('@', Wert) > 1) and (Pos('@', Wert) < Length(Wert)) and
    (Pos(' ', Wert) = 0) and (Pos(#10, Wert) = 0) and (Pos(#13, Wert) = 0);
end;

function DomainVon(const Adresse: string): string;
var
  Bei: Integer;
begin
  Bei := Pos('@', Adresse);
  if Bei > 0 then
    Result := Copy(Adresse, Bei + 1, MaxInt)
  else
    Result := 'localhost';
end;

{$IFDEF MSWINDOWS}
const
  SEC_E_OK = 0;
  SEC_I_CONTINUE_NEEDED = $00090312;
  SEC_I_COMPLETE_NEEDED = $00090313;
  SEC_I_COMPLETE_AND_CONTINUE = $00090314;
  SEC_E_INCOMPLETE_MESSAGE = Integer($80090318);
  SEC_I_RENEGOTIATE = $00090321;
  SEC_E_INVALID_TOKEN = Integer($80090308);
  SEC_E_ILLEGAL_MESSAGE = Integer($80090326);
  SECBUFFER_EMPTY = 0;
  SECBUFFER_DATA = 1;
  SECBUFFER_TOKEN = 2;
  SECBUFFER_EXTRA = 5;
  SECBUFFER_STREAM_TRAILER = 6;
  SECBUFFER_STREAM_HEADER = 7;
  SECPKG_ATTR_STREAM_SIZES = 4;
  ISC_FLAGS = $00000004 or $00000008 or $00000010 or $00000100 or $00004000 or $00008000;
  SCH_CRED_MANUAL = $00000008;
  SCH_CRED_NO_DEFAULT = $00000010;
  SCH_CRED_AUTO = $00000020;
  SP_PROT_TLS1_2_CLIENT = $00000800;
  SP_PROT_TLS1_3_CLIENT = $00002000;
  PROTOKOLL_ALT = $00000008 or $00000020 or $00000080 or $00000200;

type
  TSecHandle = record
    dwLower: PtrUInt;
    dwUpper: PtrUInt;
  end;
  TSecBuffer = record
    cbBuffer: Cardinal;
    BufferType: Cardinal;
    pvBuffer: Pointer;
  end;
  PSecBuffer = ^TSecBuffer;
  TSecBufferDesc = record
    ulVersion: Cardinal;
    cBuffers: Cardinal;
    pBuffers: PSecBuffer;
  end;
  TSchannelCred = record
    dwVersion: Cardinal;
    cCreds: Cardinal;
    paCred: Pointer;
    hRootStore: THandle;
    cMappers: Cardinal;
    aphMappers: Pointer;
    cSupportedAlgs: Cardinal;
    palgSupportedAlgs: Pointer;
    grbitEnabledProtocols: Cardinal;
    dwMinimumCipherStrength: Cardinal;
    dwMaximumCipherStrength: Cardinal;
    dwSessionLifespan: Cardinal;
    dwFlags: Cardinal;
    dwCredFormat: Cardinal;
  end;
  { SCH_CREDENTIALS, Version 5. Damit verhandelt Windows 10/11 TLS 1.3. }
  TTlsParameter = record
    cAlpnIds: Cardinal;
    rgstrAlpnIds: Pointer;
    grbitDisabledProtocols: Cardinal;
    cDisabledCrypto: Cardinal;
    pDisabledCrypto: Pointer;
    dwFlags: Cardinal;
  end;
  TSchCredentials = record
    dwVersion: Cardinal;
    dwCredFormat: Cardinal;
    cCreds: Cardinal;
    paCred: Pointer;
    hRootStore: THandle;
    cMappers: Cardinal;
    aphMappers: Pointer;
    dwSessionLifespan: Cardinal;
    dwFlags: Cardinal;
    cTlsParameters: Cardinal;
    pTlsParameters: Pointer;
  end;
  TStreamSizes = record
    cbHeader: Cardinal;
    cbTrailer: Cardinal;
    cbMaximumMessage: Cardinal;
    cBuffers: Cardinal;
    cbBlockSize: Cardinal;
  end;
  TTimeStamp = record
    Low: Cardinal;
    High: Integer;
  end;

function AcquireCredentialsHandleA(pszPrincipal, pszPackage: PAnsiChar;
  fCredentialUse: Cardinal; pvLogonId, pAuthData, pGetKeyFn, pvGetKeyArgument: Pointer;
  phCredential: Pointer; ptsExpiry: Pointer): LongInt; stdcall; external 'secur32.dll';
function InitializeSecurityContextA(phCredential, phContext: Pointer; pszTargetName: PAnsiChar;
  fContextReq, Reserved1, TargetDataRep: Cardinal; pInput: Pointer; Reserved2: Cardinal;
  phNewContext: Pointer; pOutput: Pointer; var pfContextAttr: Cardinal;
  ptsExpiry: Pointer): LongInt; stdcall; external 'secur32.dll';
function CompleteAuthToken(phContext: Pointer; pToken: Pointer): LongInt; stdcall;
  external 'secur32.dll';
function EncryptMessage(phContext: Pointer; fQOP: Cardinal; pMessage: Pointer;
  MessageSeqNo: Cardinal): LongInt; stdcall; external 'secur32.dll';
function DecryptMessage(phContext: Pointer; pMessage: Pointer; MessageSeqNo: Cardinal;
  pfQOP: Pointer): LongInt; stdcall; external 'secur32.dll';
function QueryContextAttributesA(phContext: Pointer; ulAttribute: Cardinal;
  pBuffer: Pointer): LongInt; stdcall; external 'secur32.dll';
function FreeCredentialsHandle(phCredential: Pointer): LongInt; stdcall; external 'secur32.dll';
function DeleteSecurityContext(phContext: Pointer): LongInt; stdcall; external 'secur32.dll';
function FreeContextBuffer(pv: Pointer): LongInt; stdcall; external 'secur32.dll';
{$ENDIF}

type
  TKanal = class
  private
    FSock: TInetSocket;
    FHost: string;
    FPort: Integer;
    FAktiv: Boolean;
    FHinweis: string;
    FPuffer: RawByteString;
    FPos: Integer;
    {$IFDEF MSWINDOWS}
    FCred: TSecHandle;
    FKontext: TSecHandle;
    FCredDa: Boolean;
    FKontextDa: Boolean;
    FGroessen: TStreamSizes;
    FCipher: RawByteString;
    function Nachverhandeln(const Token: RawByteString; out Fehler: string): Boolean;
    function TokenSenden(Puffer: Pointer; Laenge: Cardinal; out Fehler: string): Boolean;
    {$ELSE}
    FCtx: Pointer;
    FSsl: Pointer;
    {$ENDIF}
    function RohEmpfangen(var Ziel: RawByteString): Boolean;
    function RohSenden(const Daten: RawByteString): Boolean;
    function KlarLesen(var Ziel: RawByteString): Boolean;
  public
    function Oeffnen(const Host: string; Port: Integer; out Fehler: string): Boolean;
    function Sichern(out Fehler: string): Boolean;
    function Zeile(out Text: string): Boolean;
    function Bytes(Anzahl: Integer; out Daten: RawByteString): Boolean;
    function Senden(const Daten: RawByteString): Boolean;
    procedure Schliessen;
    destructor Destroy; override;
  end;

function TKanal.Oeffnen(const Host: string; Port: Integer; out Fehler: string): Boolean;
begin
  Result := False;
  Fehler := '';
  if Trim(Host) = '' then
  begin
    Fehler := 'Der Server fehlt.';
    Exit;
  end;
  if (Port < 1) or (Port > 65535) then
  begin
    Fehler := 'Der Port ist ungültig.';
    Exit;
  end;
  FHost := Trim(Host);
  FPort := Port;
  try
    FSock := TInetSocket.Create(FHost, Word(Port));
  except
    on E: ESocketError do
    begin
      FSock := nil;
      if E.Code = seHostNotFound then
        Fehler := 'Server nicht gefunden (Name prüfen).'
      else
        Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
      Exit;
    end;
    on E: Exception do
    begin
      FSock := nil;
      Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
      Exit;
    end;
  end;
  FSock.IOTimeout := WarteMs;
  Result := True;
end;

function TKanal.RohEmpfangen(var Ziel: RawByteString): Boolean;
var
  Puffer: array[0..8191] of Byte;
  n: Integer;
begin
  Ziel := '';
  if FSock = nil then
    Exit(False);
  n := fprecv(FSock.Handle, @Puffer, SizeOf(Puffer), 0);
  if n <= 0 then
    Exit(False);
  SetLength(Ziel, n);
  Move(Puffer[0], Ziel[1], n);
  Result := True;
end;

function TKanal.RohSenden(const Daten: RawByteString): Boolean;
var
  Gesendet, n: Integer;
begin
  Result := False;
  if (FSock = nil) or (Daten = '') then
    Exit(Daten = '');
  Gesendet := 0;
  while Gesendet < Length(Daten) do
  begin
    n := fpsend(FSock.Handle, @Daten[Gesendet + 1], Length(Daten) - Gesendet, 0);
    if n <= 0 then
      Exit(False);
    Inc(Gesendet, n);
  end;
  Result := True;
end;

{$IFDEF MSWINDOWS}
function SchannelHex(Status: LongInt): string;
begin
  Result := IntToHex(Cardinal(Status), 8);
end;

function SchannelFehler(Status: LongInt): string;
begin
  if (Status = Integer($80090322)) or (Status = Integer($80090325)) or
    (Status = Integer($80090327)) or (Status = Integer($80090328)) then
    Result := 'Das Zertifikat des Servers wurde nicht akzeptiert (Fehler ' +
      SchannelHex(Status) + ').'
  else
    Result := 'Die verschlüsselte Verbindung wurde abgelehnt (Fehler ' +
      SchannelHex(Status) + ').';
end;

{ InitializeSecurityContext lässt pvBuffer bei SECBUFFER_EXTRA leer und
  nennt nur die Anzahl der ungelesenen Bytes am Ende des Eingabepuffers.
  DecryptMessage setzt den Zeiger dagegen selbst. }
function ExtraAmEnde(const Quelle: RawByteString; Typ: Cardinal; Zeiger: Pointer;
  Menge: Cardinal): RawByteString;
begin
  Result := '';
  if (Typ <> SECBUFFER_EXTRA) or (Menge = 0) then
    Exit;
  if Zeiger <> nil then
  begin
    SetLength(Result, Menge);
    Move(Zeiger^, Result[1], Menge);
    Exit;
  end;
  if Menge <= Cardinal(Length(Quelle)) then
    Result := Copy(Quelle, Length(Quelle) - Integer(Menge) + 1, Integer(Menge));
end;

function TKanal.TokenSenden(Puffer: Pointer; Laenge: Cardinal; out Fehler: string): Boolean;
var
  Stueck: RawByteString;
begin
  Result := True;
  Fehler := '';
  if Puffer = nil then
    Exit;
  if Laenge > 0 then
  begin
    SetLength(Stueck, Laenge);
    Move(Puffer^, Stueck[1], Laenge);
  end;
  FreeContextBuffer(Puffer);
  if (Laenge > 0) and not RohSenden(Stueck) then
  begin
    Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
    Result := False;
  end;
end;

function TKanal.Nachverhandeln(const Token: RawByteString; out Fehler: string): Boolean;
var
  Status: LongInt;
  Attr: Cardinal;
  Ablauf: TTimeStamp;
  ZielName: AnsiString;
  Daten, Stueck: RawByteString;
  InBuf: array[0..1] of TSecBuffer;
  InDesc: TSecBufferDesc;
  OutBuf: TSecBuffer;
  OutDesc: TSecBufferDesc;
  Runde: Integer;
  Flags: Cardinal;
begin
  Result := False;
  Fehler := '';
  Daten := Token;
  ZielName := AnsiString(FHost);
  Flags := ISC_FLAGS;
  if not ZertifikatPruefen then
    Flags := Flags or $00080000;
  for Runde := 1 to 8 do
  begin
    FillChar(InBuf, SizeOf(InBuf), 0);
    FillChar(OutBuf, SizeOf(OutBuf), 0);
    OutBuf.BufferType := SECBUFFER_TOKEN;
    OutDesc.ulVersion := 0;
    OutDesc.cBuffers := 1;
    OutDesc.pBuffers := @OutBuf;
    if Daten = '' then
      Status := InitializeSecurityContextA(@FCred, @FKontext, PAnsiChar(ZielName), Flags,
        0, 0, nil, 0, @FKontext, @OutDesc, Attr, @Ablauf)
    else
    begin
      InBuf[0].BufferType := SECBUFFER_TOKEN;
      InBuf[0].cbBuffer := Length(Daten);
      InBuf[0].pvBuffer := @Daten[1];
      InBuf[1].BufferType := SECBUFFER_EMPTY;
      InDesc.ulVersion := 0;
      InDesc.cBuffers := 2;
      InDesc.pBuffers := @InBuf[0];
      Status := InitializeSecurityContextA(@FCred, @FKontext, PAnsiChar(ZielName), Flags,
        0, 0, @InDesc, 0, @FKontext, @OutDesc, Attr, @Ablauf);
    end;
    if not TokenSenden(OutBuf.pvBuffer, OutBuf.cbBuffer, Fehler) then
      Exit;
    if Status = SEC_E_OK then
    begin
      FCipher := ExtraAmEnde(Daten, InBuf[1].BufferType, InBuf[1].pvBuffer,
        InBuf[1].cbBuffer);
      if FCipher = '' then
        FCipher := ExtraAmEnde(Daten, InBuf[0].BufferType, InBuf[0].pvBuffer,
          InBuf[0].cbBuffer);
      Exit(True);
    end;
    if Status = SEC_E_INCOMPLETE_MESSAGE then
    begin
      if not RohEmpfangen(Stueck) then
      begin
        Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
        Exit;
      end;
      Daten := Daten + Stueck;
      Continue;
    end;
    if (Status = SEC_I_CONTINUE_NEEDED) or (Status = SEC_I_RENEGOTIATE) or
      (Status = SEC_I_COMPLETE_AND_CONTINUE) then
    begin
      Stueck := ExtraAmEnde(Daten, InBuf[1].BufferType, InBuf[1].pvBuffer,
        InBuf[1].cbBuffer);
      if Stueck = '' then
        Stueck := ExtraAmEnde(Daten, InBuf[0].BufferType, InBuf[0].pvBuffer,
          InBuf[0].cbBuffer);
      if Stueck <> '' then
        Daten := Stueck
      else
        Daten := '';
      if Daten = '' then
      begin
        if not RohEmpfangen(Stueck) then
        begin
          Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
          Exit;
        end;
        Daten := Stueck;
      end;
      Continue;
    end;
    Fehler := SchannelFehler(Status);
    FHinweis := Fehler;
    Exit;
  end;
  Fehler := SchannelFehler(Status);
  FHinweis := Fehler;
end;

function TKanal.Sichern(out Fehler: string): Boolean;
var
  Alt: TSchannelCred;
  Neu: TSchCredentials;
  Tls: TTlsParameter;
  Ablauf: TTimeStamp;
  Status: LongInt;
  Attr: Cardinal;
  Paket, ZielName: AnsiString;
  Empfangen, Rest, Stueck: RawByteString;
  InBuf: array[0..1] of TSecBuffer;
  InDesc: TSecBufferDesc;
  OutBuf: TSecBuffer;
  OutDesc: TSecBufferDesc;
  Runde: Integer;
  Flags, CredFlags: Cardinal;
  Eingabe: Boolean;

  function Zugangsdaten: Boolean;
  begin
    FillChar(FCred, SizeOf(FCred), 0);
    if not ZertifikatPruefen then
    begin
      { Ohne Zertifikatsprüfung nur TLS 1.2. TLS 1.3 bietet die alte
        Struktur unvollständig an und der Handshake bleibt stehen. }
      FillChar(Alt, SizeOf(Alt), 0);
      Alt.dwVersion := 4;
      Alt.dwFlags := CredFlags;
      Alt.grbitEnabledProtocols := SP_PROT_TLS1_2_CLIENT;
      Status := AcquireCredentialsHandleA(nil, PAnsiChar(Paket), 2, nil, @Alt, nil, nil,
        @FCred, @Ablauf);
      Result := Status = SEC_E_OK;
      Exit;
    end;
    FillChar(Neu, SizeOf(Neu), 0);
    FillChar(Tls, SizeOf(Tls), 0);
    Neu.dwVersion := 5;
    Neu.dwFlags := CredFlags;
    Tls.grbitDisabledProtocols := PROTOKOLL_ALT;
    Neu.cTlsParameters := 1;
    Neu.pTlsParameters := @Tls;
    Status := AcquireCredentialsHandleA(nil, PAnsiChar(Paket), 2, nil, @Neu, nil, nil,
      @FCred, @Ablauf);
    if Status <> SEC_E_OK then
    begin
      FillChar(Neu, SizeOf(Neu), 0);
      Neu.dwVersion := 5;
      Neu.dwFlags := CredFlags;
      Status := AcquireCredentialsHandleA(nil, PAnsiChar(Paket), 2, nil, @Neu, nil, nil,
        @FCred, @Ablauf);
    end;
    if Status <> SEC_E_OK then
    begin
      FillChar(Alt, SizeOf(Alt), 0);
      Alt.dwVersion := 4;
      Alt.dwFlags := CredFlags;
      Alt.grbitEnabledProtocols := SP_PROT_TLS1_2_CLIENT;
      Status := AcquireCredentialsHandleA(nil, PAnsiChar(Paket), 2, nil, @Alt, nil, nil,
        @FCred, @Ablauf);
    end;
    Result := Status = SEC_E_OK;
  end;

  procedure RestSichern;
  var
    i: Integer;
    StueckRest: RawByteString;
  begin
    Rest := '';
    for i := 0 to 1 do
    begin
      StueckRest := ExtraAmEnde(Empfangen, InBuf[i].BufferType, InBuf[i].pvBuffer,
        InBuf[i].cbBuffer);
      if StueckRest <> '' then
      begin
        Rest := StueckRest;
        Exit;
      end;
    end;
  end;

begin
  Result := False;
  Fehler := '';
  if FSock = nil then
  begin
    Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
    Exit;
  end;
  CredFlags := SCH_CRED_NO_DEFAULT;
  if ZertifikatPruefen then
    CredFlags := CredFlags or SCH_CRED_AUTO
  else
    CredFlags := CredFlags or SCH_CRED_MANUAL;
  Paket := 'Microsoft Unified Security Protocol Provider';
  if not Zugangsdaten then
  begin
    Fehler := 'Die Verschlüsselung ist auf diesem PC nicht verfügbar (Fehler ' +
      SchannelHex(Status) + ').';
    Exit;
  end;
  FCredDa := True;
  Flags := ISC_FLAGS;
  if not ZertifikatPruefen then
    Flags := Flags or $00080000;
  ZielName := AnsiString(FHost);
  Empfangen := '';
  Eingabe := False;
  FillChar(FKontext, SizeOf(FKontext), 0);
  for Runde := 1 to 24 do
  begin
    FillChar(InBuf, SizeOf(InBuf), 0);
    FillChar(OutBuf, SizeOf(OutBuf), 0);
    OutBuf.BufferType := SECBUFFER_TOKEN;
    OutDesc.ulVersion := 0;
    OutDesc.cBuffers := 1;
    OutDesc.pBuffers := @OutBuf;
    if not Eingabe then
      Status := InitializeSecurityContextA(@FCred, nil, PAnsiChar(ZielName), Flags, 0, 0,
        nil, 0, @FKontext, @OutDesc, Attr, @Ablauf)
    else if Empfangen = '' then
      Status := InitializeSecurityContextA(@FCred, @FKontext, PAnsiChar(ZielName), Flags,
        0, 0, nil, 0, @FKontext, @OutDesc, Attr, @Ablauf)
    else
    begin
      InBuf[0].cbBuffer := Length(Empfangen);
      InBuf[0].BufferType := SECBUFFER_TOKEN;
      if Empfangen = '' then
        InBuf[0].pvBuffer := nil
      else
        InBuf[0].pvBuffer := @Empfangen[1];
      InBuf[1].BufferType := SECBUFFER_EMPTY;
      InDesc.ulVersion := 0;
      InDesc.cBuffers := 2;
      InDesc.pBuffers := @InBuf[0];
      Status := InitializeSecurityContextA(@FCred, @FKontext, PAnsiChar(ZielName), Flags,
        0, 0, @InDesc, 0, @FKontext, @OutDesc, Attr, @Ablauf);
    end;
    FKontextDa := True;
    Eingabe := True;
    if (Status = SEC_I_COMPLETE_NEEDED) or (Status = SEC_I_COMPLETE_AND_CONTINUE) then
      CompleteAuthToken(@FKontext, @OutDesc);
    if not TokenSenden(OutBuf.pvBuffer, OutBuf.cbBuffer, Fehler) then
      Exit;
    if Status = SEC_E_OK then
    begin
      RestSichern;
      if Rest <> '' then
        FCipher := Rest;
      Break;
    end;
    if Status = SEC_E_INCOMPLETE_MESSAGE then
    begin
      { Den bisherigen Puffer behalten und nur neue Bytes anhängen. }
      if not RohEmpfangen(Stueck) then
      begin
        Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
        Exit;
      end;
      Empfangen := Empfangen + Stueck;
      Continue;
    end;
    if (Status = SEC_I_CONTINUE_NEEDED) or (Status = SEC_I_RENEGOTIATE) or
      (Status = SEC_I_COMPLETE_AND_CONTINUE) then
    begin
      RestSichern;
      Empfangen := Rest;
      if Empfangen = '' then
      begin
        if not RohEmpfangen(Stueck) then
        begin
          Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
          Exit;
        end;
        Empfangen := Stueck;
      end;
      Continue;
    end;
    Fehler := SchannelFehler(Status);
    Exit;
  end;
  if Status <> SEC_E_OK then
  begin
    Fehler := SchannelFehler(Status);
    Exit;
  end;
  FillChar(FGroessen, SizeOf(FGroessen), 0);
  if QueryContextAttributesA(@FKontext, SECPKG_ATTR_STREAM_SIZES, @FGroessen) <> SEC_E_OK then
  begin
    FGroessen.cbHeader := 5;
    FGroessen.cbTrailer := 64;
    FGroessen.cbMaximumMessage := 16384;
  end;
  if FGroessen.cbMaximumMessage = 0 then
    FGroessen.cbMaximumMessage := 16384;
  FAktiv := True;
  FPuffer := '';
  FPos := 1;
  Result := True;
end;

function TKanal.KlarLesen(var Ziel: RawByteString): Boolean;
var
  Stueck, Daten, Extra: RawByteString;
  Status: LongInt;
  Buf: array[0..3] of TSecBuffer;
  Desc: TSecBufferDesc;
  i, Runde: Integer;
  Meldung: string;
begin
  Ziel := '';
  if not FAktiv then
    Exit(RohEmpfangen(Ziel));
  for Runde := 1 to 40 do
  begin
    if FCipher = '' then
    begin
      if not RohEmpfangen(Stueck) then
        Exit(False);
      FCipher := FCipher + Stueck;
    end;
    FillChar(Buf, SizeOf(Buf), 0);
    Buf[0].cbBuffer := Length(FCipher);
    Buf[0].BufferType := SECBUFFER_DATA;
    Buf[0].pvBuffer := @FCipher[1];
    for i := 1 to 3 do
      Buf[i].BufferType := SECBUFFER_EMPTY;
    Desc.ulVersion := 0;
    Desc.cBuffers := 4;
    Desc.pBuffers := @Buf[0];
    Status := DecryptMessage(@FKontext, @Desc, 0, nil);
    if Status = SEC_E_INCOMPLETE_MESSAGE then
    begin
      if not RohEmpfangen(Stueck) then
        Exit(False);
      FCipher := FCipher + Stueck;
      Continue;
    end;
    Daten := '';
    Extra := '';
    for i := 0 to 3 do
      if Buf[i].cbBuffer > 0 then
      begin
        if (Buf[i].BufferType = SECBUFFER_DATA) and (Buf[i].pvBuffer <> nil) then
        begin
          SetLength(Daten, Buf[i].cbBuffer);
          Move(Buf[i].pvBuffer^, Daten[1], Buf[i].cbBuffer);
        end
        else if Buf[i].BufferType = SECBUFFER_EXTRA then
          Extra := ExtraAmEnde(FCipher, Buf[i].BufferType, Buf[i].pvBuffer,
            Buf[i].cbBuffer);
      end;
    if Status = SEC_I_RENEGOTIATE then
    begin
      FCipher := '';
      if not Nachverhandeln(Extra, Meldung) then
      begin
        FHinweis := Meldung;
        Exit(False);
      end;
      if Daten <> '' then
      begin
        Ziel := Daten;
        Exit(True);
      end;
      Continue;
    end;
    if Status <> SEC_E_OK then
    begin
      FHinweis := SchannelFehler(Status);
      Exit(False);
    end;
    FCipher := Extra;
    if Daten = '' then
      Continue;
    Ziel := Daten;
    Exit(True);
  end;
  Result := False;
end;
{$ELSE}
const
  SSL_VERIFY_NONE = 0;
  SSL_VERIFY_PEER = 1;
  SSL_CTRL_SET_TLSEXT_HOSTNAME = 55;

type
  TFnPtr = function: Pointer; cdecl;
  TFnCtxNew = function(meth: Pointer): Pointer; cdecl;
  TFnCtxFree = procedure(ctx: Pointer); cdecl;
  TFnSslNew = function(ctx: Pointer): Pointer; cdecl;
  TFnSslFree = procedure(ssl: Pointer); cdecl;
  TFnSetFd = function(ssl: Pointer; fd: Integer): Integer; cdecl;
  TFnCtrl = function(ssl: Pointer; cmd: Integer; larg: NativeInt; parg: Pointer): NativeInt; cdecl;
  TFnConnect = function(ssl: Pointer): Integer; cdecl;
  TFnRead = function(ssl: Pointer; buf: Pointer; num: Integer): Integer; cdecl;
  TFnWrite = function(ssl: Pointer; buf: Pointer; num: Integer): Integer; cdecl;
  TFnShutdown = function(ssl: Pointer): Integer; cdecl;
  TFnSetVerify = procedure(ctx: Pointer; mode: Integer; cb: Pointer); cdecl;
  TFnSetPaths = function(ctx: Pointer): Integer; cdecl;
  TFnVerify = function(ssl: Pointer): NativeInt; cdecl;

var
  LibSsl: TLibHandle = 0;
  FnMethod: TFnPtr = nil;
  FnMethodAlt: TFnPtr = nil;
  FnCtxNew: TFnCtxNew = nil;
  FnCtxFree: TFnCtxFree = nil;
  FnSslNew: TFnSslNew = nil;
  FnSslFree: TFnSslFree = nil;
  FnSetFd: TFnSetFd = nil;
  FnCtrl: TFnCtrl = nil;
  FnConnect: TFnConnect = nil;
  FnRead: TFnRead = nil;
  FnWrite: TFnWrite = nil;
  FnShutdown: TFnShutdown = nil;
  FnSetVerify: TFnSetVerify = nil;
  FnSetPaths: TFnSetPaths = nil;
  FnVerify: TFnVerify = nil;

function OpenSslLaden: Boolean;

  function Bibliothek(const Name: string): TLibHandle;
  begin
    Result := LoadLibrary(Name);
  end;

begin
  if LibSsl <> 0 then
    Exit(Assigned(FnCtxNew) and Assigned(FnConnect));
  Bibliothek('libcrypto.so.3');
  LibSsl := Bibliothek('libssl.so.3');
  if LibSsl = 0 then
  begin
    Bibliothek('libcrypto.so.1.1');
    LibSsl := Bibliothek('libssl.so.1.1');
  end;
  if LibSsl = 0 then
  begin
    Bibliothek('libcrypto.so');
    LibSsl := Bibliothek('libssl.so');
  end;
  if LibSsl = 0 then
    Exit(False);
  FnMethod := TFnPtr(GetProcedureAddress(LibSsl, 'TLS_method'));
  FnMethodAlt := TFnPtr(GetProcedureAddress(LibSsl, 'SSLv23_method'));
  FnCtxNew := TFnCtxNew(GetProcedureAddress(LibSsl, 'SSL_CTX_new'));
  FnCtxFree := TFnCtxFree(GetProcedureAddress(LibSsl, 'SSL_CTX_free'));
  FnSslNew := TFnSslNew(GetProcedureAddress(LibSsl, 'SSL_new'));
  FnSslFree := TFnSslFree(GetProcedureAddress(LibSsl, 'SSL_free'));
  FnSetFd := TFnSetFd(GetProcedureAddress(LibSsl, 'SSL_set_fd'));
  FnCtrl := TFnCtrl(GetProcedureAddress(LibSsl, 'SSL_ctrl'));
  FnConnect := TFnConnect(GetProcedureAddress(LibSsl, 'SSL_connect'));
  FnRead := TFnRead(GetProcedureAddress(LibSsl, 'SSL_read'));
  FnWrite := TFnWrite(GetProcedureAddress(LibSsl, 'SSL_write'));
  FnShutdown := TFnShutdown(GetProcedureAddress(LibSsl, 'SSL_shutdown'));
  FnSetVerify := TFnSetVerify(GetProcedureAddress(LibSsl, 'SSL_CTX_set_verify'));
  FnSetPaths := TFnSetPaths(GetProcedureAddress(LibSsl, 'SSL_CTX_set_default_verify_paths'));
  FnVerify := TFnVerify(GetProcedureAddress(LibSsl, 'SSL_get_verify_result'));
  Result := Assigned(FnCtxNew) and Assigned(FnSslNew) and Assigned(FnSetFd) and
    Assigned(FnConnect) and Assigned(FnRead) and Assigned(FnWrite) and
    (Assigned(FnMethod) or Assigned(FnMethodAlt));
end;

function TKanal.Sichern(out Fehler: string): Boolean;
var
  Methode: Pointer;
begin
  Result := False;
  Fehler := '';
  if FSock = nil then
  begin
    Fehler := 'Der Server ist nicht erreichbar.';
    Exit;
  end;
  if not OpenSslLaden then
  begin
    Fehler := 'Die Verschlüsselung ist auf diesem PC nicht verfügbar.';
    Exit;
  end;
  if Assigned(FnMethod) then
    Methode := FnMethod()
  else
    Methode := FnMethodAlt();
  FCtx := FnCtxNew(Methode);
  if FCtx = nil then
  begin
    Fehler := 'Die Verschlüsselung ist auf diesem PC nicht verfügbar.';
    Exit;
  end;
  if Assigned(FnSetVerify) then
  begin
    if ZertifikatPruefen then
      FnSetVerify(FCtx, SSL_VERIFY_PEER, nil)
    else
      FnSetVerify(FCtx, SSL_VERIFY_NONE, nil);
  end;
  if ZertifikatPruefen and Assigned(FnSetPaths) then
    FnSetPaths(FCtx);
  FSsl := FnSslNew(FCtx);
  if FSsl = nil then
  begin
    Fehler := 'Die Verschlüsselung ist auf diesem PC nicht verfügbar.';
    Exit;
  end;
  if FnSetFd(FSsl, FSock.Handle) <> 1 then
  begin
    Fehler := 'Die verschlüsselte Verbindung wurde abgelehnt.';
    Exit;
  end;
  if (FHost <> '') and Assigned(FnCtrl) then
    FnCtrl(FSsl, SSL_CTRL_SET_TLSEXT_HOSTNAME, 0, PAnsiChar(AnsiString(FHost)));
  if FnConnect(FSsl) <> 1 then
  begin
    if ZertifikatPruefen and Assigned(FnVerify) and (FnVerify(FSsl) <> 0) then
      Fehler := 'Das Zertifikat des Servers wurde nicht akzeptiert.'
    else
      Fehler := 'Die verschlüsselte Verbindung wurde abgelehnt.';
    Exit;
  end;
  FAktiv := True;
  FPuffer := '';
  FPos := 1;
  Result := True;
end;

function TKanal.KlarLesen(var Ziel: RawByteString): Boolean;
var
  Puffer: array[0..8191] of Byte;
  n: Integer;
begin
  Ziel := '';
  if not FAktiv then
    Exit(RohEmpfangen(Ziel));
  n := FnRead(FSsl, @Puffer, SizeOf(Puffer));
  if n <= 0 then
    Exit(False);
  SetLength(Ziel, n);
  Move(Puffer[0], Ziel[1], n);
  Result := True;
end;
{$ENDIF}

function RohAlsText(const Daten: RawByteString): string;
var
  Kopie: RawByteString;
begin
  Kopie := Daten;
  SetCodePage(Kopie, CP_UTF8, False);
  Result := Kopie;
end;

function TKanal.Zeile(out Text: string): Boolean;
var
  Stueck, Roh: RawByteString;
  Ende: Integer;
  Gefunden: Boolean;
begin
  Text := '';
  Result := False;
  while True do
  begin
    Gefunden := False;
    Ende := 0;
    for Ende := 1 to Length(FPuffer) do
      if FPuffer[Ende] = #10 then
      begin
        Gefunden := True;
        Break;
      end;
    if not Gefunden then
    begin
      if Length(FPuffer) > 20000 then
        Exit;
      if not KlarLesen(Stueck) then
        Exit;
      FPuffer := FPuffer + Stueck;
      Continue;
    end;
    Roh := Copy(FPuffer, 1, Ende - 1);
    Delete(FPuffer, 1, Ende);
    if (Roh <> '') and (Roh[Length(Roh)] = #13) then
      SetLength(Roh, Length(Roh) - 1);
    Text := RohAlsText(Roh);
    Exit(True);
  end;
end;

function TKanal.Bytes(Anzahl: Integer; out Daten: RawByteString): Boolean;
var
  Stueck: RawByteString;
begin
  Daten := '';
  Result := False;
  if Anzahl < 0 then
    Exit;
  while Length(FPuffer) < Anzahl do
  begin
    if not KlarLesen(Stueck) then
      Exit;
    FPuffer := FPuffer + Stueck;
  end;
  Daten := Copy(FPuffer, 1, Anzahl);
  Delete(FPuffer, 1, Anzahl);
  Result := True;
end;

function TKanal.Senden(const Daten: RawByteString): Boolean;
{$IFDEF MSWINDOWS}
var
  i, Menge: Integer;
  Paket: RawByteString;
  Buf: array[0..3] of TSecBuffer;
  Desc: TSecBufferDesc;
  Status: LongInt;
  Kopf, DatenLaenge, Ende: Cardinal;
{$ELSE}
var
  Gesendet, n: Integer;
{$ENDIF}
begin
  if not FAktiv then
    Exit(RohSenden(Daten));
  {$IFDEF MSWINDOWS}
  Result := True;
  i := 1;
  while i <= Length(Daten) do
  begin
    Menge := Length(Daten) - i + 1;
    if Menge > Integer(FGroessen.cbMaximumMessage) then
      Menge := Integer(FGroessen.cbMaximumMessage);
    SetLength(Paket, FGroessen.cbHeader + Cardinal(Menge) + FGroessen.cbTrailer);
    FillChar(Paket[1], Length(Paket), 0);
    Move(Daten[i], Paket[FGroessen.cbHeader + 1], Menge);
    Buf[0].cbBuffer := FGroessen.cbHeader;
    Buf[0].BufferType := SECBUFFER_STREAM_HEADER;
    Buf[0].pvBuffer := @Paket[1];
    Buf[1].cbBuffer := Menge;
    Buf[1].BufferType := SECBUFFER_DATA;
    Buf[1].pvBuffer := @Paket[FGroessen.cbHeader + 1];
    Buf[2].cbBuffer := FGroessen.cbTrailer;
    Buf[2].BufferType := SECBUFFER_STREAM_TRAILER;
    Buf[2].pvBuffer := @Paket[FGroessen.cbHeader + Cardinal(Menge) + 1];
    Buf[3].cbBuffer := 0;
    Buf[3].BufferType := SECBUFFER_EMPTY;
    Buf[3].pvBuffer := nil;
    Desc.ulVersion := 0;
    Desc.cBuffers := 4;
    Desc.pBuffers := @Buf[0];
    Status := EncryptMessage(@FKontext, 0, @Desc, 0);
    if Status = SEC_I_RENEGOTIATE then
    begin
      if not Nachverhandeln('', FHinweis) then
        Exit(False);
      Status := EncryptMessage(@FKontext, 0, @Desc, 0);
    end;
    if Status <> SEC_E_OK then
    begin
      FHinweis := SchannelFehler(Status);
      Exit(False);
    end;
    Kopf := Buf[0].cbBuffer;
    DatenLaenge := Buf[1].cbBuffer;
    Ende := Buf[2].cbBuffer;
    if not RohSenden(Copy(Paket, 1, Kopf + DatenLaenge + Ende)) then
      Exit(False);
    Inc(i, Menge);
  end;
  {$ELSE}
  Gesendet := 0;
  Result := True;
  while Gesendet < Length(Daten) do
  begin
    n := FnWrite(FSsl, @Daten[Gesendet + 1], Length(Daten) - Gesendet);
    if n <= 0 then
      Exit(False);
    Inc(Gesendet, n);
  end;
  {$ENDIF}
end;

procedure TKanal.Schliessen;
begin
  {$IFDEF MSWINDOWS}
  if FKontextDa then
    DeleteSecurityContext(@FKontext);
  if FCredDa then
    FreeCredentialsHandle(@FCred);
  FKontextDa := False;
  FCredDa := False;
  {$ELSE}
  if FSsl <> nil then
  begin
    if Assigned(FnShutdown) then
      FnShutdown(FSsl);
    if Assigned(FnSslFree) then
      FnSslFree(FSsl);
    FSsl := nil;
  end;
  if FCtx <> nil then
  begin
    if Assigned(FnCtxFree) then
      FnCtxFree(FCtx);
    FCtx := nil;
  end;
  {$ENDIF}
  if FSock <> nil then
    FreeAndNil(FSock);
  FAktiv := False;
end;

destructor TKanal.Destroy;
begin
  Schliessen;
  inherited Destroy;
end;

function SmtpAntwort(Kanal: TKanal; out Code: Integer; out Text: string): Boolean;
var
  Zeile: string;
begin
  Text := '';
  Code := 0;
  Result := False;
  repeat
    if not Kanal.Zeile(Zeile) then
      Exit(False);
    if Length(Zeile) < 3 then
      Exit(False);
    Code := StrToIntDef(Copy(Zeile, 1, 3), 0);
    if Text <> '' then
      Text := Text + ' ';
    if Length(Zeile) > 4 then
      Text := Text + Copy(Zeile, 5, MaxInt)
    else
      Text := Text + Zeile;
    Result := True;
  until (Length(Zeile) < 4) or (Zeile[4] <> '-');
end;

function SmtpBefehl(Kanal: TKanal; const Befehl: string; out Code: Integer;
  out Text, Fehler: string): Boolean;
begin
  Result := False;
  if not Kanal.Senden(Utf8(Befehl + #13#10)) then
  begin
    if Kanal.FHinweis <> '' then
      Fehler := Kanal.FHinweis
    else
      Fehler := 'Der Server ist nicht erreichbar.';
    Exit;
  end;
  if not SmtpAntwort(Kanal, Code, Text) then
  begin
    if Kanal.FHinweis <> '' then
      Fehler := Kanal.FHinweis
    else
      Fehler := 'Der Server antwortet nicht.';
    Exit;
  end;
  Result := True;
end;

function AuthLogin(Kanal: TKanal; const Benutzer, Passwort: string;
  out Fehler: string): Boolean;
var
  Code: Integer;
  Text: string;
begin
  Result := False;
  if not SmtpBefehl(Kanal, 'AUTH LOGIN', Code, Text, Fehler) then
    Exit;
  if Code <> 334 then
  begin
    if not SmtpBefehl(Kanal, 'AUTH PLAIN ' + string(Base64(
      Utf8(#0 + Benutzer + #0 + Passwort))), Code, Text, Fehler) then
      Exit;
    if Code <> 235 then
      Fehler := 'Der Mailserver meldet: ' + Text;
    Exit(Code = 235);
  end;
  if not SmtpBefehl(Kanal, string(Base64(Utf8(Benutzer))), Code, Text, Fehler) then
    Exit;
  if Code <> 334 then
  begin
    Fehler := 'Der Mailserver meldet: ' + Text;
    Exit;
  end;
  if not SmtpBefehl(Kanal, string(Base64(Utf8(Passwort))), Code, Text, Fehler) then
    Exit;
  if Code <> 235 then
  begin
    Fehler := 'Anmeldung abgelehnt (Benutzername/Passwort prüfen).';
    Exit;
  end;
  Result := True;
end;

function SmtpVorbereiten(Kanal: TKanal; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort, EhloName: string; out Fehler: string): Boolean;
var
  Code: Integer;
  Text: string;
begin
  Result := False;
  if not SmtpAntwort(Kanal, Code, Text) then
  begin
    if Kanal.FHinweis <> '' then
      Fehler := Kanal.FHinweis
    else
      Fehler := 'Der Server antwortet nicht.';
    Exit;
  end;
  if Code <> 220 then
  begin
    Fehler := 'Der Mailserver meldet: ' + Text;
    Exit;
  end;
  if not SmtpBefehl(Kanal, 'EHLO ' + EhloName, Code, Text, Fehler) then
    Exit;
  if Code <> 250 then
  begin
    Fehler := 'Der Mailserver meldet: ' + Text;
    Exit;
  end;
  if Sicherheit = msStartTls then
  begin
    if not SmtpBefehl(Kanal, 'STARTTLS', Code, Text, Fehler) then
      Exit;
    if Code <> 220 then
    begin
      Fehler := 'Der Mailserver meldet: ' + Text;
      Exit;
    end;
    if not Kanal.Sichern(Fehler) then
      Exit;
    if not SmtpBefehl(Kanal, 'EHLO ' + EhloName, Code, Text, Fehler) then
      Exit;
    if Code <> 250 then
    begin
      Fehler := 'Der Mailserver meldet: ' + Text;
      Exit;
    end;
  end;
  if not AuthLogin(Kanal, Benutzer, Passwort, Fehler) then
    Exit;
  Result := True;
end;

function FalschVerschluesselt(Port: Integer; Sicherheit: TMailSicherheit): Boolean;
begin
  Result := ((Sicherheit = msSsl) and ((Port = 587) or (Port = 143))) or
    ((Sicherheit = msStartTls) and ((Port = 465) or (Port = 993)));
end;

function KanalAuf(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  out Kanal: TKanal; out Fehler: string): Boolean;
begin
  Kanal := nil;
  if FalschVerschluesselt(Port, Sicherheit) then
  begin
    Fehler := 'Verschlüsselung passt nicht zum Port – bei 465/993 SSL/TLS, bei 587/143 STARTTLS wählen.';
    Exit(False);
  end;
  Kanal := TKanal.Create;
  Result := Kanal.Oeffnen(Host, Port, Fehler);
  if Result and (Sicherheit = msSsl) then
    Result := Kanal.Sichern(Fehler);
  if not Result then
    FreeAndNil(Kanal);
end;

function FehlerEinordnen(Port: Integer; Sicherheit: TMailSicherheit;
  const Fehler, Passwort, Benutzer: string): string;
const
  Hinweis = 'Verschlüsselung passt nicht zum Port – bei 465/993 SSL/TLS, bei 587/143 STARTTLS wählen.';
begin
  Result := GeheimRaus(Fehler, Passwort);
  Result := GeheimRaus(Result, Benutzer);
  if Result = '' then
    Exit;
  if (Pos('nicht gefunden', Result) > 0) or (Pos('Port antwortet nicht', Result) > 0) or
    (Pos('Anmeldung abgelehnt', Result) > 0) or (Pos('Zertifikat', Result) > 0) then
    Exit;
  if FalschVerschluesselt(Port, Sicherheit) then
    Result := Hinweis;
end;

function SmtpPruefen(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort: string; out Fehler: string): Boolean;
var
  Kanal: TKanal;
  Code: Integer;
  Text: string;
begin
  Result := False;
  Fehler := '';
  Kanal := nil;
  try
    if not KanalAuf(Host, Port, Sicherheit, Kanal, Fehler) then
      Exit;
    if not SmtpVorbereiten(Kanal, Sicherheit, Benutzer, Passwort, 'planlos', Fehler) then
      Exit;
    SmtpBefehl(Kanal, 'QUIT', Code, Text, Fehler);
    Fehler := '';
    Result := True;
  finally
    Kanal.Free;
    Fehler := FehlerEinordnen(Port, Sicherheit, Fehler, Passwort, Benutzer);
  end;
end;

function ImapBis(Kanal: TKanal; const Tag: string; out Text: string): Boolean;
var
  Zeile: string;
begin
  Text := '';
  Result := False;
  repeat
    if not Kanal.Zeile(Zeile) then
      Exit(False);
    Text := Zeile;
  until Copy(Zeile, 1, Length(Tag) + 1) = Tag + ' ';
  Result := Pos(' OK', UpperCase(Zeile)) > 0;
end;

function ImapQuote(const Text: string): RawByteString;
var
  i: Integer;
  Rein: string;
begin
  Rein := '';
  for i := 1 to Length(Text) do
    if Text[i] = '\' then
      Rein := Rein + '\\'
    else if Text[i] = '"' then
      Rein := Rein + '\"'
    else if (Text[i] <> #10) and (Text[i] <> #13) then
      Rein := Rein + Text[i];
  Result := '"' + Utf8(Rein) + '"';
end;

function ImapPruefen(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort: string; out Fehler: string): Boolean;
var
  Kanal: TKanal;
  Zeile, Text: string;
begin
  Result := False;
  Fehler := '';
  Kanal := nil;
  try
    if not KanalAuf(Host, Port, Sicherheit, Kanal, Fehler) then
      Exit;
    if not Kanal.Zeile(Zeile) then
    begin
      Fehler := 'Der Server antwortet nicht.';
      Exit;
    end;
    if Sicherheit = msStartTls then
    begin
      if not Kanal.Senden(Utf8('A1 STARTTLS'#13#10)) then
      begin
        Fehler := 'Der Server ist nicht erreichbar.';
        Exit;
      end;
      if not ImapBis(Kanal, 'A1', Text) then
      begin
        Fehler := 'Der Mailserver unterstützt kein STARTTLS.';
        Exit;
      end;
      if not Kanal.Sichern(Fehler) then
        Exit;
    end;
    if not Kanal.Senden('A2 LOGIN ' + ImapQuote(Benutzer) + ' ' + ImapQuote(Passwort) +
      #13#10) then
    begin
      Fehler := 'Der Server ist nicht erreichbar.';
      Exit;
    end;
    if not ImapBis(Kanal, 'A2', Text) then
    begin
      Fehler := 'Anmeldung abgelehnt (Benutzername/Passwort prüfen).';
      Exit;
    end;
    Kanal.Senden(Utf8('A3 LOGOUT'#13#10));
    Result := True;
  finally
    Kanal.Free;
    Fehler := FehlerEinordnen(Port, Sicherheit, Fehler, Passwort, Benutzer);
  end;
end;

function AnhangArt(const Name: string): string;
begin
  if LowerCase(ExtractFileExt(Name)) = '.xml' then
    Result := 'application/xml'
  else if LowerCase(ExtractFileExt(Name)) = '.pdf' then
    Result := 'application/pdf'
  else
    Result := 'application/octet-stream';
end;

function NachrichtBauen(const VonAdresse, VonName, An, Betreff, Text, AnhangName: string;
  const Anhang: RawByteString): RawByteString;
var
  Grenze, KopfVon, Name: string;
  Koerper: RawByteString;
begin
  Grenze := 'planlos_' + IntToHex(GetTickCount64, 8) + IntToHex(Random(MaxInt), 6);
  if Trim(VonName) = '' then
    KopfVon := KopfRein(VonAdresse)
  else
    KopfVon := KodiereKopf(VonName) + ' <' + KopfRein(VonAdresse) + '>';
  Name := KopfRein(AnhangName);
  if Name = '' then
    Name := 'anhang.pdf';
  Koerper :=
    Utf8('From: ' + KopfVon + #13#10 +
      'To: ' + KopfRein(An) + #13#10 +
      'Subject: ' + KodiereKopf(Betreff) + #13#10 +
      'Date: ' + MailDatum + #13#10 +
      'Message-ID: <' + IntToStr(GetTickCount64) + '.' + IntToStr(Random(100000)) +
      '@' + DomainVon(VonAdresse) + '>' + #13#10 +
      'MIME-Version: 1.0' + #13#10 +
      'Content-Type: multipart/mixed; boundary="' + Grenze + '"' + #13#10 +
      #13#10 +
      '--' + Grenze + #13#10 +
      'Content-Type: text/plain; charset=UTF-8' + #13#10 +
      'Content-Transfer-Encoding: base64' + #13#10 + #13#10) +
    Base64Zeilen(Utf8(Text)) +
    Utf8('--' + Grenze + #13#10 +
      'Content-Type: ' + AnhangArt(Name) + #13#10 +
      'Content-Transfer-Encoding: base64' + #13#10 +
      'Content-Disposition: attachment; filename="' + Name + '"' + #13#10 + #13#10) +
    Base64Zeilen(Anhang) +
    Utf8('--' + Grenze + '--' + #13#10);
  Result := Koerper;
end;

function Stopfen(const Nachricht: RawByteString): RawByteString;
var
  i, Start: Integer;
  Zeile: RawByteString;
begin
  Result := '';
  Start := 1;
  for i := 1 to Length(Nachricht) do
    if Nachricht[i] = #10 then
    begin
      Zeile := Copy(Nachricht, Start, i - Start);
      if (Zeile <> '') and (Zeile[Length(Zeile)] = #13) then
        SetLength(Zeile, Length(Zeile) - 1);
      if (Zeile <> '') and (Zeile[1] = '.') then
        Zeile := '.' + Zeile;
      Result := Result + Zeile + #13#10;
      Start := i + 1;
    end;
  if Start <= Length(Nachricht) then
  begin
    Zeile := Copy(Nachricht, Start, MaxInt);
    if (Zeile <> '') and (Zeile[1] = '.') then
      Zeile := '.' + Zeile;
    Result := Result + Zeile + #13#10;
  end;
end;

function SmtpSenden(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort, VonAdresse, VonName, An, Betreff, Text, AnhangName: string;
  const Anhang: RawByteString; out Fehler: string): Boolean;
var
  Kanal: TKanal;
  Code: Integer;
  Antwort, Empfaenger: string;
  Daten: RawByteString;
begin
  Result := False;
  Fehler := '';
  Empfaenger := Trim(An);
  if not AdresseGueltig(Trim(VonAdresse)) then
  begin
    Fehler := 'Die Absenderadresse im Postfach ist ungültig.';
    Exit;
  end;
  if not AdresseGueltig(Empfaenger) then
  begin
    Fehler := 'Die Empfängeradresse ist ungültig.';
    Exit;
  end;
  if Trim(Benutzer) = '' then
  begin
    Fehler := 'Im Postfach fehlt der Benutzername.';
    Exit;
  end;
  Kanal := nil;
  try
    if not KanalAuf(Host, Port, Sicherheit, Kanal, Fehler) then
      Exit;
    if not SmtpVorbereiten(Kanal, Sicherheit, Benutzer, Passwort,
      DomainVon(VonAdresse), Fehler) then
      Exit;
    if not SmtpBefehl(Kanal, 'MAIL FROM:<' + Trim(VonAdresse) + '>', Code, Antwort, Fehler) then
      Exit;
    if Code <> 250 then
    begin
      Fehler := 'Der Mailserver meldet: ' + Antwort;
      Exit;
    end;
    if not SmtpBefehl(Kanal, 'RCPT TO:<' + Empfaenger + '>', Code, Antwort, Fehler) then
      Exit;
    if (Code <> 250) and (Code <> 251) then
    begin
      Fehler := 'Der Mailserver meldet: ' + Antwort;
      Exit;
    end;
    if not SmtpBefehl(Kanal, 'DATA', Code, Antwort, Fehler) then
      Exit;
    if Code <> 354 then
    begin
      Fehler := 'Der Mailserver meldet: ' + Antwort;
      Exit;
    end;
    Daten := Stopfen(NachrichtBauen(Trim(VonAdresse), VonName, Empfaenger, Betreff, Text,
      AnhangName, Anhang));
    if not Kanal.Senden(Daten + '.' + #13#10) then
    begin
      Fehler := 'Die Nachricht konnte nicht übertragen werden.';
      Exit;
    end;
    if not SmtpAntwort(Kanal, Code, Antwort) then
    begin
      Fehler := 'Der Server antwortet nicht.';
      Exit;
    end;
    if Code <> 250 then
    begin
      Fehler := 'Der Mailserver meldet: ' + Antwort;
      Exit;
    end;
    SmtpBefehl(Kanal, 'QUIT', Code, Antwort, Fehler);
    Fehler := '';
    Result := True;
  finally
    Kanal.Free;
    Fehler := FehlerEinordnen(Port, Sicherheit, Fehler, Passwort, Benutzer);
  end;
end;

function LiteralLaenge(const Zeile: string): Integer;
var
  Anfang, Ende: Integer;
begin
  Result := -1;
  Anfang := Pos('{', Zeile);
  Ende := Pos('}', Zeile);
  if (Anfang > 0) and (Ende > Anfang) then
    Result := StrToIntDef(Copy(Zeile, Anfang + 1, Ende - Anfang - 1), -1);
end;

function ImapKommando(Kanal: TKanal; const Tag, Befehl: string; out Antwort: RawByteString;
  Zeilen: TStrings; out Fehler: string): Boolean;
var
  Zeile: string;
  Brocken: RawByteString;
  Laenge: Integer;
begin
  Result := False;
  Antwort := '';
  if Zeilen <> nil then
    Zeilen.Clear;
  if not Kanal.Senden(Utf8(Tag + ' ' + Befehl + #13#10)) then
  begin
    Fehler := 'Der Server ist nicht erreichbar.';
    Exit;
  end;
  while True do
  begin
    if not Kanal.Zeile(Zeile) then
    begin
      Fehler := 'Der Server antwortet nicht.';
      Exit;
    end;
    Laenge := LiteralLaenge(Zeile);
    if Laenge >= 0 then
    begin
      if not Kanal.Bytes(Laenge, Brocken) then
      begin
        Fehler := 'Der Server antwortet nicht.';
        Exit;
      end;
      Antwort := Antwort + Brocken;
      Continue;
    end;
    if Copy(Zeile, 1, Length(Tag) + 1) = Tag + ' ' then
    begin
      if Pos(' OK', UpperCase(Zeile)) = 0 then
        Fehler := 'Der Mailserver hat die Abfrage abgelehnt.';
      Exit(Pos(' OK', UpperCase(Zeile)) > 0);
    end;
    if Zeilen <> nil then
      Zeilen.Add(Zeile);
  end;
end;

function KopfWert(const Roh: RawByteString; const Name: string): string;
var
  Text, Zeile, Rest: string;
  i: Integer;
begin
  Result := '';
  Text := RohAlsText(Roh);
  Rest := Text;
  while Rest <> '' do
  begin
    i := Pos(#10, Rest);
    if i = 0 then
    begin
      Zeile := Rest;
      Rest := '';
    end
    else
    begin
      Zeile := Copy(Rest, 1, i - 1);
      Delete(Rest, 1, i);
    end;
    if (Zeile <> '') and (Zeile[Length(Zeile)] = #13) then
      Delete(Zeile, Length(Zeile), 1);
    if LowerCase(Copy(Zeile, 1, Length(Name) + 1)) = LowerCase(Name) + ':' then
    begin
      Result := Trim(Copy(Zeile, Length(Name) + 2, MaxInt));
      if (Length(Result) >= 2) and (Result[1] = '<') and (Result[Length(Result)] = '>') then
        Result := Copy(Result, 2, Length(Result) - 2);
      Exit;
    end;
  end;
end;

function BekanntIst(Bekannt: TStrings; const Id: string): Boolean;
begin
  Result := (Bekannt <> nil) and (Id <> '') and (Bekannt.IndexOf(Id) >= 0);
end;

function SuchUid(const Zeilen: TStrings): TStringList;
var
  i, p: Integer;
  Rest, Wort: string;
begin
  Result := TStringList.Create;
  for i := 0 to Zeilen.Count - 1 do
    if Copy(UpperCase(Zeilen[i]), 1, 8) = '* SEARCH' then
    begin
      Rest := Trim(Copy(Zeilen[i], 9, MaxInt));
      while Rest <> '' do
      begin
        p := Pos(' ', Rest);
        if p = 0 then
        begin
          Wort := Rest;
          Rest := '';
        end
        else
        begin
          Wort := Copy(Rest, 1, p - 1);
          Delete(Rest, 1, p);
        end;
        if Wort <> '' then
          Result.Add(Wort);
      end;
    end;
end;

function ImapBriefe(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  const Benutzer, Passwort: string; Bekannt: TStrings; out Briefe: TMailRohListe;
  out Fehler: string): Boolean;
var
  Kanal: TKanal;
  Antwort: RawByteString;
  Zeile, Id: string;
  Zeilen, Nummern: TStringList;
  i, Von: Integer;
begin
  Result := False;
  Fehler := '';
  SetLength(Briefe, 0);
  Zeilen := TStringList.Create;
  Nummern := nil;
  Kanal := nil;
  try
    if not KanalAuf(Host, Port, Sicherheit, Kanal, Fehler) then
      Exit;
    if not Kanal.Zeile(Zeile) then
    begin
      Fehler := 'Der Server antwortet nicht.';
      Exit;
    end;
    if Sicherheit = msStartTls then
    begin
      if not ImapKommando(Kanal, 'A1', 'STARTTLS', Antwort, nil, Fehler) then
      begin
        if Fehler = '' then
          Fehler := 'Der Mailserver unterstützt kein STARTTLS.';
        Exit;
      end;
      if not Kanal.Sichern(Fehler) then
        Exit;
    end;
    if not Kanal.Senden('A2 LOGIN ' + ImapQuote(Benutzer) + ' ' + ImapQuote(Passwort) +
      #13#10) then
    begin
      Fehler := 'Der Server ist nicht erreichbar.';
      Exit;
    end;
    if not ImapBis(Kanal, 'A2', Zeile) then
    begin
      Fehler := 'Anmeldung abgelehnt (Benutzername/Passwort prüfen).';
      Exit;
    end;
    if not ImapKommando(Kanal, 'A3', 'SELECT INBOX', Antwort, nil, Fehler) then
      Exit;
    if not ImapKommando(Kanal, 'A4', 'UID SEARCH ALL', Antwort, Zeilen, Fehler) then
      Exit;
    Nummern := SuchUid(Zeilen);
    Von := 0;
    if Nummern.Count > 40 then
      Von := Nummern.Count - 40;
    for i := Von to Nummern.Count - 1 do
    begin
      if not ImapKommando(Kanal, 'H' + IntToStr(i),
        'UID FETCH ' + Nummern[i] + ' (BODY.PEEK[HEADER.FIELDS (MESSAGE-ID)])',
        Antwort, nil, Fehler) then
        Exit;
      Id := KopfWert(Antwort, 'Message-ID');
      if Id = '' then
        Id := 'uid:' + Nummern[i];
      if BekanntIst(Bekannt, Id) then
        Continue;
      if not ImapKommando(Kanal, 'B' + IntToStr(i),
        'UID FETCH ' + Nummern[i] + ' BODY.PEEK[]', Antwort, nil, Fehler) then
        Exit;
      SetLength(Briefe, Length(Briefe) + 1);
      Briefe[High(Briefe)].Id := Id;
      Briefe[High(Briefe)].Inhalt := Antwort;
    end;
    Kanal.Senden(Utf8('A9 LOGOUT'#13#10));
    Result := True;
  finally
    Zeilen.Free;
    Nummern.Free;
    Kanal.Free;
    Fehler := FehlerEinordnen(Port, Sicherheit, Fehler, Passwort, Benutzer);
  end;
end;

function MailGruss(const Host: string; Port: Integer; Sicherheit: TMailSicherheit;
  out Gruss, Fehler: string): Boolean;
var
  Kanal: TKanal;
  Code: Integer;
  Text, Zeile: string;
  Antwort: RawByteString;
  Zeilen: TStringList;
begin
  Result := False;
  Gruss := '';
  Fehler := '';
  Kanal := nil;
  Zeilen := TStringList.Create;
  try
    if not KanalAuf(Host, Port, Sicherheit, Kanal, Fehler) then
      Exit;
    if Sicherheit = msSsl then
    begin
      if not Kanal.Zeile(Gruss) then
      begin
        Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
        Exit;
      end;
      Result := Gruss <> '';
      Exit;
    end;
    if not Kanal.Zeile(Zeile) then
    begin
      Fehler := 'Port antwortet nicht (Port/Verschlüsselung prüfen).';
      Exit;
    end;
    Gruss := Zeile;
    if (Zeile <> '') and (Zeile[1] in ['0'..'9']) then
    begin
      if not SmtpBefehl(Kanal, 'EHLO planlos', Code, Text, Fehler) then
        Exit;
      if not SmtpBefehl(Kanal, 'STARTTLS', Code, Text, Fehler) then
        Exit;
      if Code <> 220 then
      begin
        Fehler := 'Verschlüsselung passt nicht zum Port – bei 465/993 SSL/TLS, bei 587/143 STARTTLS wählen.';
        Exit;
      end;
      if not Kanal.Sichern(Fehler) then
        Exit;
      if not SmtpBefehl(Kanal, 'EHLO planlos', Code, Text, Fehler) then
        Exit;
      Gruss := Text;
      Result := Code = 250;
    end
    else
    begin
      if not ImapKommando(Kanal, 'A1', 'STARTTLS', Antwort, nil, Fehler) then
        Exit;
      if not Kanal.Sichern(Fehler) then
        Exit;
      if not ImapKommando(Kanal, 'A2', 'CAPABILITY', Antwort, Zeilen, Fehler) then
        Exit;
      Gruss := Zeile;
      Result := True;
    end;
  finally
    Zeilen.Free;
    Kanal.Free;
    Fehler := FehlerEinordnen(Port, Sicherheit, Fehler, '', '');
  end;
end;

end.
