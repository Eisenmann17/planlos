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
{ Beschriftung bündig zum Knopf, Bildrand rund um die Gruppe. }
procedure KnopfgruppenRichten(Leiste: TWinControl);

type
  TKiKontext = record
    Formular: string;
    Datensatz: string;
  end;

{ Merkt Formular und offenen Datensatz. Der Mikrofon-Klick liest das. }
procedure KiKontextSetzen(Formular: TCustomForm; const Art, Datensatz: string);
function KiLetzterKontext: TKiKontext;

implementation

uses
  LCLType, Dialogs, Graphics, ExtCtrls, ubenutzer, udatenbank, ueinstellung,
  ufensterdaten,
  ufenstereinstellung,
  ubeleg, umodulartfenster, uartikelwahl, ustuecklistefenster, usuche,
  ueinstellfenster;

type
  TFensterHaken = class
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Sichtbar(Sender: TObject; Formular: TCustomForm);
    procedure Weg(Sender: TObject; Formular: TCustomForm);
    procedure MikrofonKlick(Sender: TObject);
  end;

  TMerk = class
    Formular: TCustomForm;
    Fenster: string;
    Kontext: string;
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
  SchrittX, SchrittY, Index: Integer;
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
  if Haupt <> nil then
    Formular.SetBounds(Haupt.Left + Index * SchrittX, Haupt.Top + Index * SchrittY,
      Formular.Width, Formular.Height)
  else
    Formular.SetBounds(24 + Index * SchrittX, 24 + Index * SchrittY,
      Formular.Width, Formular.Height);
end;

procedure FensterAnwenden(Formular: TCustomForm);
var
  Merk: TMerk;
  Satz: TFensterSatz;
begin
  if (Formular = nil) or MitteOderAnmeldung(Formular) or
     (Formular.ClassName = 'TBelegfenster') then
    Exit;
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
  if (Merk.Fenster = 'artikel') or (Formular.ClassName = 'THauptfenster') then
  begin
    if Formular.ClassName = 'THauptfenster' then
      AllgemeinZeigen;
    Exit;
  end;
  if Merk.Fenster = 'beleg' then
  begin
    if not BelegartOeffnen(Merk.Kontext) then
      ShowMessage('Die Belegart wurde nicht gefunden.');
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
    begin
      if (Merk.Fenster = 'beleg') or (Merk.Fenster = 'artikelwahl') or
         (Merk.Fenster = 'stuecklistewahl') then
        SichtAnwenden(Formular, Merk.Fenster, Merk.Kontext);
      SpaltenAnwenden(Formular, Satz.Spalten);
    end;
  finally
    Offen := False;
    Namen.Free;
  end;
end;

function EinstellungsTitel(const Fenster, Kontext: string): string;
begin
  if Fenster = 'beleg' then
    Result := 'Einstellungen für Beleg'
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
    if (Kontrolle = 'EditBriefkopf') or (Kontrolle = 'LabelBriefkopf') or
       (Kontrolle = 'CheckBriefkopf') or (Kontrolle = 'ImageKopf') or
       (Kontrolle = 'ButtonBild') then
      Exit('briefkopf');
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

procedure TFensterHaken.MikrofonKlick(Sender: TObject);
var
  Formular: TCustomForm;
  Stand: TKiStand;
begin
  KiGemerk.Formular := '';
  KiGemerk.Datensatz := '';
  Formular := nil;
  if Sender is TControl then
    Formular := GetParentForm(TControl(Sender));
  Stand := KiStandSuchen(Formular);
  if Stand <> nil then
  begin
    KiGemerk.Formular := Stand.Art;
    KiGemerk.Datensatz := Stand.Datensatz;
  end
  else if Formular <> nil then
    KiGemerk.Formular := Formular.ClassName;
  ShowMessage('KI kommt später');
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
     (Formular.ClassName = 'TFensterEinstellung') then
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

procedure KnopfleistenOhneEigenesBild(Formular: TCustomForm); forward;
procedure LeistenAbstand(Formular: TCustomForm); forward;
procedure LeistenInhalt(Formular: TCustomForm); forward;

