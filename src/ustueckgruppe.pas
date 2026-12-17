unit ustueckgruppe;

{ Eine Stücklistengruppe. Dieselbe Liste wie bei der Artikelgruppe,
  das einzelne Fenster mit Name und den vorhandenen Schaltern.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, Graphics,
  LCLType, ustueckliste;

type
  TStueckgruppenFenster = class(TForm)
    LabelName: TLabel;
    EditName: TEdit;
    GroupAnzeige: TGroupBox;
    CheckGewichtSumme: TCheckBox;
    CheckGewichtBeleg: TCheckBox;
    CheckStundenSumme: TCheckBox;
    CheckStundenBeleg: TCheckBox;
    CheckZeilenBeleg: TCheckBox;
    CheckZeilenDruck: TCheckBox;
    PanelKnopf: TPanel;
    LabelEsc: TLabel;
    ButtonAbbrechen: TButton;
    LabelF10: TLabel;
    ButtonSpeichern: TButton;
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormZeigen(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
  private
    FId: Int64;
  end;

function StueckgruppenFensterZeigen(Id: Int64): Int64;

implementation

{$R *.lfm}

uses
  ufenster, ueinstellung;

function StueckgruppenFensterZeigen(Id: Int64): Int64;
var
  Fenster: TStueckgruppenFenster;
begin
  Result := 0;
  Fenster := TStueckgruppenFenster.Create(Application);
  try
    Fenster.FId := Id;
    if Fenster.ShowModal = mrOk then
      Result := Fenster.FId;
  finally
    Fenster.Free;
  end;
end;

procedure TStueckgruppenFenster.FormZeigen(Sender: TObject);
var
  Gruppe: TStueckGruppe;
begin
  FensterMerken(Self, 'stuecklistengruppe', '');
  KnopfleistenQuelle(Self, QStueckgruppeMaske, BelegartHaupt);
  if FId = 0 then
  begin
    Caption := 'Stücklistengruppe neu';
    CheckGewichtSumme.Checked := True;
    CheckStundenSumme.Checked := True;
    CheckZeilenDruck.Checked := True;
    Exit;
  end;
  if not StueckgruppeLaden(FId, Gruppe) then
  begin
    ShowMessage('Die Stücklistengruppe wurde nicht gefunden.');
    ModalResult := mrCancel;
    Exit;
  end;
  Caption := 'Stücklistengruppe ' + Gruppe.Bezeichnung;
  EditName.Text := Gruppe.Bezeichnung;
  CheckGewichtSumme.Checked := Gruppe.GewichtSumme;
  CheckGewichtBeleg.Checked := Gruppe.GewichtBeleg;
  CheckStundenSumme.Checked := Gruppe.StundenSumme;
  CheckStundenBeleg.Checked := Gruppe.StundenBeleg;
  CheckZeilenBeleg.Checked := Gruppe.ZeilenBeleg;
  CheckZeilenDruck.Checked := Gruppe.ZeilenDruck;
end;

procedure TStueckgruppenFenster.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TStueckgruppenFenster.SpeichernKlick(Sender: TObject);
var
  Gruppe: TStueckGruppe;
  Fehler: string;
begin
  if not StueckgruppeLaden(FId, Gruppe) then
    Gruppe := Default(TStueckGruppe);
  Gruppe.Id := FId;
  Gruppe.Bezeichnung := Trim(EditName.Text);
  Gruppe.GewichtSumme := CheckGewichtSumme.Checked;
  Gruppe.GewichtBeleg := CheckGewichtBeleg.Checked;
  Gruppe.StundenSumme := CheckStundenSumme.Checked;
  Gruppe.StundenBeleg := CheckStundenBeleg.Checked;
  Gruppe.ZeilenBeleg := CheckZeilenBeleg.Checked;
  Gruppe.ZeilenDruck := CheckZeilenDruck.Checked;
  FId := StueckgruppeSpeichern(Gruppe, Fehler);
  if FId = 0 then
    ShowMessage(Fehler)
  else
    ModalResult := mrOk;
end;

procedure TStueckgruppenFenster.FormKeyDown(Sender: TObject; var Key: Word;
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

end.
