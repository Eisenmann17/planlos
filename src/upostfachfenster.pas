unit upostfachfenster;

{ Postfach und die Vorschau vor dem Senden.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

function PostfachZeigen: Boolean;
function MailVorschau(var An, Betreff, Text: string; const AnhangName: string): Boolean;

implementation

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Dialogs, Graphics, upostfach, ubenutzer,
  ufenster;

type
  TPostfachDialog = class
    Form: TForm;
    Fach: TPostfach;
    EditAdresse, EditName, EditSmtp, EditSmtpPort, EditImap, EditImapPort, EditBenutzer,
      EditPasswort: TEdit;
    ComboSmtp, ComboImap: TComboBox;
    procedure WerteLesen;
    procedure TestKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
  end;

  TVorschauDialog = class
    Form: TForm;
    An, Betreff, Text: string;
    EditAn, EditBetreff: TEdit;
    MemoText: TMemo;
    procedure SendenKlick(Sender: TObject);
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

procedure TPostfachDialog.WerteLesen;
begin
  Fach.Adresse := Trim(EditAdresse.Text);
  Fach.Anzeigename := Trim(EditName.Text);
  Fach.SmtpServer := Trim(EditSmtp.Text);
  Fach.SmtpPort := StrToIntDef(Trim(EditSmtpPort.Text), 0);
  if ComboSmtp.ItemIndex = 0 then
    Fach.SmtpSicherheit := 'ssl'
  else
    Fach.SmtpSicherheit := 'starttls';
  Fach.ImapServer := Trim(EditImap.Text);
  Fach.ImapPort := StrToIntDef(Trim(EditImapPort.Text), 0);
  if ComboImap.ItemIndex = 1 then
    Fach.ImapSicherheit := 'starttls'
  else
    Fach.ImapSicherheit := 'ssl';
  Fach.Benutzer := EditBenutzer.Text;
  Fach.Passwort := EditPasswort.Text;
end;

procedure TPostfachDialog.TestKlick(Sender: TObject);
var
  Bericht: string;
begin
  WerteLesen;
  if PostfachTesten(Fach, Bericht) then
    MessageDlg(Bericht, mtInformation, [mbOK], 0)
  else
    MessageDlg(Bericht, mtError, [mbOK], 0);
end;

procedure TPostfachDialog.SpeichernKlick(Sender: TObject);
var
  Fehler: string;
begin
  WerteLesen;
  if PostfachSpeichern(Fach, Fehler) then
    Form.ModalResult := mrOk
  else
    MessageDlg(Fehler, mtError, [mbOK], 0);
end;

function PostfachZeigen: Boolean;
var
  Dialog: TPostfachDialog;
  Testen, Speichern, Abbrechen: TButton;
begin
  Result := False;
  if not DarfRollenPflegen then
  begin
    MessageDlg('Das Postfach pflegt nur die Rolle Admin.', mtInformation, [mbOK], 0);
    Exit;
  end;
  Dialog := TPostfachDialog.Create;
  try
    PostfachLaden(Dialog.Fach);
    if Trim(Dialog.Fach.Adresse) = '' then
      Dialog.Fach.Adresse := VorschlagAdresse;
    Dialog.Form := TForm.CreateNew(nil);
    Dialog.Form.Caption := 'Postfach';
    Dialog.Form.Position := poScreenCenter;
    Dialog.Form.BorderStyle := bsDialog;
    Dialog.Form.ClientWidth := 460;
    Dialog.Form.ClientHeight := 430;
    Dialog.Form.Font.Name := 'MS Sans Serif';
    Dialog.Form.Font.Height := -11;
    Beschriftung(Dialog.Form, 'E-Mail-Adresse', 16, 12, 200);
    Dialog.EditAdresse := Eingabe(Dialog.Form, 16, 28, 428, Dialog.Fach.Adresse);
    Beschriftung(Dialog.Form, 'Anzeigename', 16, 58, 200);
    Dialog.EditName := Eingabe(Dialog.Form, 16, 74, 428, Dialog.Fach.Anzeigename);
    Beschriftung(Dialog.Form, 'SMTP-Server', 16, 104, 200);
    Dialog.EditSmtp := Eingabe(Dialog.Form, 16, 120, 250, Dialog.Fach.SmtpServer);
    Beschriftung(Dialog.Form, 'Port', 276, 104, 50);
    Dialog.EditSmtpPort := Eingabe(Dialog.Form, 276, 120, 60, IntToStr(Dialog.Fach.SmtpPort));
    Beschriftung(Dialog.Form, 'Verschlüsselung', 346, 104, 100);
    Dialog.ComboSmtp := TComboBox.Create(Dialog.Form);
    Dialog.ComboSmtp.Parent := Dialog.Form;
    Dialog.ComboSmtp.Style := csDropDownList;
    Dialog.ComboSmtp.Items.Add('SSL/TLS');
    Dialog.ComboSmtp.Items.Add('STARTTLS');
    Dialog.ComboSmtp.SetBounds(346, 120, 98, 23);
    if LowerCase(Dialog.Fach.SmtpSicherheit) = 'ssl' then
      Dialog.ComboSmtp.ItemIndex := 0
    else
      Dialog.ComboSmtp.ItemIndex := 1;
    Beschriftung(Dialog.Form, 'IMAP-Server', 16, 150, 200);
    Dialog.EditImap := Eingabe(Dialog.Form, 16, 166, 250, Dialog.Fach.ImapServer);
    Beschriftung(Dialog.Form, 'Port', 276, 150, 50);
    Dialog.EditImapPort := Eingabe(Dialog.Form, 276, 166, 60, IntToStr(Dialog.Fach.ImapPort));
    Beschriftung(Dialog.Form, 'Verschlüsselung', 346, 150, 100);
    Dialog.ComboImap := TComboBox.Create(Dialog.Form);
    Dialog.ComboImap.Parent := Dialog.Form;
    Dialog.ComboImap.Style := csDropDownList;
    Dialog.ComboImap.Items.Add('SSL/TLS');
    Dialog.ComboImap.Items.Add('STARTTLS');
    Dialog.ComboImap.SetBounds(346, 166, 98, 23);
    if LowerCase(Dialog.Fach.ImapSicherheit) = 'starttls' then
      Dialog.ComboImap.ItemIndex := 1
    else
      Dialog.ComboImap.ItemIndex := 0;
    Beschriftung(Dialog.Form, 'Benutzername', 16, 196, 200);
    Dialog.EditBenutzer := Eingabe(Dialog.Form, 16, 212, 428, Dialog.Fach.Benutzer);
    Beschriftung(Dialog.Form, 'Passwort', 16, 242, 200);
    Dialog.EditPasswort := Eingabe(Dialog.Form, 16, 258, 428, Dialog.Fach.Passwort);
    Dialog.EditPasswort.PasswordChar := '*';
    Beschriftung(Dialog.Form,
      'Das Passwort bleibt auf diesem PC und wird nicht exportiert.', 16, 292, 428);
    Testen := TButton.Create(Dialog.Form);
    Testen.Parent := Dialog.Form;
    Testen.Caption := 'Verbindung testen';
    Testen.SetBounds(16, 328, 150, 28);
    Testen.OnClick := @Dialog.TestKlick;
    Speichern := TButton.Create(Dialog.Form);
    Speichern.Parent := Dialog.Form;
    Speichern.Caption := 'Speichern';
    Speichern.SetBounds(250, 388, 90, 28);
    Speichern.OnClick := @Dialog.SpeichernKlick;
    Abbrechen := TButton.Create(Dialog.Form);
    Abbrechen.Parent := Dialog.Form;
    Abbrechen.Caption := 'Abbrechen';
    Abbrechen.Cancel := True;
    Abbrechen.ModalResult := mrCancel;
    Abbrechen.SetBounds(350, 388, 94, 28);
    if FensterStattModal(Dialog.Form) then
      Result := False
    else
      Result := Dialog.Form.ShowModal = mrOk;
  finally
    Dialog.Form.Free;
    Dialog.Free;
  end;
end;

procedure TVorschauDialog.SendenKlick(Sender: TObject);
begin
  if Trim(EditAn.Text) = '' then
  begin
    MessageDlg('Bitte eine Empfängeradresse eintragen.', mtError, [mbOK], 0);
    Exit;
  end;
  An := Trim(EditAn.Text);
  Betreff := EditBetreff.Text;
  Text := MemoText.Text;
  Form.ModalResult := mrOk;
end;

function MailVorschau(var An, Betreff, Text: string; const AnhangName: string): Boolean;
var
  Dialog: TVorschauDialog;
  Senden, Abbrechen: TButton;
begin
  Result := False;
  Dialog := TVorschauDialog.Create;
  try
    Dialog.Form := TForm.CreateNew(nil);
    Dialog.Form.Caption := 'E-Mail senden';
    Dialog.Form.Position := poScreenCenter;
    Dialog.Form.BorderStyle := bsDialog;
    Dialog.Form.ClientWidth := 520;
    Dialog.Form.ClientHeight := 420;
    Dialog.Form.Font.Name := 'MS Sans Serif';
    Dialog.Form.Font.Height := -11;
    Beschriftung(Dialog.Form, 'An', 16, 12, 80);
    Dialog.EditAn := Eingabe(Dialog.Form, 16, 28, 488, An);
    Beschriftung(Dialog.Form, 'Betreff', 16, 58, 80);
    Dialog.EditBetreff := Eingabe(Dialog.Form, 16, 74, 488, Betreff);
    Beschriftung(Dialog.Form, 'Text', 16, 104, 80);
    Dialog.MemoText := TMemo.Create(Dialog.Form);
    Dialog.MemoText.Parent := Dialog.Form;
    Dialog.MemoText.Text := Text;
    Dialog.MemoText.ScrollBars := ssVertical;
    Dialog.MemoText.SetBounds(16, 120, 488, 180);
    Beschriftung(Dialog.Form, 'Anhang: ' + AnhangName, 16, 312, 488);
    Senden := TButton.Create(Dialog.Form);
    Senden.Parent := Dialog.Form;
    Senden.Caption := 'Senden';
    Senden.SetBounds(310, 372, 90, 28);
    Senden.OnClick := @Dialog.SendenKlick;
    Abbrechen := TButton.Create(Dialog.Form);
    Abbrechen.Parent := Dialog.Form;
    Abbrechen.Caption := 'Abbrechen';
    Abbrechen.Cancel := True;
    Abbrechen.ModalResult := mrCancel;
    Abbrechen.SetBounds(410, 372, 94, 28);
    if Dialog.Form.ShowModal = mrOk then
    begin
      An := Dialog.An;
      Betreff := Dialog.Betreff;
      Text := Dialog.Text;
      Result := True;
    end;
  finally
    Dialog.Form.Free;
    Dialog.Free;
  end;
end;

end.
