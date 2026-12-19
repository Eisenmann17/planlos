unit uki;

{ KI-Zugang. Der Schlüssel liegt nur in der lokalen Datenbank,
  nie im Belegart-Export und nie in einer Meldung.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils;

const
  KiSimulation = 'simulation';
  KiKeiner = 'keiner';
  KiXai = 'xai';
  KiXaiAdresse = 'https://api.x.ai/v1/chat/completions';
  KiXaiModell = 'grok-4.20-0309-non-reasoning';
  KiProgrammVersion = 'v0.32.8';

type
  TKiZugang = record
    Anbieter: string;
    Adresse: string;
    Modell: string;
    Schluessel: string;
  end;

function KiAnbieterNormal(const Wert: string): string;
function KiZugangLaden(out Zugang: TKiZugang): Boolean;
function KiZugangSpeichern(const Zugang: TKiZugang; out Fehler: string): Boolean;
{ Leere Anweisung ergibt keinen Text. Die Simulation beantwortet Hilfe-Fragen
  und nennt sonst Anweisung und Fenster. Jeder andere Anbieter bleibt lokal. }
function KiMeldung(const Anbieter, Herkunft, Anweisung: string): string;
{ Frage an xAI. Kontext ist der Fenstertext ohne Schlüssel und ohne Feldinhalte. }
function KiXaiFragen(const Zugang: TKiZugang; const Herkunft, Anweisung,
  Kontext: string): string;
function KiWissen: string;
{ Weg einer Auswahlliste, zum Beispiel Angebot > Feld Projekt > Projekt aussuchen. }
function KiAuswahlWeg(const Ort, Feld, Liste: string): string;

implementation

uses
  udatenbank, ukihilfe, ukihttp;

function Bereit: Boolean;
begin
  Result := (PlanlosDB <> nil) and PlanlosDB.Verbunden;
end;

function LeerZugang: TKiZugang;
begin
  Result := Default(TKiZugang);
  Result.Anbieter := KiSimulation;
end;

function KiAnbieterNormal(const Wert: string): string;
begin
  if LowerCase(Trim(Wert)) = KiSimulation then
    Result := KiSimulation
  else if (LowerCase(Trim(Wert)) = KiXai) or
          (LowerCase(Trim(Wert)) = 'xai (grok)') then
    Result := KiXai
  else
    Result := KiKeiner;
end;

function KiZugangLaden(out Zugang: TKiZugang): Boolean;
var
  Zeile: TStringList;
begin
  Zugang := LeerZugang;
  Result := False;
  if not Bereit then
    Exit;
  Zeile := TStringList.Create;
  try
    PlanlosDB.ErsteZeile(
      'SELECT anbieter, adresse, modell, schluessel FROM ki_zugang WHERE id = 1',
      nil, Zeile);
    if Zeile.Count = 0 then
      Exit;
    Zugang.Anbieter := KiAnbieterNormal(Zeile.Values['anbieter']);
    Zugang.Adresse := Zeile.Values['adresse'];
    Zugang.Modell := Zeile.Values['modell'];
    Zugang.Schluessel := Zeile.Values['schluessel'];
    Result := True;
  finally
    Zeile.Free;
  end;
end;

function KiZugangSpeichern(const Zugang: TKiZugang; out Fehler: string): Boolean;
var
  Parameter: TStringList;
begin
  Result := False;
  Fehler := '';
  if not Bereit then
  begin
    Fehler := 'Die Datenbank ist nicht geöffnet.';
    Exit;
  end;
  Parameter := TStringList.Create;
  try
    Parameter.Values['anbieter'] := KiAnbieterNormal(Zugang.Anbieter);
    Parameter.Values['adresse'] := Trim(Zugang.Adresse);
    Parameter.Values['modell'] := Trim(Zugang.Modell);
    Parameter.Values['schluessel'] := Zugang.Schluessel;
    if PlanlosDB.Ausfuehren(
      'UPDATE ki_zugang SET anbieter = :anbieter, adresse = :adresse, ' +
      'modell = :modell, schluessel = :schluessel WHERE id = 1', Parameter) < 1 then
      Fehler := 'Der KI-Zugang wurde nicht gespeichert.'
    else
      Result := True;
  finally
    Parameter.Free;
  end;
end;

function KiAuswahlWeg(const Ort, Feld, Liste: string): string;
begin
  Result := Trim(Ort);
  if Trim(Feld) <> '' then
  begin
    if Result <> '' then
      Result := Result + ' > ';
    Result := Result + 'Feld ' + Trim(Feld);
  end;
  if Trim(Liste) <> '' then
  begin
    if Result <> '' then
      Result := Result + ' > ';
    Result := Result + Trim(Liste);
  end;
end;

function KiMeldung(const Anbieter, Herkunft, Anweisung: string): string;
var
  Text: string;
begin
  Text := Trim(Anweisung);
  if Text = '' then
    Exit('');
  if KiAnbieterNormal(Anbieter) = KiSimulation then
  begin
    Result := KiHilfeAntwort(Herkunft, Text);
    if Result = '' then
      Result := 'Simulation: Anweisung „' + Text + '“ aus Fenster „' + Herkunft + '“.' +
        LineEnding + KiHilfeHinweis;
  end
  else if KiAnbieterNormal(Anbieter) = KiXai then
    Result := 'xAI (Grok) ist eingestellt.'
  else
    Result := 'Kein KI-Anbieter ist eingestellt.';
end;

function JsonMaske(const S: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    case S[i] of
      '"': Result := Result + '\"';
      '\': Result := Result + '\\';
      #8: Result := Result + '\b';
      #9: Result := Result + '\t';
      #10: Result := Result + '\n';
      #13: Result := Result + '\r';
    else
      if S[i] < ' ' then
        Result := Result + ' '
      else
        Result := Result + S[i];
    end;
end;

function JsonInhalt(const Roh: string): string;
var
  P, i: Integer;
  C: Char;
begin
  Result := '';
  P := Pos('"content"', Roh);
  if P = 0 then
    Exit;
  P := Pos(':', Copy(Roh, P, MaxInt));
  if P = 0 then
    Exit;
  { P ist relativ zum gefundenen Stück. Neu vom Anfang suchen. }
  P := Pos('"content"', Roh);
  i := P + Length('"content"');
  while (i <= Length(Roh)) and (Roh[i] <= ' ') do
    Inc(i);
  if (i > Length(Roh)) or (Roh[i] <> ':') then
    Exit;
  Inc(i);
  while (i <= Length(Roh)) and (Roh[i] <= ' ') do
    Inc(i);
  if (i > Length(Roh)) or (Roh[i] <> '"') then
    Exit;
  Inc(i);
  while i <= Length(Roh) do
  begin
    C := Roh[i];
    if C = '"' then
      Exit;
    if (C = '\') and (i < Length(Roh)) then
    begin
      Inc(i);
      case Roh[i] of
        'n': Result := Result + LineEnding;
        'r': ;
        't': Result := Result + #9;
        '"': Result := Result + '"';
        '\': Result := Result + '\';
        '/': Result := Result + '/';
        'u': if i + 4 <= Length(Roh) then
          begin
            Result := Result + '?';
            Inc(i, 4);
          end;
      else
        Result := Result + Roh[i];
      end;
    end
    else
      Result := Result + C;
    Inc(i);
  end;
end;

function KiWissen: string;
var
  Pfad: string;
  Liste: TStringList;
begin
  Result := '';
  Pfad := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) +
    'daten' + DirectorySeparator + 'ki-wissen.txt';
  if not FileExists(Pfad) then
    Pfad := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) +
      '..' + DirectorySeparator + 'daten' + DirectorySeparator + 'ki-wissen.txt';
  if FileExists(Pfad) then
  begin
    Liste := TStringList.Create;
    try
      Liste.LoadFromFile(Pfad);
      Result := Trim(Liste.Text);
    finally
      Liste.Free;
    end;
  end;
  if Result = '' then
    Result :=
      'Planlos ist ein Büroprogramm mit Belegformularen. ' +
      'Das Hauptfenster ist der Explorer. F10 speichert, ESC bricht ab, ' +
      'Strg+F6 öffnet die Fenstereinstellungen. ' +
      'Postfach und KI-Zugang stehen unter Einstellungen und sind nur für Admin. ' +
      'Schlüssel und Passwörter bleiben auf diesem PC.';
end;

function KiXaiFragen(const Zugang: TKiZugang; const Herkunft, Anweisung,
  Kontext: string): string;
var
  Adresse, Modell, SystemText, Rumpf, Antwort, Fehler, Inhalt: string;
begin
  if Trim(Zugang.Schluessel) = '' then
    Exit('Für xAI fehlt der Zugangsschlüssel. Bitte unter Einstellungen, KI-Zugang, eintragen.');
  Adresse := Trim(Zugang.Adresse);
  if Adresse = '' then
    Adresse := KiXaiAdresse;
  Modell := Trim(Zugang.Modell);
  if Modell = '' then
    Modell := KiXaiModell;
  SystemText :=
    'Du bist die Hilfe in Planlos. Antworte kurz, freundlich und praxisnah auf Deutsch. ' +
    'Stütze dich bei Fragen zum aktuellen Fenster auf den mitgeschickten Fenster-Kontext. ' +
    'Wenn der Nutzer ein Problem oder einen Fehler schildert, formuliere auf Wunsch eine knappe ' +
    'Fehlerbeschreibung mit Version, Fenster und Beobachtung. ' +
    'Erfinde nichts, was nicht im Planlos-Wissen oder im Fenster-Kontext steht. ' +
    'Führe keine Aktionen aus und verlange keine Schlüssel oder Passwörter.' +
    LineEnding + LineEnding + 'Planlos-Wissen:' + LineEnding + KiWissen +
    LineEnding + LineEnding + 'Fenster-Kontext:' + LineEnding + Kontext;
  Rumpf := '{"model":"' + JsonMaske(Modell) + '","messages":[' +
    '{"role":"system","content":"' + JsonMaske(SystemText) + '"},' +
    '{"role":"user","content":"' + JsonMaske(Trim(Anweisung)) + '"}]}';
  if not KiHttpPost(Adresse, Zugang.Schluessel, Rumpf, Antwort, Fehler) then
    Exit(Fehler);
  Inhalt := Trim(JsonInhalt(Antwort));
  if Inhalt = '' then
    Exit('Die Antwort von xAI war nicht lesbar.');
  if Trim(Zugang.Schluessel) <> '' then
    Inhalt := StringReplace(Inhalt, Zugang.Schluessel, '***', [rfReplaceAll]);
  Result := 'xAI (Grok)' + LineEnding +
    'Fenster: ' + Trim(Herkunft) + LineEnding + LineEnding + Inhalt;
end;

end.
