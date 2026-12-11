unit ueigenefirmafenster;

{ Eine Maske für den einen Datensatz der eigenen Firma.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

procedure EigeneFirmaZeigen;

implementation

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Dialogs, LCLType, ueigenefirma;

type
  TFirmaFenster = class(TForm)
  private
    Namen: array[0..12] of TEdit;
    procedure SpeichernKlick(Sender: TObject);
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
  end;

const
  Titel: array[0..12] of string = (
    'Firmenname', 'Inhaber/Geschäftsführer', 'Straße', 'PLZ', 'Ort', 'Land',
    'Steuernummer', 'USt-IdNr.', 'Telefon', 'E-Mail', 'IBAN', 'BIC', 'Bank');

procedure TFirmaFenster.SpeichernKlick(Sender: TObject);
var
  Firma: TEigeneFirma;
  Fehler: string;
begin
  Firma.Firmenname := Namen[0].Text;
  Firma.Inhaber := Namen[1].Text;
  Firma.Strasse := Namen[2].Text;
  Firma.Plz := Namen[3].Text;
  Firma.Ort := Namen[4].Text;
  Firma.Land := Namen[5].Text;
  Firma.Steuernummer := Namen[6].Text;
  Firma.UstId := Namen[7].Text;
  Firma.Telefon := Namen[8].Text;
  Firma.Email := Namen[9].Text;
  Firma.Iban := Namen[10].Text;
  Firma.Bic := Namen[11].Text;
  Firma.Bank := Namen[12].Text;
  if not EigeneFirmaSpeichern(Firma, Fehler) then
    ShowMessage(Fehler)
  else
    ModalResult := mrOk;
end;

procedure TFirmaFenster.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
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

procedure EigeneFirmaZeigen;
var
  Fenster: TFirmaFenster;
  Firma: TEigeneFirma;
  i, Oben: Integer;
  Beschriftung: TLabel;
  Speichern, Abbrechen: TButton;
begin
  if not EigeneFirmaLaden(Firma) then
  begin
    ShowMessage('Die eigene Firma konnte nicht gelesen werden.');
    Exit;
  end;
  Fenster := TFirmaFenster.CreateNew(nil);
  try
    Fenster.Caption := 'Eigene Firma';
    Fenster.BorderStyle := bsDialog;
    Fenster.Position := poScreenCenter;
    Fenster.ClientWidth := 460;
    Fenster.ClientHeight := 24 + 13 * 28 + 40;
    Fenster.KeyPreview := True;
    Fenster.OnKeyDown := @Fenster.Taste;
    Oben := 12;
    for i := 0 to 12 do
    begin
      Beschriftung := TLabel.Create(Fenster);
      Beschriftung.Parent := Fenster;
      Beschriftung.SetBounds(12, Oben + 4, 160, 16);
      Beschriftung.Caption := Titel[i];
      Fenster.Namen[i] := TEdit.Create(Fenster);
      Fenster.Namen[i].Parent := Fenster;
      Fenster.Namen[i].SetBounds(180, Oben, 264, 21);
      Oben := Oben + 28;
    end;
    Fenster.Namen[0].Text := Firma.Firmenname;
    Fenster.Namen[1].Text := Firma.Inhaber;
    Fenster.Namen[2].Text := Firma.Strasse;
    Fenster.Namen[3].Text := Firma.Plz;
    Fenster.Namen[4].Text := Firma.Ort;
    Fenster.Namen[5].Text := Firma.Land;
    Fenster.Namen[6].Text := Firma.Steuernummer;
    Fenster.Namen[7].Text := Firma.UstId;
    Fenster.Namen[8].Text := Firma.Telefon;
    Fenster.Namen[9].Text := Firma.Email;
    Fenster.Namen[10].Text := Firma.Iban;
    Fenster.Namen[11].Text := Firma.Bic;
    Fenster.Namen[12].Text := Firma.Bank;
    Abbrechen := TButton.Create(Fenster);
    Abbrechen.Parent := Fenster;
    Abbrechen.SetBounds(12, Oben + 8, 92, 25);
    Abbrechen.Caption := 'Abbrechen';
    Abbrechen.Cancel := True;
    Abbrechen.ModalResult := mrCancel;
    Speichern := TButton.Create(Fenster);
    Speichern.Parent := Fenster;
    Speichern.SetBounds(Fenster.ClientWidth - 104, Oben + 8, 92, 25);
    Speichern.Caption := 'Speichern';
    Speichern.Default := True;
    Speichern.OnClick := @Fenster.SpeichernKlick;
    Fenster.ActiveControl := Fenster.Namen[0];
    Fenster.ShowModal;
  finally
    Fenster.Free;
  end;
end;

end.
