unit ukihilfe;

{ Erste Hilfe-Skills der KI-Simulation. Kein Netz, keine Aktion.
  Neue Skills kommen in KiHilfeAntwort dazu, die Erkennung bleibt getrennt.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

{ Leer, wenn die Anweisung zu keinem Hilfe-Skill gehört. }
function KiHilfeAntwort(const Herkunft, Anweisung: string): string;
function KiHilfeHinweis: string;

implementation

uses
  SysUtils;

function Falten(const S: string): string;
var
  i: Integer;
  T: string;
begin
  { Umlaute zuerst als ganze UTF-8-Zeichen ersetzen, danach nur ASCII behalten. }
  T := S;
  T := StringReplace(T, 'Ä', 'ae', [rfReplaceAll]);
  T := StringReplace(T, 'Ö', 'oe', [rfReplaceAll]);
  T := StringReplace(T, 'Ü', 'ue', [rfReplaceAll]);
  T := StringReplace(T, 'ä', 'ae', [rfReplaceAll]);
  T := StringReplace(T, 'ö', 'oe', [rfReplaceAll]);
  T := StringReplace(T, 'ü', 'ue', [rfReplaceAll]);
  T := StringReplace(T, 'ß', 'ss', [rfReplaceAll]);
  T := LowerCase(T);
  Result := '';
  for i := 1 to Length(T) do
    if ((T[i] >= 'a') and (T[i] <= 'z')) or ((T[i] >= '0') and (T[i] <= '9')) then
      Result := Result + T[i]
    else
      Result := Result + ' ';
  while Pos('  ', Result) > 0 do
    Result := StringReplace(Result, '  ', ' ', [rfReplaceAll]);
  Result := Trim(Result);
end;

function Abstand(const A, B: string): Integer;
var
  i, j, Kosten, Oben, Links, Schraeg: Integer;
  Zeile, Vorher: array of Integer;
begin
  SetLength(Vorher, Length(B) + 1);
  SetLength(Zeile, Length(B) + 1);
  for j := 0 to Length(B) do
    Vorher[j] := j;
  for i := 1 to Length(A) do
  begin
    Zeile[0] := i;
    for j := 1 to Length(B) do
    begin
      if A[i] = B[j] then
        Kosten := 0
      else
        Kosten := 1;
      Oben := Vorher[j] + 1;
      Links := Zeile[j - 1] + 1;
      Schraeg := Vorher[j - 1] + Kosten;
      Zeile[j] := Oben;
      if Links < Zeile[j] then
        Zeile[j] := Links;
      if Schraeg < Zeile[j] then
        Zeile[j] := Schraeg;
    end;
    Vorher := Copy(Zeile);
  end;
  Result := Vorher[Length(B)];
end;

function WortNah(const Text, Wort: string): Boolean;
var
  Rest, Teil: string;
  Grenze, P: Integer;
begin
  Result := False;
  if (Text = '') or (Wort = '') then
    Exit;
  if Pos(Wort, Text) > 0 then
    Exit(True);
  if Length(Wort) < 5 then
    Exit;
  if Length(Wort) >= 8 then
    Grenze := 2
  else
    Grenze := 1;
  Rest := Text + ' ';
  while Rest <> '' do
  begin
    P := Pos(' ', Rest);
    if P = 0 then
      Break;
    Teil := Copy(Rest, 1, P - 1);
    Delete(Rest, 1, P);
    if (Teil <> '') and (Abs(Length(Teil) - Length(Wort)) <= Grenze) and
       (Abstand(Teil, Wort) <= Grenze) then
      Exit(True);
  end;
end;

function Hat(const Text: string; const Worte: array of string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to High(Worte) do
    if WortNah(Text, Worte[i]) then
      Exit(True);
end;

function HatAlle(const Text: string; const Worte: array of string): Boolean;
var
  i: Integer;
begin
  Result := True;
  for i := 0 to High(Worte) do
    if not WortNah(Text, Worte[i]) then
      Exit(False);
end;

function FensterArt(const Herkunft: string): string;
var
  H: string;
begin
  H := Falten(Herkunft);
  if (Pos('einstellung', H) > 0) or (Pos('kaskad', H) > 0) then
    Result := 'einstellung'
  else if Pos('aussuchen', H) > 0 then
    Result := 'auswahl'
  else if (Pos('stueckliste', H) > 0) and (Pos('aendern', H) = 0) and
          (Pos('gruppe', H) = 0) then
    Result := 'stueckliste'
  else if Pos('beleg', H) > 0 then
    Result := 'beleg'
  else if (Pos('hauptfenster', H) > 0) or (Pos('explorer', H) > 0) then
    Result := 'haupt'
  else if (Pos('aendern', H) > 0) or (Pos('artikel', H) > 0) then
    Result := 'maske'
  else
    Result := 'liste';
end;

function FensterText(const Herkunft: string): string;
var
  Art, Weg: string;
begin
  Weg := Trim(Herkunft);
  if Weg = '' then
    Weg := 'dieses Fenster';
  Art := FensterArt(Herkunft);
  if Art = 'einstellung' then
    Result := 'Hier stellst du dieses Fenster ein: Stellung, Kaskadierung und, ' +
      'wo vorhanden, die Daten der Liste. F10 speichert, ESC bricht ab.'
  else if Art = 'auswahl' then
    Result := 'Diese Auswahlliste dient dazu, einen Eintrag zu suchen und zu übernehmen. ' +
      'Sie wurde über den Weg „' + Weg + '“ geöffnet. Enter oder der Knopf Übernehmen ' +
      'übernimmt die markierte Zeile, ESC bricht ab.'
  else if Art = 'stueckliste' then
    Result := 'Hier bearbeitest du eine Stückliste: Zeilen mit Artikel, Menge und Einheit. ' +
      'Aus einem Beleg kann die Stückliste in die Positionen übernommen werden.'
  else if Art = 'beleg' then
    Result := 'Hier schreibst du den Beleg: Kopf, Empfänger und Positionen. ' +
      'F10 speichert den Beleg, ESC schließt ihn.'
  else if Art = 'haupt' then
    Result := 'Das Hauptfenster ist der Explorer. Links wählst du die Belegart, ' +
      'rechts stehen die Belege. Unter Stammdaten liegen Kunden, Artikel und die übrigen Listen. ' +
      'Unter Einstellungen liegen Belegart, Fenstereinstellungen, Postfach und KI-Zugang.'
  else if Art = 'maske' then
    Result := 'Hier änderst oder erfasst du einen Stammdatensatz. ' +
      'F10 speichert, ESC bricht ab.'
  else
    Result := 'Diese Liste zeigt die Stammdaten zu „' + Weg + '“. ' +
      'Du kannst suchen, einen Satz neu anlegen, ändern oder löschen.';
  if (Pos('>', Herkunft) > 0) and (Art <> 'auswahl') then
    Result := Result + ' Geöffnet über „' + Weg + '“.';
end;

function TastenText(const Herkunft: string): string;
var
  Art: string;
begin
  Art := FensterArt(Herkunft);
  if Art = 'einstellung' then
    Result := 'F10 speichert die Einstellung. ESC bricht ab. ' +
      'Strg+F6 hat dieses Einstellungsfenster geöffnet.'
  else if Art = 'auswahl' then
    Result := 'Enter oder F10 übernimmt die markierte Zeile. ESC bricht ab. ' +
      'F2 legt neu an, F5 kopiert, F6 ändert, F8 löscht, soweit die Liste das erlaubt. ' +
      'Strg+F6 öffnet die Fenstereinstellungen.'
  else if Art = 'stueckliste' then
    Result := 'F2 legt eine Zeile an, F6 ändert, F8 löscht die Zeile, F4 wählt die Einheit. ' +
      'F10 speichert, ESC bricht ab. Strg+Pfeil verschiebt die Zeile. ' +
      'Strg+F6 öffnet die Fenstereinstellungen.'
  else if Art = 'beleg' then
    Result := 'F2 öffnet das Menü an der aktuellen Position. F5 kopiert, F6 ändert, ' +
      'F8 löscht, F3 öffnet die Ausgabe, F4 sucht. F10 speichert, ESC bricht ab. ' +
      'In der Spalte Opt. schaltet die Leertaste eine Position optional. ' +
      'Strg+Pfeil verschiebt die Position. Strg+F6 öffnet die Fenstereinstellungen.'
  else if Art = 'haupt' then
    Result := 'Im Explorer legt der Knopf Neu einen Beleg der gewählten Art an, ' +
      'ein Doppelklick öffnet die Zeile. Strg+F6 öffnet die Fenstereinstellungen des Hauptfensters. ' +
      'Die Reiter Stammdaten und Einstellungen führen zu den Listen und zu Postfach und KI-Zugang.'
  else if Art = 'maske' then
    Result := 'F10 speichert, ESC bricht ab. F4 öffnet eine Auswahlliste am Feld mit >. ' +
      'Strg+F6 öffnet die Fenstereinstellungen.'
  else
    Result := 'F2 legt neu an, F5 kopiert, F6 ändert, F8 löscht. ' +
      'Enter übernimmt in einer Auswahlliste. F10 schließt die Stammdatenliste bzw. übernimmt, ' +
      'wenn die Liste zur Auswahl geöffnet wurde. ESC schließt. ' +
      'Strg+F6 öffnet die Fenstereinstellungen.';
end;

function FunktionText(const Text: string): string;
begin
  Result := '';
  if Hat(Text, ['optional', 'opt']) or HatAlle(Text, ['position', 'optional']) then
    Result := 'Im Beleg die Position markieren und in der Spalte Opt. klicken ' +
      'oder die Leertaste drücken. Eine optionale Position erscheint kursiv. ' +
      'Steht sie noch nicht unten, fragt Planlos beim Speichern, ob sie nach unten soll.'
  else if Hat(Text, ['postfach', 'postfachs']) then
    Result := 'Im Hauptfenster den Reiter Einstellungen öffnen und Postfach wählen. ' +
      'Das darf nur ein Admin. Dort trägst du den Zugang für den E-Mail-Versand ein. ' +
      'Der Schlüssel bleibt auf diesem PC.'
  else if Hat(Text, ['kizugang', 'zugang']) and Hat(Text, ['ki', 'simulation', 'anbieter']) then
    Result := 'Im Hauptfenster den Reiter Einstellungen öffnen und KI-Zugang wählen. ' +
      'Das darf nur ein Admin. Anbieter sind Simulation und Keiner. ' +
      'Der Schlüssel bleibt lokal und wird nicht exportiert.'
  else if Hat(Text, ['kizugang']) or (Hat(Text, ['ki']) and Hat(Text, ['zugang', 'anbieter', 'simulation'])) then
    Result := 'Im Hauptfenster den Reiter Einstellungen öffnen und KI-Zugang wählen. ' +
      'Das darf nur ein Admin. Anbieter sind Simulation und Keiner. ' +
      'Der Schlüssel bleibt lokal und wird nicht exportiert.'
  else if Hat(Text, ['stueckliste', 'stuckliste', 'stuecklisten']) then
    Result := 'Im Beleg öffnet das Menü die Stückliste: aus den Stammdaten übernehmen ' +
      'oder eine neue Stückliste anlegen. Unter Stammdaten, Stücklisten, bearbeitest du die Stücklisten. ' +
      'Eine Stückliste fasst Artikel mit Menge zusammen.'
  else if Hat(Text, ['export']) and Hat(Text, ['belegart', 'belegarten', 'modulart']) then
    Result := 'Im Hauptfenster Einstellungen und dann Belegart öffnen. ' +
      'Die Belegart in der Liste wählen und exportieren, Taste F3. ' +
      'Die Datei endet auf .planlos-belegart. Schlüssel und Passwörter sind nicht darin.'
  else if Hat(Text, ['kaskad', 'kaskade', 'kaskadierung', 'fenstereinstellung',
    'fenstereinstellungen']) then
    Result := 'In dem Fenster Strg+F6 drücken. Im Reiter Fenster den Haken kaskadiert setzen ' +
      'und mit F10 speichern. Ohne Haken gelten Links, Oben, Breite und Höhe. ' +
      'Die gespeicherten Fenster stehen im Hauptfenster unter Einstellungen, Fenstereinstellungen.'
  else if Hat(Text, ['belegart']) and Hat(Text, ['einstell', 'fenster', 'wo']) then
    Result := 'Im Hauptfenster den Reiter Einstellungen öffnen und Belegart wählen. ' +
      'Dort steuerst du Fenster, Felder und erlaubte Funktionen einer Belegart.';
end;

function IstFensterfrage(const Text: string): Boolean;
begin
  Result := Hat(Text, ['hilfe']) or
    HatAlle(Text, ['was', 'hier']) or
    HatAlle(Text, ['wofuer', 'fenster']) or
    HatAlle(Text, ['wofuer', 'dieses']) or
    HatAlle(Text, ['was', 'fenster']) or
    (Pos('was mache ich', Text) > 0) or
    (Pos('was ist das', Text) > 0);
end;

function IstTastenfrage(const Text: string): Boolean;
begin
  Result := Hat(Text, ['taste', 'tasten', 'tastenbelegung', 'bedienung']) or
    HatAlle(Text, ['wie', 'neu']) or
    HatAlle(Text, ['wie', 'loesche']) or
    HatAlle(Text, ['wie', 'loeschen']) or
    HatAlle(Text, ['wie', 'speichere']) or
    HatAlle(Text, ['wie', 'speichern']) or
    HatAlle(Text, ['wie', 'anlegen']) or
    HatAlle(Text, ['welche', 'tasten']);
end;

function KiHilfeHinweis: string;
begin
  Result := 'Hilfe geht zu diesem Fenster, zu den Tasten und zu einer Funktion, ' +
    'zum Beispiel Postfach, KI-Zugang, Stückliste, optionale Position, ' +
    'Belegart exportieren oder Kaskadierung.';
end;

function KiHilfeAntwort(const Herkunft, Anweisung: string): string;
var
  Text, Art, Erklaerung, Weg: string;
begin
  Result := '';
  Text := Falten(Anweisung);
  if Text = '' then
    Exit;
  { Reihenfolge: zuerst die benannte Funktion, dann das Fenster, dann die Tasten.
    Ein neuer Skill wird hier vor dem bisherigen Simulationssatz eingehängt. }
  Erklaerung := FunktionText(Text);
  if Erklaerung <> '' then
    Art := 'Hilfe zu einer Funktion'
  else if IstTastenfrage(Text) and Hat(Text, ['taste', 'tasten', 'tastenbelegung',
    'bedienung', 'wie', 'welche']) then
  begin
    Art := 'Hilfe zu Tasten und Bedienung';
    Erklaerung := TastenText(Herkunft);
  end
  else if IstFensterfrage(Text) then
  begin
    Art := 'Hilfe zum aktuellen Fenster';
    Erklaerung := FensterText(Herkunft);
  end
  else if IstTastenfrage(Text) then
  begin
    Art := 'Hilfe zu Tasten und Bedienung';
    Erklaerung := TastenText(Herkunft);
  end
  else
    Exit;
  Weg := Trim(Herkunft);
  if Weg = '' then
    Weg := 'aktuelles Fenster';
  Result := 'Simulation' + LineEnding +
    'Fenster: ' + Weg + LineEnding +
    'Hilfe: ' + Art + LineEnding + LineEnding +
    Erklaerung;
end;

end.
