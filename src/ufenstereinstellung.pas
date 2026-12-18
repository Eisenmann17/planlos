unit ufenstereinstellung;

{ Fenstereinstellungen. Die Admin-Ansicht zeigt zusätzlich die SQL-Abfrage.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, CheckLst,
  Graphics, LCLType, ComCtrls, ufensterdaten, udatenbank, ustueckliste;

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
function EinstellungenZeigen(const Titel: string; var Satz: TFensterSatz;
  Admin: Boolean; SpaltenNamen: TStrings; Formular: TCustomForm): Boolean;

implementation

{$R *.lfm}

uses
  ufenster;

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

type
  TEinstellFenster = class(TForm)
  public
    Kontext: string;
    FensterName: string;
    IstAdmin: Boolean;
    Satz: TFensterSatz;
    Formular: TCustomForm;
    Schalter: array of TButton;
    ZeilenFeld: TEdit;
    EditSortierung: TEdit;
    EditFilter: TEdit;
    MemoSql: TMemo;
    ListSpalten: TCheckListBox;
    EditLinks: TEdit;
    EditOben: TEdit;
    EditBreite: TEdit;
    EditHoehe: TEdit;
    EditSchrittX: TEdit;
    EditSchrittY: TEdit;
    CheckKaskade: TCheckBox;
    CheckZeilenBeleg: TCheckBox;
    CheckZeilenDruck: TCheckBox;
    CheckGewichtSumme: TCheckBox;
    CheckGewichtBeleg: TCheckBox;
    CheckStundenSumme: TCheckBox;
    CheckStundenBeleg: TCheckBox;
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure SchalterKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
    procedure SitzKlick(Sender: TObject);
  end;

procedure TEinstellFenster.SchalterKlick(Sender: TObject);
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

procedure TEinstellFenster.SitzKlick(Sender: TObject);
var
  Fehler: string;
  Gemerkter: TFensterSatz;
begin
  if Formular = nil then
    Exit;
  EditLinks.Text := IntToStr(Formular.Left);
  EditOben.Text := IntToStr(Formular.Top);
  EditBreite.Text := IntToStr(Formular.Width);
  EditHoehe.Text := IntToStr(Formular.Height);
  CheckKaskade.Checked := False;
  if not FensterMitVorgabe(Satz.Fenster, Satz.Kontext, Formular.Left, Formular.Top,
    Formular.Width, Formular.Height, Gemerkter, Fehler) then
    ShowMessage(Fehler)
  else
    Satz := Gemerkter;
end;

procedure TEinstellFenster.SpeichernKlick(Sender: TObject);
var
  Liste: TStringList;
  i: Integer;
  Fehler, Spalten: string;
begin
  Liste := TStringList.Create;
  try
    for i := 0 to High(Schalter) do
      if Schalter[i].HelpKeyword = 'beleg' then
        Liste.Add(Copy(Schalter[i].Hint, 1, Pos('|', Schalter[i].Hint) - 1) + '=' +
          Copy(Schalter[i].Hint, Pos('|', Schalter[i].Hint) + 1, MaxInt));
    if Liste.Count > 0 then
      ElementeSchreiben('beleg', Kontext, Liste);
    Liste.Clear;
    for i := 0 to High(Schalter) do
      if Schalter[i].HelpKeyword = 'artikelwahl' then
        Liste.Add(Copy(Schalter[i].Hint, 1, Pos('|', Schalter[i].Hint) - 1) + '=' +
          Copy(Schalter[i].Hint, Pos('|', Schalter[i].Hint) + 1, MaxInt));
    if Liste.Count > 0 then
      ElementeSchreiben('artikelwahl', Kontext, Liste);
    Liste.Clear;
    for i := 0 to High(Schalter) do
      if Schalter[i].HelpKeyword = 'stuecklistewahl' then
        Liste.Add(Copy(Schalter[i].Hint, 1, Pos('|', Schalter[i].Hint) - 1) + '=' +
          Copy(Schalter[i].Hint, Pos('|', Schalter[i].Hint) + 1, MaxInt));
    if Liste.Count > 0 then
      ElementeSchreiben('stuecklistewahl', Kontext, Liste);
    Liste.Clear;
    for i := 0 to High(Schalter) do
      if Schalter[i].HelpKeyword = 'dbpflege' then
        Liste.Add(Copy(Schalter[i].Hint, 1, Pos('|', Schalter[i].Hint) - 1) + '=' +
          Copy(Schalter[i].Hint, Pos('|', Schalter[i].Hint) + 1, MaxInt));
    if Liste.Count > 0 then
      ElementeSchreiben('dbpflege', Kontext, Liste);
    if CheckZeilenBeleg <> nil then
    begin
      Liste.Clear;
      if CheckZeilenBeleg.Checked then
        Liste.Add('zeilen_beleg=sichtbar')
      else
        Liste.Add('zeilen_beleg=unsichtbar');
      if CheckZeilenDruck.Checked then
        Liste.Add('zeilen_druck=sichtbar')
      else
        Liste.Add('zeilen_druck=unsichtbar');
      if (CheckGewichtSumme <> nil) and CheckGewichtSumme.Checked then
        Liste.Add('gewicht_summe=sichtbar')
      else
        Liste.Add('gewicht_summe=unsichtbar');
      if (CheckGewichtBeleg <> nil) and CheckGewichtBeleg.Checked then
        Liste.Add('gewicht_beleg=sichtbar')
      else
        Liste.Add('gewicht_beleg=unsichtbar');
      if (CheckStundenSumme <> nil) and CheckStundenSumme.Checked then
        Liste.Add('stunden_summe=sichtbar')
      else
        Liste.Add('stunden_summe=unsichtbar');
      if (CheckStundenBeleg <> nil) and CheckStundenBeleg.Checked then
        Liste.Add('stunden_beleg=sichtbar')
      else
        Liste.Add('stunden_beleg=unsichtbar');
      ElementeSchreiben('stueckliste', '', Liste);
    end;
  finally
    Liste.Free;
  end;
  if ZeilenFeld <> nil then
    TextzeilenSchreiben('beleg', Kontext, StrToIntDef(Trim(ZeilenFeld.Text), 3));
  if EditSortierung <> nil then
    Satz.Sortierung := Trim(EditSortierung.Text);
  if EditFilter <> nil then
    Satz.Filter := Trim(EditFilter.Text);
  if (ListSpalten <> nil) and (ListSpalten.Items.Count > 0) then
  begin
    Spalten := '';
    for i := 0 to ListSpalten.Items.Count - 1 do
      if ListSpalten.Checked[i] then
      begin
        if Spalten <> '' then
          Spalten := Spalten + ',';
        Spalten := Spalten + ListSpalten.Items[i];
      end;
    Satz.Spalten := Spalten;
  end;
  if (MemoSql <> nil) and IstAdmin then
    Satz.SqlText := Trim(MemoSql.Text);
  if CheckKaskade.Checked then
  begin
    Satz.Breite := 0;
    Satz.Hoehe := 0;
  end
  else
  begin
    Satz.Links := StrToIntDef(Trim(EditLinks.Text), Satz.Links);
    Satz.Oben := StrToIntDef(Trim(EditOben.Text), Satz.Oben);
    Satz.Breite := StrToIntDef(Trim(EditBreite.Text), Satz.Breite);
    Satz.Hoehe := StrToIntDef(Trim(EditHoehe.Text), Satz.Hoehe);
  end;
  if not FensterSpeichern(Satz, Fehler, IstAdmin) then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  if (EditSchrittX <> nil) and (PlanlosDB <> nil) and PlanlosDB.Verbunden then
  begin
    PlanlosDB.ParameterSetzen('schritt_links',
      IntToStr(StrToIntDef(Trim(EditSchrittX.Text), 9)));
    PlanlosDB.ParameterSetzen('schritt_oben',
      IntToStr(StrToIntDef(Trim(EditSchrittY.Text), 26)));
  end;
  ModalResult := mrOk;
end;

procedure TEinstellFenster.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TEinstellFenster.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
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

procedure SchalterAuf(Form: TEinstellFenster; Eltern: TWinControl;
  const FensterDerSchalter, Element: string; Links, Oben, Breite: Integer);
var
  Zustand: string;
  Knopf: TButton;
  n: Integer;
begin
  if FensterDerSchalter = 'artikel' then
    Zustand := ElementZustand(FensterDerSchalter, '', Element)
  else
    Zustand := ElementZustand(FensterDerSchalter, Form.Kontext, Element);
  if Zustand = '' then
    Zustand := 'sichtbar';
  Knopf := TButton.Create(Form);
  Knopf.Parent := Eltern;
  Knopf.HelpKeyword := FensterDerSchalter;
  Knopf.Hint := Element + '|' + Zustand;
  Knopf.ShowHint := False;
  Knopf.SetBounds(Links, Oben, Breite, 28);
  Knopf.Caption := ElementTitel(Element) + ': ' + ZustandsText(Zustand);
  Knopf.OnClick := @Form.SchalterKlick;
  n := Length(Form.Schalter);
  SetLength(Form.Schalter, n + 1);
  Form.Schalter[n] := Knopf;
end;

procedure SeiteGrau(Eltern: TWinControl; const Hinweis: string);
var
  Text: TLabel;
begin
  Eltern.Enabled := False;
  Text := TLabel.Create(Eltern);
  Text.Parent := Eltern;
  Text.SetBounds(16, 16, 420, 40);
  Text.Caption := Hinweis;
  Text.Enabled := False;
end;

function EinstellungenZeigen(const Titel: string; var Satz: TFensterSatz;
  Admin: Boolean; SpaltenNamen: TStrings; Formular: TCustomForm): Boolean;
var
  Form: TEinstellFenster;
  Seiten: TPageControl;
  Daten, SichtBeleg, SichtWahl, FensterBlatt: TTabSheet;
  Unten: TPanel;
  Abbrechen, Speichern, Sitz: TButton;
  Beschriftung: TLabel;
  i: Integer;
  Sichtbar: string;

  procedure TasteSchild(Links, Breite: Integer; const Text: string; Rechts: Boolean);
  var
    Schild: TLabel;
  begin
    Schild := TLabel.Create(Form);
    Schild.Parent := Unten;
    Schild.AutoSize := False;
    Schild.Alignment := taCenter;
    Schild.Layout := tlCenter;
    Schild.Transparent := False;
    Schild.ParentColor := False;
    Schild.Color := clWhite;
    Schild.Caption := Text;
    Schild.Font.Color := clTeal;
    Schild.Font.Height := -11;
    Schild.Font.Name := 'MS Sans Serif';
    Schild.ParentFont := False;
    Schild.SetBounds(Links, 5, Breite, 14);
    if Rechts then
      Schild.Anchors := [akTop, akRight];
  end;

begin
  Form := TEinstellFenster.CreateNew(Application);
  try
    Form.Kontext := Satz.Kontext;
    Form.FensterName := Satz.Fenster;
    Form.IstAdmin := Admin;
    Form.Satz := Satz;
    Form.Formular := Formular;
    Form.Caption := Titel;
    Form.Width := 640;
    Form.Height := 460;
    Form.Position := poScreenCenter;
    Form.KeyPreview := True;
    Form.OnKeyDown := @Form.Taste;
    Unten := TPanel.Create(Form);
    Unten.Parent := Form;
    Unten.Align := alBottom;
    Unten.Height := 49;
    Unten.BevelOuter := bvNone;
    Unten.Caption := '';
    TastenleisteKennzeichnen(Unten);
    TasteSchild(8, 92, 'ESC', False);
    Abbrechen := TButton.Create(Form);
    Abbrechen.Parent := Unten;
    Abbrechen.SetBounds(8, 22, 92, 22);
    Abbrechen.Caption := 'abbrechen';
    Abbrechen.Cancel := True;
    Abbrechen.OnClick := @Form.AbbrechenKlick;
    TasteSchild(500, 100, 'F10', True);
    Speichern := TButton.Create(Form);
    Speichern.Parent := Unten;
    Speichern.Name := 'ButtonSpeichern';
    Speichern.SetBounds(500, 22, 100, 22);
    Speichern.Anchors := [akTop, akRight];
    Speichern.Caption := 'speichern';
    Speichern.OnClick := @Form.SpeichernKlick;
    Seiten := TPageControl.Create(Form);
    Seiten.Parent := Form;
    Seiten.Align := alClient;
    Daten := TTabSheet.Create(Form);
    Daten.PageControl := Seiten;
    Daten.Caption := 'Daten';
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := Daten;
    Beschriftung.SetBounds(16, 12, 80, 16);
    Beschriftung.Caption := 'Sortierung';
    Form.EditSortierung := TEdit.Create(Form);
    Form.EditSortierung.Parent := Daten;
    Form.EditSortierung.SetBounds(110, 8, 280, 22);
    Form.EditSortierung.Text := Satz.Sortierung;
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := Daten;
    Beschriftung.SetBounds(16, 40, 80, 16);
    Beschriftung.Caption := 'Filter';
    Form.EditFilter := TEdit.Create(Form);
    Form.EditFilter.Parent := Daten;
    Form.EditFilter.SetBounds(110, 36, 280, 22);
    Form.EditFilter.Text := Satz.Filter;
    if (SpaltenNamen <> nil) and (SpaltenNamen.Count > 0) then
    begin
      Form.ListSpalten := TCheckListBox.Create(Form);
      Form.ListSpalten.Parent := Daten;
      Form.ListSpalten.SetBounds(16, 68, 280, 140);
      Sichtbar := ',' + Satz.Spalten + ',';
      for i := 0 to SpaltenNamen.Count - 1 do
      begin
        Form.ListSpalten.Items.Add(SpaltenNamen[i]);
        Form.ListSpalten.Checked[i] := (Satz.Spalten = '') or
          (Pos(',' + SpaltenNamen[i] + ',', Sichtbar) > 0);
      end;
    end
    else
    begin
      Beschriftung := TLabel.Create(Form);
      Beschriftung.Parent := Daten;
      Beschriftung.SetBounds(16, 72, 280, 36);
      Beschriftung.AutoSize := False;
      Beschriftung.WordWrap := True;
      Beschriftung.Caption := 'An dieser Stelle gibt es keine Spaltenliste.';
    end;
    Form.MemoSql := TMemo.Create(Form);
    Form.MemoSql.Parent := Daten;
    Form.MemoSql.SetBounds(310, 68, 280, 80);
    Form.MemoSql.Text := Satz.SqlText;
    Form.MemoSql.Enabled := Admin;
    if not Admin then
    begin
      Beschriftung := TLabel.Create(Form);
      Beschriftung.Parent := Daten;
      Beschriftung.SetBounds(310, 48, 280, 16);
      Beschriftung.Caption := 'Abfrage nur in der Verwaltung';
      Beschriftung.Enabled := False;
    end;
    SichtBeleg := nil;
    if (Satz.Fenster = 'beleg') or (Satz.Fenster = 'dbpflege') or
       (Satz.Fenster = 'stueckliste') then
    begin
    SichtBeleg := TTabSheet.Create(Form);
    SichtBeleg.PageControl := Seiten;
    SichtBeleg.Caption := 'Beleg';
    if Satz.Fenster = 'beleg' then
    begin
      Beschriftung := TLabel.Create(Form);
      Beschriftung.Parent := SichtBeleg;
      Beschriftung.SetBounds(16, 8, 200, 16);
      Beschriftung.Caption := 'Positionstext, Zeilen';
      Form.ZeilenFeld := TEdit.Create(Form);
      Form.ZeilenFeld.Parent := SichtBeleg;
      Form.ZeilenFeld.SetBounds(220, 4, 40, 22);
      Form.ZeilenFeld.Text := IntToStr(TextzeilenLesen('beleg', Satz.Kontext));
      SchalterAuf(Form, SichtBeleg, 'beleg', 'briefkopf', 16, 36, 140);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'kopftext', 168, 36, 140);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'ki', 320, 36, 100);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'neu', 16, 80, 100);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'kopieren', 124, 80, 100);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'aendern', 232, 80, 100);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'loeschen', 340, 80, 100);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'suchen', 16, 120, 100);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'speichern', 124, 120, 100);
      SchalterAuf(Form, SichtBeleg, 'beleg', 'ausgabe', 232, 120, 100);
    end
    else if Satz.Fenster = 'dbpflege' then
    begin
      SichtBeleg.Caption := 'Datenbankpflege';
      SchalterAuf(Form, SichtBeleg, 'dbpflege', 'bearbeiten', 16, 16, 180);
    end
    else if Satz.Fenster = 'stueckliste' then
    begin
      SichtBeleg.Caption := 'Stückliste';
      Form.CheckZeilenBeleg := TCheckBox.Create(Form);
      Form.CheckZeilenBeleg.Parent := SichtBeleg;
      Form.CheckZeilenBeleg.SetBounds(16, 16, 420, 22);
      Form.CheckZeilenBeleg.Caption := 'Enthaltene Artikel im Beleg auflisten';
      Form.CheckZeilenBeleg.Checked := StueckZeilenImBeleg;
      Form.CheckZeilenDruck := TCheckBox.Create(Form);
      Form.CheckZeilenDruck.Parent := SichtBeleg;
      Form.CheckZeilenDruck.SetBounds(16, 44, 420, 22);
      Form.CheckZeilenDruck.Caption :=
        'Enthaltene Artikel im Ausdruck auflisten, ohne Einzelpreise';
      Form.CheckZeilenDruck.Checked := StueckZeilenImDruck;
      Form.CheckGewichtSumme := TCheckBox.Create(Form);
      Form.CheckGewichtSumme.Parent := SichtBeleg;
      Form.CheckGewichtSumme.SetBounds(16, 72, 420, 22);
      Form.CheckGewichtSumme.Caption := 'Gewicht summieren und anzeigen';
      Form.CheckGewichtSumme.Checked := GewichtSummeAn;
      Form.CheckGewichtBeleg := TCheckBox.Create(Form);
      Form.CheckGewichtBeleg.Parent := SichtBeleg;
      Form.CheckGewichtBeleg.SetBounds(16, 100, 420, 22);
      Form.CheckGewichtBeleg.Caption := 'Gewicht in den Beleg übernehmen';
      Form.CheckGewichtBeleg.Checked := GewichtInBeleg;
      Form.CheckStundenSumme := TCheckBox.Create(Form);
      Form.CheckStundenSumme.Parent := SichtBeleg;
      Form.CheckStundenSumme.SetBounds(16, 128, 420, 22);
      Form.CheckStundenSumme.Caption := 'Stunden summieren und anzeigen';
      Form.CheckStundenSumme.Checked := StundenSummeAn;
      Form.CheckStundenBeleg := TCheckBox.Create(Form);
      Form.CheckStundenBeleg.Parent := SichtBeleg;
      Form.CheckStundenBeleg.SetBounds(16, 156, 420, 22);
      Form.CheckStundenBeleg.Caption := 'Stunden in den Beleg übernehmen';
      Form.CheckStundenBeleg.Checked := StundenInBeleg;
    end
    end;
    SichtWahl := nil;
    if (Satz.Fenster = 'beleg') or (Satz.Fenster = 'artikelwahl') or
       (Satz.Fenster = 'stuecklistewahl') then
    begin
    SichtWahl := TTabSheet.Create(Form);
    SichtWahl.PageControl := Seiten;
    SichtWahl.Caption := 'Artikel aussuchen';
    if Satz.Fenster = 'stuecklistewahl' then
      begin
        SichtWahl.Caption := 'Stückliste aussuchen';
        SchalterAuf(Form, SichtWahl, 'stuecklistewahl', 'neu', 16, 16, 110);
        SchalterAuf(Form, SichtWahl, 'stuecklistewahl', 'aendern', 134, 16, 110);
        SchalterAuf(Form, SichtWahl, 'stuecklistewahl', 'kopieren', 252, 16, 110);
        SchalterAuf(Form, SichtWahl, 'stuecklistewahl', 'loeschen', 370, 16, 110);
        SchalterAuf(Form, SichtWahl, 'stuecklistewahl', 'gruppen', 16, 56, 220);
      end
      else
      begin
        SchalterAuf(Form, SichtWahl, 'artikelwahl', 'neu', 16, 16, 110);
        SchalterAuf(Form, SichtWahl, 'artikelwahl', 'aendern', 134, 16, 110);
        SchalterAuf(Form, SichtWahl, 'artikelwahl', 'kopieren', 252, 16, 110);
        SchalterAuf(Form, SichtWahl, 'artikelwahl', 'loeschen', 370, 16, 110);
        SchalterAuf(Form, SichtWahl, 'artikelwahl', 'gruppen', 16, 56, 200);
      end;
    end;
    FensterBlatt := TTabSheet.Create(Form);
    FensterBlatt.PageControl := Seiten;
    FensterBlatt.Caption := 'Fenster';
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(16, 16, 60, 16);
    Beschriftung.Caption := 'Links';
    Form.EditLinks := TEdit.Create(Form);
    Form.EditLinks.Parent := FensterBlatt;
    Form.EditLinks.SetBounds(80, 12, 60, 22);
    Form.EditLinks.Text := IntToStr(Satz.Links);
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(150, 16, 40, 16);
    Beschriftung.Caption := 'Oben';
    Form.EditOben := TEdit.Create(Form);
    Form.EditOben.Parent := FensterBlatt;
    Form.EditOben.SetBounds(196, 12, 60, 22);
    Form.EditOben.Text := IntToStr(Satz.Oben);
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(270, 16, 50, 16);
    Beschriftung.Caption := 'Breite';
    Form.EditBreite := TEdit.Create(Form);
    Form.EditBreite.Parent := FensterBlatt;
    Form.EditBreite.SetBounds(324, 12, 60, 22);
    Form.EditBreite.Text := IntToStr(Satz.Breite);
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(396, 16, 40, 16);
    Beschriftung.Caption := 'Höhe';
    Form.EditHoehe := TEdit.Create(Form);
    Form.EditHoehe.Parent := FensterBlatt;
    Form.EditHoehe.SetBounds(440, 12, 60, 22);
    Form.EditHoehe.Text := IntToStr(Satz.Hoehe);
    Form.CheckKaskade := TCheckBox.Create(Form);
    Form.CheckKaskade.Parent := FensterBlatt;
    Form.CheckKaskade.SetBounds(16, 48, 220, 22);
    Form.CheckKaskade.Caption := 'kaskadiert';
    Form.CheckKaskade.Checked := (Satz.Breite <= 40) or (Satz.Hoehe <= 40);
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(16, 84, 140, 16);
    Beschriftung.Caption := 'Abstand links';
    Form.EditSchrittX := TEdit.Create(Form);
    Form.EditSchrittX.Parent := FensterBlatt;
    Form.EditSchrittX.SetBounds(160, 80, 50, 22);
    Form.EditSchrittX.Text := IntToStr(KaskadenSchritt('schritt_links', 9));
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(230, 84, 140, 16);
    Beschriftung.Caption := 'Abstand unten';
    Form.EditSchrittY := TEdit.Create(Form);
    Form.EditSchrittY.Parent := FensterBlatt;
    Form.EditSchrittY.SetBounds(370, 80, 50, 22);
    Form.EditSchrittY.Text := IntToStr(KaskadenSchritt('schritt_oben', 26));
    Sitz := TButton.Create(Form);
    Sitz.Parent := FensterBlatt;
    Sitz.SetBounds(16, 120, 200, 28);
    Sitz.Caption := 'aktuellen Sitz speichern';
    Sitz.OnClick := @Form.SitzKlick;
    if (Satz.Fenster <> 'suche') and (Satz.Fenster <> 'beleg') and
       (Satz.Fenster <> 'artikelwahl') and (Satz.Fenster <> 'stuecklistewahl') then
      Daten.TabVisible := False;
    Unten.BringToFront;
    Seiten.ActivePage := FensterBlatt;
    if SichtBeleg <> nil then
      Seiten.ActivePage := SichtBeleg
    else if SichtWahl <> nil then
      Seiten.ActivePage := SichtWahl;
    Result := Form.ShowModal = mrOk;
    if Result then
      Satz := Form.Satz;
  finally
    Form.Free;
  end;
end;

end.