procedure TFensterHaken.Sichtbar(Sender: TObject; Formular: TCustomForm);
begin
  if (Formular = nil) or not Formular.Visible or Offen then
    Exit;
  KiKnopf(Formular);
  FensterAnwenden(Formular);
  LeistenAbstand(Formular);
  KnopfleistenOhneEigenesBild(Formular);
  LeistenInhalt(Formular);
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

type
  TLeistenMaler = class(TComponent)
  public
    Bild: TPicture;
    Art: string;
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
    Y := 0;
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

function IstKnopfleiste(const Leiste: TWinControl): Boolean;
var
  i: Integer;
  HatKnopf: Boolean;
  Kind: TControl;
begin
  Result := False;
  if (Leiste = nil) or not (Leiste is TPanel) or (Leiste.Height > 72) then
    Exit;
  HatKnopf := False;
  for i := 0 to Leiste.ControlCount - 1 do
  begin
    Kind := Leiste.Controls[i];
    if Kind is TButton then
      HatKnopf := True
    else if not ((Kind is TLabel) or (Kind is TBevel)) then
      Exit;
  end;
  Result := HatKnopf;
end;

type
  TLeistenNachzug = class(TComponent)
  public
    Alt: TNotifyEvent;
    procedure Groesse(Sender: TObject);
  end;

var
  LeisteRueckt: Boolean = False;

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
  Delta, AltOben, i: Integer;
  Eltern: TWinControl;
  Nachbar: TControl;
  AltGroesse: TNotifyEvent;
begin
  if (Leiste = nil) or (Need <= Leiste.ClientHeight) then
    Exit;
  Delta := Need - Leiste.ClientHeight;
  AltGroesse := Leiste.OnResize;
  Leiste.OnResize := nil;
  try
    if (Leiste.Align = alClient) and (Leiste.Parent is TWinControl) and
       (TWinControl(Leiste.Parent).Align = alBottom) then
      TWinControl(Leiste.Parent).Height := TWinControl(Leiste.Parent).Height + Delta
    else if Leiste.Align = alBottom then
    begin
      Leiste.Height := Leiste.Height + Delta;
      if (Leiste.Parent is TWinControl) and
         (TWinControl(Leiste.Parent).Align = alBottom) then
        TWinControl(Leiste.Parent).Height :=
          TWinControl(Leiste.Parent).Height + Delta;
    end
    else
    begin
      AltOben := Leiste.Top;
      Leiste.Height := Leiste.Height + Delta;
      Eltern := Leiste.Parent;
      if (Eltern = nil) or not ((akBottom in Leiste.Anchors) and
         not (akTop in Leiste.Anchors)) then
        Exit;
      for i := 0 to Eltern.ControlCount - 1 do
      begin
        Nachbar := Eltern.Controls[i];
        if (Nachbar = Leiste) or
           (Nachbar.Top + Nachbar.Height <> AltOben) then
          Continue;
        if (Nachbar.Left >= Leiste.Left + Leiste.Width) or
           (Leiste.Left >= Nachbar.Left + Nachbar.Width) then
          Continue;
        if Nachbar.Height > Delta + 20 then
          Nachbar.Height := Nachbar.Height - Delta;
      end;
    end;
  finally
    Leiste.OnResize := AltGroesse;
  end;
end;

procedure KnopfgruppenRichten(Leiste: TWinControl);
const
  Rand = 5;
  SchildHoehe = 14;
var
  i, j, KnopfZahl, SchildZahl, Beste, Schnitt, Links, Rechts: Integer;
  Knoepfe: array of TButton;
  Schilder: array of TLabel;
  Zuordnung: array of Integer;
  Benutzt: array of Boolean;
  HatSchild: Boolean;
  MinLinks, MaxRechts, FreiLinks, FreiRechts, Schub, Unten, Need: Integer;
