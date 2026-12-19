unit umodulartfenster;

{ Einstellung einer Belegart. Die Reiter folgen der alten Maske,
  ohne die vielen Einzelfelder der Druck- und Spaltenmaske.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, Dialogs,
  CheckLst,
  Graphics, LCLType, umodulart, ubrief;

type
  TModulartFenster = class(TForm)
    Seiten: TPageControl;
    TabFunktion: TTabSheet;
    TabAussehen: TTabSheet;
    TabArtikel: TTabSheet;
    TabDruck: TTabSheet;
    LabelKuerzel: TLabel;
    EditKuerzel: TEdit;
    LabelName: TLabel;
    EditName: TEdit;
    LabelKreis: TLabel;
    EditKreis: TEdit;
    LabelBeschreibung: TLabel;
    EditBeschreibung: TEdit;
    LabelSortierung: TLabel;
    EditSortierung: TEdit;
    CheckAktiv: TCheckBox;
    LabelEmpfaenger: TLabel;
    ComboEmpfaenger: TComboBox;
    LabelBeschriftung: TLabel;
    EditBeschriftung: TEdit;
    CheckNeu: TCheckBox;
    CheckKopieren: TCheckBox;
    CheckAendern: TCheckBox;
    CheckLoeschen: TCheckBox;
    CheckSuchen: TCheckBox;
    CheckSpeichern: TCheckBox;
    CheckAusgabe: TCheckBox;
    CheckERechnung: TCheckBox;
    LabelMailBetreff: TLabel;
    EditMailBetreff: TEdit;
    LabelMailText: TLabel;
    MemoMailText: TMemo;
    LabelMailHinweis: TLabel;
    LabelLinks: TLabel;
    EditLinks: TEdit;
    LabelOben: TLabel;
    EditOben: TEdit;
    LabelBreite: TLabel;
    EditBreite: TEdit;
    LabelHoehe: TLabel;
    EditHoehe: TEdit;
    CheckKopf: TCheckBox;
    CheckIntern: TCheckBox;
    CheckPositionen: TCheckBox;
    CheckSumme: TCheckBox;
    CheckFuss: TCheckBox;
    CheckKopfAn: TCheckBox;
    CheckInternAn: TCheckBox;
    CheckSummeAn: TCheckBox;
    CheckFussAn: TCheckBox;
    LabelTextzeilen: TLabel;
    EditTextzeilen: TEdit;
    CheckProjekt: TCheckBox;
    CheckInternAdresse: TCheckBox;
    CheckBezeichnung: TCheckBox;
    CheckGruppierung: TCheckBox;
    CheckNotiz: TCheckBox;
    CheckKopfAdresse: TCheckBox;
    CheckNr: TCheckBox;
    CheckDatum: TCheckBox;
    CheckBearbeiter: TCheckBox;
    CheckZeichen: TCheckBox;
    CheckKopftext: TCheckBox;
    CheckFusstext: TCheckBox;
    CheckFremd: TCheckBox;
    LabelFremdNr: TLabel;
    EditFremdNr: TEdit;
    LabelFremdDatum: TLabel;
    EditFremdDatum: TEdit;
    CheckFremdDruck: TCheckBox;
    LabelZeichen: TLabel;
    EditZeichen: TEdit;
    LabelUeberschrift: TLabel;
    EditUeberschrift: TEdit;
    CheckMwst: TCheckBox;
    CheckSpaltePos: TCheckBox;
    CheckSpalteGruppe: TCheckBox;
    CheckSpalteArtikel: TCheckBox;
    CheckSpalteHerkunft: TCheckBox;
    CheckSpalteMenge: TCheckBox;
    CheckSpalteEinheit: TCheckBox;
    CheckSpalteEk: TCheckBox;
    CheckSpalteAuf: TCheckBox;
    CheckSpalteRabatt: TCheckBox;
    CheckSpalteVk: TCheckBox;
    CheckSpalteMwst: TCheckBox;
    CheckSpalteOpt: TCheckBox;
    CheckSpalteSumme: TCheckBox;
    LabelSatz: TLabel;
    EditSatz: TEdit;
    LabelArtikelHinweis: TLabel;
    LabelVorlage: TLabel;
    ComboVorlage: TComboBox;
    ButtonLayout: TButton;
    ButtonLage: TButton;
    CheckKaskade: TCheckBox;
    PanelKnopf: TPanel;
    LabelEsc: TLabel;
    ButtonAbbrechen: TButton;
    LabelF10: TLabel;
    ButtonSpeichern: TButton;
    procedure FormZeigen(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure AbbrechenKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
    procedure LayoutKlick(Sender: TObject);
    procedure LageKlick(Sender: TObject);
    procedure KaskadeKlick(Sender: TObject);
    procedure BriefBauen;
    procedure BriefFuellen;
    procedure LogosNeu;
    procedure LogoBildLaden;
    procedure VorschauPassen(Sender: TObject);
    procedure VorschauMalen(Sender: TObject);
    procedure VorschauRunter(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure VorschauZieh(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure VorschauLos(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure ZugGeaendert(Sender: TObject);
    procedure Schrift1Klick(Sender: TObject);
    procedure Schrift2Klick(Sender: TObject);
    procedure LogoImport(Sender: TObject);
    procedure LogoKlick(Sender: TObject);
    procedure FormZerstoeren(Sender: TObject);
    procedure SchriftWaehlen(Zug: Integer);
    function Px(Design: Integer): Integer;
    function Mass: Single;
    procedure ZugRechteck(const Zug: TSchriftzug; out Links, Oben, Breite, Hoehe: Integer);
    procedure LogoRechteck(out Links, Oben, Breite, Hoehe: Integer);
    function Treffer(X, Y: Integer): Integer;
    procedure Klemmen(var Xmm, Ymm: Integer; BreiteMm, HoeheMm: Single);
    function DateiNachGrafik(const Dateiname: string; out Id: Int64): Boolean;
  private
    FId: Int64;
    FKuerzel: string;
    FVorlagen: array of Int64;
    FLogoAn: Boolean;
    FBrief: TBriefkopf;
    FBriefDa: Boolean;
    FBriefSperre: Boolean;
    FZieh: Integer;
    FGriffX: Integer;
    FGriffY: Integer;
    TabBrief: TTabSheet;
    EditZ1: TEdit;
    EditZ2: TEdit;
    PaintBrief: TPaintBox;
    BoxLogos: TScrollBox;
    LabelHinweis: TLabel;
    FLogoBild: TPicture;
    FLogoPixelB: Integer;
    FLogoPixelH: Integer;
    FLogoIds: array of Int64;
    FLogoPfade: array of string;
    TabUebernahme: TTabSheet;
    ListeUebernahme: TCheckListBox;
    FZiele: TStringList;
    procedure UebernahmeBauen;
    procedure UebernahmeLaden;
    procedure UebernahmeSchreiben(ArtId: Int64);
    procedure FelderAusArt(const Art: TBelegartEinstellung);
    procedure ArtAusFeldern(out Art: TBelegartEinstellung);
    procedure VorlagenLaden;
    procedure VorlageWaehlen(Id: Int64);
  end;

function BelegartBearbeiten(Id: Int64): Int64;
function BelegartOeffnen(const Kuerzel: string): Boolean;

implementation

{$R *.lfm}

uses
  udatenbank, udrucklayoutfenster, ubeleg, ubelegfenster, ufenster, ufensterprobe, ugrafik;

function BelegartOeffnen(const Kuerzel: string): Boolean;
var
  Art: TBelegart;
begin
  Result := BelegartLaden(Kuerzel, Art) and (Art.Id > 0);
  if Result then
    BelegartBearbeiten(Art.Id);
end;

function BelegartBearbeiten(Id: Int64): Int64;
var
  Fenster: TModulartFenster;
begin
  Result := 0;
  Fenster := TModulartFenster.Create(Application);
  try
    Fenster.FId := Id;
    if FensterStattModal(Fenster) then
      Result := 0
    else if Fenster.ShowModal = mrOk then
      Result := Fenster.FId;
  finally
    Fenster.FZiele.Free;
    Fenster.Free;
  end;
end;

function Ganz(const Text: string; Vorgabe: Integer): Integer;
begin
  Result := StrToIntDef(Trim(Text), Vorgabe);
end;

procedure TModulartFenster.VorlagenLaden;
var
  Spalten, Zeilen: TStringList;
  i, Tab: Integer;
  Zeile, Titel: string;
  Id: Int64;
begin
  ComboVorlage.Items.Clear;
  ComboVorlage.Items.Add('(keine)');
  SetLength(FVorlagen, 1);
  FVorlagen[0] := 0;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    PlanlosDB.AlleZeilen(
      'SELECT id, bezeichnung FROM druckvorlage ORDER BY bezeichnung, id',
      nil, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Zeile := Zeilen[i];
      Tab := Pos(#9, Zeile);
      Id := StrToInt64Def(Copy(Zeile, 1, Tab - 1), 0);
      Titel := Copy(Zeile, Tab + 1, MaxInt);
      ComboVorlage.Items.Add(Titel);
      SetLength(FVorlagen, Length(FVorlagen) + 1);
      FVorlagen[High(FVorlagen)] := Id;
    end;
  finally
    Zeilen.Free;
    Spalten.Free;
  end;
end;

procedure TModulartFenster.VorlageWaehlen(Id: Int64);
var
  i: Integer;
begin
  ComboVorlage.ItemIndex := 0;
  for i := 0 to High(FVorlagen) do
    if FVorlagen[i] = Id then
    begin
      ComboVorlage.ItemIndex := i;
      Exit;
    end;
end;

procedure TModulartFenster.LageKlick(Sender: TObject);
var
  Formular: TCustomForm;
begin
  Formular := GemerktesFenster('beleg', FKuerzel);
  if Formular = nil then
  begin
    ShowMessage('Es ist kein Belegfenster dieser Art geöffnet.');
    Exit;
  end;
  EditLinks.Text := IntToStr(Formular.Left);
  EditOben.Text := IntToStr(Formular.Top);
  EditBreite.Text := IntToStr(Formular.Width);
  EditHoehe.Text := IntToStr(Formular.Height);
  CheckKaskade.Checked := False;
end;

procedure TModulartFenster.KaskadeKlick(Sender: TObject);
var
  Fest: Boolean;
begin
  Fest := not CheckKaskade.Checked;
  EditLinks.Enabled := Fest;
  EditOben.Enabled := Fest;
  EditBreite.Enabled := Fest;
  EditHoehe.Enabled := Fest;
end;

procedure TModulartFenster.LayoutKlick(Sender: TObject);
var
  Bisher, Neu: Int64;
begin
  if (ComboVorlage.ItemIndex < 0) or
     (ComboVorlage.ItemIndex > High(FVorlagen)) then
    Exit;
  Bisher := FVorlagen[ComboVorlage.ItemIndex];
  if Bisher = 0 then
  begin
    ShowMessage('Bitte zuerst eine Druckvorlage auswählen.');
    Exit;
  end;
  if DrucklayoutBearbeiten(FId, Bisher, Neu) then
  begin
    VorlagenLaden;
    VorlageWaehlen(Neu);
  end;
end;

procedure TModulartFenster.FelderAusArt(const Art: TBelegartEinstellung);
var
  i: Integer;
begin
  EditKuerzel.Text := Art.Kuerzel;
  EditName.Text := Art.Bezeichnung;
  EditKreis.Text := Art.Nummernkreis;
  EditBeschreibung.Text := Art.Beschreibung;
  EditSortierung.Text := IntToStr(Art.Sortierung);
  CheckAktiv.Checked := Art.Aktiv;
  ComboEmpfaenger.ItemIndex := ComboEmpfaenger.Items.IndexOf(Art.EmpfaengerMaske);
  if ComboEmpfaenger.ItemIndex < 0 then
    ComboEmpfaenger.ItemIndex := 0;
  EditBeschriftung.Text := Art.BeschriftungEmpfaenger;
  CheckNeu.Checked := Art.Neu;
  CheckKopieren.Checked := Art.Kopieren;
  CheckAendern.Checked := Art.Aendern;
  CheckLoeschen.Checked := Art.Loeschen;
  CheckSuchen.Checked := Art.Suchen;
  CheckSpeichern.Checked := Art.Speichern;
  CheckAusgabe.Checked := Art.Ausgabe;
  CheckERechnung.Checked := Art.ERechnung;
  CheckSpaltePos.Checked := PosSpalteSichtbar(Art.PosSpalten, 'pos');
  CheckSpalteGruppe.Checked := PosSpalteSichtbar(Art.PosSpalten, 'gruppe');
  CheckSpalteArtikel.Checked := PosSpalteSichtbar(Art.PosSpalten, 'artikel');
  CheckSpalteHerkunft.Checked := PosSpalteSichtbar(Art.PosSpalten, 'herkunft');
  CheckSpalteMenge.Checked := PosSpalteSichtbar(Art.PosSpalten, 'menge');
  CheckSpalteEinheit.Checked := PosSpalteSichtbar(Art.PosSpalten, 'einheit');
  CheckSpalteEk.Checked := PosSpalteSichtbar(Art.PosSpalten, 'ek');
  CheckSpalteAuf.Checked := PosSpalteSichtbar(Art.PosSpalten, 'aufschlag');
  CheckSpalteRabatt.Checked := PosSpalteSichtbar(Art.PosSpalten, 'rabatt');
  CheckSpalteVk.Checked := PosSpalteSichtbar(Art.PosSpalten, 'vk');
  CheckSpalteMwst.Checked := PosSpalteSichtbar(Art.PosSpalten, 'mwst');
  CheckSpalteOpt.Checked := PosSpalteSichtbar(Art.PosSpalten, 'opt');
  CheckSpalteSumme.Checked := PosSpalteSichtbar(Art.PosSpalten, 'summe');
  if EditMailBetreff <> nil then
    EditMailBetreff.Text := Art.MailBetreff;
  if MemoMailText <> nil then
    MemoMailText.Text := Art.MailText;
  FKuerzel := Art.Kuerzel;
  EditLinks.Text := IntToStr(Art.Links);
  EditOben.Text := IntToStr(Art.Oben);
  EditBreite.Text := IntToStr(Art.Breite);
  EditHoehe.Text := IntToStr(Art.Hoehe);
  CheckKaskade.Checked := Art.Kaskadiert;
  KaskadeKlick(nil);
  CheckKopf.Checked := Art.Kopf;
  CheckIntern.Checked := Art.Intern;
  CheckPositionen.Checked := Art.Positionen;
  CheckSumme.Checked := Art.Summe;
  CheckFuss.Checked := Art.Fuss;
  CheckKopfAn.Checked := Art.KopfAn;
  CheckInternAn.Checked := Art.InternAn;
  CheckSummeAn.Checked := Art.SummeAn;
  CheckFussAn.Checked := Art.FussAn;
  FLogoAn := Art.LogoAn;
  FBrief := Art.Brief;
  if FBrief.Zug1.Schrift = '' then
    FBrief.Zug1.Schrift := BriefSchrift1;
  if FBrief.Zug2.Schrift = '' then
    FBrief.Zug2.Schrift := BriefSchrift2;
  BriefFuellen;
  EditTextzeilen.Text := IntToStr(Art.Textzeilen);
  CheckProjekt.Checked := Art.ZeigeProjekt;
  CheckInternAdresse.Checked := Art.ZeigeInternAdresse;
  CheckBezeichnung.Checked := Art.ZeigeBezeichnung;
  CheckGruppierung.Checked := Art.ZeigeGruppierung;
  CheckNotiz.Checked := Art.ZeigeNotiz;
  CheckKopfAdresse.Checked := Art.ZeigeKopfAdresse;
  CheckNr.Checked := Art.ZeigeNr;
  CheckDatum.Checked := Art.ZeigeDatum;
  CheckBearbeiter.Checked := Art.ZeigeBearbeiter;
  CheckZeichen.Checked := Art.ZeigeZeichen;
  CheckKopftext.Checked := Art.ZeigeKopftext;
  CheckFusstext.Checked := Art.ZeigeFusstext;
  CheckFremd.Checked := Art.FremdAn;
  EditFremdNr.Text := Art.FremdNrText;
  EditFremdDatum.Text := Art.FremdDatumText;
  CheckFremdDruck.Checked := Art.FremdDruck;
  EditZeichen.Text := Art.ZeichenText;
  EditUeberschrift.Text := Art.ArtikelUeberschrift;
  CheckMwst.Checked := Art.Mwst;
  EditSatz.Text := IntToStr(Art.MwstSatz);
  ComboVorlage.ItemIndex := 0;
  for i := 0 to High(FVorlagen) do
    if FVorlagen[i] = Art.DruckvorlageId then
      ComboVorlage.ItemIndex := i;
end;

procedure TModulartFenster.ArtAusFeldern(out Art: TBelegartEinstellung);
begin
  Art := Default(TBelegartEinstellung);
  Art.Id := FId;
  Art.Kuerzel := Trim(EditKuerzel.Text);
  Art.Bezeichnung := Trim(EditName.Text);
  Art.Nummernkreis := Trim(EditKreis.Text);
  Art.Beschreibung := Trim(EditBeschreibung.Text);
  Art.Sortierung := Ganz(EditSortierung.Text, 0);
  Art.Aktiv := CheckAktiv.Checked;
  if ComboEmpfaenger.ItemIndex <= 0 then
    Art.EmpfaengerMaske := ''
  else
    Art.EmpfaengerMaske := ComboEmpfaenger.Text;
  Art.BeschriftungEmpfaenger := Trim(EditBeschriftung.Text);
  Art.Neu := CheckNeu.Checked;
  Art.Kopieren := CheckKopieren.Checked;
  Art.Aendern := CheckAendern.Checked;
  Art.Loeschen := CheckLoeschen.Checked;
  Art.Suchen := CheckSuchen.Checked;
  Art.Speichern := CheckSpeichern.Checked;
  Art.Ausgabe := CheckAusgabe.Checked;
  Art.ERechnung := CheckERechnung.Checked;
  Art.PosSpalten := '';
  if CheckSpaltePos.Checked then Art.PosSpalten := Art.PosSpalten + ',pos';
  if CheckSpalteGruppe.Checked then Art.PosSpalten := Art.PosSpalten + ',gruppe';
  if CheckSpalteArtikel.Checked then Art.PosSpalten := Art.PosSpalten + ',artikel';
  if CheckSpalteHerkunft.Checked then Art.PosSpalten := Art.PosSpalten + ',herkunft';
  if CheckSpalteMenge.Checked then Art.PosSpalten := Art.PosSpalten + ',menge';
  if CheckSpalteEinheit.Checked then Art.PosSpalten := Art.PosSpalten + ',einheit';
  if CheckSpalteEk.Checked then Art.PosSpalten := Art.PosSpalten + ',ek';
  if CheckSpalteAuf.Checked then Art.PosSpalten := Art.PosSpalten + ',aufschlag';
  if CheckSpalteRabatt.Checked then Art.PosSpalten := Art.PosSpalten + ',rabatt';
  if CheckSpalteVk.Checked then Art.PosSpalten := Art.PosSpalten + ',vk';
  if CheckSpalteMwst.Checked then Art.PosSpalten := Art.PosSpalten + ',mwst';
  if CheckSpalteOpt.Checked then Art.PosSpalten := Art.PosSpalten + ',opt';
  if CheckSpalteSumme.Checked then Art.PosSpalten := Art.PosSpalten + ',summe';
  if Art.PosSpalten = '' then
    Art.PosSpalten := '-'
  else
    Delete(Art.PosSpalten, 1, 1);
  if EditMailBetreff <> nil then
    Art.MailBetreff := EditMailBetreff.Text;
  if MemoMailText <> nil then
    Art.MailText := MemoMailText.Text;
  Art.Links := Ganz(EditLinks.Text, 50);
  Art.Oben := Ganz(EditOben.Text, 50);
  Art.Breite := Ganz(EditBreite.Text, 793);
  Art.Hoehe := Ganz(EditHoehe.Text, 660);
  Art.Kaskadiert := CheckKaskade.Checked;
  Art.Kopf := CheckKopf.Checked;
  Art.Intern := CheckIntern.Checked;
  Art.Positionen := CheckPositionen.Checked;
  Art.Summe := CheckSumme.Checked;
  Art.Fuss := CheckFuss.Checked;
  Art.KopfAn := CheckKopfAn.Checked;
  Art.InternAn := CheckInternAn.Checked;
  Art.SummeAn := CheckSummeAn.Checked;
  Art.FussAn := CheckFussAn.Checked;
  Art.LogoAn := FLogoAn;
  Art.Brief := FBrief;
  if EditZ1 <> nil then
    Art.Brief.Zug1.Text := EditZ1.Text;
  if EditZ2 <> nil then
    Art.Brief.Zug2.Text := EditZ2.Text;
  Art.Textzeilen := Ganz(EditTextzeilen.Text, 3);
  Art.ZeigeProjekt := CheckProjekt.Checked;
  Art.ZeigeInternAdresse := CheckInternAdresse.Checked;
  Art.ZeigeBezeichnung := CheckBezeichnung.Checked;
  Art.ZeigeGruppierung := CheckGruppierung.Checked;
  Art.ZeigeNotiz := CheckNotiz.Checked;
  Art.ZeigeKopfAdresse := CheckKopfAdresse.Checked;
  Art.ZeigeNr := CheckNr.Checked;
  Art.ZeigeDatum := CheckDatum.Checked;
  Art.ZeigeBearbeiter := CheckBearbeiter.Checked;
  Art.ZeigeZeichen := CheckZeichen.Checked;
  Art.ZeigeKopftext := CheckKopftext.Checked;
  Art.ZeigeFusstext := CheckFusstext.Checked;
  Art.FremdAn := CheckFremd.Checked;
  Art.FremdDruck := CheckFremdDruck.Checked;
  Art.FremdNrText := Trim(EditFremdNr.Text);
  Art.FremdDatumText := Trim(EditFremdDatum.Text);
  Art.ZeichenText := Trim(EditZeichen.Text);
  Art.ArtikelUeberschrift := Trim(EditUeberschrift.Text);
  Art.Mwst := CheckMwst.Checked;
  Art.MwstSatz := Ganz(EditSatz.Text, 19);
  if (ComboVorlage.ItemIndex >= 0) and
     (ComboVorlage.ItemIndex <= High(FVorlagen)) then
    Art.DruckvorlageId := FVorlagen[ComboVorlage.ItemIndex];
end;

procedure TModulartFenster.UebernahmeBauen;
var
  Hinweis: TLabel;
begin
  if TabUebernahme <> nil then
    Exit;
  FZiele := TStringList.Create;
  TabUebernahme := TTabSheet.Create(Self);
  TabUebernahme.Caption := 'Übernahme';
  TabUebernahme.PageControl := Seiten;
  Hinweis := TLabel.Create(Self);
  Hinweis.Parent := TabUebernahme;
  Hinweis.Align := alTop;
  Hinweis.Height := 22;
  Hinweis.Layout := tlCenter;
  Hinweis.BorderSpacing.Left := 8;
  Hinweis.Caption := 'Daraus darf entstehen:';
  ListeUebernahme := TCheckListBox.Create(Self);
  ListeUebernahme.Parent := TabUebernahme;
  ListeUebernahme.Align := alClient;
  ListeUebernahme.BorderSpacing.Left := 8;
  ListeUebernahme.BorderSpacing.Right := 8;
  ListeUebernahme.BorderSpacing.Bottom := 8;
end;

procedure TModulartFenster.UebernahmeLaden;
var
  Parameter, Spalten, Zeilen: TStringList;
  i, Tab: Integer;
  Rest, Kuerzel, Titel: string;
begin
  UebernahmeBauen;
  ListeUebernahme.Items.Clear;
  FZiele.Clear;
  if (PlanlosDB = nil) or not PlanlosDB.Verbunden then
    Exit;
  Parameter := TStringList.Create;
  Spalten := TStringList.Create;
  Zeilen := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(FId);
    PlanlosDB.AlleZeilen(
      'SELECT m.kuerzel, m.bezeichnung, ' +
      'CASE WHEN f.von_modulart_id IS NULL THEN 0 ELSE 1 END ' +
      'FROM modulart m LEFT JOIN folgebeleg f ON f.nach_modulart_id = m.id ' +
      'AND f.von_modulart_id = :id WHERE m.id <> :id ' +
      'ORDER BY m.sortierung, m.bezeichnung',
      Parameter, Spalten, Zeilen);
    for i := 0 to Zeilen.Count - 1 do
    begin
      Rest := Zeilen[i];
      Tab := Pos(#9, Rest);
      if Tab < 2 then
        Continue;
      Kuerzel := Copy(Rest, 1, Tab - 1);
      Delete(Rest, 1, Tab);
      Tab := Pos(#9, Rest);
      if Tab < 1 then
        Continue;
      Titel := Trim(Copy(Rest, 1, Tab - 1));
      if Titel = '' then
        Titel := Kuerzel;
      ListeUebernahme.Items.Add(Titel);
      FZiele.Add(Kuerzel);
      ListeUebernahme.Checked[ListeUebernahme.Items.Count - 1] :=
        Copy(Rest, Tab + 1, 8) = '1';
    end;
  finally
    Zeilen.Free;
    Spalten.Free;
    Parameter.Free;
  end;
end;

procedure TModulartFenster.UebernahmeSchreiben(ArtId: Int64);
var
  Parameter: TStringList;
  i: Integer;
begin
  if (ListeUebernahme = nil) or (ArtId <= 0) or (PlanlosDB = nil) or
     not PlanlosDB.Verbunden then
    Exit;
  Parameter := TStringList.Create;
  try
    Parameter.Values['id'] := IntToStr(ArtId);
    PlanlosDB.Ausfuehren(
      'DELETE FROM folgebeleg WHERE von_modulart_id = :id', Parameter);
    for i := 0 to ListeUebernahme.Items.Count - 1 do
    begin
      if not ListeUebernahme.Checked[i] or (i > FZiele.Count - 1) then
        Continue;
      Parameter.Values['ziel'] := FZiele[i];
      PlanlosDB.Ausfuehren(
        'INSERT INTO folgebeleg (von_modulart_id, nach_modulart_id) ' +
        'SELECT :id, m.id FROM modulart m WHERE m.kuerzel = :ziel AND m.id <> :id ' +
        'AND NOT EXISTS (SELECT 1 FROM folgebeleg f WHERE f.von_modulart_id = :id ' +
        'AND f.nach_modulart_id = m.id)', Parameter);
    end;
  finally
    Parameter.Free;
  end;
end;

procedure TModulartFenster.FormZeigen(Sender: TObject);
var
  Art: TBelegartEinstellung;
begin
  if EditMailBetreff = nil then
  begin
    LabelMailBetreff := TLabel.Create(Self);
    LabelMailBetreff.Parent := TabFunktion;
    LabelMailBetreff.Caption := 'E-Mail-Betreff';
    LabelMailBetreff.SetBounds(16, 288, 200, 16);
    EditMailBetreff := TEdit.Create(Self);
    EditMailBetreff.Parent := TabFunktion;
    EditMailBetreff.SetBounds(16, 306, 520, 23);
    LabelMailText := TLabel.Create(Self);
    LabelMailText.Parent := TabFunktion;
    LabelMailText.Caption := 'E-Mail-Text';
    LabelMailText.SetBounds(16, 336, 200, 16);
    MemoMailText := TMemo.Create(Self);
    MemoMailText.Parent := TabFunktion;
    MemoMailText.ScrollBars := ssVertical;
    MemoMailText.SetBounds(16, 354, 520, 80);
    LabelMailHinweis := TLabel.Create(Self);
    LabelMailHinweis.Parent := TabFunktion;
    LabelMailHinweis.Caption :=
      'Platzhalter: {Belegart} {Nummer} {Datum} {Kunde} {Betrag} {Firma}';
    LabelMailHinweis.SetBounds(16, 440, 520, 16);
  end;
  BriefBauen;
  UebernahmeLaden;
  VorlagenLaden;
  if FId = 0 then
  begin
    Caption := 'Belegart neu';
    Art := Default(TBelegartEinstellung);
    Art.Brief := BriefkopfVorgabe;
    Art.Aktiv := True;
    Art.Links := 50;
    Art.Oben := 50;
    Art.Breite := 793;
    Art.Hoehe := 660;
    Art.Kopf := True;
    Art.Intern := True;
    Art.Positionen := True;
    Art.Summe := True;
    Art.Fuss := True;
    Art.KopfAn := True;
    Art.InternAn := True;
    Art.SummeAn := True;
    Art.FussAn := True;
    Art.ZeigeProjekt := True;
    Art.ZeigeInternAdresse := True;
    Art.ZeigeBezeichnung := True;
    Art.ZeigeGruppierung := True;
    Art.ZeigeNotiz := True;
    Art.ZeigeKopfAdresse := True;
    Art.ZeigeNr := True;
    Art.ZeigeDatum := True;
    Art.ZeigeBearbeiter := True;
    Art.ZeigeZeichen := True;
    Art.ZeigeKopftext := True;
    Art.ZeigeFusstext := True;
    Art.ZeichenText := 'Ihr Zeichen:';
    Art.Neu := True;
    Art.Kopieren := True;
    Art.Aendern := True;
    Art.Loeschen := True;
    Art.Suchen := True;
    Art.Speichern := True;
    Art.Ausgabe := True;
    Art.FremdNrText := 'Fremdbeleg-Nr.';
    Art.FremdDatumText := 'Fremdbeleg-Datum';
    Art.Mwst := True;
    Art.MwstSatz := 19;
    Art.Kaskadiert := True;
    Art.PosSpalten := '';
    if Length(FVorlagen) > 1 then
      Art.DruckvorlageId := FVorlagen[1];
    FelderAusArt(Art);
    SicherFokus(EditKuerzel);
    Exit;
  end;
  if not BelegartEinstellungLaden(FId, Art) then
  begin
    ShowMessage('Die Belegart wurde nicht gefunden.');
    ModalResult := mrCancel;
    Exit;
  end;
  Caption := 'Belegart ' + Art.Bezeichnung;
  FelderAusArt(Art);
end;

procedure TModulartFenster.SpeichernKlick(Sender: TObject);
var
  Art: TBelegartEinstellung;
  Fehler: string;
begin
  ArtAusFeldern(Art);
  FId := BelegartEinstellungSpeichern(Art, Fehler);
  if FId = 0 then
    ShowMessage(Fehler)
  else
  begin
    UebernahmeSchreiben(FId);
    BelegeNachEinstellung(Art.Kuerzel);
    ModalResult := mrOk;
  end;
end;

procedure TModulartFenster.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TModulartFenster.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key = VK_ESCAPE) or (Key = VK_F12) then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if (Key = VK_F10) or (Key = VK_RETURN) then
  begin
    SpeichernKlick(nil);
    Key := 0;
  end;
end;

function TModulartFenster.Px(Design: Integer): Integer;
begin
  Result := Scale96ToForm(Design);
  if (Design > 0) and (Result < 1) then
    Result := 1;
end;

function LogoOrdner: string;
var
  Basis: string;
begin
  Basis := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  Result := Basis + 'bilder' + PathDelim + 'logo';
  if not DirectoryExists(Result) then
    Result := Basis + '..' + PathDelim + 'bilder' + PathDelim + 'logo';
end;

procedure SchriftAufFont(Font: TFont; const Schrift: string);
var
  Name: string;
  Groesse, Stil, Rot, Gruen, Blau: Integer;
  Stile: TFontStyles;
begin
  SchriftTeile(Schrift, Name, Groesse, Stil, Rot, Gruen, Blau);
  Font.Name := Name;
  Font.Size := Groesse;
  Stile := [];
  if (Stil and 1) <> 0 then
    Include(Stile, fsBold);
  if (Stil and 2) <> 0 then
    Include(Stile, fsItalic);
  if (Stil and 4) <> 0 then
    Include(Stile, fsUnderline);
  Font.Style := Stile;
  Font.Color := RGBToColor(Rot, Gruen, Blau);
end;

function SchriftVonFont(Font: TFont): string;
var
  Stil, Farbe, Rot, Gruen, Blau, Groesse: Integer;
begin
  Stil := 0;
  if fsBold in Font.Style then
    Stil := Stil or 1;
  if fsItalic in Font.Style then
    Stil := Stil or 2;
  if fsUnderline in Font.Style then
    Stil := Stil or 4;
  Farbe := ColorToRGB(Font.Color);
  Rot := Farbe and $FF;
  Gruen := (Farbe shr 8) and $FF;
  Blau := (Farbe shr 16) and $FF;
  Groesse := Font.Size;
  if Groesse < 6 then
    Groesse := 6;
  if Groesse > 72 then
    Groesse := 72;
  Result := Font.Name + '|' + IntToStr(Groesse) + '|' + IntToStr(Stil) + '|' +
    IntToHex(Rot, 2) + IntToHex(Gruen, 2) + IntToHex(Blau, 2);
end;

function BildLaden(const Art: string; const Daten: RawByteString; Bild: TPicture): Boolean;
var
  Strom: TMemoryStream;
  Grafik: TGraphic;
begin
  Result := False;
  Bild.Clear;
  if Daten = '' then
    Exit;
  if Art = 'jpg' then
    Grafik := TJPEGImage.Create
  else
    Grafik := TPortableNetworkGraphic.Create;
  Strom := TMemoryStream.Create;
  try
    try
      Strom.WriteBuffer(Daten[1], Length(Daten));
      Strom.Position := 0;
      Grafik.LoadFromStream(Strom);
      Bild.Assign(Grafik);
      Result := Bild.Width > 0;
    except
      Bild.Clear;
    end;
  finally
    Grafik.Free;
    Strom.Free;
  end;
end;

procedure TModulartFenster.BriefBauen;
var
  Beschriftung: TLabel;
  Knopf: TButton;

  function PxLokal(Design: Integer): Integer;
  begin
    Result := Px(Design);
  end;

  function Zeile(const Text: string; Oben: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := TabBrief;
    Result.SetBounds(PxLokal(12), Oben, PxLokal(250), PxLokal(16));
    Result.Caption := Text;
  end;

begin
  if FBriefDa then
    Exit;
  FBriefDa := True;
  FLogoBild := TPicture.Create;
  OnDestroy := @FormZerstoeren;
  TabBrief := TTabSheet.Create(Self);
  TabBrief.PageControl := Seiten;
  TabBrief.Caption := 'Briefkopf/Logo';
  TabBrief.OnResize := @VorschauPassen;
  Zeile('Logo', Px(8));
  BoxLogos := TScrollBox.Create(Self);
  BoxLogos.Parent := TabBrief;
  BoxLogos.SetBounds(Px(12), Px(26), Px(250), Px(168));
  BoxLogos.AutoScroll := True;
  Knopf := TButton.Create(Self);
  Knopf.Parent := TabBrief;
  Knopf.SetBounds(Px(12), Px(200), Px(120), Px(22));
  Knopf.Caption := 'Datei holen…';
  Knopf.OnClick := @LogoImport;
  Zeile('Schriftzug 1', Px(232));
  EditZ1 := TEdit.Create(Self);
  EditZ1.Parent := TabBrief;
  EditZ1.SetBounds(Px(12), Px(250), Px(250), Px(21));
  EditZ1.OnChange := @ZugGeaendert;
  Knopf := TButton.Create(Self);
  Knopf.Parent := TabBrief;
  Knopf.SetBounds(Px(12), Px(276), Px(120), Px(22));
  Knopf.Caption := 'Schrift…';
  Knopf.OnClick := @Schrift1Klick;
  Zeile('Schriftzug 2', Px(308));
  EditZ2 := TEdit.Create(Self);
  EditZ2.Parent := TabBrief;
  EditZ2.SetBounds(Px(12), Px(326), Px(250), Px(21));
  EditZ2.OnChange := @ZugGeaendert;
  Knopf := TButton.Create(Self);
  Knopf.Parent := TabBrief;
  Knopf.SetBounds(Px(12), Px(352), Px(120), Px(22));
  Knopf.Caption := 'Schrift…';
  Knopf.OnClick := @Schrift2Klick;
  Beschriftung := TLabel.Create(Self);
  Beschriftung.Parent := TabBrief;
  Beschriftung.SetBounds(Px(280), Px(8), Px(400), Px(16));
  Beschriftung.Caption := 'Briefkopf auf der Seite';
  PaintBrief := TPaintBox.Create(Self);
  PaintBrief.Parent := TabBrief;
  PaintBrief.SetBounds(Px(280), Px(28), Px(420), Px(100));
  PaintBrief.OnPaint := @VorschauMalen;
  PaintBrief.OnMouseDown := @VorschauRunter;
  PaintBrief.OnMouseMove := @VorschauZieh;
  PaintBrief.OnMouseUp := @VorschauLos;
  LabelHinweis := TLabel.Create(Self);
  LabelHinweis.Parent := TabBrief;
  LabelHinweis.AutoSize := False;
  LabelHinweis.WordWrap := True;
  LabelHinweis.Caption :=
    'Die Fläche hat das Verhältnis des Briefkopfs auf der gedruckten Seite, ' +
    '210 mm breit und 50 mm hoch. Ziehen Sie Logo und Schriftzüge mit der Maus.';
  VorschauPassen(nil);
end;

procedure TModulartFenster.FormZerstoeren(Sender: TObject);
begin
  FreeAndNil(FLogoBild);
end;

procedure TModulartFenster.VorschauPassen(Sender: TObject);
var
  Breite, Hoehe, Links: Integer;
begin
  if (PaintBrief = nil) or (TabBrief = nil) then
    Exit;
  Links := Px(280);
  Breite := TabBrief.ClientWidth - Links - Px(12);
  if Breite < Px(200) then
    Breite := Px(200);
  Hoehe := Round(Breite * BriefKopfMm / BriefSeiteMm);
  if Hoehe < Px(48) then
    Hoehe := Px(48);
  PaintBrief.SetBounds(Links, Px(28), Breite, Hoehe);
  if LabelHinweis <> nil then
    LabelHinweis.SetBounds(Links, PaintBrief.Top + Hoehe + Px(8), Breite, Px(48));
  PaintBrief.Invalidate;
end;

procedure TModulartFenster.LogoBildLaden;
var
  Art: string;
  Daten: RawByteString;
begin
  FLogoPixelB := 0;
  FLogoPixelH := 0;
  if FLogoBild = nil then
    Exit;
  FLogoBild.Clear;
  if (FBrief.LogoId <= 0) or not GrafikInhalt(FBrief.LogoId, Art, Daten) then
    Exit;
  if BildLaden(Art, Daten, FLogoBild) then
  begin
    FLogoPixelB := FLogoBild.Width;
    FLogoPixelH := FLogoBild.Height;
  end;
end;

procedure TModulartFenster.LogosNeu;
var
  Namen, Nummern: TStringList;
  i, Spalte, Reihe, Kante, Hoch: Integer;
  Id: Int64;
  Art, Pfad, Titel: string;
  Daten: RawByteString;
  Suche: TSearchRec;
  Bild: TPicture;
  Kachel: TPanel;
  Mini: TImage;
  Untertitel: TLabel;

  procedure Eintrag(const ATitel: string; AId: Int64; const APfad: string;
    const ABild: TPicture);
  begin
    SetLength(FLogoIds, Length(FLogoIds) + 1);
    SetLength(FLogoPfade, Length(FLogoPfade) + 1);
    FLogoIds[High(FLogoIds)] := AId;
    FLogoPfade[High(FLogoPfade)] := APfad;
    Spalte := High(FLogoIds) mod 3;
    Reihe := High(FLogoIds) div 3;
    Kachel := TPanel.Create(BoxLogos);
    Kachel.Parent := BoxLogos;
    Kachel.SetBounds(Spalte * (Kante + Px(4)), Reihe * (Hoch + Px(4)), Kante, Hoch);
    Kachel.BevelOuter := bvNone;
    Kachel.Caption := '';
    Kachel.Tag := High(FLogoIds);
    Kachel.OnClick := @LogoKlick;
    if (AId = FBrief.LogoId) and (APfad = '') and
       ((AId > 0) or (FBrief.LogoId = 0)) then
      Kachel.Color := clSkyBlue
    else
      Kachel.Color := clBtnFace;
    Kachel.ParentBackground := False;
    Mini := TImage.Create(Kachel);
    Mini.Parent := Kachel;
    Mini.Align := alClient;
    Mini.Center := True;
    Mini.Proportional := True;
    Mini.Stretch := True;
    Mini.OnClick := @LogoKlick;
    Mini.Tag := Kachel.Tag;
    if (ABild <> nil) and (ABild.Width > 0) then
      Mini.Picture.Assign(ABild);
    Untertitel := TLabel.Create(Kachel);
    Untertitel.Parent := Kachel;
    Untertitel.Align := alBottom;
    Untertitel.Alignment := taCenter;
    Untertitel.AutoSize := False;
    Untertitel.Height := Px(16);
    Untertitel.Caption := ATitel;
    Untertitel.OnClick := @LogoKlick;
    Untertitel.Tag := Kachel.Tag;
  end;

begin
  if BoxLogos = nil then
    Exit;
  while BoxLogos.ControlCount > 0 do
    BoxLogos.Controls[0].Free;
  SetLength(FLogoIds, 0);
  SetLength(FLogoPfade, 0);
  Kante := Px(76);
  Hoch := Px(72);
  Eintrag('kein Logo', 0, '', nil);
  Namen := TStringList.Create;
  Nummern := TStringList.Create;
  Bild := TPicture.Create;
  try
    GrafikenHolen(Namen, Nummern);
    for i := 0 to Nummern.Count - 1 do
    begin
      Id := StrToInt64Def(Nummern[i], 0);
      Bild.Clear;
      if GrafikInhalt(Id, Art, Daten) then
        BildLaden(Art, Daten, Bild);
      Titel := Namen[i];
      if Length(Titel) > 14 then
        Titel := Copy(Titel, 1, 13) + '…';
      Eintrag(Titel, Id, '', Bild);
    end;
    Pfad := LogoOrdner;
    if DirectoryExists(Pfad) then
    begin
      if FindFirst(IncludeTrailingPathDelimiter(Pfad) + '*.*', faAnyFile, Suche) = 0 then
      begin
        repeat
          Art := LowerCase(ExtractFileExt(Suche.Name));
          if (Art <> '.png') and (Art <> '.jpg') and (Art <> '.jpeg') then
            Continue;
          if Namen.IndexOf(ChangeFileExt(Suche.Name, '')) >= 0 then
            Continue;
          Bild.Clear;
          try
            Bild.LoadFromFile(IncludeTrailingPathDelimiter(Pfad) + Suche.Name);
          except
            Bild.Clear;
          end;
          Titel := ChangeFileExt(Suche.Name, '');
          if Length(Titel) > 14 then
            Titel := Copy(Titel, 1, 13) + '…';
          Eintrag(Titel, 0, IncludeTrailingPathDelimiter(Pfad) + Suche.Name, Bild);
        until FindNext(Suche) <> 0;
        FindClose(Suche);
      end;
    end;
  finally
    Bild.Free;
    Nummern.Free;
    Namen.Free;
  end;
end;

procedure TModulartFenster.BriefFuellen;
begin
  if not FBriefDa then
    Exit;
  FBriefSperre := True;
  try
    if EditZ1 <> nil then
      EditZ1.Text := FBrief.Zug1.Text;
    if EditZ2 <> nil then
      EditZ2.Text := FBrief.Zug2.Text;
  finally
    FBriefSperre := False;
  end;
  LogosNeu;
  LogoBildLaden;
  if PaintBrief <> nil then
    PaintBrief.Invalidate;
end;

function TModulartFenster.Mass: Single;
begin
  if (PaintBrief = nil) or (PaintBrief.Width <= 0) then
    Result := 1
  else
    Result := PaintBrief.Width / BriefSeiteMm;
end;

procedure TModulartFenster.ZugRechteck(const Zug: TSchriftzug; out Links, Oben,
  Breite, Hoehe: Integer);
var
  Schriftname: string;
  Groesse, Stil, Rot, Gruen, Blau, Zeilen, Pixel: Integer;
  C: TCanvas;
begin
  Links := 0;
  Oben := 0;
  Breite := 0;
  Hoehe := 0;
  if (PaintBrief = nil) or (Trim(Zug.Text) = '') then
    Exit;
  SchriftTeile(Zug.Schrift, Schriftname, Groesse, Stil, Rot, Gruen, Blau);
  C := PaintBrief.Canvas;
  Pixel := Round(Groesse * 25.4 / 72 * Mass);
  if Pixel < 1 then
    Pixel := 1;
  C.Font.Name := Schriftname;
  C.Font.Height := -Pixel;
  C.Font.Style := [];
  if (Stil and 1) <> 0 then
    C.Font.Style := C.Font.Style + [fsBold];
  if (Stil and 2) <> 0 then
    C.Font.Style := C.Font.Style + [fsItalic];
  if (Stil and 4) <> 0 then
    C.Font.Style := C.Font.Style + [fsUnderline];
  Zeilen := SchriftZeilen(Zug.Text);
  Links := Round(Zug.X * Mass);
  Oben := Round(Zug.Y * Mass);
  Breite := C.TextWidth(StringReplace(Zug.Text, LineEnding, ' ', [rfReplaceAll]));
  if Breite < Px(12) then
    Breite := Px(12);
  Hoehe := Round(Zeilen * ZeilenAbstandMm(Groesse) * Mass);
  if Hoehe < Pixel then
    Hoehe := Pixel;
end;

procedure TModulartFenster.LogoRechteck(out Links, Oben, Breite, Hoehe: Integer);
var
  B, H: Single;
begin
  Links := 0;
  Oben := 0;
  Breite := 0;
  Hoehe := 0;
  if (FBrief.LogoId <= 0) or (FLogoBild = nil) or (FLogoBild.Width <= 0) then
    Exit;
  LogoMass(FLogoPixelB, FLogoPixelH, B, H);
  Links := Round(FBrief.LogoX * Mass);
  Oben := Round(FBrief.LogoY * Mass);
  Breite := Round(B * Mass);
  Hoehe := Round(H * Mass);
  if Breite < 1 then
    Breite := 1;
  if Hoehe < 1 then
    Hoehe := 1;
end;

function TModulartFenster.Treffer(X, Y: Integer): Integer;
var
  L, O, B, H: Integer;
begin
  Result := 0;
  ZugRechteck(FBrief.Zug2, L, O, B, H);
  if (B > 0) and (X >= L) and (X <= L + B) and (Y >= O) and (Y <= O + H) then
    Exit(3);
  ZugRechteck(FBrief.Zug1, L, O, B, H);
  if (B > 0) and (X >= L) and (X <= L + B) and (Y >= O) and (Y <= O + H) then
    Exit(2);
  LogoRechteck(L, O, B, H);
  if (B > 0) and (X >= L) and (X <= L + B) and (Y >= O) and (Y <= O + H) then
    Exit(1);
end;

procedure TModulartFenster.VorschauMalen(Sender: TObject);
var
  L, O, B, H, Pixel, Zeile, Schnitt: Integer;
  Schriftname, Rest, Teil: string;
  Groesse, Stil, Rot, Gruen, Blau: Integer;
  C: TCanvas;

  procedure ZugMalen(const Zug: TSchriftzug);
  begin
    if Trim(Zug.Text) = '' then
      Exit;
    SchriftTeile(Zug.Schrift, Schriftname, Groesse, Stil, Rot, Gruen, Blau);
    Pixel := Round(Groesse * 25.4 / 72 * Mass);
    if Pixel < 1 then
      Pixel := 1;
    C.Font.Name := Schriftname;
    C.Font.Height := -Pixel;
    C.Font.Style := [];
    if (Stil and 1) <> 0 then
      C.Font.Style := C.Font.Style + [fsBold];
    if (Stil and 2) <> 0 then
      C.Font.Style := C.Font.Style + [fsItalic];
    if (Stil and 4) <> 0 then
      C.Font.Style := C.Font.Style + [fsUnderline];
    C.Font.Color := RGBToColor(Rot, Gruen, Blau);
    C.Brush.Style := bsClear;
    Rest := Zug.Text;
    Zeile := 0;
    while Rest <> '' do
    begin
      Schnitt := Pos(#10, Rest);
      if Schnitt = 0 then
      begin
        Teil := Rest;
        Rest := '';
      end
      else
      begin
        Teil := Copy(Rest, 1, Schnitt - 1);
        Delete(Rest, 1, Schnitt);
        if (Teil <> '') and (Teil[Length(Teil)] = #13) then
          Delete(Teil, Length(Teil), 1);
      end;
      if Teil <> '' then
        C.TextOut(Round(Zug.X * Mass),
          Round((Zug.Y + Zeile * ZeilenAbstandMm(Groesse)) * Mass), Teil);
      Inc(Zeile);
    end;
  end;

begin
  if PaintBrief = nil then
    Exit;
  C := PaintBrief.Canvas;
  C.Brush.Color := clWhite;
  C.Brush.Style := bsSolid;
  C.Pen.Color := clSilver;
  C.Rectangle(0, 0, PaintBrief.Width, PaintBrief.Height);
  if (FLogoBild <> nil) and (FLogoBild.Width > 0) then
  begin
    LogoRechteck(L, O, B, H);
    C.StretchDraw(Rect(L, O, L + B, O + H), FLogoBild.Graphic);
  end;
  ZugMalen(FBrief.Zug1);
  ZugMalen(FBrief.Zug2);
end;

procedure TModulartFenster.Klemmen(var Xmm, Ymm: Integer; BreiteMm, HoeheMm: Single);
begin
  if Xmm < 0 then
    Xmm := 0;
  if Ymm < 0 then
    Ymm := 0;
  if BreiteMm < 1 then
    BreiteMm := 1;
  if HoeheMm < 1 then
    HoeheMm := 1;
  if Xmm + BreiteMm > BriefSeiteMm then
    Xmm := Trunc(BriefSeiteMm - BreiteMm);
  if Ymm + HoeheMm > BriefKopfMm then
    Ymm := Trunc(BriefKopfMm - HoeheMm);
  if Xmm < 0 then
    Xmm := 0;
  if Ymm < 0 then
    Ymm := 0;
end;

procedure TModulartFenster.VorschauRunter(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  L, O, B, H: Integer;
begin
  if Button <> mbLeft then
    Exit;
  FZieh := Treffer(X, Y);
  if FZieh = 0 then
    Exit;
  if FZieh = 1 then
    LogoRechteck(L, O, B, H)
  else if FZieh = 2 then
    ZugRechteck(FBrief.Zug1, L, O, B, H)
  else
    ZugRechteck(FBrief.Zug2, L, O, B, H);
  FGriffX := X - L;
  FGriffY := Y - O;
end;

procedure TModulartFenster.VorschauZieh(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  L, O, B, H: Integer;
  Bmm, Hmm: Single;
  Xmm, Ymm: Integer;
begin
  if not (ssLeft in Shift) or (FZieh = 0) or (Mass <= 0) then
  begin
    if Treffer(X, Y) <> 0 then
      PaintBrief.Cursor := crSizeAll
    else
      PaintBrief.Cursor := crDefault;
    Exit;
  end;
  Xmm := Round((X - FGriffX) / Mass);
  Ymm := Round((Y - FGriffY) / Mass);
  if FZieh = 1 then
  begin
    LogoMass(FLogoPixelB, FLogoPixelH, Bmm, Hmm);
    Klemmen(Xmm, Ymm, Bmm, Hmm);
    FBrief.LogoX := Xmm;
    FBrief.LogoY := Ymm;
  end
  else
  begin
    if FZieh = 2 then
      ZugRechteck(FBrief.Zug1, L, O, B, H)
    else
      ZugRechteck(FBrief.Zug2, L, O, B, H);
    Bmm := B / Mass;
    Hmm := H / Mass;
    Klemmen(Xmm, Ymm, Bmm, Hmm);
    if FZieh = 2 then
    begin
      FBrief.Zug1.X := Xmm;
      FBrief.Zug1.Y := Ymm;
    end
    else
    begin
      FBrief.Zug2.X := Xmm;
      FBrief.Zug2.Y := Ymm;
    end;
  end;
  PaintBrief.Invalidate;
end;

procedure TModulartFenster.VorschauLos(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  FZieh := 0;
end;

procedure TModulartFenster.ZugGeaendert(Sender: TObject);
begin
  if FBriefSperre or (EditZ1 = nil) or (EditZ2 = nil) then
    Exit;
  FBrief.Zug1.Text := EditZ1.Text;
  FBrief.Zug2.Text := EditZ2.Text;
  if PaintBrief <> nil then
    PaintBrief.Invalidate;
end;

procedure TModulartFenster.SchriftWaehlen(Zug: Integer);
var
  Dialog: TFontDialog;
  Schrift: string;
begin
  Dialog := TFontDialog.Create(Self);
  try
    Dialog.Options := [fdEffects];
    if Zug = 1 then
      Schrift := FBrief.Zug1.Schrift
    else
      Schrift := FBrief.Zug2.Schrift;
    SchriftAufFont(Dialog.Font, Schrift);
    if not Dialog.Execute then
      Exit;
    Schrift := SchriftVonFont(Dialog.Font);
    if Zug = 1 then
      FBrief.Zug1.Schrift := Schrift
    else
      FBrief.Zug2.Schrift := Schrift;
    if PaintBrief <> nil then
      PaintBrief.Invalidate;
  finally
    Dialog.Free;
  end;
end;

procedure TModulartFenster.Schrift1Klick(Sender: TObject);
begin
  SchriftWaehlen(1);
end;

procedure TModulartFenster.Schrift2Klick(Sender: TObject);
begin
  SchriftWaehlen(2);
end;

function TModulartFenster.DateiNachGrafik(const Dateiname: string; out Id: Int64): Boolean;
var
  Strom: TFileStream;
  Inhalt: RawByteString;
  Art, Bildname, Fehler: string;
  Versuch: Integer;
begin
  Result := False;
  Id := 0;
  Strom := TFileStream.Create(Dateiname, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Inhalt, Strom.Size);
    if Length(Inhalt) > 0 then
      Strom.ReadBuffer(Inhalt[1], Length(Inhalt));
  finally
    Strom.Free;
  end;
  Art := GrafikArtErkennen(Inhalt);
  if Art = '' then
  begin
    ShowMessage('Erlaubt sind PNG und JPG.');
    Exit;
  end;
  Bildname := ChangeFileExt(ExtractFileName(Dateiname), '');
  Versuch := 2;
  while not GrafikSpeichern(Id, Bildname, Art, Inhalt, Fehler) do
  begin
    if Pos('Namen', Fehler) = 0 then
    begin
      ShowMessage(Fehler);
      Exit;
    end;
    Id := 0;
    Bildname := ChangeFileExt(ExtractFileName(Dateiname), '') + ' ' + IntToStr(Versuch);
    Inc(Versuch);
    if Versuch > 40 then
    begin
      ShowMessage(Fehler);
      Exit;
    end;
  end;
  Result := Id > 0;
end;

procedure TModulartFenster.LogoImport(Sender: TObject);
var
  Dialog: TOpenDialog;
  Id: Int64;
begin
  Dialog := TOpenDialog.Create(Self);
  try
    Dialog.Title := 'Logo';
    Dialog.Filter := 'Bilder (*.png;*.jpg;*.jpeg)|*.png;*.jpg;*.jpeg';
    if DirectoryExists(LogoOrdner) then
      Dialog.InitialDir := LogoOrdner;
    if not Dialog.Execute then
      Exit;
    if not DateiNachGrafik(Dialog.FileName, Id) then
      Exit;
  finally
    Dialog.Free;
  end;
  FBrief.LogoId := Id;
  LogosNeu;
  LogoBildLaden;
  if PaintBrief <> nil then
    PaintBrief.Invalidate;
end;

procedure TModulartFenster.LogoKlick(Sender: TObject);
var
  Index: Integer;
  Id: Int64;
begin
  if not (Sender is TControl) then
    Exit;
  Index := TControl(Sender).Tag;
  if (Index < 0) or (Index > High(FLogoIds)) then
    Exit;
  if FLogoPfade[Index] <> '' then
  begin
    if not DateiNachGrafik(FLogoPfade[Index], Id) then
      Exit;
    FBrief.LogoId := Id;
  end
  else
    FBrief.LogoId := FLogoIds[Index];
  LogosNeu;
  LogoBildLaden;
  if PaintBrief <> nil then
    PaintBrief.Invalidate;
end;

end.
