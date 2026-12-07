unit urollenfenster;

{ Benutzer, Rollen und Rechte. Nur die Rolle Admin öffnet das Fenster.
  Benutzer werden nicht gelöscht.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

procedure RollenFensterZeigen;

implementation

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, Dialogs,
  CheckLst, udatenbank, ubenutzer;

type
  TRollenFenster = class(TForm)
    procedure Zeigen(Sender: TObject);
    procedure BenutzerWahl(Sender: TObject);
    procedure BenutzerSpeichern(Sender: TObject);
    procedure BenutzerNeu(Sender: TObject);
    procedure RolleNeu(Sender: TObject);
    procedure RechtWahl(Sender: TObject);
    procedure RechtSpeichern(Sender: TObject);
  private
    ListeBenutzer: TListBox;
    ComboStatus: TComboBox;
    ListeRollen: TCheckListBox;
    EditNeuName, EditNeuPasswort, EditRolle: TEdit;
    ComboRechtRolle: TComboBox;
    ListeZiele: TListBox;
    CheckSehen, CheckNeu, CheckAendern, CheckKopieren, CheckLoeschen, CheckDrucken: TCheckBox;
    CheckEk: TCheckBox;
    Ids: array of Int64;
    procedure BenutzerLaden;
    procedure RollenHaken;
    procedure ZieleLaden;
  end;

procedure RollenFensterZeigen;
var
  Fenster: TRollenFenster;
begin
  if not DarfRollenPflegen then
  begin
    ShowMessage('Benutzer und Rollen pflegt nur die Rolle Admin.');
    Exit;
  end;
  Fenster := TRollenFenster.CreateNew(nil);
  try
    Fenster.Caption := 'Benutzer und Rollen';
    Fenster.Position := poScreenCenter;
    Fenster.Width := 760;
    Fenster.Height := 520;
    Fenster.OnShow := @Fenster.Zeigen;
    Fenster.ShowModal;
  finally
    Fenster.Free;
  end;
end;

function Haken(Eltern: TWinControl; const Text: string; Links, Oben: Integer): TCheckBox;
begin
  Result := TCheckBox.Create(Eltern);
  Result.Parent := Eltern;
  Result.SetBounds(Links, Oben, 110, 20);
  Result.Caption := Text;
end;

procedure TRollenFenster.BenutzerLaden;
var
  Spalten, Zeilen: TStringList;
  i: Integer;
begin
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT id, name, status FROM benutzer ORDER BY name', nil, Spalten, Zeilen);
    ListeBenutzer.Items.Clear;
    SetLength(Ids, Zeilen.Count);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Ids[i] := StrToInt64Def(Copy(Zeilen[i], 1, Pos(#9, Zeilen[i]) - 1), 0);
      ListeBenutzer.Items.Add(Zeilen[i]);
    end;
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure TRollenFenster.RollenHaken;
var
  Spalten, Zeilen, Parameter: TStringList;
  i: Integer;
begin
  ListeRollen.Items.Clear;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  Parameter := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT bezeichnung FROM rolle ORDER BY bezeichnung', nil, Spalten, Zeilen);
    ListeRollen.Items.Assign(Zeilen);
    ComboRechtRolle.Items.Assign(Zeilen);
    if ComboRechtRolle.Items.Count > 0 then
      ComboRechtRolle.ItemIndex := 0;
    if (ListeBenutzer.ItemIndex < 0) or (ListeBenutzer.ItemIndex > High(Ids)) then
      Exit;
    Parameter.Values['id'] := IntToStr(Ids[ListeBenutzer.ItemIndex]);
    Zeilen.Clear;
    PlanlosDB.AlleZeilen(
      'SELECT r.bezeichnung FROM benutzer_rolle br JOIN rolle r ON r.id = br.rolle_id ' +
      'WHERE br.benutzer_id = :id', Parameter, Spalten, Zeilen);
    for i := 0 to ListeRollen.Items.Count - 1 do
      ListeRollen.Checked[i] := Zeilen.IndexOf(ListeRollen.Items[i]) >= 0;
  finally
    Parameter.Free;
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure TRollenFenster.ZieleLaden;
var
  Spalten, Zeilen: TStringList;
  i: Integer;
begin
  ListeZiele.Items.Clear;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen('SELECT kuerzel FROM modulart ORDER BY sortierung, id',
      nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
      ListeZiele.Items.Add('beleg ' + Zeilen[i]);
    Zeilen.Clear;
    PlanlosDB.AlleZeilen('SELECT kuerzel FROM maske ORDER BY bezeichnung',
      nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
      ListeZiele.Items.Add('maske ' + Zeilen[i]);
    ListeZiele.Items.Add('quelle sql');
    ListeZiele.Items.Add('quelle benutzer');
    ListeZiele.Items.Add('quelle 49');
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure TRollenFenster.Zeigen(Sender: TObject);
var
  Seiten: TPageControl;
  Blatt: TTabSheet;
begin
  Seiten := TPageControl.Create(Self);
  Seiten.Parent := Self;
  Seiten.Align := alClient;
  Blatt := TTabSheet.Create(Self);
  Blatt.PageControl := Seiten;
  Blatt.Caption := 'Benutzer';
  ListeBenutzer := TListBox.Create(Self);
  ListeBenutzer.Parent := Blatt;
  ListeBenutzer.SetBounds(8, 8, 280, 360);
  ListeBenutzer.OnClick := @BenutzerWahl;
  ComboStatus := TComboBox.Create(Self);
  ComboStatus.Parent := Blatt;
  ComboStatus.Style := csDropDownList;
  ComboStatus.SetBounds(300, 8, 160, 22);
  ComboStatus.Items.Add('aktiv');
  ComboStatus.Items.Add('gesperrt');
  ComboStatus.Items.Add('ausgeschieden');
  ListeRollen := TCheckListBox.Create(Self);
  ListeRollen.Parent := Blatt;
  ListeRollen.SetBounds(300, 40, 220, 200);
  with TButton.Create(Self) do
  begin
    Parent := Blatt;
    SetBounds(300, 250, 160, 26);
    Caption := 'Benutzer speichern';
    OnClick := @BenutzerSpeichern;
  end;
  EditNeuName := TEdit.Create(Self);
  EditNeuName.Parent := Blatt;
  EditNeuName.SetBounds(300, 300, 140, 22);
  EditNeuName.TextHint := 'Name';
  EditNeuPasswort := TEdit.Create(Self);
  EditNeuPasswort.Parent := Blatt;
  EditNeuPasswort.SetBounds(450, 300, 140, 22);
  EditNeuPasswort.TextHint := 'Passwort';
  EditNeuPasswort.PasswordChar := '*';
  with TButton.Create(Self) do
  begin
    Parent := Blatt;
    SetBounds(600, 298, 120, 26);
    Caption := 'neu';
    OnClick := @BenutzerNeu;
  end;
  Blatt := TTabSheet.Create(Self);
  Blatt.PageControl := Seiten;
  Blatt.Caption := 'Rollen';
  EditRolle := TEdit.Create(Self);
  EditRolle.Parent := Blatt;
  EditRolle.SetBounds(8, 8, 220, 22);
  EditRolle.TextHint := 'Neue Rolle';
  with TButton.Create(Self) do
  begin
    Parent := Blatt;
    SetBounds(240, 6, 140, 26);
    Caption := 'Rolle anlegen';
    OnClick := @RolleNeu;
  end;
  with TLabel.Create(Self) do
  begin
    Parent := Blatt;
    SetBounds(8, 48, 500, 40);
    AutoSize := False;
    WordWrap := True;
    Caption := 'Eine Rolle ist ein Datensatz. Werkstatt oder Buchhaltung ' +
      'können später dazukommen. Die vorgegebenen Rollen bleiben.';
  end;
  Blatt := TTabSheet.Create(Self);
  Blatt.PageControl := Seiten;
  Blatt.Caption := 'Rechte';
  ComboRechtRolle := TComboBox.Create(Self);
  ComboRechtRolle.Parent := Blatt;
  ComboRechtRolle.Style := csDropDownList;
  ComboRechtRolle.SetBounds(8, 8, 200, 22);
  ListeZiele := TListBox.Create(Self);
  ListeZiele.Parent := Blatt;
  ListeZiele.SetBounds(8, 40, 280, 360);
  ListeZiele.OnClick := @RechtWahl;
  CheckSehen := Haken(Blatt, 'ansehen', 300, 40);
  CheckNeu := Haken(Blatt, 'neu', 300, 64);
  CheckAendern := Haken(Blatt, 'ändern', 300, 88);
  CheckKopieren := Haken(Blatt, 'kopieren', 300, 112);
  CheckLoeschen := Haken(Blatt, 'löschen', 300, 136);
  CheckDrucken := Haken(Blatt, 'drucken', 300, 160);
  CheckEk := Haken(Blatt, 'EK ausgegraut', 300, 200);
  CheckEk.Width := 180;
  with TButton.Create(Self) do
  begin
    Parent := Blatt;
    SetBounds(300, 240, 160, 26);
    Caption := 'Recht speichern';
    OnClick := @RechtSpeichern;
  end;
  BenutzerLaden;
  RollenHaken;
  ZieleLaden;
end;

procedure TRollenFenster.BenutzerWahl(Sender: TObject);
var
  Parameter, Zeile: TStringList;
  Status: string;
begin
  if (ListeBenutzer.ItemIndex < 0) or (ListeBenutzer.ItemIndex > High(Ids)) then
    Exit;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(Ids[ListeBenutzer.ItemIndex]);
    PlanlosDB.ErsteZeile('SELECT status FROM benutzer WHERE id = :id', Parameter, Zeile);
    Status := Zeile.Values['status'];
    if Status = '' then
      Status := 'aktiv';
    ComboStatus.ItemIndex := ComboStatus.Items.IndexOf(Status);
  finally
    Zeile.Free;
    Parameter.Free;
  end;
  RollenHaken;
end;

procedure TRollenFenster.BenutzerSpeichern(Sender: TObject);
var
  Gewaehlt: TStringList;
  i: Integer;
begin
  if (ListeBenutzer.ItemIndex < 0) or (ListeBenutzer.ItemIndex > High(Ids)) then
    Exit;
  if ComboStatus.Text <> '' then
    BenutzerStatusSetzen(Ids[ListeBenutzer.ItemIndex], ComboStatus.Text);
  Gewaehlt := TStringList.Create;
  try
    for i := 0 to ListeRollen.Items.Count - 1 do
      if ListeRollen.Checked[i] then
        Gewaehlt.Add(ListeRollen.Items[i]);
    if Gewaehlt.Count = 0 then
    begin
      ShowMessage('Ein Benutzer braucht mindestens eine Rolle.');
      Exit;
    end;
    BenutzerRollenSetzen(Ids[ListeBenutzer.ItemIndex], Gewaehlt);
  finally
    Gewaehlt.Free;
  end;
  ShowMessage('Gespeichert. Die Rechte gelten ab der nächsten Anmeldung.');
end;

procedure TRollenFenster.BenutzerNeu(Sender: TObject);
var
  Fehler: string;
  Id: Int64;
begin
  Id := BenutzerAnlegen(EditNeuName.Text, EditNeuPasswort.Text, Fehler);
  if Id = 0 then
    ShowMessage(Fehler)
  else
  begin
    EditNeuName.Text := '';
    EditNeuPasswort.Text := '';
    BenutzerLaden;
  end;
end;

procedure TRollenFenster.RolleNeu(Sender: TObject);
var
  Fehler: string;
begin
  if RolleAnlegen(EditRolle.Text, '', Fehler) = 0 then
    ShowMessage(Fehler)
  else
  begin
    EditRolle.Text := '';
    RollenHaken;
  end;
end;

procedure TRollenFenster.RechtWahl(Sender: TObject);
var
  ZeileText, Art, Ziel: string;
  Parameter, Zeile: TStringList;
  PosLeer: Integer;
begin
  if (ListeZiele.ItemIndex < 0) or (ComboRechtRolle.Text = '') then
    Exit;
  ZeileText := ListeZiele.Items[ListeZiele.ItemIndex];
  PosLeer := Pos(' ', ZeileText);
  Art := Copy(ZeileText, 1, PosLeer - 1);
  Ziel := Copy(ZeileText, PosLeer + 1, MaxInt);
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  try
    Parameter.Values['rolle'] := ComboRechtRolle.Text;
    Parameter.Values['art'] := Art;
    Parameter.Values['ziel'] := Ziel;
    PlanlosDB.ErsteZeile(
      'SELECT sehen, neu, aendern, kopieren, loeschen, drucken FROM rollenrecht t ' +
      'JOIN rolle r ON r.id = t.rolle_id WHERE r.bezeichnung = :rolle AND ' +
      't.zielart = :art AND t.ziel = :ziel', Parameter, Zeile);
    CheckSehen.Checked := Zeile.Values['sehen'] = '1';
    CheckNeu.Checked := Zeile.Values['neu'] = '1';
    CheckAendern.Checked := Zeile.Values['aendern'] = '1';
    CheckKopieren.Checked := Zeile.Values['kopieren'] = '1';
    CheckLoeschen.Checked := Zeile.Values['loeschen'] = '1';
    CheckDrucken.Checked := Zeile.Values['drucken'] = '1';
    Zeile.Clear;
    PlanlosDB.ErsteZeile(
      'SELECT zustand FROM rollenfeld f JOIN rolle r ON r.id = f.rolle_id ' +
      'WHERE r.bezeichnung = :rolle AND f.zielart = :art AND f.ziel = :ziel ' +
      'AND f.element = ''ek''', Parameter, Zeile);
    CheckEk.Checked := Zeile.Values['zustand'] = 'ausgegraut';
  finally
    Zeile.Free;
    Parameter.Free;
  end;
end;

procedure TRollenFenster.RechtSpeichern(Sender: TObject);
var
  ZeileText, Art, Ziel: string;
  PosLeer: Integer;
  Parameter: TStringList;
  Zustand: string;
begin
  if (ListeZiele.ItemIndex < 0) or (ComboRechtRolle.Text = '') then
    Exit;
  ZeileText := ListeZiele.Items[ListeZiele.ItemIndex];
  PosLeer := Pos(' ', ZeileText);
  Art := Copy(ZeileText, 1, PosLeer - 1);
  Ziel := Copy(ZeileText, PosLeer + 1, MaxInt);
  RechtSchreiben(ComboRechtRolle.Text, Art, Ziel, CheckSehen.Checked, CheckNeu.Checked,
    CheckAendern.Checked, CheckKopieren.Checked, CheckLoeschen.Checked, CheckDrucken.Checked);
  if CheckEk.Checked then
    Zustand := 'ausgegraut'
  else
    Zustand := '';
  Parameter := TStringList.Create;
  try
    Parameter.Values['rolle'] := ComboRechtRolle.Text;
    Parameter.Values['art'] := Art;
    Parameter.Values['ziel'] := Ziel;
    Parameter.Values['zustand'] := Zustand;
    PlanlosDB.Ausfuehren(
      'DELETE FROM rollenfeld WHERE rolle_id = (SELECT id FROM rolle WHERE bezeichnung = :rolle) ' +
      'AND zielart = :art AND ziel = :ziel AND element = ''ek''', Parameter);
    if Zustand <> '' then
      PlanlosDB.Ausfuehren(
        'INSERT INTO rollenfeld (rolle_id, zielart, ziel, element, zustand) ' +
        'SELECT id, :art, :ziel, ''ek'', :zustand FROM rolle WHERE bezeichnung = :rolle',
        Parameter);
  finally
    Parameter.Free;
  end;
end;

end.