begin
  if LeisteRueckt or not IstKnopfleiste(Leiste) then
    Exit;
  LeisteRueckt := True;
  try
    KnopfZahl := 0;
    SchildZahl := 0;
    SetLength(Knoepfe, Leiste.ControlCount);
    SetLength(Schilder, Leiste.ControlCount);
    for i := 0 to Leiste.ControlCount - 1 do
      if Leiste.Controls[i] is TButton then
      begin
        Knoepfe[KnopfZahl] := TButton(Leiste.Controls[i]);
        Inc(KnopfZahl);
      end
      else if Leiste.Controls[i] is TLabel then
      begin
        Schilder[SchildZahl] := TLabel(Leiste.Controls[i]);
        Inc(SchildZahl);
      end;
    SetLength(Knoepfe, KnopfZahl);
    SetLength(Schilder, SchildZahl);
    SetLength(Zuordnung, KnopfZahl);
    SetLength(Benutzt, SchildZahl);
    for i := 0 to KnopfZahl - 1 do
      Zuordnung[i] := -1;
    for i := 0 to SchildZahl - 1 do
      Benutzt[i] := False;
    for i := 0 to KnopfZahl - 1 do
    begin
      Beste := -1;
      Schnitt := 0;
      for j := 0 to SchildZahl - 1 do
      begin
        if Benutzt[j] then
          Continue;
        Links := Knoepfe[i].Left;
        if Schilder[j].Left > Links then
          Links := Schilder[j].Left;
        Rechts := Knoepfe[i].Left + Knoepfe[i].Width;
        if Schilder[j].Left + Schilder[j].Width < Rechts then
          Rechts := Schilder[j].Left + Schilder[j].Width;
        if Rechts - Links > Schnitt then
        begin
          Schnitt := Rechts - Links;
          Beste := j;
        end;
      end;
      if Beste >= 0 then
      begin
        Zuordnung[i] := Beste;
        Benutzt[Beste] := True;
      end;
    end;
    MinLinks := Leiste.ClientWidth;
    MaxRechts := 0;
    for i := 0 to KnopfZahl - 1 do
    begin
      if Knoepfe[i].Left < MinLinks then
        MinLinks := Knoepfe[i].Left;
      if Knoepfe[i].Left + Knoepfe[i].Width > MaxRechts then
        MaxRechts := Knoepfe[i].Left + Knoepfe[i].Width;
    end;
    if Leiste.ClientWidth >= 80 then
    begin
      FreiLinks := MinLinks;
      FreiRechts := Leiste.ClientWidth - MaxRechts;
      Schub := 0;
      if (FreiLinks < 4) and (FreiRechts > FreiLinks) then
        Schub := 4 - FreiLinks
      else if (FreiRechts < 4) and (FreiLinks > FreiRechts) then
        Schub := FreiRechts - 4;
      if Schub > 8 then
        Schub := 8;
      if Schub < -8 then
        Schub := -8;
      for i := 0 to KnopfZahl - 1 do
      begin
        if Schub <> 0 then
          Knoepfe[i].Left := Knoepfe[i].Left + Schub;
        if Knoepfe[i].Left < 4 then
        begin
          Knoepfe[i].Width := Knoepfe[i].Width - (4 - Knoepfe[i].Left);
          Knoepfe[i].Left := 4;
        end;
        if Knoepfe[i].Left + Knoepfe[i].Width > Leiste.ClientWidth - 4 then
          Knoepfe[i].Width := Leiste.ClientWidth - 4 - Knoepfe[i].Left;
        if Knoepfe[i].Width < 36 then
          Knoepfe[i].Width := 36;
      end;
    end;
    HatSchild := SchildZahl > 0;
    Unten := 0;
    for i := 0 to KnopfZahl - 1 do
    begin
      if HatSchild then
        Knoepfe[i].Top := Rand + SchildHoehe
      else
        Knoepfe[i].Top := Rand;
      if Knoepfe[i].Top + Knoepfe[i].Height > Unten then
        Unten := Knoepfe[i].Top + Knoepfe[i].Height;
      if Zuordnung[i] < 0 then
        Continue;
      j := Zuordnung[i];
      Schilder[j].AutoSize := False;
      Schilder[j].Anchors := (Knoepfe[i].Anchors * [akLeft, akRight]) + [akTop];
      Schilder[j].SetBounds(Knoepfe[i].Left, Rand, Knoepfe[i].Width, SchildHoehe);
    end;
    Need := Unten + Rand;
    LeisteHoeher(Leiste, Need);
  finally
    LeisteRueckt := False;
  end;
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
    if IstKnopfleiste(Eltern) then
    begin
      NachzugAn(Eltern);
      KnopfgruppenRichten(Eltern);
    end;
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
var
  i: Integer;
  Schild: TLabel;
