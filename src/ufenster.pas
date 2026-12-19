unit ufenster;

{ Kaskade ab dem Hauptfenster, Strg+F6, Alt+F6 und F10.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Grids, Menus;

procedure FensterMerken(Formular: TCustomForm; const Fenster, Kontext: string);
function GemerktesFenster(const Fenster, Kontext: string): TCustomForm;
procedure FensterAnwenden(Formular: TCustomForm);
procedure FensterStaffeln(Formular: TCustomForm);
{ Ein Schritt weiter als das Fenster, aus dem dieses geöffnet wurde. }
procedure FensterAnDenAufrufer(Formular: TCustomForm);
{ Untere Leiste eines Einstellungsfensters: ESC und abbrechen links,
  F10 und speichern rechts, gleicher Hintergrund wie die übrigen Leisten. }
procedure EinstellTastenleiste(Formular: TCustomForm; Abbrechen, Speichern: TButton);
{ Menü an der aktuellen Positionszeile, sonst an der Kaskade des nächsten Fensters. }
function MenueAnAktuellerZeile(Formular: TCustomForm): TPoint;
procedure SichtAnwenden(Formular: TCustomForm; const Fenster, Kontext: string);
{ Bild der Knopfleiste aus der Einstellung des Benutzers, sonst aus Allgemein. }
procedure KnopfleisteHintergrund(Leiste: TWinControl; Quelle: Integer;
  const Belegart: string);
procedure KnopfleistenQuelle(Formular: TCustomForm; Quelle: Integer;
  const Belegart: string);
{ Setzt den Fokus nur, wenn das Fenster sichtbar und bedienbar ist. }
procedure SicherFokus(Control: TWinControl);
{ Eine Zeile für die KI. Enter übergibt Herkunft und Text an VerarbeiteKiPrompt. }
procedure KiEingabeLeiste(Formular: TCustomForm; const Herkunft: string);
{ Suchzeile und Mikrofon gehören zusammen. Die Herkunft merkt sich das Fenster. }
procedure KiHerkunftSetzen(Formular: TCustomForm; Feld: TEdit; const Herkunft: string);
procedure VerarbeiteKiPrompt(const Herkunft, PromptText: string);
{ Nur so gekennzeichnete Panels sind Standard-F-Tastenleisten. }
const
  TastenleistenTag = 2410;
procedure TastenleisteKennzeichnen(Leiste: TWinControl);
{ Legt Beschriftung und Knopf in eine gemeinsame Gruppe und setzt sie.
  LinksFest lässt auch einen rechts verankerten Knopf an der genannten Stelle. }
procedure TastenknopfPlatz(Knopf: TButton; Schild: TLabel; Links, Breite: Integer;
  LinksFest: Boolean = False);
procedure KnopfgruppenRichten(Leiste: TWinControl);
{ Untere Zeile: erster Knopf links, letzter rechts, gleiche Ränder.
  Obere Zeile außen bündig darüber, die übrigen gleichmäßig dazwischen.
  PfeilA und PfeilB liegen unter AnkerA und AnkerB, sonst als Paar in der Mitte. }
procedure ZweiZeilenLegen(Oben, Unten: TWinControl;
  const ObenKnopf: array of TButton; const ObenSchild: array of TLabel;
  const UntenKnopf: array of TButton; const UntenSchild: array of TLabel;
  PfeilA, PfeilB, AnkerA, AnkerB: TButton; RechtsFrei: Integer = 0);
{ Erster Knopf links, letzter an LetzterLinks, die übrigen mit gleichem Abstand.
  Breite > 0 setzt dieselbe Breite für jeden sichtbaren Knopf. }
procedure KnopfreiheVerteilen(const Knoepfe: array of TButton;
  const Schilder: array of TLabel; ErsterLinks, LetzterLinks, Breite: Integer);
{ Weißes Schild „Strg“ mit einem gezeichneten Pfeil, wie in der Stückliste. }
function PfeilSchildErzeugen(Owner: TComponent; Hoch: Boolean): TLabel;
{ Wahr, wenn jede Beschriftung und ihr Knopf den Spalt wirklich haben. }
function LeistenSpaltOk(Leiste: TWinControl): Boolean;
{ Titelleistenfarbe aus Allgemein auf alle offenen Fenster legen. }
procedure TitelleistenAktualisieren;
{ Nach OK im Einstellfenster. Programmweite Werte gelten in allen Fenstern. }
procedure EinstellungenNeuAnwenden(Formular: TCustomForm);

type
  TKiKontext = record
    Formular: string;
    Datensatz: string;
  end;

{ Merkt Formular und offenen Datensatz. Der Mikrofon-Klick liest das. }
procedure KiKontextSetzen(Formular: TCustomForm; const Art, Datensatz: string);
function KiLetzterKontext: TKiKontext;
{ Scrollbares Lesefenster mit Kopieren und Schließen. }
procedure TextfensterZeigen(const Titel, Text: string; Links, Oben: Integer);
{ Zeigt das Fenster, lässt es prüfen und blendet es wieder aus.
  Wahr heißt: der Aufrufer soll nicht modal warten und nichts speichern. }
function FensterStattModal(Formular: TCustomForm): Boolean;

type
  TFensterTestBlick = procedure(Formular: TCustomForm);

var
  FensterTestBlick: TFensterTestBlick;

implementation

uses
  LCLType, Dialogs, Graphics, ExtCtrls, Types, Clipbrd, ubenutzer, udatenbank, ueinstellung,
  ufensterdaten, uki,
  {$IFDEF MSWINDOWS}
  dynlibs,
  {$ENDIF}
  ufenstereinstellung, ufensterprobe,
  ubeleg, umodulartfenster, uartikelwahl, ustuecklistefenster, usuche,
  ueinstellfenster, ubelegfenster;

type
  TFensterHaken = class
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Sichtbar(Sender: TObject; Formular: TCustomForm);
    procedure Aktiv(Sender: TObject; Formular: TCustomForm);
    procedure Weg(Sender: TObject; Formular: TCustomForm);
    procedure MikrofonKlick(Sender: TObject);
  end;

  TMerk = class
    Formular: TCustomForm;
    Fenster: string;
    Kontext: string;
  end;

  TKiAntwortForm = class(TForm)
    Memo: TMemo;
    procedure KopierenKlick(Sender: TObject);
  end;

  TKiStand = class
    Formular: TCustomForm;
    Art: string;
    Datensatz: string;
  end;

var
  Haken: TFensterHaken;
  Merker: TList;
  KiStaende: TList;
  KiGemerk: TKiKontext;
  Offen: Boolean;

function MerkSuchen(Formular: TCustomForm): TMerk;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Merker.Count - 1 do
    if TMerk(Merker[i]).Formular = Formular then
      Exit(TMerk(Merker[i]));
end;

procedure FensterMerken(Formular: TCustomForm; const Fenster, Kontext: string);
var
  Merk: TMerk;
begin
  if Formular = nil then
    Exit;
  Merk := MerkSuchen(Formular);
  if Merk = nil then
  begin
    Merk := TMerk.Create;
    Merk.Formular := Formular;
    Merker.Add(Merk);
  end;
  Merk.Fenster := Fenster;
  Merk.Kontext := Kontext;
end;

function GemerktesFenster(const Fenster, Kontext: string): TCustomForm;
var
  i: Integer;
  Merk: TMerk;
begin
  Result := nil;
  if Merker = nil then
    Exit;
  for i := Merker.Count - 1 downto 0 do
  begin
    Merk := TMerk(Merker[i]);
    if (Merk.Formular = nil) or (Merk.Fenster <> Fenster) then
      Continue;
    if (Kontext <> '') and (Merk.Kontext <> Kontext) then
      Continue;
    if not Merk.Formular.Visible then
      Continue;
    Exit(Merk.Formular);
  end;
end;

function Hauptform: TForm;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Screen.FormCount - 1 do
    if Screen.Forms[i].ClassName = 'THauptfenster' then
      Exit(Screen.Forms[i]);
end;

function MitteOderAnmeldung(Formular: TCustomForm): Boolean;
begin
  Result := (Formular.ClassName = 'THauptfenster') or
    (Formular.ClassName = 'TAnmeldeFenster');
end;

function StaffelZahl(Neu: TCustomForm): Integer;
var
  i, Zahl: Integer;
  Formular: TForm;
begin
  Zahl := 0;
  for i := 0 to Screen.FormCount - 1 do
  begin
    Formular := Screen.Forms[i];
    if (Formular = Neu) or not Formular.Visible then
      Continue;
    if MitteOderAnmeldung(Formular) then
      Continue;
    Inc(Zahl);
  end;
  Result := Zahl + 1;
end;

procedure SpaltenAnwenden(Formular: TCustomForm; const Sichtbar: string);
var
  i, k: Integer;
  Gitter: TStringGrid;
  Liste: string;
begin
  if Sichtbar = '' then
    Exit;
  Liste := ',' + Sichtbar + ',';
  for i := 0 to Formular.ComponentCount - 1 do
    if Formular.Components[i] is TStringGrid then
    begin
      Gitter := TStringGrid(Formular.Components[i]);
      for k := 0 to Gitter.ColCount - 1 do
        if Pos(',' + Gitter.Cells[k, 0] + ',', Liste) = 0 then
          Gitter.ColWidths[k] := 0
        else if Gitter.ColWidths[k] < 24 then
          Gitter.ColWidths[k] := 80;
      Exit;
    end;
end;

procedure FensterStaffeln(Formular: TCustomForm);
var
  Haupt: TForm;
  SchrittX, SchrittY, Index, StartX, StartY: Integer;
begin
  if Formular = nil then
    Exit;
  Haupt := Hauptform;
  SchrittX := KaskadenSchritt('schritt_links', 9);
  SchrittY := KaskadenSchritt('schritt_oben', 26);
  if KaskadeAktiv then
    Index := StaffelZahl(Formular)
  else
    Index := 1;
  Formular.Position := poDesigned;
  if not KaskadenStart('kaskade_links', StartX) then
  begin
    if Haupt <> nil then
      StartX := Haupt.Left
    else
      StartX := 24;
  end;
  if not KaskadenStart('kaskade_oben', StartY) then
  begin
    if Haupt <> nil then
      StartY := Haupt.Top
    else
      StartY := 24;
  end;
  Formular.SetBounds(StartX + Index * SchrittX, StartY + Index * SchrittY,
    Formular.Width, Formular.Height);
end;

procedure FensterAnDenAufrufer(Formular: TCustomForm);
var
  i: Integer;
  Aufruf: TCustomForm;
  SchrittX, SchrittY: Integer;
begin
  if Formular = nil then
    Exit;
  Aufruf := nil;
  for i := 0 to Screen.CustomFormZOrderCount - 1 do
  begin
    Aufruf := Screen.CustomFormsZOrdered[i];
    if (Aufruf = nil) or (Aufruf = Formular) or not Aufruf.Visible then
      Continue;
    if (Aufruf.ClassName = 'THauptfenster') or
       (Aufruf.ClassName = 'TAnmeldeFenster') then
      Continue;
    Break;
  end;
  if (Aufruf = nil) or (Aufruf = Formular) or not Aufruf.Visible or
     (Aufruf.ClassName = 'THauptfenster') or
     (Aufruf.ClassName = 'TAnmeldeFenster') then
  begin
    FensterStaffeln(Formular);
    Exit;
  end;
  SchrittX := KaskadenSchritt('schritt_links', 9);
  SchrittY := KaskadenSchritt('schritt_oben', 26);
  Formular.Position := poDesigned;
  Formular.SetBounds(Aufruf.Left + SchrittX, Aufruf.Top + SchrittY,
    Formular.Width, Formular.Height);
end;

procedure EinstellTastenleiste(Formular: TCustomForm; Abbrechen, Speichern: TButton);

  procedure Schild(Leiste: TWinControl; Links, Breite: Integer; const Text: string;
    Rechts: Boolean);
  var
    Beschriftung: TLabel;
  begin
    Beschriftung := TLabel.Create(Formular);
    Beschriftung.Parent := Leiste;
    Beschriftung.AutoSize := False;
    Beschriftung.Alignment := taCenter;
    Beschriftung.Layout := tlCenter;
    Beschriftung.Transparent := False;
    Beschriftung.ParentColor := False;
    Beschriftung.Color := clWhite;
    Beschriftung.Caption := Text;
    Beschriftung.Font.Color := clTeal;
    Beschriftung.Font.Height := -11;
    Beschriftung.Font.Name := 'MS Sans Serif';
    Beschriftung.ParentFont := False;
    Beschriftung.SetBounds(Links, 5, Breite, 14);
    if Rechts then
      Beschriftung.Anchors := [akTop, akRight];
  end;

var
  Unten: TPanel;
  Rechts: Integer;
begin
  if (Formular = nil) or (Abbrechen = nil) or (Speichern = nil) then
    Exit;
  Unten := TPanel.Create(Formular);
  Unten.Parent := Formular;
  Unten.Align := alBottom;
  Unten.Height := 49;
  Unten.BevelOuter := bvNone;
  Unten.Caption := '';
  TastenleisteKennzeichnen(Unten);
  Schild(Unten, 8, 92, 'ESC', False);
  Abbrechen.Parent := Unten;
  Abbrechen.SetBounds(8, 22, 92, 22);
  Abbrechen.Caption := 'abbrechen';
  Abbrechen.Cancel := True;
  Rechts := Formular.ClientWidth - 108;
  if Rechts < 120 then
    Rechts := 120;
  Schild(Unten, Rechts, 100, 'F10', True);
  Speichern.Parent := Unten;
  Speichern.Name := 'ButtonSpeichern';
  Speichern.SetBounds(Rechts, 22, 100, 22);
  Speichern.Anchors := [akTop, akRight];
  Speichern.Caption := 'speichern';
end;

procedure FensterAnwenden(Formular: TCustomForm);
var
  Merk: TMerk;
  Satz: TFensterSatz;
  Lage: TEinstellung;
  Neu: Boolean;
begin
  if (Formular = nil) or MitteOderAnmeldung(Formular) or
     (Formular.ClassName = 'TBelegfenster') then
    Exit;
  { Ein bewusst gesetztes Meldefenster bleibt am aufrufenden Fenster. }
  if (Formular.ClassName = 'TPromptDialog') and (Formular.Position = poDesigned) then
    Exit;
  if usuche.SuchfensterIstArtikelgruppe(Formular) then
  begin
    if usuche.SuchfensterGroesseFest(Formular) then
      usuche.SuchfensterLageFest(Formular)
    else
      FensterAnDenAufrufer(Formular);
    Exit;
  end;
  if Formular.ClassName = 'TGruppenFenster' then
  begin
    if EinstellungBereit(QArtikelgruppeMaske, BelegartHaupt, AktuellerBenutzer,
      Lage, Neu) and not Lage.Kaskadiert and (Lage.Breite > 40) and
      (Lage.Hoehe > 40) then
    begin
      Formular.Position := poDesigned;
      Formular.SetBounds(Lage.Links, Lage.Oben, Lage.Breite, Lage.Hoehe);
    end
    else
      FensterAnDenAufrufer(Formular);
    Exit;
  end;
  Merk := MerkSuchen(Formular);
  if Merk = nil then
    FensterMerken(Formular, Copy(Formular.ClassName, 2, 40), '');
  Merk := MerkSuchen(Formular);
  FensterSicher(Merk.Fenster, Merk.Kontext);
  if FensterWirksam(Merk.Fenster, Merk.Kontext, Satz) and (Satz.Breite > 40) and
     (Satz.Hoehe > 40) then
  begin
    Formular.Position := poDesigned;
    Formular.SetBounds(Satz.Links, Satz.Oben, Satz.Breite, Satz.Hoehe);
    SpaltenAnwenden(Formular, Satz.Spalten);
    Exit;
  end;
  FensterStaffeln(Formular);
end;

function MenueAnAktuellerZeile(Formular: TCustomForm): TPoint;
var
  i, Zeile: Integer;
  Gitter: TStringGrid;
  Rechteck: TRect;
  Haupt: TForm;
begin
  Result := Point(24, 24);
  if Formular = nil then
    Exit;
  for i := 0 to Formular.ComponentCount - 1 do
    if (Formular.Components[i] is TStringGrid) and
       (CompareText(Formular.Components[i].Name, 'GridPos') = 0) then
    begin
      Gitter := TStringGrid(Formular.Components[i]);
      Zeile := Gitter.Row;
      if Zeile < 1 then
        Zeile := 1;
      Rechteck := Gitter.CellRect(0, Zeile);
      if Rechteck.Bottom > Rechteck.Top then
        Result := Gitter.ClientToScreen(Point(Rechteck.Left + 4, Rechteck.Top))
      else
        Result := Gitter.ClientToScreen(Point(4, Gitter.DefaultRowHeight));
      Exit;
    end;
  Haupt := Hauptform;
  if Haupt <> nil then
    Result := Point(Haupt.Left + KaskadenSchritt('schritt_links', 9),
      Haupt.Top + KaskadenSchritt('schritt_oben', 26))
  else
    Result := Point(Formular.Left + 24, Formular.Top + 80);
end;

function MenueDesFensters(Formular: TCustomForm): TPopupMenu;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Formular.ComponentCount - 1 do
    if Formular.Components[i] is TPopupMenu then
      Exit(TPopupMenu(Formular.Components[i]));
end;

function SpaltenNamen(Formular: TCustomForm): TStringList;
var
  i, k: Integer;
  Gitter: TStringGrid;
begin
  Result := TStringList.Create;
  if Formular = nil then
    Exit;
  for i := 0 to Formular.ComponentCount - 1 do
    if Formular.Components[i] is TStringGrid then
    begin
      Gitter := TStringGrid(Formular.Components[i]);
      for k := 0 to Gitter.ColCount - 1 do
        if Gitter.Cells[k, 0] <> '' then
          Result.Add(Gitter.Cells[k, 0]);
      Exit;
    end;
end;

function EnterZumNaechsten(Formular: TCustomForm; Steuerung: TControl): Boolean;
begin
  Result := False;
  if (Formular = nil) or (Steuerung = nil) or not (Steuerung is TWinControl) then
    Exit;
  if (Steuerung is TCustomMemo) or (Steuerung is TCustomGrid) or
     (Steuerung is TButton) then
    Exit;
  if not ((Steuerung is TCustomEdit) or (Steuerung is TCustomComboBox) or
          (Steuerung is TCheckBox)) then
    Exit;
  if (Formular.ClassName = 'TAnmeldeFenster') or
     (Formular.ClassName = 'TRechnerFenster') or
     (Formular.ClassName = 'TDatumFenster') or
     (Formular.ClassName = 'TSuchfenster') or
     (Formular.ClassName = 'TBelegsuche') or
     (Formular.ClassName = 'TArtikelWahl') or
     (Formular.ClassName = 'THauptfenster') then
    Exit;
  Result := True;
end;

function MeldungErnst(const Fehler: string): Boolean;
var
  Klein: string;
begin
  Klein := LowerCase(Fehler);
  Result := (Fehler <> '') and (Pos('nicht gefunden', Klein) = 0) and
    (Pos('not found', Klein) = 0);
end;

function EinstellungsTitel(const Fenster, Kontext: string): string; forward;

procedure StellungOeffnen(Formular: TCustomForm; Admin: Boolean);
var
  Merk: TMerk;
  Satz: TFensterSatz;
  Namen: TStringList;
  Fehler: string;
begin
  if SucheEinstellen(Formular) then
    Exit;
  Merk := MerkSuchen(Formular);
  if Merk = nil then
    FensterMerken(Formular, Copy(Formular.ClassName, 2, 40), '');
  Merk := MerkSuchen(Formular);
  if Formular.ClassName = 'THauptfenster' then
  begin
    AllgemeinZeigen;
    Exit;
  end;
    if Merk.Fenster = 'beleg' then
    begin
      if not BelegartOeffnen(Merk.Kontext) then
        ShowMessage('Die Belegart wurde nicht gefunden.')
      else
        EinstellungenNeuAnwenden(Formular);
      Exit;
    end;
  if (Merk.Fenster = 'artikelwahl') and ArtikelwahlEinstellen(Formular) then
    Exit;
  if ((Merk.Fenster = 'stueckliste') or (Merk.Fenster = 'stuecklistewahl')) and
     StueckEinstellen(Formular) then
    Exit;
  FensterSicher(Merk.Fenster, Merk.Kontext);
  if not FensterLesen(Merk.Fenster, Merk.Kontext, Satz) then
  begin
    Satz.Fenster := Merk.Fenster;
    Satz.Kontext := Merk.Kontext;
    Satz.Links := Formular.Left;
    Satz.Oben := Formular.Top;
    Satz.Breite := Formular.Width;
    Satz.Hoehe := Formular.Height;
  end;
  Namen := SpaltenNamen(Formular);
  try
    Offen := True;
    if ufenstereinstellung.EinstellungenZeigen(EinstellungsTitel(Merk.Fenster, Merk.Kontext), Satz,
      Admin, Namen, Formular) then
      EinstellungenNeuAnwenden(Formular);
  finally
    Offen := False;
    Namen.Free;
  end;
end;

function EinstellungsTitel(const Fenster, Kontext: string): string;
begin
  if Fenster = 'beleg' then
    Result := 'Einstellungen für Beleg'
  else if Fenster = 'artikel' then
    Result := 'Einstellungen für Artikel'
  else if (Fenster = 'artikelwahl') and (Kontext = '') then
    Result := 'Einstellungen für Artikel aussuchen, Stammdaten'
  else if Fenster = 'artikelwahl' then
    Result := 'Einstellungen für Artikel aussuchen, Beleg'
  else if (Fenster = 'stuecklistewahl') and (Kontext = '') then
    Result := 'Einstellungen für Stückliste aussuchen, Stammdaten'
  else if Fenster = 'stuecklistewahl' then
    Result := 'Einstellungen für Stückliste aussuchen, Beleg'
  else if Fenster = 'stueckliste' then
    Result := 'Einstellungen für Stückliste ändern'
  else if Fenster = 'dbpflege' then
    Result := 'Einstellungen für Datenbankpflege'
  else if (Fenster = 'suche') and (Kontext = 'artikelgruppe') then
    Result := 'Einstellungen für Artikelgruppe aussuchen'
  else if (Fenster = 'nachschlage') and (Kontext = 'artikelgruppe') then
    Result := 'Einstellungen für Artikelgruppe ändern'
  else if (Fenster = 'suche') and (Kontext = 'stuecklistengruppe') then
    Result := 'Einstellungen für Stücklistengruppe aussuchen'
  else if (Fenster = 'nachschlage') and (Kontext = 'stuecklistengruppe') then
    Result := 'Einstellungen für Stücklistengruppe ändern'
  else if Fenster = 'suche' then
    Result := 'Einstellungen für ' + Kontext + ' aussuchen'
  else if Fenster = 'nachschlage' then
    Result := 'Einstellungen für ' + Kontext + ' ändern'
  else
    Result := 'Einstellungen für ' + Fenster;
end;

function ElementFuer(const Fenster, Kontrolle: string): string;
begin
  Result := '';
  if Fenster = 'beleg' then
  begin
    if Kontrolle = 'ButtonNeu' then Exit('neu');
    if Kontrolle = 'ButtonKopieren' then Exit('kopieren');
    if Kontrolle = 'ButtonAendern' then Exit('aendern');
    if Kontrolle = 'ButtonLoeschen' then Exit('loeschen');
    if Kontrolle = 'ButtonSuchen' then Exit('suchen');
    if Kontrolle = 'ButtonSpeichern' then Exit('speichern');
    if Kontrolle = 'ButtonAusgabe' then Exit('ausgabe');
    if (Kontrolle = 'MemoKopf') or (Kontrolle = 'LabelKopftext') then Exit('kopftext');
    if Kontrolle = 'PanelKi' then Exit('ki');
  end
  else if Fenster = 'artikelwahl' then
  begin
    if Kontrolle = 'ButtonNeu' then Exit('neu');
    if Kontrolle = 'ButtonAendern' then Exit('aendern');
    if Kontrolle = 'ButtonKopieren' then Exit('kopieren');
    if Kontrolle = 'ButtonLoeschen' then Exit('loeschen');
    if Kontrolle = 'ButtonGruppen' then Exit('gruppen');
  end
  else if Fenster = 'stuecklistewahl' then
  begin
    if Kontrolle = 'ButtonNeu' then Exit('neu');
    if Kontrolle = 'ButtonAendern' then Exit('aendern');
    if Kontrolle = 'ButtonKopieren' then Exit('kopieren');
    if Kontrolle = 'ButtonLoeschen' then Exit('loeschen');
    if Kontrolle = 'ButtonGruppen' then Exit('gruppen');
  end
  else if Fenster = 'dbpflege' then
  begin
    if Kontrolle = 'CheckBearbeiten' then Exit('bearbeiten');
  end
  else if Fenster = 'artikel' then
  begin
    if (Kontrolle = 'MemoPos') or (Kontrolle = 'LabelPositionstext') then
      Exit('positionstext');
    if Kontrolle = 'PanelKi' then Exit('ki');
    if Kontrolle = 'ButtonSpeichern' then Exit('speichern');
  end;
end;

procedure ZustandSetzen(Steuerung: TControl; const Zustand: string);
begin
  if Zustand = '' then
    Exit;
  if Zustand = 'unsichtbar' then
    Steuerung.Visible := False
  else if Zustand = 'ausgegraut' then
  begin
    Steuerung.Visible := True;
    Steuerung.Enabled := False;
  end
  else
    Steuerung.Visible := True;
end;

procedure SichtAnwenden(Formular: TCustomForm; const Fenster, Kontext: string);
var
  i: Integer;
  Element, Zustand: string;
  Steuerung: TControl;
begin
  if Formular = nil then
    Exit;
  FensterSicher(Fenster, Kontext);
  for i := 0 to Formular.ComponentCount - 1 do
  begin
    if not (Formular.Components[i] is TControl) then
      Continue;
    Steuerung := TControl(Formular.Components[i]);
    Element := ElementFuer(Fenster, Steuerung.Name);
    if Element = '' then
      Continue;
    Zustand := ElementZustand(Fenster, Kontext, Element);
    ZustandSetzen(Steuerung, Zustand);
  end;
end;

function KiStandSuchen(Formular: TCustomForm): TKiStand;
var
  i: Integer;
begin
  Result := nil;
  if (KiStaende = nil) or (Formular = nil) then
    Exit;
  for i := 0 to KiStaende.Count - 1 do
    if TKiStand(KiStaende[i]).Formular = Formular then
      Exit(TKiStand(KiStaende[i]));
end;

procedure KiKontextSetzen(Formular: TCustomForm; const Art, Datensatz: string);
var
  Stand: TKiStand;
begin
  if (Formular = nil) or (KiStaende = nil) then
    Exit;
  Stand := KiStandSuchen(Formular);
  if Stand = nil then
  begin
    Stand := TKiStand.Create;
    Stand.Formular := Formular;
    KiStaende.Add(Stand);
  end;
  Stand.Art := Art;
  Stand.Datensatz := Datensatz;
end;

function KiLetzterKontext: TKiKontext;
begin
  Result := KiGemerk;
end;

type
  TKiMerk = class(TComponent)
  public
    Herkunft: string;
    Feld: TEdit;
  end;

function KiMerkVon(Formular: TCustomForm): TKiMerk;
begin
  Result := nil;
  if (Formular <> nil) and (Formular.FindComponent('KiMerk') is TKiMerk) then
    Result := TKiMerk(Formular.FindComponent('KiMerk'));
end;

procedure KiHerkunftSetzen(Formular: TCustomForm; Feld: TEdit; const Herkunft: string);
var
  Merk: TKiMerk;
begin
  if Formular = nil then
    Exit;
  Merk := KiMerkVon(Formular);
  if Merk = nil then
  begin
    Merk := TKiMerk.Create(Formular);
    Merk.Name := 'KiMerk';
  end;
  Merk.Herkunft := Herkunft;
  Merk.Feld := Feld;
  { Der Komponentenname darf nicht als Suchtext stehen bleiben. }
  if (Feld <> nil) and (Feld.Text = 'EditKi') then
    Feld.Text := '';
end;

procedure TFensterHaken.MikrofonKlick(Sender: TObject);
var
  Formular: TCustomForm;
  Merk: TKiMerk;
  Feld: TEdit;
  Herkunft, Text: string;
begin
  Formular := nil;
  if Sender is TControl then
    Formular := GetParentForm(TControl(Sender));
  if Formular = nil then
    Exit;
  Merk := KiMerkVon(Formular);
  Feld := nil;
  Herkunft := '';
  if Merk <> nil then
  begin
    Feld := Merk.Feld;
    Herkunft := Merk.Herkunft;
  end;
  if (Feld = nil) and (Formular.FindComponent('EditKi') is TEdit) then
    Feld := TEdit(Formular.FindComponent('EditKi'));
  if (Herkunft = '') and (Feld <> nil) then
    Herkunft := Feld.Hint;
  if Herkunft = '' then
    Herkunft := Formular.Caption;
  if Feld = nil then
    Exit;
  Text := Trim(Feld.Text);
  if Text <> '' then
  begin
    VerarbeiteKiPrompt(Herkunft, Text);
    if Feld.Name = 'EditKi' then
    begin
      Feld.TextHint := 'Erfasst (' + Herkunft + ')';
      Feld.Text := '';
    end;
  end
  else
  begin
    { Spracherkennung gibt es noch nicht. Kein Dialog, damit nichts blockiert. }
    Feld.TextHint := 'Hören kommt später';
    VerarbeiteKiPrompt(Herkunft, '');
  end;
end;

procedure TKiAntwortForm.KopierenKlick(Sender: TObject);
begin
  if Memo <> nil then
    Clipboard.AsText := Memo.Text;
end;

function FensterStattModal(Formular: TCustomForm): Boolean;
var
  i: Integer;
begin
  Result := FensterTestLaeuft and (Formular <> nil) and Assigned(FensterTestBlick);
  if not Result then
    Exit;
  Formular.Show;
  for i := 1 to 6 do
    Application.ProcessMessages;
  try
    FensterTestBlick(Formular);
  finally
    Application.RemoveAsyncCalls(Formular);
    Formular.Hide;
    for i := 1 to 2 do
      Application.ProcessMessages;
  end;
end;

procedure TextfensterZeigen(const Titel, Text: string; Links, Oben: Integer);
var
  Form: TKiAntwortForm;
  Unten: TPanel;
  Kopieren, Schliessen: TButton;
begin
  Form := TKiAntwortForm.CreateNew(nil);
  try
    Form.Caption := Titel;
    Form.Position := poDesigned;
    Form.BorderStyle := bsSizeable;
    Form.Width := 720;
    Form.Height := 460;
    Form.Left := Links;
    Form.Top := Oben;
    Form.KeyPreview := True;
    Unten := TPanel.Create(Form);
    Unten.Parent := Form;
    Unten.Align := alBottom;
    Unten.Height := 40;
    Unten.BevelOuter := bvNone;
    Unten.Caption := '';
    Kopieren := TButton.Create(Form);
    Kopieren.Parent := Unten;
    Kopieren.Caption := 'Kopieren';
    Kopieren.SetBounds(8, 8, 100, 26);
    Kopieren.OnClick := @Form.KopierenKlick;
    Schliessen := TButton.Create(Form);
    Schliessen.Parent := Unten;
    Schliessen.Caption := 'Schließen';
    Schliessen.Align := alRight;
    Schliessen.BorderSpacing.Around := 6;
    Schliessen.Width := 110;
    Schliessen.Cancel := True;
    Schliessen.ModalResult := mrCancel;
    Form.Memo := TMemo.Create(Form);
    Form.Memo.Parent := Form;
    Form.Memo.Align := alClient;
    Form.Memo.BorderSpacing.Around := 8;
    Form.Memo.ReadOnly := True;
    Form.Memo.ScrollBars := ssAutoBoth;
    Form.Memo.WordWrap := True;
    Form.Memo.Text := Text;
    if not FensterStattModal(Form) then
      Form.ShowModal;
  finally
    Form.Free;
  end;
end;

procedure KiAntwortZeigen(const Text: string; Links, Oben: Integer);
begin
  TextfensterZeigen('KI-Antwort', Text, Links, Oben);
end;

function KiFensterKontext(const Herkunft: string): string;
var
  Formular: TCustomForm;
  i: Integer;
  Knopf: TButton;
  Schild: TLabel;
  Tasten, Knoepfe: string;

  procedure Dazu(var Ziel: string; const Wert: string);
  begin
    if Trim(Wert) = '' then
      Exit;
    if Ziel <> '' then
      Ziel := Ziel + ', ';
    Ziel := Ziel + Trim(Wert);
  end;

begin
  Formular := Screen.ActiveCustomForm;
  Knoepfe := '';
  Tasten := '';
  if Formular <> nil then
    for i := 0 to Formular.ComponentCount - 1 do
    begin
      if Formular.Components[i] is TButton then
      begin
        Knopf := TButton(Formular.Components[i]);
        if Knopf.Visible then
          Dazu(Knoepfe, Knopf.Caption);
      end
      else if Formular.Components[i] is TLabel then
      begin
        Schild := TLabel(Formular.Components[i]);
        if Schild.Visible and (Length(Trim(Schild.Caption)) <= 12) and
           ((Pos('F', Schild.Caption) = 1) or (Schild.Caption = 'ESC') or
            (Schild.Caption = 'Enter') or (Pos('Strg', Schild.Caption) = 1)) then
          Dazu(Tasten, Schild.Caption);
      end;
    end;
  Result := 'Version: ' + KiProgrammVersion + LineEnding +
    'Fenster-Weg: ' + Trim(Herkunft) + LineEnding;
  if Formular <> nil then
    Result := Result + 'Fenstertitel: ' + Formular.Caption + LineEnding;
  if Knoepfe <> '' then
    Result := Result + 'Sichtbare Knöpfe: ' + Knoepfe + LineEnding;
  if Tasten <> '' then
    Result := Result + 'Tastenbezeichnungen: ' + Tasten + LineEnding;
end;

procedure VerarbeiteKiPrompt(const Herkunft, PromptText: string);
var
  Zugang: TKiZugang;
  Text: string;
  Aufruf: TCustomForm;
  Links, Oben: Integer;
begin
  if Trim(PromptText) = '' then
    Exit;
  if not KiZugangLaden(Zugang) then
    Zugang.Anbieter := KiKeiner;
  if Zugang.Anbieter = KiXai then
    Text := KiXaiFragen(Zugang, Herkunft, PromptText, KiFensterKontext(Herkunft))
  else
    Text := KiMeldung(Zugang.Anbieter, Herkunft, PromptText);
  if Text = '' then
    Exit;
  Aufruf := Screen.ActiveCustomForm;
  if Aufruf <> nil then
  begin
    Links := Aufruf.Left + KaskadenSchritt('schritt_links', 9);
    Oben := Aufruf.Top + KaskadenSchritt('schritt_oben', 26);
  end
  else
  begin
    Links := 24 + KaskadenSchritt('schritt_links', 9);
    Oben := 24 + KaskadenSchritt('schritt_oben', 26);
  end;
  KiAntwortZeigen(Text, Links, Oben);
end;

procedure KiEingabeLeiste(Formular: TCustomForm; const Herkunft: string);
var
  Zeile: TPanel;
  Feld: TEdit;
begin
  if Formular = nil then
    Exit;
  Zeile := TPanel(Formular.FindComponent('PanelKiZeile'));
  Feld := TEdit(Formular.FindComponent('EditKi'));
  if Zeile = nil then
  begin
    Zeile := TPanel.Create(Formular);
    Zeile.Name := 'PanelKiZeile';
    Zeile.Parent := Formular;
    Zeile.Align := alTop;
    Zeile.Height := 28;
    Zeile.BevelOuter := bvNone;
    Zeile.Caption := '';
    Zeile.Top := 0;
  end;
  if Feld = nil then
  begin
    Feld := TEdit.Create(Formular);
    { Der Name würde sonst als Anfangstext im Feld stehen. }
    Feld.Name := 'EditKi';
    if Feld.Text = Feld.Name then
      Feld.Text := '';
    Feld.Parent := Zeile;
    Feld.Align := alClient;
    Feld.TextHint := 'KI-Eingabe ...';
    Feld.BorderSpacing.Left := 8;
    Feld.BorderSpacing.Top := 3;
    Feld.BorderSpacing.Right := 4;
    Feld.BorderSpacing.Bottom := 3;
    Feld.ShowHint := False;
  end;
  Feld.Hint := Herkunft;
end;

function HatEingabezeile(Formular: TCustomForm): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to Formular.ComponentCount - 1 do
    if (Formular.Components[i] is TEdit) or (Formular.Components[i] is TMemo) then
      Exit(True);
end;

procedure KiKnopf(Formular: TCustomForm);
var
  Knopf: TButton;
  i: Integer;
begin
  if (Formular = nil) or (Haken = nil) then
    Exit;
  if (Formular.ClassName = 'TAnmeldeFenster') or
     (Formular.ClassName = 'TRechnerFenster') or
     (Formular.ClassName = 'TDatumFenster') or
     (Formular.ClassName = 'TSichtFenster') or
     (Formular.ClassName = 'TFensterEinstellung') or
     (Formular.ClassName = 'TKiAntwortForm') or
     (Formular.ClassName = 'TPromptDialog') or
     (Formular.ClassName = 'TQuestionDlg') then
    Exit;
  { Kleine Bestätigungen haben keine Eingabezeile. Dort stört das Mikrofon. }
  if not HatEingabezeile(Formular) then
    Exit;
  for i := 0 to Formular.ComponentCount - 1 do
    if (Formular.Components[i] is TButton) and
       (Formular.Components[i].Name = 'ButtonKi') then
      Exit;
  Knopf := TButton.Create(Formular);
  Knopf.Name := 'ButtonKi';
  Knopf.Caption := '🎤';
  Knopf.OnClick := @Haken.MikrofonKlick;
  if Formular.FindComponent('PanelKiZeile') <> nil then
  begin
    Knopf.Parent := TWinControl(Formular.FindComponent('PanelKiZeile'));
    Knopf.Align := alRight;
    Knopf.Width := 28;
    Knopf.BorderSpacing.Top := 4;
    Knopf.BorderSpacing.Right := 6;
    Knopf.BorderSpacing.Bottom := 4;
  end
  else
  begin
    Knopf.Parent := Formular;
    Knopf.Width := 26;
    Knopf.Height := 22;
    Knopf.Anchors := [akTop, akRight];
    Knopf.Top := 2;
    Knopf.Left := Formular.ClientWidth - Knopf.Width - 6;
    Knopf.BringToFront;
  end;
  for i := 0 to Formular.ControlCount - 1 do
  begin
    if (Formular.Controls[i] is TEdit) and
       (TEdit(Formular.Controls[i]).Align = alTop) and
       (Formular.Controls[i].Name <> 'EditKi') then
    begin
      if TEdit(Formular.Controls[i]).BorderSpacing.Right < 36 then
        TEdit(Formular.Controls[i]).BorderSpacing.Right := 36;
      if TEdit(Formular.Controls[i]).BorderSpacing.Left < 8 then
        TEdit(Formular.Controls[i]).BorderSpacing.Left := 8;
    end;
    if (Formular.Controls[i] is TStringGrid) and
       (TStringGrid(Formular.Controls[i]).Align = alClient) and
       (TStringGrid(Formular.Controls[i]).BorderSpacing.Left < 8) then
      TStringGrid(Formular.Controls[i]).BorderSpacing.Left := 8;
  end;
end;

function KnopfFinden(Formular: TCustomForm; const Name: string): TButton;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Formular.ComponentCount - 1 do
    if (Formular.Components[i] is TButton) and
       (CompareText(Formular.Components[i].Name, Name) = 0) then
      Exit(TButton(Formular.Components[i]));
end;

procedure AuswahlFarben(Formular: TCustomForm); forward;
procedure KnopfleistenOhneEigenesBild(Formular: TCustomForm); forward;
procedure LeistenAbstand(Formular: TCustomForm); forward;
procedure LeistenInhalt(Formular: TCustomForm); forward;

procedure TitelleisteFaerben(Formular: TCustomForm); forward;

procedure TFensterHaken.Sichtbar(Sender: TObject; Formular: TCustomForm);
begin
  if (Formular = nil) or not Formular.Visible then
    Exit;
  { Solange ein Einstellungsfenster offen ist, bleibt die Stellung der
    übrigen Fenster stehen. Das Einstellungsfenster selbst bekommt trotzdem
    die Tastenleiste und deren Hintergrund. }
  if Offen then
  begin
    LeistenAbstand(Formular);
    KnopfleistenOhneEigenesBild(Formular);
    LeistenInhalt(Formular);
    TitelleisteFaerben(Formular);
    Exit;
  end;
  KiKnopf(Formular);
  FensterAnwenden(Formular);
  LeistenAbstand(Formular);
  KnopfleistenOhneEigenesBild(Formular);
  LeistenInhalt(Formular);
  AuswahlFarben(Formular);
  TitelleisteFaerben(Formular);
end;

procedure TFensterHaken.Aktiv(Sender: TObject; Formular: TCustomForm);
begin
  if Offen then
    Exit;
  TitelleistenAktualisieren;
end;

procedure SicherFokus(Control: TWinControl);
var
  Formular: TCustomForm;
begin
  if Control = nil then
    Exit;
  Formular := GetParentForm(Control);
  if Formular = nil then
    Exit;
  if Formular.Visible and Formular.Enabled and Control.CanFocus then
  begin
    try
      Control.SetFocus;
    except
      Formular.ActiveControl := Control;
    end;
  end
  else if Control.Enabled then
    Formular.ActiveControl := Control;
end;

procedure TFensterHaken.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  Formular: TCustomForm;
  Knopf: TButton;
  Punkt: TPoint;
  SatzF5: TFensterSatz;
  FehlerF5: string;
begin
  if Offen or not (Sender is TControl) then
    Exit;
  if (Key = VK_RETURN) and (Shift = []) and (Sender is TEdit) and
     (TEdit(Sender).Name = 'EditKi') then
  begin
    if Trim(TEdit(Sender).Text) <> '' then
    begin
      VerarbeiteKiPrompt(TEdit(Sender).Hint, Trim(TEdit(Sender).Text));
      TEdit(Sender).TextHint := 'Erfasst (' + TEdit(Sender).Hint + ')';
      TEdit(Sender).Text := '';
    end;
    Key := 0;
    Exit;
  end;
  Formular := GetParentForm(TControl(Sender));
  if Formular = nil then
    Formular := Screen.ActiveCustomForm;
  if Formular = nil then
    Exit;
  if (Key = VK_F2) and (Shift = []) and
     (Formular.ClassName = 'TBelegfenster') then
  begin
    if MenueDesFensters(Formular) <> nil then
    begin
      Punkt := MenueAnAktuellerZeile(Formular);
      MenueDesFensters(Formular).PopUp(Punkt.X, Punkt.Y);
    end;
    Key := 0;
    Exit;
  end;
  if (Key = VK_RETURN) and (Shift = []) and
     EnterZumNaechsten(Formular, TControl(Sender)) then
  begin
    Formular.SelectNext(TWinControl(Sender), True, True);
    Key := 0;
    Exit;
  end;
  if (Key = VK_F5) and (ssCtrl in Shift) then
  begin
    if Formular.ClassName <> 'TAnmeldeFenster' then
    begin
      if MerkSuchen(Formular) = nil then
        FensterMerken(Formular, Copy(Formular.ClassName, 2, 40), '');
      if not FensterMitVorgabe(MerkSuchen(Formular).Fenster,
        MerkSuchen(Formular).Kontext, Formular.Left, Formular.Top,
        Formular.Width, Formular.Height, SatzF5, FehlerF5) and
        MeldungErnst(FehlerF5) then
        ShowMessage(FehlerF5);
      if MerkSuchen(Formular).Fenster = 'beleg' then
        BelegartGroesseSetzen(MerkSuchen(Formular).Kontext, Formular.Left,
          Formular.Top, Formular.Width, Formular.Height);
    end;
    Key := 0;
  end
  else if (Key = VK_F6) and (ssCtrl in Shift) then
  begin
    StellungOeffnen(Formular, False);
    Key := 0;
  end
  else if (Key = VK_F6) and (ssAlt in Shift) then
  begin
    if not DarfSqlAendern then
    begin
      ShowMessage('Die Verwaltungsansicht ist Admin und DBAdmin vorbehalten.');
      Key := 0;
      Exit;
    end;
    StellungOeffnen(Formular, True);
    Key := 0;
  end
  else if (Key = VK_F10) and (Shift = []) then
  begin
    Knopf := KnopfFinden(Formular, 'ButtonSpeichern');
    if Knopf = nil then
      Knopf := KnopfFinden(Formular, 'ButtonUebernehmen');
    if Knopf = nil then
      Knopf := KnopfFinden(Formular, 'ButtonOK');
    if (Knopf <> nil) and Knopf.Enabled then
    begin
      Knopf.Click;
      Key := 0;
    end;
  end;
end;

procedure MerkWeg(Formular: TCustomForm);
var
  i: Integer;
begin
  for i := Merker.Count - 1 downto 0 do
    if TMerk(Merker[i]).Formular = Formular then
    begin
      TMerk(Merker[i]).Free;
      Merker.Delete(i);
    end;
  if KiStaende = nil then
    Exit;
  for i := KiStaende.Count - 1 downto 0 do
    if TKiStand(KiStaende[i]).Formular = Formular then
    begin
      TKiStand(KiStaende[i]).Free;
      KiStaende.Delete(i);
    end;
end;

procedure TFensterHaken.Weg(Sender: TObject; Formular: TCustomForm);
begin
  MerkWeg(Formular);
end;

function NachbarLeiste(Leiste: TPanel; NachUnten: Boolean): TPanel; forward;
procedure LeistenStapel(Formular: TCustomForm); forward;

type
  TPfeilSchild = class(TLabel)
  public
    Hoch: Boolean;
    procedure Paint; override;
  end;

procedure TPfeilSchild.Paint;
var
  TextBreite, TextHoehe, Icon, Abstand, Gesamt, X, Y, Mitte, Kopf: Integer;
  Spitze: array[0..2] of TPoint;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  Canvas.Pen.Color := Color;
  Canvas.FillRect(ClientRect);
  Canvas.Font := Font;
  Canvas.Font.Style := [];
  TextHoehe := Canvas.TextHeight('Strg');
  TextBreite := Canvas.TextWidth('Strg');
  Icon := Scale96ToForm(8);
  if Icon < 5 then
    Icon := 5;
  Abstand := Scale96ToForm(3);
  if Abstand < 1 then
    Abstand := 1;
  Gesamt := TextBreite + Abstand + Icon;
  X := (ClientWidth - Gesamt) div 2;
  if X < 0 then
    X := 0;
  Y := (ClientHeight - TextHoehe) div 2;
  if Y < 0 then
    Y := 0;
  Canvas.TextOut(X, Y, 'Strg');
  X := X + TextBreite + Abstand;
  Y := (ClientHeight - Icon) div 2;
  if Y < 0 then
    Y := 0;
  Mitte := X + Icon div 2;
  Kopf := Icon div 2;
  if Kopf < 3 then
    Kopf := 3;
  Canvas.Pen.Color := Font.Color;
  Canvas.Brush.Color := Font.Color;
  if Hoch then
  begin
    Spitze[0] := Point(Mitte, Y);
    Spitze[1] := Point(X, Y + Kopf);
    Spitze[2] := Point(X + Icon - 1, Y + Kopf);
    Canvas.Polygon(Spitze);
    Canvas.FillRect(Rect(Mitte - 1, Y + Kopf, Mitte + 1, Y + Icon));
  end
  else
  begin
    Spitze[0] := Point(Mitte, Y + Icon - 1);
    Spitze[1] := Point(X, Y + Icon - 1 - Kopf);
    Spitze[2] := Point(X + Icon - 1, Y + Icon - 1 - Kopf);
    Canvas.Polygon(Spitze);
    Canvas.FillRect(Rect(Mitte - 1, Y, Mitte + 1, Y + Icon - Kopf));
  end;
end;

function PfeilSchildErzeugen(Owner: TComponent; Hoch: Boolean): TLabel;
var
  Schild: TPfeilSchild;
begin
  Schild := TPfeilSchild.Create(Owner);
  Schild.Hoch := Hoch;
  Schild.AutoSize := False;
  Schild.ParentFont := False;
  Schild.Font.Color := clTeal;
  Schild.Font.Style := [];
  Schild.Caption := 'Strg';
  Result := Schild;
end;

type
  TLeistenMaler = class(TComponent)
  public
    Bild: TPicture;
    Art: string;
    Eigen: Boolean;
    procedure Malen(Sender: TObject);
    destructor Destroy; override;
  end;

destructor TLeistenMaler.Destroy;
begin
  Bild.Free;
  inherited Destroy;
end;

procedure TLeistenMaler.Malen(Sender: TObject);
var
  Leiste: TPanel;
  Breite, Hoehe, FaktorB, FaktorH, ZielB, ZielH, X, Y: Integer;
  Bereich: TRect;
begin
  if not (Sender is TPanel) then
    Exit;
  Leiste := TPanel(Sender);
  Leiste.Canvas.Brush.Color := clBtnFace;
  Leiste.Canvas.FillRect(Leiste.ClientRect);
  if (Bild = nil) or (Bild.Graphic = nil) or Bild.Graphic.Empty then
    Exit;
  Breite := Bild.Width;
  Hoehe := Bild.Height;
  if (Breite < 1) or (Hoehe < 1) then
    Exit;
  if Art = 'einpassen' then
  begin
    FaktorB := Leiste.ClientWidth * 1000 div Breite;
    FaktorH := Leiste.ClientHeight * 1000 div Hoehe;
    if FaktorB > FaktorH then
      FaktorB := FaktorH;
    if FaktorB < 1 then
      FaktorB := 1;
    ZielB := Breite * FaktorB div 1000;
    ZielH := Hoehe * FaktorB div 1000;
    if ZielB < 1 then
      ZielB := 1;
    if ZielH < 1 then
      ZielH := 1;
    Bereich.Left := (Leiste.ClientWidth - ZielB) div 2;
    Bereich.Top := (Leiste.ClientHeight - ZielH) div 2;
    Bereich.Right := Bereich.Left + ZielB;
    Bereich.Bottom := Bereich.Top + ZielH;
    Leiste.Canvas.StretchDraw(Bereich, Bild.Graphic);
  end
  else
  begin
    { Liegt direkt darunter eine weitere Leiste, läuft das Bild
      ohne Sprung in sie hinein. }
    Y := 0;
    if NachbarLeiste(Leiste, True) <> nil then
    begin
      Y := Leiste.ClientHeight mod Hoehe;
      if Y <> 0 then
        Y := Y - Hoehe;
    end;
    while Y < Leiste.ClientHeight do
    begin
      X := 0;
      while X < Leiste.ClientWidth do
      begin
        Leiste.Canvas.Draw(X, Y, Bild.Graphic);
        X := X + Breite;
      end;
      Y := Y + Hoehe;
    end;
  end;
end;

function HintergrundPfad(const Name: string): string;
var
  Basis: string;
begin
  Result := '';
  if Trim(Name) = '' then
    Exit;
  Basis := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  Result := Basis + 'bilder' + PathDelim + 'hintergrund' + PathDelim + Name + '.png';
  if FileExists(Result) then
    Exit;
  Result := Basis + '..' + PathDelim + 'bilder' + PathDelim + 'hintergrund' +
    PathDelim + Name + '.png';
  if not FileExists(Result) then
    Result := '';
end;

function IstTastenleiste(const Leiste: TWinControl): Boolean;
begin
  Result := (Leiste is TPanel) and (Leiste.Tag = TastenleistenTag);
end;

procedure TastenleisteKennzeichnen(Leiste: TWinControl);
begin
  if Leiste <> nil then
    Leiste.Tag := TastenleistenTag;
end;

function LeistenPx(Bezug: TControl; Design: Integer): Integer;
begin
  if (Bezug = nil) or (Design <= 0) then
    Result := Design
  else
    Result := Bezug.Scale96ToForm(Design);
  if (Design > 0) and (Result < 1) then
    Result := 1;
end;

type
  TTastengruppe = class(TPanel)
  end;

  TLeistenNachzug = class(TComponent)
  public
    Alt: TNotifyEvent;
    procedure Groesse(Sender: TObject);
  end;

var
  LeisteRueckt: Boolean = False;

procedure LeistenbildWeg(Panel: TPanel); forward;

procedure TLeistenNachzug.Groesse(Sender: TObject);
begin
  if LeisteRueckt then
    Exit;
  if Assigned(Alt) then
    Alt(Sender);
  if Sender is TWinControl then
    KnopfgruppenRichten(TWinControl(Sender));
end;

procedure NachzugAn(Leiste: TWinControl);
var
  i: Integer;
  Haken: TLeistenNachzug;
begin
  if Leiste = nil then
    Exit;
  for i := 0 to Leiste.ComponentCount - 1 do
    if Leiste.Components[i] is TLeistenNachzug then
      Exit;
  Haken := TLeistenNachzug.Create(Leiste);
  Haken.Alt := Leiste.OnResize;
  Leiste.OnResize := @Haken.Groesse;
end;

procedure LeisteHoeher(Leiste: TWinControl; Need: Integer);
var
  Delta, AltOben, Boden, NeuTop, i, Soll: Integer;
  Eltern: TWinControl;
  Nachbar: TControl;
  AltGroesse: TNotifyEvent;
begin
  if (Leiste = nil) or (Need < 28) then
    Exit;
  AltGroesse := Leiste.OnResize;
  Leiste.OnResize := nil;
  try
    if (Leiste.Align = alClient) and (Leiste.Parent is TWinControl) and
       (TWinControl(Leiste.Parent).Align = alBottom) then
    begin
      Eltern := TWinControl(Leiste.Parent);
      Soll := Need + Leiste.BorderSpacing.Top + Leiste.BorderSpacing.Bottom;
      for i := 0 to Eltern.ControlCount - 1 do
      begin
        Nachbar := Eltern.Controls[i];
        if (Nachbar <> Leiste) and (Nachbar.Align in [alTop, alBottom]) then
          Soll := Soll + Nachbar.Height + Nachbar.BorderSpacing.Top +
            Nachbar.BorderSpacing.Bottom;
      end;
      if Eltern.Height <> Soll then
      begin
        Delta := Soll - Eltern.Height;
        Eltern.Height := Soll;
        if (Delta <> 0) and (Eltern.Parent <> nil) and
           (Eltern.Parent.Align = alBottom) then
          Eltern.Parent.Height := Eltern.Parent.Height + Delta;
      end;
    end
    else if Leiste.Align = alBottom then
    begin
      Delta := Need - Leiste.Height;
      Leiste.Height := Need;
      if (Delta <> 0) and (Leiste.Parent is TWinControl) and
         (TWinControl(Leiste.Parent).Align = alBottom) then
      begin
        Eltern := TWinControl(Leiste.Parent);
        Soll := 0;
        for i := 0 to Eltern.ControlCount - 1 do
        begin
          Nachbar := Eltern.Controls[i];
          if Nachbar.Align in [alTop, alBottom, alClient] then
            Soll := Soll + Nachbar.Height;
        end;
        if (Soll > 0) and (Eltern.Height <> Soll) then
          Eltern.Height := Soll;
      end;
    end
    else if (Leiste.Height <> Need) or
            ((akBottom in Leiste.Anchors) and not (akTop in Leiste.Anchors)) then
    begin
      Eltern := Leiste.Parent;
      AltOben := Leiste.Top;
      Boden := AltOben + Leiste.Height;
      if (Eltern <> nil) and (Eltern.ClientHeight > 0) and
         (Boden > Eltern.ClientHeight) then
        Boden := Eltern.ClientHeight;
      if (akBottom in Leiste.Anchors) and not (akTop in Leiste.Anchors) then
        NeuTop := Boden - Need
      else
        NeuTop := AltOben;
      if NeuTop < 0 then
        NeuTop := 0;
      if (Leiste.Top <> NeuTop) or (Leiste.Height <> Need) then
        Leiste.SetBounds(Leiste.Left, NeuTop, Leiste.Width, Need);
      Delta := AltOben - Leiste.Top;
      if (Delta > 0) and (Eltern <> nil) then
        for i := 0 to Eltern.ControlCount - 1 do
        begin
          Nachbar := Eltern.Controls[i];
          if (Nachbar = Leiste) or (Nachbar.Top >= Leiste.Top) then
            Continue;
          if Nachbar.Top + Nachbar.Height <= Leiste.Top then
            Continue;
          if (Nachbar.Left >= Leiste.Left + Leiste.Width) or
             (Leiste.Left >= Nachbar.Left + Nachbar.Width) then
            Continue;
          if Leiste.Top - Nachbar.Top > 20 then
            Nachbar.SetBounds(Nachbar.Left, Nachbar.Top, Nachbar.Width,
              Leiste.Top - Nachbar.Top);
        end;
    end;
  finally
    Leiste.OnResize := AltGroesse;
  end;
end;

function LeisteVonKnopf(Knopf: TButton): TWinControl;
begin
  Result := nil;
  if Knopf = nil then
    Exit;
  Result := Knopf.Parent;
  if Result is TTastengruppe then
    Result := Result.Parent;
end;

function SchildInGruppe(Gruppe: TWinControl): TLabel;
var
  i: Integer;
begin
  Result := nil;
  if Gruppe = nil then
    Exit;
  for i := 0 to Gruppe.ControlCount - 1 do
    if Gruppe.Controls[i] is TLabel then
      Exit(TLabel(Gruppe.Controls[i]));
end;

procedure VerankerungLoesen(Steuerung: TControl);
var
  Seite: TAnchorKind;
begin
  if Steuerung = nil then
    Exit;
  Steuerung.Align := alNone;
  Steuerung.AutoSize := False;
  Steuerung.Anchors := [akLeft, akTop];
  for Seite := Low(TAnchorKind) to High(TAnchorKind) do
    Steuerung.AnchorSide[Seite].Control := nil;
end;

procedure GruppeWeg(Knopf: TButton; Schild: TLabel; Leiste: TWinControl);
var
  Gruppe: TWinControl;
begin
  if (Knopf <> nil) and (Knopf.Parent is TTastengruppe) then
  begin
    Gruppe := Knopf.Parent;
    Knopf.Parent := Leiste;
    if (Schild <> nil) and (Schild.Parent = Gruppe) then
      Schild.Parent := Leiste;
    Gruppe.Visible := False;
    Gruppe.Free;
  end;
  if (Knopf <> nil) and (Leiste <> nil) and (Knopf.Parent <> Leiste) then
    Knopf.Parent := Leiste;
  if (Schild <> nil) and (Leiste <> nil) and (Schild.Parent <> Leiste) then
    Schild.Parent := Leiste;
end;

procedure PaarFest(Leiste: TWinControl; Knopf: TButton; Schild: TLabel;
  Links, Breite: Integer);
var
  Rand, SchildH, KnopfH, Spalt, Oben: Integer;
begin
  if (Leiste = nil) or (Knopf = nil) then
    Exit;
  Rand := LeistenPx(Leiste, 5);
  SchildH := LeistenPx(Leiste, 14);
  Spalt := LeistenPx(Leiste, 3);
  KnopfH := Knopf.Height;
  if KnopfH < LeistenPx(Leiste, 18) then
    KnopfH := LeistenPx(Leiste, 22);
  GruppeWeg(Knopf, Schild, Leiste);
  Leiste.DisableAlign;
  try
    VerankerungLoesen(Knopf);
    Knopf.BorderSpacing.Left := 0;
    Knopf.BorderSpacing.Right := 0;
    Knopf.BorderSpacing.Top := 0;
    Knopf.BorderSpacing.Bottom := 0;
    if Schild <> nil then
    begin
      VerankerungLoesen(Schild);
      Schild.Alignment := taCenter;
      Schild.Layout := tlCenter;
      Schild.Transparent := False;
      Schild.ParentColor := False;
      Schild.BorderSpacing.Left := 0;
      Schild.BorderSpacing.Right := 0;
      Schild.BorderSpacing.Top := 0;
      Schild.BorderSpacing.Bottom := 0;
      if (Leiste is TPanel) and Assigned(TPanel(Leiste).OnPaint) then
        Schild.Color := clWhite
      else
        Schild.Color := clBtnFace;
      Schild.SetBounds(Links, Rand, Breite, SchildH);
      Oben := Rand + SchildH + Spalt;
    end
    else
      Oben := Rand;
    Knopf.SetBounds(Links, Oben, Breite, KnopfH);
  finally
    Leiste.EnableAlign;
  end;
  { EnableAlign und Windows schreiben die Position manchmal zurück.
    Danach noch einmal setzen, damit der Spalt stehen bleibt. }
  if Schild <> nil then
    Schild.SetBounds(Links, Rand, Breite, SchildH);
  Knopf.SetBounds(Links, Oben, Breite, KnopfH);
  if (Schild <> nil) and (Knopf.Top < Schild.Top + Schild.Height + Spalt) then
    Knopf.SetBounds(Links, Schild.Top + Schild.Height + Spalt +
      (Schild.Top + Schild.Height + Spalt - Knopf.Top), Breite, KnopfH);
end;

procedure SeiteHalten(Leiste: TWinControl; var Links, Breite: Integer; Rechts: Boolean);
var
  Seite, Frei: Integer;
begin
  if (Leiste = nil) or (Leiste.ClientWidth < 1) then
    Exit;
  Seite := LeistenPx(Leiste, 4);
  if Leiste.ClientWidth <= Seite * 2 then
    Exit;
  Frei := Leiste.ClientWidth - Seite * 2;
  if Breite > Frei then
    Breite := Frei;
  if Breite < 1 then
    Breite := 1;
  if Rechts and (Links + Breite > Leiste.ClientWidth - Seite) then
    Links := Leiste.ClientWidth - Seite - Breite;
  if Links < Seite then
    Links := Seite;
end;

type
  TRechtsMerker = class(TComponent)
  end;

function IstRechts(Knopf: TButton): Boolean;
var
  i: Integer;
begin
  Result := False;
  if Knopf = nil then
    Exit;
  Result := akRight in Knopf.Anchors;
  if (Knopf.Parent is TTastengruppe) and (akRight in Knopf.Parent.Anchors) then
    Result := True;
  if Result then
    Exit;
  for i := 0 to Knopf.ComponentCount - 1 do
    if Knopf.Components[i] is TRechtsMerker then
      Exit(True);
end;

procedure RechtsMerken(Knopf: TButton);
var
  i: Integer;
begin
  if Knopf = nil then
    Exit;
  for i := 0 to Knopf.ComponentCount - 1 do
    if Knopf.Components[i] is TRechtsMerker then
      Exit;
  TRechtsMerker.Create(Knopf);
end;

function TextBreite(Control: TControl; const Text: string): Integer;
var
  Bild: TBitmap;
begin
  Result := 0;
  if (Control = nil) or (Text = '') then
    Exit;
  Bild := TBitmap.Create;
  try
    Bild.Canvas.Font := Control.Font;
    Result := Bild.Canvas.TextWidth(Text);
  finally
    Bild.Free;
  end;
end;

function Mehr(Bisher, Weiter: Integer): Integer;
begin
  if Weiter > Bisher then
    Result := Weiter
  else
    Result := Bisher;
end;

{ So breit wie die Gruppen im Hauptfenster (77 bei 96 dpi),
  oder gerade so breit, dass die Beschriftung nicht abgeschnitten wird. }
function GruppenMass(Leiste: TWinControl; Knopf: TButton; Schild: TLabel;
  Wunsch: Integer): Integer;
var
  Soll, Bedarf: Integer;
begin
  Soll := LeistenPx(Leiste, 77);
  Bedarf := 1;
  if Knopf <> nil then
    Bedarf := TextBreite(Knopf, Knopf.Caption) + LeistenPx(Leiste, 12);
  if Schild <> nil then
  begin
    if Schild.ClassName = 'TPfeilSchild' then
      Bedarf := Mehr(Bedarf, TextBreite(Schild, 'Strg') + LeistenPx(Schild, 16))
    else
      Bedarf := Mehr(Bedarf, TextBreite(Schild, Schild.Caption) + LeistenPx(Schild, 8));
  end;
  Result := Wunsch;
  if Result > Soll then
    Result := Soll;
  if Result < Bedarf then
    Result := Bedarf;
  if Result < 1 then
    Result := 1;
end;

procedure TastenknopfPlatz(Knopf: TButton; Schild: TLabel; Links, Breite: Integer;
  LinksFest: Boolean);
var
  Leiste: TWinControl;
  Rand, SchildH, Spalt, KnopfH, Seite: Integer;
  Rechts: Boolean;
begin
  if Knopf = nil then
    Exit;
  Rechts := IstRechts(Knopf);
  if Rechts and not LinksFest then
    RechtsMerken(Knopf);
  Leiste := LeisteVonKnopf(Knopf);
  if not IstTastenleiste(Leiste) then
  begin
    Knopf.Left := Links;
    Knopf.Width := Breite;
    if Schild <> nil then
    begin
      Schild.AutoSize := False;
      Schild.Left := Links;
      Schild.Width := Breite;
    end;
    Exit;
  end;
  if Breite < LeistenPx(Leiste, 36) then
    Breite := LeistenPx(Leiste, 36);
  Breite := GruppenMass(Leiste, Knopf, Schild, Breite);
  Seite := LeistenPx(Leiste, 4);
  if not LinksFest then
  begin
    if Rechts and (Leiste.ClientWidth > Breite + Seite) then
      Links := Leiste.ClientWidth - Breite - Seite;
    SeiteHalten(Leiste, Links, Breite, Rechts);
  end
  else
    SeiteHalten(Leiste, Links, Breite, False);
  PaarFest(Leiste, Knopf, Schild, Links, Breite);
  Rand := LeistenPx(Leiste, 5);
  SchildH := LeistenPx(Leiste, 14);
  Spalt := LeistenPx(Leiste, 3);
  KnopfH := Knopf.Height;
  if KnopfH < LeistenPx(Leiste, 18) then
    KnopfH := LeistenPx(Leiste, 22);
  if Schild <> nil then
    LeisteHoeher(Leiste, Rand + SchildH + Spalt + KnopfH + Rand)
  else
    LeisteHoeher(Leiste, Rand + KnopfH + Rand);
  PaarFest(Leiste, Knopf, Schild, Links, Breite);
end;

procedure KnopfgruppenRichten(Leiste: TWinControl);
var
  i, j, Rand, Unten, Links, Breite, SchildH, Spalt, KnopfH, Seite: Integer;
  RechtsBuendig: Boolean;
  Knopf: TButton;
  Schild: TLabel;
  Knoepfe: array of TButton;
begin
  if LeisteRueckt or not IstTastenleiste(Leiste) then
    Exit;
  LeisteRueckt := True;
  try
    SetLength(Knoepfe, 0);
    for i := 0 to Leiste.ControlCount - 1 do
      if Leiste.Controls[i] is TButton then
      begin
        SetLength(Knoepfe, Length(Knoepfe) + 1);
        Knoepfe[High(Knoepfe)] := TButton(Leiste.Controls[i]);
      end
      else if Leiste.Controls[i] is TTastengruppe then
        for j := 0 to TWinControl(Leiste.Controls[i]).ControlCount - 1 do
          if TWinControl(Leiste.Controls[i]).Controls[j] is TButton then
          begin
            SetLength(Knoepfe, Length(Knoepfe) + 1);
            Knoepfe[High(Knoepfe)] := TButton(TWinControl(Leiste.Controls[i]).Controls[j]);
          end;
    Rand := LeistenPx(Leiste, 5);
    SchildH := LeistenPx(Leiste, 14);
    Spalt := LeistenPx(Leiste, 3);
    Seite := LeistenPx(Leiste, 4);
    Unten := 0;
    for i := 0 to High(Knoepfe) do
    begin
      Knopf := Knoepfe[i];
      RechtsBuendig := IstRechts(Knopf);
      if RechtsBuendig then
        RechtsMerken(Knopf);
      if Knopf.Parent is TTastengruppe then
      begin
        Links := Knopf.Parent.Left;
        Breite := Knopf.Parent.Width;
        Schild := SchildInGruppe(Knopf.Parent);
      end
      else
      begin
        Links := Knopf.Left;
        Breite := Knopf.Width;
        Schild := nil;
        for j := 0 to Leiste.ControlCount - 1 do
          if (Leiste.Controls[j] is TLabel) and
             (Abs(TLabel(Leiste.Controls[j]).Left - Knopf.Left) <= 2) then
          begin
            Schild := TLabel(Leiste.Controls[j]);
            Break;
          end;
      end;
      if Breite < LeistenPx(Leiste, 36) then
        Breite := LeistenPx(Leiste, 36);
      Breite := GruppenMass(Leiste, Knopf, Schild, Breite);
      if RechtsBuendig and (Leiste.ClientWidth > Breite + Seite) then
        Links := Leiste.ClientWidth - Breite - Seite;
      SeiteHalten(Leiste, Links, Breite, RechtsBuendig);
      PaarFest(Leiste, Knopf, Schild, Links, Breite);
      KnopfH := Knopf.Height;
      if Schild <> nil then
      begin
        if Rand + SchildH + Spalt + KnopfH > Unten then
          Unten := Rand + SchildH + Spalt + KnopfH;
      end
      else if Rand + KnopfH > Unten then
        Unten := Rand + KnopfH;
    end;
    if Unten > 0 then
      LeisteHoeher(Leiste, Unten + Rand);
    for i := 0 to High(Knoepfe) do
    begin
      Knopf := Knoepfe[i];
      Schild := nil;
      for j := 0 to Leiste.ControlCount - 1 do
        if (Leiste.Controls[j] is TLabel) and
           (Abs(TLabel(Leiste.Controls[j]).Left - Knopf.Left) <= 2) then
        begin
          Schild := TLabel(Leiste.Controls[j]);
          Break;
        end;
      PaarFest(Leiste, Knopf, Schild, Knopf.Left, Knopf.Width);
    end;
    LeistenStapel(GetParentForm(Leiste));
  finally
    LeisteRueckt := False;
  end;
end;

procedure KnopfreiheVerteilen(const Knoepfe: array of TButton;
  const Schilder: array of TLabel; ErsterLinks, LetzterLinks, Breite: Integer);
var
  i, n, k, Frei, Spalt, Rest, Cursor, Summe, KnopfBreite: Integer;
  Sicht: array of Integer;
  Schild: TLabel;
begin
  n := 0;
  SetLength(Sicht, Length(Knoepfe));
  for i := 0 to High(Knoepfe) do
    if (Knoepfe[i] <> nil) and Knoepfe[i].Visible then
    begin
      Sicht[n] := i;
      Inc(n);
    end;
  if n = 0 then
    Exit;
  if LetzterLinks < ErsterLinks then
    LetzterLinks := ErsterLinks;
  Summe := 0;
  for k := 0 to n - 1 do
  begin
    if Breite > 0 then
      KnopfBreite := Breite
    else
    begin
      KnopfBreite := Knoepfe[Sicht[k]].Width;
      if KnopfBreite < 36 then
        KnopfBreite := 36;
    end;
    Summe := Summe + KnopfBreite;
  end;
  if n = 1 then
  begin
    i := Sicht[0];
    Schild := nil;
    if i <= High(Schilder) then
      Schild := Schilder[i];
    TastenknopfPlatz(Knoepfe[i], Schild, ErsterLinks, Summe);
    Exit;
  end;
  if Breite > 0 then
    Frei := LetzterLinks + Breite - ErsterLinks - Summe
  else
  begin
    KnopfBreite := Knoepfe[Sicht[n - 1]].Width;
    if KnopfBreite < 36 then
      KnopfBreite := 36;
    Frei := LetzterLinks + KnopfBreite - ErsterLinks - Summe;
  end;
  if Frei < 0 then
    Frei := 0;
  Spalt := Frei div (n - 1);
  Rest := Frei mod (n - 1);
  Cursor := ErsterLinks;
  for k := 0 to n - 1 do
  begin
    i := Sicht[k];
    if Breite > 0 then
      KnopfBreite := Breite
    else
    begin
      KnopfBreite := Knoepfe[i].Width;
      if KnopfBreite < 36 then
        KnopfBreite := 36;
    end;
    if k = n - 1 then
      Cursor := LetzterLinks;
    Schild := nil;
    if i <= High(Schilder) then
      Schild := Schilder[i];
    TastenknopfPlatz(Knoepfe[i], Schild, Cursor, KnopfBreite);
    if k < n - 1 then
    begin
      Cursor := Cursor + KnopfBreite + Spalt;
      if Rest > 0 then
      begin
        Inc(Cursor);
        Dec(Rest);
      end;
    end;
  end;
end;

procedure ZweiZeilenLegen(Oben, Unten: TWinControl;
  const ObenKnopf: array of TButton; const ObenSchild: array of TLabel;
  const UntenKnopf: array of TButton; const UntenSchild: array of TLabel;
  PfeilA, PfeilB, AnkerA, AnkerB: TButton; RechtsFrei: Integer);
var
  i, n, Rand, Wunsch, Links, Letzt, Luecke, Paar, Mitte: Integer;

  function Schild(const Liste: array of TLabel; Index: Integer): TLabel;
  begin
    if (Index >= 0) and (Index <= High(Liste)) then
      Result := Liste[Index]
    else
      Result := nil;
  end;

  function SchildVon(Knopf: TButton): TLabel;
  var
    k: Integer;
  begin
    Result := nil;
    for k := 0 to High(UntenKnopf) do
      if UntenKnopf[k] = Knopf then
        Exit(Schild(UntenSchild, k));
  end;

  procedure Setzen(Leiste: TWinControl; Knopf: TButton; Beschriftung: TLabel;
    Links, Breite: Integer);
  begin
    if (Knopf = nil) or (Leiste = nil) then
      Exit;
    if Knopf.Parent <> Leiste then
      Knopf.Parent := Leiste;
    if (Beschriftung <> nil) and (Beschriftung.Parent <> Leiste) then
      Beschriftung.Parent := Leiste;
    TastenknopfPlatz(Knopf, Beschriftung, Links, Breite, True);
  end;

begin
  if (Oben = nil) or (Unten = nil) or (Length(UntenKnopf) < 2) or
     (Length(ObenKnopf) < 1) then
    Exit;
  if Unten.ClientWidth < 40 then
    Exit;
  Rand := LeistenPx(Unten, 8);
  Wunsch := LeistenPx(Unten, 77);
  Luecke := LeistenPx(Unten, 8);
  for i := 0 to High(UntenKnopf) do
    Setzen(Unten, UntenKnopf[i], Schild(UntenSchild, i), Rand, Wunsch);
  for i := 0 to High(ObenKnopf) do
    Setzen(Oben, ObenKnopf[i], Schild(ObenSchild, i), Rand, Wunsch);
  Setzen(Unten, UntenKnopf[0], Schild(UntenSchild, 0), Rand, UntenKnopf[0].Width);
  Letzt := High(UntenKnopf);
  if RechtsFrei < 0 then
    RechtsFrei := 0;
  Links := Unten.ClientWidth - Rand - RechtsFrei - UntenKnopf[Letzt].Width;
  if Links < Rand then
    Links := Rand;
  Setzen(Unten, UntenKnopf[Letzt], Schild(UntenSchild, Letzt), Links,
    UntenKnopf[Letzt].Width);
  n := Length(ObenKnopf);
  Setzen(Oben, ObenKnopf[0], Schild(ObenSchild, 0), UntenKnopf[0].Left,
    ObenKnopf[0].Width);
  if n > 1 then
  begin
    Links := UntenKnopf[Letzt].Left + UntenKnopf[Letzt].Width - ObenKnopf[n - 1].Width;
    if Links < ObenKnopf[0].Left then
      Links := ObenKnopf[0].Left;
    Setzen(Oben, ObenKnopf[n - 1], Schild(ObenSchild, n - 1), Links,
      ObenKnopf[n - 1].Width);
    for i := 1 to n - 2 do
    begin
      Links := ObenKnopf[0].Left +
        (ObenKnopf[n - 1].Left - ObenKnopf[0].Left) * i div (n - 1);
      Setzen(Oben, ObenKnopf[i], Schild(ObenSchild, i), Links, ObenKnopf[i].Width);
    end;
  end;
  if Letzt > 1 then
    for i := 1 to Letzt - 1 do
    begin
      Links := UntenKnopf[0].Left +
        (UntenKnopf[Letzt].Left - UntenKnopf[0].Left) * i div Letzt;
      Setzen(Unten, UntenKnopf[i], Schild(UntenSchild, i), Links,
        UntenKnopf[i].Width);
    end;
  if (PfeilA = nil) or (PfeilB = nil) then
    Exit;
  if (AnkerA <> nil) and (AnkerB <> nil) then
  begin
    Setzen(Unten, PfeilA, SchildVon(PfeilA), AnkerA.Left, PfeilA.Width);
    Setzen(Unten, PfeilB, SchildVon(PfeilB), AnkerB.Left, PfeilB.Width);
  end
  else
  begin
    if n >= 3 then
      Mitte := ObenKnopf[n div 2].Left + ObenKnopf[n div 2].Width div 2
    else if n = 2 then
      Mitte := (ObenKnopf[0].Left + ObenKnopf[1].Left + ObenKnopf[1].Width) div 2
    else
      Mitte := Unten.ClientWidth div 2;
    Paar := PfeilA.Width + Luecke + PfeilB.Width;
    Links := Mitte - Paar div 2;
    if Links < UntenKnopf[0].Left + UntenKnopf[0].Width + Luecke then
      Links := UntenKnopf[0].Left + UntenKnopf[0].Width + Luecke;
    if Links + Paar > UntenKnopf[Letzt].Left - Luecke then
      Links := UntenKnopf[Letzt].Left - Luecke - Paar;
    Setzen(Unten, PfeilA, SchildVon(PfeilA), Links, PfeilA.Width);
    Setzen(Unten, PfeilB, SchildVon(PfeilB), PfeilA.Left + PfeilA.Width + Luecke,
      PfeilB.Width);
  end;
end;

function LeistenSpaltOk(Leiste: TWinControl): Boolean;
var
  i, j, Spalt: Integer;
  Knopf: TButton;
  Schild: TLabel;
  Paar: Boolean;
begin
  Result := False;
  if not IstTastenleiste(Leiste) then
    Exit;
  Spalt := LeistenPx(Leiste, 3);
  Paar := False;
  for i := 0 to Leiste.ControlCount - 1 do
  begin
    if not (Leiste.Controls[i] is TButton) then
      Continue;
    Knopf := TButton(Leiste.Controls[i]);
    if Knopf.Parent <> Leiste then
      Exit;
    Schild := nil;
    for j := 0 to Leiste.ControlCount - 1 do
      if (Leiste.Controls[j] is TLabel) and
         (Abs(TLabel(Leiste.Controls[j]).Left - Knopf.Left) <= 2) then
      begin
        Schild := TLabel(Leiste.Controls[j]);
        Break;
      end;
    if Schild = nil then
      Continue;
    Paar := True;
    if Schild.Parent <> Leiste then
      Exit;
    if Knopf.Top < Schild.Top + Schild.Height + Spalt then
      Exit;
    if Abs(Knopf.Width - Schild.Width) > 1 then
      Exit;
    if Abs(Knopf.Left - Schild.Left) > 1 then
      Exit;
  end;
  Result := Paar;
end;

procedure LeistenInhalt(Formular: TCustomForm);

  procedure Suchen(Eltern: TWinControl);
  var
    i: Integer;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
      if Eltern.Controls[i] is TWinControl then
        Suchen(TWinControl(Eltern.Controls[i]));
    if IstTastenleiste(Eltern) then
    begin
      NachzugAn(Eltern);
      KnopfgruppenRichten(Eltern);
    end
    else if Eltern is TPanel then
      LeistenbildWeg(TPanel(Eltern));
  end;

begin
  if Formular <> nil then
    Suchen(Formular);
end;

procedure LeistenbildWeg(Panel: TPanel);
var
  i: Integer;
  Maler: TLeistenMaler;
begin
  Maler := nil;
  for i := 0 to Panel.ComponentCount - 1 do
    if Panel.Components[i] is TLeistenMaler then
      Maler := TLeistenMaler(Panel.Components[i]);
  if Maler = nil then
    Exit;
  Panel.OnPaint := nil;
  Panel.ParentColor := True;
  Panel.ParentBackground := True;
  Maler.Free;
  Panel.Invalidate;
end;

procedure BeschriftungLesen(Leiste: TWinControl; MitBild: Boolean);

  procedure Suchen(Eltern: TWinControl);
  var
    i: Integer;
    Schild: TLabel;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
    begin
      if Eltern.Controls[i] is TLabel then
      begin
        Schild := TLabel(Eltern.Controls[i]);
        Schild.Transparent := False;
        Schild.ParentColor := False;
        Schild.AutoSize := False;
        Schild.BorderSpacing.Left := 0;
        Schild.BorderSpacing.Right := 0;
        Schild.BorderSpacing.Bottom := 0;
        if MitBild then
          Schild.Color := clWhite
        else
          Schild.Color := clBtnFace;
        if Schild.Parent is TTastengruppe then
        begin
          TTastengruppe(Schild.Parent).ParentBackground := True;
          TTastengruppe(Schild.Parent).ParentColor := True;
        end;
      end
      else if Eltern.Controls[i] is TWinControl then
        Suchen(TWinControl(Eltern.Controls[i]));
    end;
  end;

begin
  Suchen(Leiste);
end;

procedure KnopfleisteHintergrund(Leiste: TWinControl; Quelle: Integer;
  const Belegart: string);
var
  Name, Art, Datei: string;
  Maler: TLeistenMaler;
  i: Integer;
  Panel: TPanel;
  Eigen: Boolean;
begin
  if not (Leiste is TPanel) then
    Exit;
  Panel := TPanel(Leiste);
  if not IstTastenleiste(Panel) then
  begin
    LeistenbildWeg(Panel);
    Exit;
  end;
  { Leistenbild und Leistenoptik gelten für das ganze Programm, nicht je Fenster.
    Quelle und Belegart bleiben in der Signatur, damit die Aufrufe gleich bleiben. }
  Name := ueinstellung.ElementZustand(QAllgemein, BelegartHaupt, AktuellerBenutzer,
    'hintergrund');
  Art := ueinstellung.ElementZustand(QAllgemein, BelegartHaupt, AktuellerBenutzer,
    'hintergrund_art');
  Eigen := False;
  if Art = '' then
    Art := 'kachel';
  Maler := nil;
  for i := 0 to Panel.ComponentCount - 1 do
    if Panel.Components[i] is TLeistenMaler then
      Maler := TLeistenMaler(Panel.Components[i]);
  if (Name = '') or (Name = 'kein') then
  begin
    Panel.OnPaint := nil;
    Panel.ParentColor := True;
    Panel.ParentBackground := True;
    Panel.Invalidate;
    BeschriftungLesen(Panel, False);
    if Maler <> nil then
      Maler.Free;
    Exit;
  end;
  Datei := HintergrundPfad(Name);
  if Datei = '' then
  begin
    Panel.OnPaint := nil;
    Panel.ParentColor := True;
    Panel.ParentBackground := True;
    BeschriftungLesen(Panel, False);
    Exit;
  end;
  if Maler = nil then
    Maler := TLeistenMaler.Create(Panel);
  if Maler.Bild = nil then
    Maler.Bild := TPicture.Create;
  try
    Maler.Bild.LoadFromFile(Datei);
  except
    Panel.OnPaint := nil;
    Panel.ParentColor := True;
    Panel.ParentBackground := True;
    BeschriftungLesen(Panel, False);
    Exit;
  end;
  Maler.Art := Art;
  Maler.Eigen := Eigen;
  Panel.ParentColor := False;
  Panel.Color := clBtnFace;
  Panel.ParentBackground := False;
  Panel.OnPaint := @Maler.Malen;
  BeschriftungLesen(Panel, True);
  Panel.Invalidate;
end;

function Flaeche(Control: TControl): TRect;
var
  Ecke: TPoint;
begin
  Ecke := Control.ClientToScreen(Point(0, 0));
  Result := Rect(Ecke.X, Ecke.Y, Ecke.X + Control.Width, Ecke.Y + Control.Height);
end;

function NachbarLeiste(Leiste: TPanel; NachUnten: Boolean): TPanel;
var
  Formular: TCustomForm;
  Beste: TPanel;
  BesteLuecke: Integer;

  procedure Betrachten(Eltern: TWinControl);
  var
    i, Luecke, Schnitt, Schmal, Links, Rechts: Integer;
    Hier, Dort: TRect;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
    begin
      if Eltern.Controls[i] is TWinControl then
        Betrachten(TWinControl(Eltern.Controls[i]));
      if (Eltern.Controls[i] = Leiste) or not (Eltern.Controls[i] is TPanel) or
         not IstTastenleiste(TWinControl(Eltern.Controls[i])) or
         not TWinControl(Eltern.Controls[i]).HandleAllocated then
        Continue;
      Hier := Flaeche(Leiste);
      Dort := Flaeche(Eltern.Controls[i]);
      if NachUnten then
        Luecke := Dort.Top - Hier.Bottom
      else
        Luecke := Hier.Top - Dort.Bottom;
      Links := Hier.Left;
      if Dort.Left > Links then
        Links := Dort.Left;
      Rechts := Hier.Right;
      if Dort.Right < Rechts then
        Rechts := Dort.Right;
      Schnitt := Rechts - Links;
      Schmal := Hier.Right - Hier.Left;
      if Dort.Right - Dort.Left < Schmal then
        Schmal := Dort.Right - Dort.Left;
      if (Luecke < 0) or (Luecke > 24) or (Schmal < 8) or (Schnitt * 2 < Schmal) then
        Continue;
      if (Beste = nil) or (Luecke < BesteLuecke) then
      begin
        Beste := TPanel(Eltern.Controls[i]);
        BesteLuecke := Luecke;
      end;
    end;
  end;

begin
  Result := nil;
  if (Leiste = nil) or not Leiste.HandleAllocated then
    Exit;
  Formular := GetParentForm(Leiste);
  if Formular = nil then
    Exit;
  Beste := nil;
  BesteLuecke := 25;
  Betrachten(Formular);
  Result := Beste;
end;

procedure LeistenStapel(Formular: TCustomForm);

  procedure Suchen(Eltern: TWinControl);
  var
    i: Integer;
    Ziel: TWinControl;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
      if Eltern.Controls[i] is TWinControl then
        Suchen(TWinControl(Eltern.Controls[i]));
    if not (Eltern is TPanel) or not IstTastenleiste(Eltern) then
      Exit;
    if NachbarLeiste(TPanel(Eltern), False) = nil then
      Exit;
    Ziel := Eltern;
    if (Eltern.Align = alClient) and (Eltern.Parent is TWinControl) and
       (TWinControl(Eltern.Parent).Align = alBottom) then
      Ziel := TWinControl(Eltern.Parent);
    if (Ziel.Align = alBottom) and (Ziel.BorderSpacing.Top <> 0) then
      Ziel.BorderSpacing.Top := 0;
  end;

begin
  if Formular <> nil then
    Suchen(Formular);
end;

procedure LeistenAbstand(Formular: TCustomForm);

  procedure Suchen(Eltern: TWinControl);
  var
    i: Integer;
    Ziel: TWinControl;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
      if Eltern.Controls[i] is TWinControl then
        Suchen(TWinControl(Eltern.Controls[i]));
    if not IstTastenleiste(Eltern) then
      Exit;
    Ziel := Eltern;
    if (Eltern.Align = alClient) and (Eltern.Parent is TWinControl) and
       (TWinControl(Eltern.Parent).Align = alBottom) then
      Ziel := TWinControl(Eltern.Parent);
    if Ziel.Align = alBottom then
      Ziel.BorderSpacing.Top := 8;
  end;

begin
  if Formular = nil then
    Exit;
  Formular.DisableAlign;
  try
    Suchen(Formular);
  finally
    Formular.EnableAlign;
  end;
  LeistenStapel(Formular);
end;

procedure KnopfleistenOhneEigenesBild(Formular: TCustomForm);

  procedure Suchen(Eltern: TWinControl);
  var
    i: Integer;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
      if Eltern.Controls[i] is TWinControl then
        Suchen(TWinControl(Eltern.Controls[i]));
    if not (Eltern is TPanel) then
      Exit;
    if not IstTastenleiste(Eltern) then
    begin
      LeistenbildWeg(TPanel(Eltern));
      Exit;
    end;
    for i := 0 to Eltern.ComponentCount - 1 do
      if (Eltern.Components[i] is TLeistenMaler) and
         TLeistenMaler(Eltern.Components[i]).Eigen then
        Exit;
    KnopfleisteHintergrund(Eltern, QAllgemein, BelegartHaupt);
  end;

begin
  if Formular <> nil then
    Suchen(Formular);
end;

procedure KnopfleistenQuelle(Formular: TCustomForm; Quelle: Integer;
  const Belegart: string);

  procedure Suchen(Eltern: TWinControl);
  var
    i: Integer;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
      if Eltern.Controls[i] is TWinControl then
        Suchen(TWinControl(Eltern.Controls[i]));
    if not (Eltern is TPanel) then
      Exit;
    if not IstTastenleiste(Eltern) then
    begin
      LeistenbildWeg(TPanel(Eltern));
      Exit;
    end;
    KnopfleisteHintergrund(Eltern, Quelle, Belegart);
  end;

begin
  if Formular <> nil then
    Suchen(Formular);
end;

type
  TAuswahlMaler = class(TComponent)
  public
    AltZeichnen: TOnPrepareCanvasEvent;
    AltBetreten: TNotifyEvent;
    AltVerlassen: TNotifyEvent;
    procedure Zeichnen(Sender: TObject; aCol, aRow: Integer; aState: TGridDrawState);
    procedure Betreten(Sender: TObject);
    procedure Verlassen(Sender: TObject);
  end;

procedure TAuswahlMaler.Zeichnen(Sender: TObject; aCol, aRow: Integer;
  aState: TGridDrawState);
var
  Grid: TCustomGrid;
  Formular: TCustomForm;
begin
  if Assigned(AltZeichnen) then
    AltZeichnen(Sender, aCol, aRow, aState);
  if not (Sender is TCustomGrid) then
    Exit;
  Grid := TCustomGrid(Sender);
  if gdFixed in aState then
  begin
    { Im Hauptfenster gelten die Farben aus KopfFarbe, passend zu den Filtern. }
    Formular := GetParentForm(Grid);
    if (Formular = nil) or (Formular.ClassName <> 'THauptfenster') then
    begin
      Grid.Canvas.Brush.Color := $00E6F0F0;
      Grid.Canvas.Font.Color := clBlack;
      Grid.Canvas.Font.Style := [];
    end;
    Exit;
  end;
  if not (gdSelected in aState) then
    Exit;
  if Grid.Focused then
  begin
    Grid.Canvas.Brush.Color := clHighlight;
    Grid.Canvas.Font.Color := clHighlightText;
  end
  else
  begin
    Grid.Canvas.Brush.Color := $00E6E6E6;
    Grid.Canvas.Font.Color := clWindowText;
  end;
end;

procedure TAuswahlMaler.Betreten(Sender: TObject);
var
  Formular: TCustomForm;
  i: Integer;
begin
  if Assigned(AltBetreten) then
    AltBetreten(Sender);
  if not (Sender is TControl) then
    Exit;
  Formular := GetParentForm(TControl(Sender));
  if Formular = nil then
    Exit;
  for i := 0 to Formular.ComponentCount - 1 do
    if Formular.Components[i] is TCustomGrid then
      TCustomGrid(Formular.Components[i]).Invalidate;
end;

procedure TAuswahlMaler.Verlassen(Sender: TObject);
begin
  if Assigned(AltVerlassen) then
    AltVerlassen(Sender);
  if Sender is TCustomGrid then
    TCustomGrid(Sender).Invalidate;
end;

procedure AuswahlFarben(Formular: TCustomForm);

  procedure Suchen(Eltern: TWinControl);
  var
    i: Integer;
    Grid: TCustomDrawGrid;
    Maler: TAuswahlMaler;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
      if Eltern.Controls[i] is TWinControl then
        Suchen(TWinControl(Eltern.Controls[i]));
    if not (Eltern is TCustomDrawGrid) then
      Exit;
    Grid := TCustomDrawGrid(Eltern);
    for i := 0 to Grid.ComponentCount - 1 do
      if Grid.Components[i] is TAuswahlMaler then
        Exit;
    Maler := TAuswahlMaler.Create(Grid);
    Maler.AltZeichnen := Grid.OnPrepareCanvas;
    Maler.AltBetreten := Grid.OnEnter;
    Maler.AltVerlassen := Grid.OnExit;
    Grid.OnPrepareCanvas := @Maler.Zeichnen;
    Grid.OnEnter := @Maler.Betreten;
    Grid.OnExit := @Maler.Verlassen;
  end;

begin
  if Formular <> nil then
    Suchen(Formular);
end;

{$IFDEF MSWINDOWS}
type
  TDwmSetAttr = function(hwnd: THandle; attr: Cardinal; pv: Pointer;
    cb: Cardinal): LongInt; stdcall;

var
  DwmLib: TLibHandle = NilHandle;
  DwmSet: TDwmSetAttr = nil;
  DwmGeprueft: Boolean = False;

function DwmBereit: Boolean;
begin
  if not DwmGeprueft then
  begin
    DwmGeprueft := True;
    DwmSet := nil;
    DwmLib := LoadLibrary('dwmapi.dll');
    if DwmLib <> NilHandle then
      Pointer(DwmSet) := GetProcAddress(DwmLib, 'DwmSetWindowAttribute');
  end;
  Result := Assigned(DwmSet);
end;
{$ENDIF}

function TitelTextHell(const Farbe: TColor): Boolean;
var
  C: TColor;
  Rot, Gruen, Blau, Hell: Integer;
begin
  C := ColorToRGB(Farbe);
  Rot := Red(C);
  Gruen := Green(C);
  Blau := Blue(C);
  Hell := (Rot * 299 + Gruen * 587 + Blau * 114) div 1000;
  Result := Hell < 140;
end;

function TitelFarbeGelesen(out Farbe: TColor): Boolean;
var
  Text: string;
  Wert: Integer;
begin
  Result := False;
  Farbe := clBtnFace;
  Text := Trim(ueinstellung.ElementZustand(QAllgemein, BelegartHaupt, AktuellerBenutzer,
    'titel_farbe'));
  if (Length(Text) < 6) or not TryStrToInt('$' + Text, Wert) then
    Exit;
  Farbe := Wert and $FFFFFF;
  Result := True;
end;

procedure TitelleisteFaerben(Formular: TCustomForm);
{$IFDEF MSWINDOWS}
const
  DWMWA_CAPTION_COLOR = 35;
  DWMWA_TEXT_COLOR = 36;
  DWMWA_COLOR_DEFAULT = $FFFFFFFF;
var
  Farbe: TColor;
  CaptionFarbe, TextFarbe: Cardinal;
{$ENDIF}
begin
{$IFDEF MSWINDOWS}
  if (Formular = nil) or (csDestroying in Formular.ComponentState) then
    Exit;
  if not Formular.HandleAllocated then
    Exit;
  if not DwmBereit then
    Exit;
  if TitelFarbeGelesen(Farbe) then
  begin
    CaptionFarbe := Cardinal(ColorToRGB(Farbe)) and $FFFFFF;
    if TitelTextHell(Farbe) then
      TextFarbe := Cardinal(ColorToRGB(clWhite)) and $FFFFFF
    else
      TextFarbe := Cardinal(ColorToRGB(clBlack)) and $FFFFFF;
  end
  else
  begin
    CaptionFarbe := DWMWA_COLOR_DEFAULT;
    TextFarbe := DWMWA_COLOR_DEFAULT;
  end;
  DwmSet(Formular.Handle, DWMWA_CAPTION_COLOR, @CaptionFarbe, SizeOf(CaptionFarbe));
  DwmSet(Formular.Handle, DWMWA_TEXT_COLOR, @TextFarbe, SizeOf(TextFarbe));
{$ENDIF}
end;

procedure TitelleistenAktualisieren;
var
  i: Integer;
begin
  for i := 0 to Screen.CustomFormCount - 1 do
    TitelleisteFaerben(Screen.CustomForms[i]);
end;

procedure EinstellungenNeuAnwenden(Formular: TCustomForm);
var
  i: Integer;
  Merk: TMerk;
begin
  TitelleistenAktualisieren;
  for i := 0 to Screen.CustomFormCount - 1 do
    KnopfleistenQuelle(Screen.CustomForms[i], QAllgemein, BelegartHaupt);
  if Formular = nil then
    Exit;
  SuchfensterNeu(Formular);
  ArtikelwahlNeu(Formular);
  StueckNeu(Formular);
  BelegNeu(Formular);
  if (Formular is TSuchfenster) or (Formular.ClassName = 'TArtikelWahl') or
     (Formular.ClassName = 'TStueckWahl') or
     (Formular.ClassName = 'TStuecklisteFenster') or
     (Formular is TBelegfenster) then
    Exit;
  Merk := MerkSuchen(Formular);
  if Merk = nil then
    Exit;
  FensterAnwenden(Formular);
  SichtAnwenden(Formular, Merk.Fenster, Merk.Kontext);
end;

initialization
  Merker := TList.Create;
  KiStaende := TList.Create;
  Haken := TFensterHaken.Create;
  Offen := False;
  Screen.AddHandlerFormVisibleChanged(@Haken.Sichtbar);
  Screen.AddHandlerActiveFormChanged(@Haken.Aktiv);
  Screen.AddHandlerRemoveForm(@Haken.Weg);
  Application.AddOnKeyDownBeforeHandler(@Haken.Taste);

finalization
  Application.RemoveOnKeyDownBeforeHandler(@Haken.Taste);
  Screen.RemoveHandlerActiveFormChanged(@Haken.Aktiv);
  Screen.RemoveHandlerFormVisibleChanged(@Haken.Sichtbar);
  Screen.RemoveHandlerRemoveForm(@Haken.Weg);
  Haken.Free;
  Merker.Free;
  KiStaende.Free;

end.
