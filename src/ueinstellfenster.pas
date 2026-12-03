unit ueinstellfenster;

{ Einstellungsfenster einer Standardliste.
  Reiter: Fenster, dann Daten. Speichern ist F10.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, ueinstellung;

function EinstellungenZeigen(var Satz: TEinstellung; Admin: Boolean): Boolean;

implementation

uses
  Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, Dialogs, Graphics, LCLType,
  ubenutzer;

type
  TEinstellForm = class(TForm)
  public
    Satz: TEinstellung;
    Admin: Boolean;
    EditLinks, EditOben, EditBreite, EditHoehe: TEdit;
    EditSortierung, EditFilter: TEdit;
    MemoSql, MemoHinweis: TMemo;
    CheckKaskade: TCheckBox;
    Schalter: array of TButton;
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure SchalterKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
    procedure KaskadeKlick(Sender: TObject);
  end;

const
  Elemente: array[0..5] of string = (
    'neu', 'kopieren', 'aendern', 'loeschen', 'sortieren', 'ende');
  ElementNamen: array[0..5] of string = (
    'Neu', 'Kopieren', 'Ändern', 'Löschen', 'Sortieren', 'Ende');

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
  Knopf.Caption := ElementNamen[Knopf.Tag] + ': ' + Zustand;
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
      Liste.Add(Elemente[Schalter[i].Tag] + '=' + Schalter[i].Hint);
    ElementeSchreiben(Satz.QuelleId, Satz.Belegart, Satz.Benutzer, Liste);
  finally
    Liste.Free;
  end;
  ModalResult := mrOk;
end;

procedure TEinstellForm.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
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

function EinstellungenZeigen(var Satz: TEinstellung; Admin: Boolean): Boolean;
var
  Form: TEinstellForm;
  Seiten: TPageControl;
  FensterBlatt, Daten: TTabSheet;
  Unten: TPanel;
  Speichern, Abbrechen: TButton;
  Beschriftung: TLabel;
  i: Integer;
  Zustand: string;
begin
  Form := TEinstellForm.CreateNew(nil);
  try
    Form.Satz := Satz;
    Form.Admin := Admin or (Sitzung.Rolle = 'Administrator');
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
    Unten.Height := 40;
    Unten.BevelOuter := bvNone;
    Abbrechen := TButton.Create(Form);
    Abbrechen.Parent := Unten;
    Abbrechen.SetBounds(8, 8, 100, 24);
    Abbrechen.Caption := 'abbrechen';
    Abbrechen.Cancel := True;
    Abbrechen.OnClick := @Form.AbbrechenKlick;
    Speichern := TButton.Create(Form);
    Speichern.Parent := Unten;
    Speichern.Name := 'ButtonSpeichern';
    Speichern.SetBounds(500, 8, 120, 24);
    Speichern.Caption := 'speichern (F10)';
    Speichern.OnClick := @Form.SpeichernKlick;
    Seiten := TPageControl.Create(Form);
    Seiten.Parent := Form;
    Seiten.Align := alClient;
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
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(16, 80, 400, 16);
    Beschriftung.Caption := 'Knöpfe: Klick wechselt sichtbar, ausgegraut, unsichtbar.';
    SetLength(Form.Schalter, Length(Elemente));
    for i := 0 to High(Elemente) do
    begin
      Zustand := ElementZustand(Satz.QuelleId, Satz.Belegart, Satz.Benutzer, Elemente[i]);
      if Zustand = '' then
        Zustand := 'sichtbar';
      Form.Schalter[i] := TButton.Create(Form);
      Form.Schalter[i].Parent := FensterBlatt;
      Form.Schalter[i].SetBounds(16 + (i mod 3) * 190, 104 + (i div 3) * 32, 180, 26);
      Form.Schalter[i].Tag := i;
      Form.Schalter[i].Hint := Zustand;
      Form.Schalter[i].Caption := ElementNamen[i] + ': ' + Zustand;
      Form.Schalter[i].OnClick := @Form.SchalterKlick;
    end;
    Beschriftung := TLabel.Create(Form);
    Beschriftung.Parent := FensterBlatt;
    Beschriftung.SetBounds(16, 180, 400, 16);
    Beschriftung.Caption := 'Hinweis';
    Form.MemoHinweis := TMemo.Create(Form);
    Form.MemoHinweis.Parent := FensterBlatt;
    Form.MemoHinweis.SetBounds(16, 200, 560, 72);
    if Satz.Hinweis <> '' then
      Form.MemoHinweis.Text := Satz.Hinweis
    else
      Form.MemoHinweis.Text := QuelleHinweis(Satz.QuelleId);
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
    Result := Form.ShowModal = mrOk;
    if Result then
      Satz := Form.Satz;
  finally
    Form.Free;
  end;
end;

end.
