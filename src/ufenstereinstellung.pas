unit ufenstereinstellung;

{ Fenstereinstellungen. Die Admin-Ansicht zeigt zusätzlich die SQL-Abfrage.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, CheckLst,
  Graphics, LCLType, ComCtrls, ufensterdaten;

type
  TFensterEinstellung = class(TForm)
    LabelKontext: TLabel;
    LabelSpalten: TLabel;
    ListSpalten: TCheckListBox;
    LabelSortierung: TLabel;
    EditSortierung: TEdit;
    LabelFilter: TLabel;
    EditFilter: TEdit;
    LabelSql: TLabel;
    MemoSql: TMemo;
    PanelKnopf: TPanel;
    LabelEsc: TLabel;
    ButtonAbbrechen: TButton;
    LabelF10: TLabel;
    ButtonSpeichern: TButton;
    procedure FormZeigen(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure AbbrechenKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
  private
    FSatz: TFensterSatz;
    FAdmin: Boolean;
    FSpaltenNamen: TStringList;
  public
    procedure Vorbereiten(const Satz: TFensterSatz; Admin: Boolean;
      const SpaltenNamen: TStrings);
  end;

function FensterEinstellungZeigen(var Satz: TFensterSatz; Admin: Boolean;
  const SpaltenNamen: TStrings): Boolean;
function SichtEinstellungZeigen(const Fenster, Kontext: string): Boolean;

implementation

{$R *.lfm}

function FensterEinstellungZeigen(var Satz: TFensterSatz; Admin: Boolean;
  const SpaltenNamen: TStrings): Boolean;
var
  Fenster: TFensterEinstellung;
begin
  Fenster := TFensterEinstellung.Create(Application);
  try
    Fenster.Vorbereiten(Satz, Admin, SpaltenNamen);
    Result := Fenster.ShowModal = mrOk;
    if Result then
      Satz := Fenster.FSatz;
  finally
    Fenster.Free;
  end;
end;

procedure TFensterEinstellung.Vorbereiten(const Satz: TFensterSatz; Admin: Boolean;
  const SpaltenNamen: TStrings);
var
  i: Integer;
  Sichtbar: string;
begin
  FSatz := Satz;
  FAdmin := Admin;
  FSpaltenNamen := TStringList.Create;
  if SpaltenNamen <> nil then
    FSpaltenNamen.Assign(SpaltenNamen);
  if Admin then
    Caption := 'Fenstereinstellungen (Verwaltung)'
  else
    Caption := 'Fenstereinstellungen';
  LabelSql.Visible := Admin;
  MemoSql.Visible := Admin;
  if Admin then
  begin
    Height := 460;
    MemoSql.Text := Satz.SqlText;
  end
  else
    Height := 340;
  if Satz.Kontext = '' then
    LabelKontext.Caption := 'Fenster ' + Satz.Fenster + ', allgemeine Vorgabe.'
  else
    LabelKontext.Caption := 'Fenster ' + Satz.Fenster + ', Kontext ' + Satz.Kontext + '.';
  Sichtbar := ',' + Satz.Spalten + ',';
  ListSpalten.Items.BeginUpdate;
  try
    ListSpalten.Items.Clear;
    for i := 0 to FSpaltenNamen.Count - 1 do
    begin
      ListSpalten.Items.Add(FSpaltenNamen[i]);
      if (Satz.Spalten = '') or (Pos(',' + FSpaltenNamen[i] + ',', Sichtbar) > 0) then
        ListSpalten.Checked[i] := True;
    end;
  finally
    ListSpalten.Items.EndUpdate;
  end;
  EditSortierung.Text := Satz.Sortierung;
  EditFilter.Text := Satz.Filter;
end;

procedure TFensterEinstellung.FormZeigen(Sender: TObject);
begin
end;

procedure TFensterEinstellung.SpeichernKlick(Sender: TObject);
var
  i: Integer;
  Liste, Fehler: string;
begin
  Liste := '';
  for i := 0 to ListSpalten.Items.Count - 1 do
    if ListSpalten.Checked[i] then
    begin
      if Liste <> '' then
        Liste := Liste + ',';
      Liste := Liste + ListSpalten.Items[i];
    end;
  FSatz.Spalten := Liste;
  FSatz.Sortierung := Trim(EditSortierung.Text);
  FSatz.Filter := Trim(EditFilter.Text);
  if FAdmin then
    FSatz.SqlText := Trim(MemoSql.Text);
  if not FensterSpeichern(FSatz, Fehler) then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  ModalResult := mrOk;
end;

procedure TFensterEinstellung.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TFensterEinstellung.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_F10 then
  begin
    SpeichernKlick(nil);
    Key := 0;
  end
  else if Key = VK_F12 then
    Key := 0;
end;

type
  TSichtFenster = class(TForm)
  public
    Kontext: string;
    Schalter: array of TButton;
    ZeilenFeld: TEdit;
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure SchalterKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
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

function ZustandsText(const Zustand: string): string;
begin
  if Zustand = 'unsichtbar' then
    Result := 'unsichtbar'
  else if Zustand = 'ausgegraut' then
    Result := 'ausgegraut'
  else
    Result := 'sichtbar';
end;

function ElementTitel(const Element: string): string;
begin
  if Element = 'neu' then Result := 'Neu'
  else if Element = 'kopieren' then Result := 'Kopieren'
  else if Element = 'aendern' then Result := 'Ändern'
  else if Element = 'loeschen' then Result := 'Löschen'
  else if Element = 'suchen' then Result := 'Suchen'
  else if Element = 'speichern' then Result := 'Speichern'
  else if Element = 'ausgabe' then Result := 'Drucken'
  else if Element = 'kopftext' then Result := 'Kopftext'
  else if Element = 'briefkopf' then Result := 'Briefkopf'
  else if Element = 'ki' then Result := 'KI'
  else if Element = 'positionstext' then Result := 'Positionstext'
  else if Element = 'gruppen' then Result := 'Gruppen'
  else Result := Element;
end;

procedure TSichtFenster.SchalterKlick(Sender: TObject);
var
  Knopf: TButton;
  Zustand, Element: string;
  Trennung: Integer;
begin
  Knopf := TButton(Sender);
  Trennung := Pos('|', Knopf.Hint);
  Element := Copy(Knopf.Hint, 1, Trennung - 1);
  Zustand := NaechsterZustand(Copy(Knopf.Hint, Trennung + 1, MaxInt));
  Knopf.Hint := Element + '|' + Zustand;
  Knopf.Caption := ElementTitel(Element) + ': ' + ZustandsText(Zustand);
end;

procedure TSichtFenster.SpeichernKlick(Sender: TObject);
var
  Listen: array[0..2] of TStringList;
  Namen: array[0..2] of string;
  i, n, Slot: Integer;
  FensterName: string;
begin
  Namen[0] := 'beleg';
  Namen[1] := 'artikelwahl';
  Namen[2] := 'artikel';
  for i := 0 to 2 do
    Listen[i] := TStringList.Create;
  try
    for i := 0 to High(Schalter) do
    begin
      FensterName := Schalter[i].HelpKeyword;
      Slot := -1;
      for n := 0 to 2 do
        if Namen[n] = FensterName then
          Slot := n;
      if Slot < 0 then
        Continue;
      Listen[Slot].Add(Copy(Schalter[i].Hint, 1, Pos('|', Schalter[i].Hint) - 1) +
        '=' + Copy(Schalter[i].Hint, Pos('|', Schalter[i].Hint) + 1, MaxInt));
    end;
    for i := 0 to 2 do
      if Listen[i].Count > 0 then
      begin
        if Namen[i] = 'artikel' then
          ElementeSchreiben(Namen[i], '', Listen[i])
        else
          ElementeSchreiben(Namen[i], Kontext, Listen[i]);
      end;
    if ZeilenFeld <> nil then
      TextzeilenSchreiben('beleg', Kontext, StrToIntDef(Trim(ZeilenFeld.Text), 3));
  finally
    for i := 0 to 2 do
      Listen[i].Free;
  end;
  ModalResult := mrOk;
end;

procedure TSichtFenster.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TSichtFenster.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_F10 then
  begin
    SpeichernKlick(nil);
    Key := 0;
  end;
end;

function SchalterAn(Form: TSichtFenster; Eltern: TWinControl;
  const FensterName, Element: string; Links, Oben, Breite: Integer): TButton;
var
  Zustand: string;
  n: Integer;
begin
  if FensterName = 'artikel' then
    Zustand := ElementZustand(FensterName, '', Element)
  else
    Zustand := ElementZustand(FensterName, Form.Kontext, Element);
  if Zustand = '' then
    Zustand := 'sichtbar';
  Result := TButton.Create(Form);
  Result.Parent := Eltern;
  Result.HelpKeyword := FensterName;
  Result.Hint := Element + '|' + Zustand;
  Result.ShowHint := False;
  Result.SetBounds(Links, Oben, Breite, 28);
  Result.Caption := ElementTitel(Element) + ': ' + ZustandsText(Zustand);
  Result.OnClick := @Form.SchalterKlick;
  n := Length(Form.Schalter);
  SetLength(Form.Schalter, n + 1);
  Form.Schalter[n] := Result;
end;

procedure SeiteFuellen(Form: TSichtFenster; Seite: TTabSheet; const FensterName: string);
var
  Beschriftung: TLabel;
begin
  if FensterName = 'beleg' then
  begin
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := Seite;
    Beschriftung.SetBounds(16, 8, 200, 16);
    Beschriftung.Caption := 'Positionstext, Zeilen';
    Form.ZeilenFeld := TEdit.Create(Form);
    Form.ZeilenFeld.Parent := Seite;
    Form.ZeilenFeld.SetBounds(220, 4, 40, 22);
    Form.ZeilenFeld.Text := IntToStr(TextzeilenLesen('beleg', Form.Kontext));
    SchalterAn(Form, Seite, FensterName, 'briefkopf', 16, 36, 140);
    SchalterAn(Form, Seite, FensterName, 'kopftext', 168, 36, 140);
    SchalterAn(Form, Seite, FensterName, 'ki', 320, 36, 100);
    SchalterAn(Form, Seite, FensterName, 'neu', 16, 220, 100);
    SchalterAn(Form, Seite, FensterName, 'kopieren', 124, 220, 100);
    SchalterAn(Form, Seite, FensterName, 'aendern', 232, 220, 100);
    SchalterAn(Form, Seite, FensterName, 'loeschen', 340, 220, 100);
    SchalterAn(Form, Seite, FensterName, 'suchen', 16, 260, 100);
    SchalterAn(Form, Seite, FensterName, 'speichern', 124, 260, 100);
    SchalterAn(Form, Seite, FensterName, 'ausgabe', 232, 260, 100);
  end
  else if FensterName = 'artikelwahl' then
  begin
    SchalterAn(Form, Seite, FensterName, 'neu', 16, 180, 110);
    SchalterAn(Form, Seite, FensterName, 'aendern', 134, 180, 110);
    SchalterAn(Form, Seite, FensterName, 'kopieren', 252, 180, 110);
    SchalterAn(Form, Seite, FensterName, 'loeschen', 370, 180, 110);
    SchalterAn(Form, Seite, FensterName, 'gruppen', 16, 220, 200);
  end
  else
  begin
    SchalterAn(Form, Seite, FensterName, 'positionstext', 16, 36, 160);
    SchalterAn(Form, Seite, FensterName, 'ki', 188, 36, 100);
    SchalterAn(Form, Seite, FensterName, 'speichern', 16, 180, 140);
  end;
end;

function SichtEinstellungZeigen(const Fenster, Kontext: string): Boolean;
var
  Form: TSichtFenster;
  Seiten: TPageControl;
  Blatt: TTabSheet;
  Unten: TPanel;
  Abbrechen, Speichern: TButton;
begin
  Form := TSichtFenster.CreateNew(Application);
  try
    Form.Kontext := Kontext;
    Form.Caption := 'Fenstereinstellungen';
    Form.Width := 560;
    Form.Height := 420;
    Form.Position := poScreenCenter;
    Form.KeyPreview := True;
    Form.OnKeyDown := @Form.Taste;
    Unten := TPanel.Create(Form);
    Unten.Parent := Form;
    Unten.Align := alBottom;
    Unten.Height := 40;
    Unten.BevelOuter := bvNone;
    Abbrechen := TButton.Create(Form);
    Abbrechen.Parent := Unten;
    Abbrechen.SetBounds(8, 8, 92, 24);
    Abbrechen.Caption := 'abbrechen';
    Abbrechen.Cancel := True;
    Abbrechen.OnClick := @Form.AbbrechenKlick;
    Speichern := TButton.Create(Form);
    Speichern.Parent := Unten;
    Speichern.Name := 'ButtonSpeichern';
    Speichern.SetBounds(440, 8, 100, 24);
    Speichern.Anchors := [akTop, akRight];
    Speichern.Caption := 'speichern';
    Speichern.OnClick := @Form.SpeichernKlick;
    Seiten := TPageControl.Create(Form);
    Seiten.Parent := Form;
    Seiten.Align := alClient;
    Blatt := TTabSheet.Create(Form);
    Blatt.PageControl := Seiten;
    Blatt.Caption := 'Beleg';
    SeiteFuellen(Form, Blatt, 'beleg');
    Blatt := TTabSheet.Create(Form);
    Blatt.PageControl := Seiten;
    Blatt.Caption := 'Artikel aussuchen';
    SeiteFuellen(Form, Blatt, 'artikelwahl');
    if Fenster = 'artikelwahl' then
      Seiten.ActivePageIndex := 1;
    Unten.BringToFront;
    Result := Form.ShowModal = mrOk;
  finally
    Form.Free;
  end;
end;

end.
