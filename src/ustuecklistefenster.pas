unit ustuecklistefenster;

{ Stücklisten pflegen und an einer Belegposition nachrechnen.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, Grids,
  Graphics, LCLType, ustueckliste;

type
  TStuecklisteFenster = class(TForm)
    PanelKnopf: TPanel;
    LabelEsc: TLabel;
    ButtonAbbrechen: TButton;
    LabelF10: TLabel;
    ButtonSpeichern: TButton;
    PanelGruppe: TPanel;
    PanelGruppenKnopf: TPanel;
    ButtonGruppen: TButton;
    GridGruppe: TStringGrid;
    PanelRechts: TPanel;
    GridListen: TStringGrid;
    PanelMaske: TPanel;
    LabelName: TLabel;
    EditName: TEdit;
    LabelEinheit: TLabel;
    EditEinheit: TEdit;
    LabelSumme: TLabel;
    LabelText: TLabel;
    MemoText: TMemo;
    PanelZeile: TPanel;
    LabelF2: TLabel;
    ButtonNeu: TButton;
    LabelF6: TLabel;
    ButtonAendern: TButton;
    LabelF8: TLabel;
    ButtonLoeschen: TButton;
    ButtonHoch: TButton;
    ButtonRunter: TButton;
    GridZeilen: TStringGrid;
    procedure FormErzeugen(Sender: TObject);
    procedure FormZeigen(Sender: TObject);
    procedure FormGroesse(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure GruppenKlick(Sender: TObject);
    procedure GruppeKlick(Sender: TObject);
    procedure AuswahlKlick(Sender: TObject);
    procedure ZeileKlick(Sender: TObject);
    procedure AendernKlick(Sender: TObject);
    procedure ZeileWegKlick(Sender: TObject);
    procedure HochKlick(Sender: TObject);
    procedure RunterKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
    procedure ZelleFertig(Sender: TObject);
  private
    FGruppen: array of string;
    FIds: array of Int64;
    FId: Int64;
    FGruppe: string;
    FZeilen: TStueckZeilen;
    FNurZeilen: Boolean;
    FFuellen: Boolean;
    procedure GruppenLaden;
    procedure ListeLaden;
    procedure Gitter;
    procedure SummeZeigen;
    procedure AusMaske;
    procedure InMaske(const Liste: TStueckliste);
    procedure Leeren;
    procedure Verschieben(Delta: Integer);
    function GewaehlteGruppe(out Gruppenname: string; out Alle: Boolean): Boolean;
  public
    procedure FuerZeilen(const Bezeichnung, Einheit: string;
      const Zeilen: TStueckZeilen);
    function ZeilenErgebnis(out Bezeichnung, Einheit: string;
      out Zeilen: TStueckZeilen): Boolean;
  end;

procedure StuecklisteStammZeigen;
function StuecklisteWaehlen(out Id: Int64): Boolean;
function StuecklisteZeilenBearbeiten(var Bezeichnung, Einheit, Positionstext: string;
  var Zeilen: TStueckZeilen): Boolean;

implementation

{$R *.lfm}

uses
  Math, uartikel, ubeleg, usuche, ufenster;

procedure StuecklisteStammZeigen;
var
  Fenster: TStuecklisteFenster;
begin
  Fenster := TStuecklisteFenster.Create(Application);
  try
    Fenster.ShowModal;
  finally
    Fenster.Free;
  end;
end;

function StuecklisteWaehlen(out Id: Int64): Boolean;
var
  Formular: TForm;
  Liste: TListBox;
  Knopf, Abbruch: TButton;
  Namen, Nummern: TStringList;
begin
  Result := False;
  Id := 0;
  Namen := TStringList.Create;
  Nummern := TStringList.Create;
  Formular := TForm.CreateNew(nil);
  try
    StuecklistenHolen(Namen, Nummern);
    Formular.Caption := 'Stückliste aussuchen';
    Formular.Position := poDesigned;
    Formular.Width := 360;
    Formular.Height := 320;
    Formular.KeyPreview := True;
    Liste := TListBox.Create(Formular);
    Liste.Parent := Formular;
    Liste.Align := alClient;
    Liste.Items.Assign(Namen);
    Abbruch := TButton.Create(Formular);
    Abbruch.Parent := Formular;
    Abbruch.Caption := 'abbrechen';
    Abbruch.Cancel := True;
    Abbruch.Left := 8;
    Abbruch.Top := 250;
    Abbruch.ModalResult := mrCancel;
    Knopf := TButton.Create(Formular);
    Knopf.Parent := Formular;
    Knopf.Caption := 'übernehmen';
    Knopf.Left := 240;
    Knopf.Top := 250;
    Knopf.Width := 100;
    Knopf.ModalResult := mrOk;
    Liste.Align := alNone;
    Liste.SetBounds(8, 8, 340, 230);
    if (Formular.ShowModal = mrOk) and (Liste.ItemIndex >= 0) and
       (Liste.ItemIndex < Nummern.Count) then
    begin
      Id := StrToInt64Def(Nummern[Liste.ItemIndex], 0);
      Result := Id > 0;
    end;
  finally
    Formular.Free;
    Nummern.Free;
    Namen.Free;
  end;
end;

function StuecklisteZeilenBearbeiten(var Bezeichnung, Einheit, Positionstext: string;
  var Zeilen: TStueckZeilen): Boolean;
var
  Fenster: TStuecklisteFenster;
begin
  Fenster := TStuecklisteFenster.Create(Application);
  try
    Fenster.FuerZeilen(Bezeichnung, Einheit, Zeilen);
    Fenster.MemoText.Text := Positionstext;
    Result := Fenster.ShowModal = mrOk;
    if Result then
    begin
      Fenster.ZeilenErgebnis(Bezeichnung, Einheit, Zeilen);
      Positionstext := Fenster.MemoText.Text;
    end;
  finally
    Fenster.Free;
  end;
end;

procedure TStuecklisteFenster.FormErzeugen(Sender: TObject);
begin
  GridZeilen.Cells[0, 0] := 'Bezeichnung';
  GridZeilen.Cells[1, 0] := 'Menge';
  GridZeilen.Cells[2, 0] := 'Einheit';
  GridZeilen.Cells[3, 0] := 'EK';
  GridZeilen.Cells[4, 0] := 'Aufschlag';
  GridZeilen.Cells[5, 0] := 'VK';
  GridZeilen.ColWidths[0] := 180;
  GridZeilen.ColWidths[1] := 70;
  GridZeilen.ColWidths[2] := 70;
  GridZeilen.ColWidths[3] := 70;
  GridZeilen.ColWidths[4] := 70;
  GridZeilen.ColWidths[5] := 70;
end;

function TStuecklisteFenster.GewaehlteGruppe(out Gruppenname: string; out Alle: Boolean): Boolean;
var
  Zeile: Integer;
begin
  Gruppenname := '';
  Alle := True;
  Zeile := GridGruppe.Row - 1;
  Result := (Zeile >= 0) and (Zeile <= High(FGruppen));
  if not Result then
    Exit;
  Alle := FGruppen[Zeile] = #1;
  if not Alle then
    Gruppenname := FGruppen[Zeile];
end;

procedure TStuecklisteFenster.GruppenLaden;
var
  Namen: TStringList;
  i: Integer;
begin
  Namen := TStringList.Create;
  try
    StueckGruppenHolen(Namen);
    GridGruppe.RowCount := Namen.Count + 2;
    GridGruppe.Cells[0, 0] := 'Gruppe';
    GridGruppe.Cells[0, 1] := 'Alle';
    SetLength(FGruppen, Namen.Count + 1);
    FGruppen[0] := #1;
    for i := 0 to Namen.Count - 1 do
    begin
      FGruppen[i + 1] := Namen[i];
      GridGruppe.Cells[0, i + 2] := Namen[i];
    end;
    if GridGruppe.Row < 1 then
      GridGruppe.Row := 1;
  finally
    Namen.Free;
  end;
end;

procedure TStuecklisteFenster.ListeLaden;
var
  Namen, Nummern: TStringList;
  i: Integer;
  Gruppe: string;
  Alle: Boolean;
begin
  Namen := TStringList.Create;
  Nummern := TStringList.Create;
  try
    if not GewaehlteGruppe(Gruppe, Alle) then
      Alle := True;
    StuecklistenDerGruppe(Gruppe, Alle, Namen, Nummern);
    GridListen.RowCount := Max(2, Namen.Count + 1);
    GridListen.Cells[0, 0] := 'Stückliste';
    for i := 1 to GridListen.RowCount - 1 do
      GridListen.Cells[0, i] := '';
    SetLength(FIds, Nummern.Count);
    for i := 0 to Nummern.Count - 1 do
    begin
      FIds[i] := StrToInt64Def(Nummern[i], 0);
      GridListen.Cells[0, i + 1] := Namen[i];
    end;
  finally
    Nummern.Free;
    Namen.Free;
  end;
end;

procedure TStuecklisteFenster.Gitter;
var
  i: Integer;
begin
  FFuellen := True;
  try
    if Length(FZeilen) = 0 then
    begin
      GridZeilen.RowCount := 2;
      for i := 0 to 5 do
        GridZeilen.Cells[i, 1] := '';
    end
    else
    begin
      GridZeilen.RowCount := Length(FZeilen) + 1;
      for i := 0 to High(FZeilen) do
      begin
        GridZeilen.Cells[0, i + 1] := FZeilen[i].Bezeichnung;
        GridZeilen.Cells[1, i + 1] := MilliAlsText(FZeilen[i].MengeMilli);
        GridZeilen.Cells[2, i + 1] := FZeilen[i].Einheit;
        GridZeilen.Cells[3, i + 1] := CentAlsText(FZeilen[i].EkCent);
        GridZeilen.Cells[4, i + 1] := TextAusAufschlag(FZeilen[i].AufschlagBp);
        GridZeilen.Cells[5, i + 1] := CentAlsText(ZeilenVkCent(FZeilen[i].MengeMilli,
          FZeilen[i].EkCent, FZeilen[i].AufschlagBp));
      end;
    end;
  finally
    FFuellen := False;
  end;
  SummeZeigen;
end;

procedure TStuecklisteFenster.SummeZeigen;
begin
  LabelSumme.Caption := 'Verkaufspreis je Einheit: ' +
    CentAlsText(SummeVkCent(FZeilen)) + ' €';
end;

procedure TStuecklisteFenster.AusMaske;
var
  i: Integer;
  Cent, Milli: Int64;
  Bp: Integer;
begin
  SetLength(FZeilen, 0);
  for i := 1 to GridZeilen.RowCount - 1 do
  begin
    if Trim(GridZeilen.Cells[0, i]) = '' then
      Continue;
    SetLength(FZeilen, Length(FZeilen) + 1);
    FZeilen[High(FZeilen)].Bezeichnung := Trim(GridZeilen.Cells[0, i]);
    if MilliAusText(GridZeilen.Cells[1, i], Milli) then
      FZeilen[High(FZeilen)].MengeMilli := Milli
    else
      FZeilen[High(FZeilen)].MengeMilli := 0;
    FZeilen[High(FZeilen)].Einheit := Trim(GridZeilen.Cells[2, i]);
    if CentAusText(GridZeilen.Cells[3, i], Cent) then
      FZeilen[High(FZeilen)].EkCent := Cent
    else
      FZeilen[High(FZeilen)].EkCent := 0;
    if AufschlagAusText(GridZeilen.Cells[4, i], Bp) then
      FZeilen[High(FZeilen)].AufschlagBp := Bp
    else
      FZeilen[High(FZeilen)].AufschlagBp := 0;
  end;
end;

procedure TStuecklisteFenster.InMaske(const Liste: TStueckliste);
begin
  FId := Liste.Id;
  FGruppe := Liste.Gruppe;
  EditName.Text := Liste.Bezeichnung;
  EditEinheit.Text := Liste.Einheit;
  MemoText.Text := Liste.Positionstext;
  FZeilen := Liste.Zeilen;
  Gitter;
end;

procedure TStuecklisteFenster.Leeren;
var
  Gruppe: string;
  Alle: Boolean;
begin
  FId := 0;
  if GewaehlteGruppe(Gruppe, Alle) and not Alle then
    FGruppe := Gruppe
  else
    FGruppe := '';
  EditName.Text := '';
  EditEinheit.Text := '';
  MemoText.Text := '';
  SetLength(FZeilen, 0);
  Gitter;
end;

procedure TStuecklisteFenster.FuerZeilen(const Bezeichnung, Einheit: string;
  const Zeilen: TStueckZeilen);
begin
  FNurZeilen := True;
  FId := 0;
  EditName.Text := Bezeichnung;
  EditEinheit.Text := Einheit;
  FZeilen := Zeilen;
end;

function TStuecklisteFenster.ZeilenErgebnis(out Bezeichnung, Einheit: string;
  out Zeilen: TStueckZeilen): Boolean;
begin
  AusMaske;
  Bezeichnung := Trim(EditName.Text);
  Einheit := Trim(EditEinheit.Text);
  Zeilen := FZeilen;
  Result := True;
end;

procedure TStuecklisteFenster.FormZeigen(Sender: TObject);
begin
  PanelGruppe.Width := 200;
  GruppenLaden;
  if FNurZeilen then
  begin
    Caption := 'Stückliste der Position';
    PanelGruppe.Visible := False;
    GridListen.Visible := False;
    ButtonSpeichern.Caption := 'übernehmen';
    ButtonAbbrechen.Caption := 'abbrechen';
    Gitter;
  end
  else
  begin
    ListeLaden;
    Leeren;
  end;
  FormGroesse(nil);
end;

procedure TStuecklisteFenster.FormGroesse(Sender: TObject);
begin
  if FNurZeilen or not GridListen.Visible then
    Exit;
  GridListen.Height := Max(90, PanelRechts.ClientHeight div 3);
end;

procedure TStuecklisteFenster.GruppenKlick(Sender: TObject);
var
  Id: Int64;
begin
  ListenWahl('stuecklistengruppe', True, Id);
  GruppenLaden;
  ListeLaden;
end;

procedure TStuecklisteFenster.GruppeKlick(Sender: TObject);
begin
  if FNurZeilen then
    Exit;
  ListeLaden;
  Leeren;
end;

procedure TStuecklisteFenster.AuswahlKlick(Sender: TObject);
var
  Liste: TStueckliste;
  Zeile: Integer;
begin
  if FNurZeilen then
    Exit;
  Zeile := GridListen.Row - 1;
  if (Zeile < 0) or (Zeile > High(FIds)) or (FIds[Zeile] = 0) then
  begin
    Leeren;
    Exit;
  end;
  if StuecklisteLaden(FIds[Zeile], Liste) then
  begin
    InMaske(Liste);
    KiKontextSetzen(Self, 'stueckliste', IntToStr(FId));
  end;
end;

procedure TStuecklisteFenster.ZeileKlick(Sender: TObject);
begin
  AusMaske;
  SetLength(FZeilen, Length(FZeilen) + 1);
  FZeilen[High(FZeilen)].MengeMilli := 1000;
  Gitter;
  GridZeilen.Row := GridZeilen.RowCount - 1;
  GridZeilen.Col := 0;
  GridZeilen.SetFocus;
end;

procedure TStuecklisteFenster.ZeileWegKlick(Sender: TObject);
var
  Index, i: Integer;
  Fehler: string;
begin
  if ActiveControl = GridListen then
  begin
    if FId = 0 then
    begin
      Leeren;
      Exit;
    end;
    if MessageDlg('Stückliste löschen?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;
    if not StuecklisteLoeschen(FId, Fehler) then
      ShowMessage(Fehler)
    else
    begin
      Leeren;
      ListeLaden;
    end;
    Exit;
  end;
  AusMaske;
  Index := GridZeilen.Row - 1;
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  if MessageDlg('Zeile löschen?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  for i := Index to High(FZeilen) - 1 do
    FZeilen[i] := FZeilen[i + 1];
  SetLength(FZeilen, Length(FZeilen) - 1);
  Gitter;
end;

procedure TStuecklisteFenster.AendernKlick(Sender: TObject);
begin
  if ActiveControl = GridListen then
  begin
    AuswahlKlick(nil);
    EditName.SetFocus;
    Exit;
  end;
  if GridZeilen.Row > 0 then
  begin
    GridZeilen.SetFocus;
    GridZeilen.Col := 0;
  end;
end;

procedure TStuecklisteFenster.Verschieben(Delta: Integer);
var
  Index, Ziel: Integer;
  Tausch: TStueckZeile;
begin
  AusMaske;
  Index := GridZeilen.Row - 1;
  Ziel := Index + Delta;
  if (Index < 0) or (Ziel < 0) or (Ziel > High(FZeilen)) then
    Exit;
  Tausch := FZeilen[Index];
  FZeilen[Index] := FZeilen[Ziel];
  FZeilen[Ziel] := Tausch;
  Gitter;
  GridZeilen.Row := Ziel + 1;
end;

procedure TStuecklisteFenster.HochKlick(Sender: TObject);
begin
  Verschieben(-1);
end;

procedure TStuecklisteFenster.RunterKlick(Sender: TObject);
begin
  Verschieben(1);
end;

procedure TStuecklisteFenster.SpeichernKlick(Sender: TObject);
var
  Liste: TStueckliste;
  Fehler: string;
  Gruppe: string;
  Alle: Boolean;
begin
  AusMaske;
  if FNurZeilen then
  begin
    if Trim(EditName.Text) = '' then
    begin
      ShowMessage('Die Stückliste braucht einen Namen.');
      Exit;
    end;
    ModalResult := mrOk;
    Exit;
  end;
  Liste.Id := FId;
  Liste.Bezeichnung := Trim(EditName.Text);
  if GewaehlteGruppe(Gruppe, Alle) and not Alle then
    Liste.Gruppe := Gruppe
  else
    Liste.Gruppe := FGruppe;
  Liste.Einheit := Trim(EditEinheit.Text);
  Liste.Positionstext := MemoText.Text;
  Liste.Zeilen := FZeilen;
  if not StuecklisteSpeichern(Liste, Fehler) then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  FId := Liste.Id;
  FGruppe := Liste.Gruppe;
  ListeLaden;
  Gitter;
end;

procedure TStuecklisteFenster.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TStuecklisteFenster.ZelleFertig(Sender: TObject);
begin
  if FFuellen then
    Exit;
  AusMaske;
  Gitter;
end;

procedure TStuecklisteFenster.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_F2 then
  begin
    if ActiveControl = GridListen then
      Leeren
    else
      ZeileKlick(nil);
    Key := 0;
  end
  else if Key = VK_F6 then
  begin
    AendernKlick(nil);
    Key := 0;
  end
  else if Key = VK_F8 then
  begin
    ZeileWegKlick(nil);
    Key := 0;
  end
  else if Key = VK_F10 then
  begin
    SpeichernKlick(nil);
    Key := 0;
  end
  else if (Key = VK_UP) and (ssCtrl in Shift) then
  begin
    Verschieben(-1);
    Key := 0;
  end
  else if (Key = VK_DOWN) and (ssCtrl in Shift) then
  begin
    Verschieben(1);
    Key := 0;
  end
  else if Key = VK_F12 then
    Key := 0;
end;

end.
