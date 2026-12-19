unit ueinstellfenster;

{ Einstellungsfenster einer Standardliste.
  Reiter: Fenster, dann Daten. Speichern ist F10.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, ueinstellung;

function EinstellungenZeigen(var Satz: TEinstellung; Admin: Boolean;
  Quellform: TCustomForm = nil): Boolean;
function AllgemeinZeigen: Boolean;

implementation

uses
  Controls, StdCtrls, ExtCtrls, ComCtrls, Dialogs, Graphics, LCLType,
  ubenutzer, udatenbank, ufenster, ufensterprobe;

type
  TEinstellForm = class(TForm)
  public
    Satz: TEinstellung;
    Admin: Boolean;
    EditLinks, EditOben, EditBreite, EditHoehe: TEdit;
    EditSortierung, EditFilter: TEdit;
    MemoSql, MemoHinweis: TMemo;
    CheckKaskade: TCheckBox;
    ComboFokus, ComboBild, ComboArt: TComboBox;
    Schalter: array of TButton;
    ElementTitel: TStringList;
    ElementSchluessel: TStringList;
    Quellform: TCustomForm;
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure SchalterKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
    procedure KaskadeKlick(Sender: TObject);
    procedure LageKlick(Sender: TObject);
    procedure FarbeWaehlen(Sender: TObject);
    procedure FarbeStandard(Sender: TObject);
    procedure ExplorerLage(Sender: TObject);
    procedure NurSchliessen(Sender: TObject; var Key: Word; Shift: TShiftState);
  end;

function FokusSpeichern(const Text: string): string; forward;
function BildSpeichern(const Text: string): string; forward;

procedure SchalterListe(Quelle: Integer; Schluessel, Titel: TStrings);
begin
  Schluessel.Clear;
  Titel.Clear;
  if Quelle = QArtikelAussuchen then
  begin
    Schluessel.CommaText := 'neu,aendern,kopieren,loeschen,gruppen,einheit,ek,vk,positionstext';
    Titel.CommaText := 'Neu,Ändern,Kopieren,Löschen,Gruppen,Einheit,EK,VK,Positionstext';
  end
  else if Quelle = QStueckAussuchen then
  begin
    Schluessel.CommaText := 'neu,aendern,kopieren,loeschen,gruppen,gruppe';
    Titel.CommaText := 'Neu,Ändern,Kopieren,Löschen,Gruppen,Gruppe';
  end
  else
  begin
    Schluessel.CommaText := 'neu,kopieren,aendern,loeschen,ende';
    Titel.CommaText := 'Neu,Kopieren,Ändern,Löschen,Ende';
  end;
end;

procedure NurVorhandene(Form: TCustomForm; Schluessel, Titel: TStrings);

  function Passt(const Key: string): Boolean;
  var
    n: Integer;
    Text: string;
  begin
    if (Key = 'einheit') or (Key = 'ek') or (Key = 'vk') or
       (Key = 'positionstext') or (Key = 'gruppen') or (Key = 'gruppe') then
      Exit(True);
    if Form = nil then
      Exit(True);
    Result := False;
    for n := 0 to Form.ComponentCount - 1 do
      if Form.Components[n] is TButton then
      begin
        Text := LowerCase(TButton(Form.Components[n]).Caption);
        if (Key = 'neu') and (Pos('neu', Text) > 0) then
          Exit(True);
        if (Key = 'kopieren') and (Pos('kopier', Text) > 0) then
          Exit(True);
        if (Key = 'aendern') and ((Pos('änder', Text) > 0) or (Pos('aender', Text) > 0)) then
          Exit(True);
        if (Key = 'loeschen') and ((Pos('lösch', Text) > 0) or (Pos('loesch', Text) > 0)) then
          Exit(True);
        if (Key = 'ende') and ((Pos('ende', Text) > 0) or (Pos('übernehm', Text) > 0) or
           (Pos('uebernehm', Text) > 0) or (Pos('speicher', Text) > 0) or
           (Pos('schlie', Text) > 0)) then
          Exit(True);
      end;
  end;

var
  i: Integer;
begin
  if Schluessel = nil then
    Exit;
  for i := Schluessel.Count - 1 downto 0 do
    if not Passt(Schluessel[i]) then
    begin
      if (Titel <> nil) and (i < Titel.Count) then
        Titel.Delete(i);
      Schluessel.Delete(i);
    end;
end;

function NaechsterZustand(const Bisher: string): string;
begin
  if Bisher = 'sichtbar' then
    Result := 'ausgegraut'
  else if Bisher = 'ausgegraut' then
    Result := 'unsichtbar'
  else
    Result := 'sichtbar';
end;

procedure TEinstellForm.SchalterKlick(Sender: TObject);
var
  Knopf: TButton;
  Zustand: string;
begin
  Knopf := TButton(Sender);
  Zustand := NaechsterZustand(Knopf.Hint);
  Knopf.Hint := Zustand;
  if (Knopf.Tag >= 0) and (Knopf.Tag < ElementTitel.Count) then
    Knopf.Caption := ElementTitel[Knopf.Tag] + ': ' + Zustand;
end;

procedure TEinstellForm.LageKlick(Sender: TObject);
begin
  if (Quellform = nil) or (csDestroying in Quellform.ComponentState) then
  begin
    ShowMessage('Es ist kein Fenster geöffnet, dessen Lage übernommen werden kann.');
    Exit;
  end;
  EditLinks.Text := IntToStr(Quellform.Left);
  EditOben.Text := IntToStr(Quellform.Top);
  EditBreite.Text := IntToStr(Quellform.Width);
  EditHoehe.Text := IntToStr(Quellform.Height);
  CheckKaskade.Checked := False;
  KaskadeKlick(nil);
end;

procedure TEinstellForm.FarbeWaehlen(Sender: TObject);
var
  Dialog: TColorDialog;
  Muster: TPanel;
begin
  Muster := TPanel(FindComponent('PanelTitelFarbe'));
  if Muster = nil then
    Exit;
  Dialog := TColorDialog.Create(Self);
  try
    if Muster.Tag = 1 then
      Dialog.Color := Muster.Color;
    if Dialog.Execute then
    begin
      Muster.Color := Dialog.Color;
      Muster.Tag := 1;
    end;
  finally
    Dialog.Free;
  end;
end;

procedure TEinstellForm.ExplorerLage(Sender: TObject);
var
  i: Integer;
  Haupt: TForm;
  Links, Oben: TEdit;
begin
  Haupt := nil;
  for i := 0 to Screen.FormCount - 1 do
    if Screen.Forms[i].ClassName = 'THauptfenster' then
      Haupt := Screen.Forms[i];
  Links := TEdit(FindComponent('EditExplorerLinks'));
  Oben := TEdit(FindComponent('EditExplorerOben'));
  if (Haupt = nil) or (Links = nil) or (Oben = nil) then
  begin
    ShowMessage('Das Explorerfenster ist nicht geöffnet.');
    Exit;
  end;
  Links.Text := IntToStr(Haupt.Left);
  Oben.Text := IntToStr(Haupt.Top);
end;

procedure TEinstellForm.FarbeStandard(Sender: TObject);
var
  Muster: TPanel;
begin
  Muster := TPanel(FindComponent('PanelTitelFarbe'));
  if Muster = nil then
    Exit;
  Muster.Tag := 0;
  Muster.Color := clBtnFace;
end;

procedure TEinstellForm.KaskadeKlick(Sender: TObject);
begin
  EditLinks.Enabled := not CheckKaskade.Checked;
  EditOben.Enabled := EditLinks.Enabled;
  EditBreite.Enabled := EditLinks.Enabled;
  EditHoehe.Enabled := EditLinks.Enabled;
end;

procedure TEinstellForm.SpeichernKlick(Sender: TObject);
var
  Liste: TStringList;
  i: Integer;
  Fehler: string;
begin
  Satz.Kaskadiert := CheckKaskade.Checked;
  Satz.Links := StrToIntDef(Trim(EditLinks.Text), 0);
  Satz.Oben := StrToIntDef(Trim(EditOben.Text), 0);
  Satz.Breite := StrToIntDef(Trim(EditBreite.Text), 0);
  Satz.Hoehe := StrToIntDef(Trim(EditHoehe.Text), 0);
  Satz.Hinweis := MemoHinweis.Text;
  if Admin then
    Satz.SqlText := MemoSql.Text;
  Satz.Sortierung := Trim(EditSortierung.Text);
  Satz.Filter := Trim(EditFilter.Text);
  if not EinstellungSpeichern(Satz, Fehler) then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  Liste := TStringList.Create;
  try
    for i := 0 to High(Schalter) do
      Liste.Add(ElementSchluessel[Schalter[i].Tag] + '=' + Schalter[i].Hint);
    ElementeSchreiben(Satz.QuelleId, Satz.Belegart, Satz.Benutzer, Liste);
  finally
    Liste.Free;
  end;
  if ComboFokus <> nil then
    ElementWertSetzen(Satz.QuelleId, Satz.Belegart, Satz.Benutzer, 'startfokus',
      FokusSpeichern(ComboFokus.Text));
  ModalResult := mrOk;
end;

procedure TEinstellForm.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TEinstellForm.NurSchliessen(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_F10 then
  begin
    ModalResult := mrOk;
    Key := 0;
  end;
end;

procedure TEinstellForm.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if (Key = VK_F10) or ((Key = VK_RETURN) and (ssCtrl in Shift)) then
  begin
    SpeichernKlick(nil);
    Key := 0;
  end;
end;

function Feld(Eltern: TWinControl; Links, Oben, Breite: Integer;
  const Text: string): TEdit;
begin
  Result := TEdit.Create(Eltern);
  Result.Parent := Eltern;
  Result.SetBounds(Links, Oben, Breite, 22);
  Result.Text := Text;
end;

function FokusSpeichern(const Text: string): string;
begin
  if Text = 'Gruppenliste' then
    Result := 'gruppe'
  else if (Text = 'Liste') or (Text = 'Artikelliste') or (Text = 'Stücklistenliste') then
    Result := 'liste'
  else
    Result := 'suchfeld';
end;

function BildSpeichern(const Text: string): string;
begin
  if (Text = '') or (Text = '(kein Bild)') then
    Result := 'kein'
  else
    Result := Text;
end;

procedure FokusWaehlen(Combo: TComboBox; const Wert: string; Aussuchen: Boolean);
begin
  if Wert = 'liste' then
  begin
    if Aussuchen then
      Combo.ItemIndex := 2
    else
      Combo.ItemIndex := 1;
  end
  else if Wert = 'gruppe' then
    Combo.ItemIndex := 1
  else
    Combo.ItemIndex := 0;
end;

function EinstellungenZeigen(var Satz: TEinstellung; Admin: Boolean;
  Quellform: TCustomForm = nil): Boolean;
  var
  Form: TEinstellForm;
  Seiten: TPageControl;
  FensterBlatt, Daten: TTabSheet;
  Unten: TPanel;
  Speichern, Abbrechen: TButton;
  Beschriftung: TLabel;
  Schluessel, Titel: TStringList;
  i, HinweisOben, Reihen: Integer;
  Zustand, FestText: string;
begin
  Schluessel := nil;
  Titel := nil;
  Form := TEinstellForm.CreateNew(nil);
  try
    Form.Satz := Satz;
    Form.Quellform := Quellform;
    Form.Admin := Admin or DarfSqlAendern;
    Form.Caption := 'Einstellungen für ' + QuelleName(Satz.QuelleId);
    Form.Width := 640;
    Form.Height := 480;
    Form.Position := poScreenCenter;
    Form.KeyPreview := True;
    Form.BorderStyle := bsDialog;
    Form.OnKeyDown := @Form.Taste;
    Unten := TPanel.Create(Form);
    Unten.Parent := Form;
    Unten.Align := alBottom;
    Unten.Height := 49;
    Unten.BevelOuter := bvNone;
    Unten.Caption := '';
    Unten.Tag := TastenleistenTag;
    TastenleisteKennzeichnen(Unten);
    with TLabel.Create(Form) do
    begin
      Parent := Unten;
      SetBounds(8, 5, 110, 14);
      Alignment := taCenter;
      AutoSize := False;
      Caption := 'ESC';
      Font.Color := clTeal;
      Font.Height := -11;
      Font.Name := 'MS Sans Serif';
      ParentFont := False;
    end;
    Abbrechen := TButton.Create(Form);
    Abbrechen.Parent := Unten;
    Abbrechen.SetBounds(8, 22, 110, 22);
    Abbrechen.Caption := 'abbrechen';
    Abbrechen.Cancel := True;
    Abbrechen.OnClick := @Form.AbbrechenKlick;
    with TLabel.Create(Form) do
    begin
      Parent := Unten;
      SetBounds(500, 5, 120, 14);
      Alignment := taCenter;
      AutoSize := False;
      Anchors := [akTop, akRight];
      Caption := 'F10';
      Font.Color := clTeal;
      Font.Height := -11;
      Font.Name := 'MS Sans Serif';
      ParentFont := False;
    end;
    Speichern := TButton.Create(Form);
    Speichern.Parent := Unten;
    Speichern.Name := 'ButtonSpeichern';
    Speichern.SetBounds(500, 22, 120, 22);
    Speichern.Anchors := [akTop, akRight];
    Speichern.Caption := 'speichern';
    Speichern.OnClick := @Form.SpeichernKlick;
    Seiten := TPageControl.Create(Form);
    Seiten.Parent := Form;
    Seiten.Align := alClient;
    with TEdit.Create(Form) do
    begin
      Name := 'EditKi';
      if Text = Name then
        Text := '';
      Parent := Form;
      TextHint := 'KI-Eingabe ...';
      Hint := 'Einstellungen: ' + QuelleName(Satz.QuelleId);
      Anchors := [akTop, akLeft];
      SetBounds(250, 4, 330, 22);
      BringToFront;
    end;
    FensterBlatt := TTabSheet.Create(Form);
    FensterBlatt.PageControl := Seiten;
    FensterBlatt.Caption := 'Fenster';
    Form.CheckKaskade := TCheckBox.Create(Form);
    Form.CheckKaskade.Parent := FensterBlatt;
    Form.CheckKaskade.SetBounds(16, 12, 220, 22);
    Form.CheckKaskade.Caption := 'kaskadiert';
    Form.CheckKaskade.Checked := Satz.Kaskadiert or (Satz.Breite <= 40);
    Form.CheckKaskade.OnClick := @Form.KaskadeKlick;
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(16, 48, 40, 16);
    Beschriftung.Caption := 'Links';
    Form.EditLinks := Feld(FensterBlatt, 60, 44, 60, IntToStr(Satz.Links));
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(140, 48, 40, 16);
    Beschriftung.Caption := 'Oben';
    Form.EditOben := Feld(FensterBlatt, 184, 44, 60, IntToStr(Satz.Oben));
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(260, 48, 50, 16);
    Beschriftung.Caption := 'Breite';
    Form.EditBreite := Feld(FensterBlatt, 314, 44, 60, IntToStr(Satz.Breite));
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(390, 48, 40, 16);
    Beschriftung.Caption := 'Höhe';
    Form.EditHoehe := Feld(FensterBlatt, 434, 44, 60, IntToStr(Satz.Hoehe));
    with TButton.Create(Form) do
    begin
      Parent := FensterBlatt;
      SetBounds(16, 72, 250, 24);
      Caption := 'Aktuelle Position übernehmen';
      OnClick := @Form.LageKlick;
    end;
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(16, 104, 110, 16);
    Beschriftung.Caption := 'Startfokus';
    Form.ComboFokus := TComboBox.Create(Form);
    Form.ComboFokus.Parent := FensterBlatt;
    Form.ComboFokus.Style := csDropDownList;
    Form.ComboFokus.SetBounds(130, 100, 180, 22);
    Form.ComboFokus.Items.Add('Suchfeld');
    if (Satz.QuelleId = QArtikelAussuchen) or (Satz.QuelleId = QStueckAussuchen) then
    begin
      Form.ComboFokus.Items.Add('Gruppenliste');
      if Satz.QuelleId = QArtikelAussuchen then
        Form.ComboFokus.Items.Add('Artikelliste')
      else
        Form.ComboFokus.Items.Add('Stücklistenliste');
      FokusWaehlen(Form.ComboFokus,
        ElementZustand(Satz.QuelleId, Satz.Belegart, Satz.Benutzer, 'startfokus'), True);
      if ElementZustand(Satz.QuelleId, Satz.Belegart, Satz.Benutzer, 'startfokus') = '' then
        Form.ComboFokus.ItemIndex := 1;
    end
    else
    begin
      Form.ComboFokus.Items.Add('Liste');
      FokusWaehlen(Form.ComboFokus,
        ElementZustand(Satz.QuelleId, Satz.Belegart, Satz.Benutzer, 'startfokus'), False);
    end;
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(16, 164, 500, 16);
    Beschriftung.Caption := 'Klick wechselt sichtbar, ausgegraut, unsichtbar.';
    Schluessel := TStringList.Create;
    Titel := TStringList.Create;
    Form.ElementTitel := Titel;
    Form.ElementSchluessel := Schluessel;
    SchalterListe(Satz.QuelleId, Schluessel, Titel);
    NurVorhandene(Form.Quellform, Schluessel, Titel);
    SetLength(Form.Schalter, Schluessel.Count);
    for i := 0 to Schluessel.Count - 1 do
    begin
      Zustand := ElementZustand(Satz.QuelleId, Satz.Belegart, Satz.Benutzer, Schluessel[i]);
      if Zustand = '' then
        Zustand := 'sichtbar';
      Form.Schalter[i] := TButton.Create(Form);
      Form.Schalter[i].Parent := FensterBlatt;
      Form.Schalter[i].SetBounds(16 + (i mod 3) * 190, 188 + (i div 3) * 32, 180, 26);
      Form.Schalter[i].Tag := i;
      Form.Schalter[i].Hint := Zustand;
      Form.Schalter[i].Caption := Titel[i] + ': ' + Zustand;
      Form.Schalter[i].OnClick := @Form.SchalterKlick;
    end;
    Reihen := (Schluessel.Count + 2) div 3;
    HinweisOben := 196 + Reihen * 32;
    FestText := QuelleHinweis(Satz.QuelleId);
    if FestText <> '' then
    begin
      Beschriftung := TLabel.Create(Form);
      Beschriftung.Parent := FensterBlatt;
      Beschriftung.SetBounds(16, HinweisOben, 560, 36);
      Beschriftung.AutoSize := False;
      Beschriftung.WordWrap := True;
      Beschriftung.Caption := FestText;
      HinweisOben := HinweisOben + 40;
    end;
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(16, HinweisOben, 400, 16);
    Beschriftung.Caption := 'Hinweis';
    Form.MemoHinweis := TMemo.Create(Form);
    Form.MemoHinweis.Parent := FensterBlatt;
    Form.MemoHinweis.SetBounds(16, HinweisOben + 18, 560, 48);
    Form.MemoHinweis.Text := Satz.Hinweis;
    if HinweisOben + 120 > 420 then
      Form.Height := HinweisOben + 180;
    Form.KaskadeKlick(nil);
    Daten := TTabSheet.Create(Form);
    Daten.PageControl := Seiten;
    Daten.Caption := 'Daten';
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := Daten;
    Beschriftung.SetBounds(16, 8, 500, 16);
    Beschriftung.Caption := 'Abfrage. Daraus kommen die Spalten. Nur der Administrator ändert sie.';
    Form.MemoSql := TMemo.Create(Form);
    Form.MemoSql.Parent := Daten;
    Form.MemoSql.SetBounds(16, 28, 580, 160);
    Form.MemoSql.Text := Satz.SqlText;
    Form.MemoSql.Enabled := Form.Admin;
    if not Form.Admin then
      Form.MemoSql.Color := clBtnFace;
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := Daten;
    Beschriftung.SetBounds(16, 204, 80, 16);
    Beschriftung.Caption := 'Sortierung';
    Form.EditSortierung := Feld(Daten, 110, 200, 200, Satz.Sortierung);
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := Daten;
    Beschriftung.SetBounds(16, 236, 80, 16);
    Beschriftung.Caption := 'Filter';
    Form.EditFilter := Feld(Daten, 110, 232, 200, Satz.Filter);
    Seiten.ActivePage := FensterBlatt;
    if FensterStattModal(Form) then
      Result := False
    else
      Result := Form.ShowModal = mrOk;
    if Result then
      Satz := Form.Satz;
  finally
    Form.Free;
    Schluessel.Free;
    Titel.Free;
  end;
end;

function AllgemeinZeigen: Boolean;
var
  Form: TEinstellForm;
  Abbrechen, Speichern: TButton;
  Rechts, Unten, StartLinks, StartOben, ExplorerLinks, ExplorerOben: TEdit;
  Hinweis: TLabel;
  Bild, Art: TComboBox;
  Muster: TPanel;
  Name, ArtName, Farbtext: string;
  Farbwert: Integer;
begin
  Form := TEinstellForm.CreateNew(nil);
  try
    Form.Caption := 'Einstellungen für Allgemein';
    Form.Position := poScreenCenter;
    Form.BorderStyle := bsDialog;
    Form.Width := 460;
    Form.Height := 450;
    Form.KeyPreview := True;
    Form.OnKeyDown := @Form.NurSchliessen;
    Hinweis := TLabel.Create(Form);
    Hinweis.Parent := Form;
    Hinweis.SetBounds(16, 12, 380, 36);
    Hinweis.AutoSize := False;
    Hinweis.WordWrap := True;
    Hinweis.Caption :=
      'So weit rückt das nächste Fenster gegenüber dem letzten. ' +
      'Start Links und Start Oben sind freiwillig; leer nimmt das Hauptfenster. ' +
      'Der Haken „kaskadiert“ steht im einzelnen Fenster.';
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 60, 160, 16);
      Caption := 'Abstand nach rechts';
    end;
    Rechts := TEdit.Create(Form);
    Rechts.Parent := Form;
    Rechts.SetBounds(190, 56, 60, 22);
    Rechts.Text := IntToStr(KaskadenSchritt('schritt_links', 9));
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(268, 60, 70, 16);
      Caption := 'Start Links';
    end;
    StartLinks := TEdit.Create(Form);
    StartLinks.Parent := Form;
    StartLinks.SetBounds(344, 56, 52, 22);
    if KaskadenStart('kaskade_links', Farbwert) then
      StartLinks.Text := IntToStr(Farbwert)
    else
      StartLinks.Text := '';
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 92, 160, 16);
      Caption := 'Abstand nach unten';
    end;
    Unten := TEdit.Create(Form);
    Unten.Parent := Form;
    Unten.SetBounds(190, 88, 60, 22);
    Unten.Text := IntToStr(KaskadenSchritt('schritt_oben', 26));
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(268, 92, 70, 16);
      Caption := 'Start Oben';
    end;
    StartOben := TEdit.Create(Form);
    StartOben.Parent := Form;
    StartOben.SetBounds(344, 88, 52, 22);
    if KaskadenStart('kaskade_oben', Farbwert) then
      StartOben.Text := IntToStr(Farbwert)
    else
      StartOben.Text := '';
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 124, 200, 16);
      Caption := 'Knopfleisten, für das ganze Programm';
    end;
    Bild := TComboBox.Create(Form);
    Bild.Parent := Form;
    Bild.Style := csDropDownList;
    Bild.SetBounds(16, 144, 160, 22);
    Bild.Items.Add('(kein Bild)');
    Bild.Items.Add('Feininger1');
    Bild.Items.Add('MAV');
    Bild.Items.Add('MUCHA4');
    Bild.Items.Add('Madagaskar');
    Bild.Items.Add('Tastaturblau1');
    Bild.Items.Add('Tastaturblau2');
    Name := ElementZustand(QAllgemein, BelegartHaupt, AktuellerBenutzer, 'hintergrund');
    Bild.ItemIndex := Bild.Items.IndexOf(Name);
    if Bild.ItemIndex < 0 then
      Bild.ItemIndex := 0;
    Art := TComboBox.Create(Form);
    Art.Parent := Form;
    Art.Style := csDropDownList;
    Art.SetBounds(184, 144, 120, 22);
    Art.Items.Add('gekachelt');
    Art.Items.Add('einpassen');
    ArtName := ElementZustand(QAllgemein, BelegartHaupt, AktuellerBenutzer, 'hintergrund_art');
    if ArtName = 'einpassen' then
      Art.ItemIndex := 1
    else
      Art.ItemIndex := 0;
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 180, 280, 16);
      Caption := 'Farbe der Titelleiste';
    end;
    Muster := TPanel.Create(Form);
    Muster.Name := 'PanelTitelFarbe';
    Muster.Parent := Form;
    Muster.SetBounds(16, 202, 36, 22);
    Muster.BevelOuter := bvLowered;
    Muster.ParentColor := False;
    Muster.ParentBackground := False;
    Muster.Caption := '';
    Farbtext := Trim(ElementZustand(QAllgemein, BelegartHaupt, AktuellerBenutzer,
      'titel_farbe'));
    if (Length(Farbtext) >= 6) and TryStrToInt('$' + Farbtext, Farbwert) then
    begin
      Muster.Tag := 1;
      Muster.Color := Farbwert and $FFFFFF;
    end
    else
    begin
      Muster.Tag := 0;
      Muster.Color := clBtnFace;
    end;
    with TButton.Create(Form) do
    begin
      Parent := Form;
      SetBounds(60, 200, 110, 26);
      Caption := 'auswählen';
      OnClick := @Form.FarbeWaehlen;
    end;
    with TButton.Create(Form) do
    begin
      Parent := Form;
      SetBounds(178, 200, 110, 26);
      Caption := 'Standard';
      OnClick := @Form.FarbeStandard;
    end;
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 240, 280, 16);
      Caption := 'Explorer, Startposition';
    end;
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 268, 40, 16);
      Caption := 'Links';
    end;
    ExplorerLinks := TEdit.Create(Form);
    ExplorerLinks.Name := 'EditExplorerLinks';
    ExplorerLinks.Parent := Form;
    ExplorerLinks.SetBounds(60, 264, 60, 22);
    if KaskadenStart('explorer_links', Farbwert) then
      ExplorerLinks.Text := IntToStr(Farbwert)
    else
      ExplorerLinks.Text := '';
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(132, 268, 40, 16);
      Caption := 'Oben';
    end;
    ExplorerOben := TEdit.Create(Form);
    ExplorerOben.Name := 'EditExplorerOben';
    ExplorerOben.Parent := Form;
    ExplorerOben.SetBounds(176, 264, 60, 22);
    if KaskadenStart('explorer_oben', Farbwert) then
      ExplorerOben.Text := IntToStr(Farbwert)
    else
      ExplorerOben.Text := '';
    with TButton.Create(Form) do
    begin
      Parent := Form;
      SetBounds(248, 262, 196, 26);
      Caption := 'Aktuelle Position übernehmen';
      OnClick := @Form.ExplorerLage;
    end;
    Abbrechen := TButton.Create(Form);
    Abbrechen.ModalResult := mrCancel;
    Speichern := TButton.Create(Form);
    Speichern.Default := True;
    Speichern.ModalResult := mrOk;
    EinstellTastenleiste(Form, Abbrechen, Speichern);
    if FensterStattModal(Form) then
      Exit;
    Result := Form.ShowModal = mrOk;
    if not Result then
      Exit;
    if StrToIntDef(Trim(Rechts.Text), -1) < 0 then
    begin
      ShowMessage('Der Abstand nach rechts muss eine Zahl sein.');
      Exit(False);
    end;
    if StrToIntDef(Trim(Unten.Text), -1) < 0 then
    begin
      ShowMessage('Der Abstand nach unten muss eine Zahl sein.');
      Exit(False);
    end;
    if (Trim(StartLinks.Text) <> '') and (StrToIntDef(Trim(StartLinks.Text), -1) < 0) then
    begin
      ShowMessage('Start Links muss leer oder eine Zahl sein.');
      Exit(False);
    end;
    if (Trim(StartOben.Text) <> '') and (StrToIntDef(Trim(StartOben.Text), -1) < 0) then
    begin
      ShowMessage('Start Oben muss leer oder eine Zahl sein.');
      Exit(False);
    end;
    if (Trim(ExplorerLinks.Text) <> '') and not TryStrToInt(Trim(ExplorerLinks.Text), Farbwert) then
    begin
      ShowMessage('Links muss leer oder eine Zahl sein.');
      Exit(False);
    end;
    if (Trim(ExplorerOben.Text) <> '') and not TryStrToInt(Trim(ExplorerOben.Text), Farbwert) then
    begin
      ShowMessage('Oben muss leer oder eine Zahl sein.');
      Exit(False);
    end;
    PlanlosDB.ParameterSetzen('schritt_links', Trim(Rechts.Text));
    PlanlosDB.ParameterSetzen('schritt_oben', Trim(Unten.Text));
    PlanlosDB.ParameterSetzen('kaskade_links', Trim(StartLinks.Text));
    PlanlosDB.ParameterSetzen('kaskade_oben', Trim(StartOben.Text));
    PlanlosDB.ParameterSetzen('explorer_links', Trim(ExplorerLinks.Text));
    PlanlosDB.ParameterSetzen('explorer_oben', Trim(ExplorerOben.Text));
    ElementWertSetzen(QAllgemein, BelegartHaupt, AktuellerBenutzer, 'hintergrund',
      BildSpeichern(Bild.Text));
    if Art.Text = 'einpassen' then
      ElementWertSetzen(QAllgemein, BelegartHaupt, AktuellerBenutzer, 'hintergrund_art',
        'einpassen')
    else
      ElementWertSetzen(QAllgemein, BelegartHaupt, AktuellerBenutzer, 'hintergrund_art',
        'kachel');
    if Muster.Tag = 1 then
      ElementWertSetzen(QAllgemein, BelegartHaupt, AktuellerBenutzer, 'titel_farbe',
        IntToHex(ColorToRGB(Muster.Color) and $FFFFFF, 6))
    else
      ElementWertSetzen(QAllgemein, BelegartHaupt, AktuellerBenutzer, 'titel_farbe', '');
    EinstellungenNeuAnwenden(nil);
  finally
    Form.Free;
  end;
end;

end.