begin
  for i := 0 to Leiste.ControlCount - 1 do
    if Leiste.Controls[i] is TLabel then
    begin
      Schild := TLabel(Leiste.Controls[i]);
      Schild.Transparent := not MitBild;
      Schild.ParentColor := not MitBild;
      if MitBild then
        Schild.Color := clWhite;
    end;
end;

procedure KnopfleisteHintergrund(Leiste: TWinControl; Quelle: Integer;
  const Belegart: string);
var
  Name, Art, Datei: string;
  Maler: TLeistenMaler;
  i: Integer;
  Panel: TPanel;
begin
  if not (Leiste is TPanel) then
    Exit;
  Panel := TPanel(Leiste);
  if not IstKnopfleiste(Panel) then
  begin
    LeistenbildWeg(Panel);
    Exit;
  end;
  Name := ueinstellung.ElementZustand(Quelle, BelegartOderHaupt(Belegart),
    AktuellerBenutzer, 'hintergrund');
  Art := ueinstellung.ElementZustand(Quelle, BelegartOderHaupt(Belegart),
    AktuellerBenutzer, 'hintergrund_art');
  if Name = '' then
  begin
    Name := ueinstellung.ElementZustand(QAllgemein, BelegartHaupt, AktuellerBenutzer,
      'hintergrund');
    Art := ueinstellung.ElementZustand(QAllgemein, BelegartHaupt, AktuellerBenutzer,
      'hintergrund_art');
    Panel.Tag := 2404;
  end
  else
    Panel.Tag := 2403;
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
  Panel.ParentColor := False;
  Panel.Color := clBtnFace;
  Panel.ParentBackground := False;
  Panel.OnPaint := @Maler.Malen;
  BeschriftungLesen(Panel, True);
  Panel.Invalidate;
end;

procedure LeistenAbstand(Formular: TCustomForm);

  procedure Suchen(Eltern: TWinControl);
  var
    i, n: Integer;
    Knopf: Boolean;
    Ziel: TWinControl;
  begin
    if Eltern = nil then
      Exit;
    for i := 0 to Eltern.ControlCount - 1 do
      if Eltern.Controls[i] is TWinControl then
        Suchen(TWinControl(Eltern.Controls[i]));
    if not (Eltern is TPanel) then
      Exit;
    Knopf := False;
    for n := 0 to Eltern.ControlCount - 1 do
      if Eltern.Controls[n] is TButton then
        Knopf := True;
    if not Knopf then
      Exit;
    if (Eltern.Align <> alBottom) and (Eltern.Height > 56) then
      Exit;
    Ziel := Eltern;
    if (Eltern.Align = alClient) and (Eltern.Parent is TWinControl) and
       (TWinControl(Eltern.Parent).Align = alBottom) then
      Ziel := TWinControl(Eltern.Parent);
    if Ziel.Align = alBottom then
      Ziel.BorderSpacing.Top := 8;
  end;

begin
  if Formular <> nil then
    Suchen(Formular);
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
    if not IstKnopfleiste(Eltern) then
    begin
      LeistenbildWeg(TPanel(Eltern));
      Exit;
    end;
    if Eltern.Tag = 2403 then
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
    if not IstKnopfleiste(Eltern) then
    begin
      LeistenbildWeg(TPanel(Eltern));
      Exit;
    end;
    Eltern.Tag := 0;
    KnopfleisteHintergrund(Eltern, Quelle, Belegart);
  end;

begin
  if Formular <> nil then
    Suchen(Formular);
end;

initialization
  Merker := TList.Create;
  KiStaende := TList.Create;
  Haken := TFensterHaken.Create;
  Offen := False;
  Screen.AddHandlerFormVisibleChanged(@Haken.Sichtbar);
  Screen.AddHandlerRemoveForm(@Haken.Weg);
  Application.AddOnKeyDownBeforeHandler(@Haken.Taste);

finalization
  Application.RemoveOnKeyDownBeforeHandler(@Haken.Taste);
  Screen.RemoveHandlerFormVisibleChanged(@Haken.Sichtbar);
  Screen.RemoveHandlerRemoveForm(@Haken.Weg);
  Haken.Free;
  Merker.Free;
  KiStaende.Free;

end.
