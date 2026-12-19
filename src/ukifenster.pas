unit ukifenster;

{ Einstellung des KI-Zugangs. Der Schlüssel wird nicht angezeigt im Klartext
  und nicht in eine Meldung geschrieben.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

function KiZugangZeigen: Boolean;

implementation

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Dialogs, uki, ubenutzer, ufenster;

type
  TKiDialog = class
    Form: TForm;
    Zugang: TKiZugang;
    ComboAnbieter: TComboBox;
    EditAdresse, EditModell, EditSchluessel: TEdit;
    procedure SpeichernKlick(Sender: TObject);
    procedure AnbieterWechsel(Sender: TObject);
  end;

function Beschriftung(Form: TForm; const Text: string; Links, Oben, Breite: Integer): TLabel;
begin
  Result := TLabel.Create(Form);
  Result.Parent := Form;
  Result.Caption := Text;
  Result.SetBounds(Links, Oben, Breite, 16);
end;

function Eingabe(Form: TForm; Links, Oben, Breite: Integer; const Text: string): TEdit;
begin
  Result := TEdit.Create(Form);
  Result.Parent := Form;
  Result.Text := Text;
  Result.SetBounds(Links, Oben, Breite, 23);
end;

procedure TKiDialog.AnbieterWechsel(Sender: TObject);
begin
  if ComboAnbieter.ItemIndex <> 1 then
    Exit;
  if Trim(EditAdresse.Text) = '' then
    EditAdresse.Text := KiXaiAdresse;
  if Trim(EditModell.Text) = '' then
    EditModell.Text := KiXaiModell;
end;

procedure TKiDialog.SpeichernKlick(Sender: TObject);
var
  Fehler: string;
begin
  if ComboAnbieter.ItemIndex = 0 then
    Zugang.Anbieter := KiSimulation
  else if ComboAnbieter.ItemIndex = 1 then
    Zugang.Anbieter := KiXai
  else
    Zugang.Anbieter := KiKeiner;
  Zugang.Adresse := Trim(EditAdresse.Text);
  Zugang.Modell := Trim(EditModell.Text);
  if Zugang.Anbieter = KiXai then
  begin
    if Zugang.Adresse = '' then
      Zugang.Adresse := KiXaiAdresse;
    if Zugang.Modell = '' then
      Zugang.Modell := KiXaiModell;
  end;
  Zugang.Schluessel := EditSchluessel.Text;
  if KiZugangSpeichern(Zugang, Fehler) then
    Form.ModalResult := mrOk
  else
    MessageDlg(Fehler, mtError, [mbOK], 0);
end;

function KiZugangZeigen: Boolean;
var
  Dialog: TKiDialog;
  Speichern, Abbrechen: TButton;
begin
  Result := False;
  if not DarfRollenPflegen then
  begin
    MessageDlg('Den KI-Zugang pflegt nur die Rolle Admin.', mtInformation, [mbOK], 0);
    Exit;
  end;
  Dialog := TKiDialog.Create;
  try
    KiZugangLaden(Dialog.Zugang);
    Dialog.Form := TForm.CreateNew(nil);
    Dialog.Form.Caption := 'KI-Zugang';
    Dialog.Form.Position := poScreenCenter;
    Dialog.Form.BorderStyle := bsDialog;
    Dialog.Form.ClientWidth := 460;
    Dialog.Form.ClientHeight := 340;
    Dialog.Form.Font.Name := 'MS Sans Serif';
    Dialog.Form.Font.Height := -11;
    Beschriftung(Dialog.Form, 'Anbieter', 16, 12, 200);
    Dialog.ComboAnbieter := TComboBox.Create(Dialog.Form);
    Dialog.ComboAnbieter.Parent := Dialog.Form;
    Dialog.ComboAnbieter.Style := csDropDownList;
    Dialog.ComboAnbieter.Items.Add('Simulation');
    Dialog.ComboAnbieter.Items.Add('xAI (Grok)');
    Dialog.ComboAnbieter.Items.Add('Keiner');
    Dialog.ComboAnbieter.SetBounds(16, 28, 428, 23);
    Dialog.ComboAnbieter.OnChange := @Dialog.AnbieterWechsel;
    if Dialog.Zugang.Anbieter = KiSimulation then
      Dialog.ComboAnbieter.ItemIndex := 0
    else if Dialog.Zugang.Anbieter = KiXai then
      Dialog.ComboAnbieter.ItemIndex := 1
    else
      Dialog.ComboAnbieter.ItemIndex := 2;
    Beschriftung(Dialog.Form,
      'Simulation bleibt auf diesem PC. xAI fragt Grok. Keiner schaltet die KI aus.',
      16, 56, 428);
    Beschriftung(Dialog.Form, 'Adresse des Dienstes', 16, 84, 300);
    Dialog.EditAdresse := Eingabe(Dialog.Form, 16, 100, 428, Dialog.Zugang.Adresse);
    Beschriftung(Dialog.Form, 'Name des Modells', 16, 130, 300);
    Dialog.EditModell := Eingabe(Dialog.Form, 16, 146, 428, Dialog.Zugang.Modell);
    Beschriftung(Dialog.Form, 'Zugangsschlüssel', 16, 176, 300);
    Dialog.EditSchluessel := Eingabe(Dialog.Form, 16, 192, 428, Dialog.Zugang.Schluessel);
    Dialog.EditSchluessel.PasswordChar := '*';
    Beschriftung(Dialog.Form,
      'Der Zugangsschlüssel bleibt auf diesem PC. Er wird nicht exportiert', 16, 224, 428);
    Beschriftung(Dialog.Form, 'und nicht protokolliert.', 16, 240, 428);
    Speichern := TButton.Create(Dialog.Form);
    Speichern.Parent := Dialog.Form;
    Speichern.Caption := 'Speichern';
    Speichern.SetBounds(250, 296, 90, 28);
    Speichern.OnClick := @Dialog.SpeichernKlick;
    Abbrechen := TButton.Create(Dialog.Form);
    Abbrechen.Parent := Dialog.Form;
    Abbrechen.Caption := 'Abbrechen';
    Abbrechen.Cancel := True;
    Abbrechen.ModalResult := mrCancel;
    Abbrechen.SetBounds(350, 296, 94, 28);
    if FensterStattModal(Dialog.Form) then
      Result := False
    else
      Result := Dialog.Form.ShowModal = mrOk;
  finally
    Dialog.Form.Free;
    Dialog.Free;
  end;
end;

end.
