unit ustuecklistefenster;

{ Stückliste aussuchen wie Artikel aussuchen, ändern in der eigenen Maske.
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
    PanelZeile: TPanel;
    LabelF2: TLabel;
    ButtonNeu: TButton;
    LabelF6: TLabel;
    ButtonAendern: TButton;
    LabelF8: TLabel;
    ButtonLoeschen: TButton;
    ButtonHoch: TButton;
    ButtonRunter: TButton;
    LabelName: TLabel;
    EditName: TEdit;
    LabelEinheit: TLabel;
    EditEinheit: TEdit;
    PanelSumme: TPanel;
    LabelSumme: TLabel;
    PanelKopf: TPanel;
    LabelText: TLabel;
    MemoText: TMemo;
    GridZeilen: TStringGrid;
    procedure FormErzeugen(Sender: TObject);
    procedure FormZeigen(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure LeistenOrdnen(Sender: TObject);
    procedure TastenKlappen(Sender: TObject);
    procedure ZeileKlick(Sender: TObject);
    procedure AendernKlick(Sender: TObject);
    procedure ZeileWegKlick(Sender: TObject);
    procedure HochKlick(Sender: TObject);
    procedure RunterKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
    procedure ZelleFertig(Sender: TObject);
    procedure ZelleWaehlen(Sender: TObject; aCol, aRow: Integer;
      var CanSelect: Boolean);
    procedure EinheitWaehlen;
    procedure EinheitFeld(Sender: TObject);
    procedure VerkaufseinheitSetzen;
  private
    FId: Int64;
    FGruppe: string;
    FZeilen: TStueckZeilen;
    FArtikelIds: array of Int64;
    FNurZeilen: Boolean;
    FFuellen: Boolean;
    FSchildHoch: TLabel;
    FSchildRunter: TLabel;
    FTastenOffen: Boolean;
    LabelTasten: TLabel;
    procedure TastenAnwenden;
    procedure Gitter;
    procedure SummeZeigen;
    procedure AusMaske;
    procedure Verschieben(Delta: Integer);
  public
    procedure FuerZeilen(const Bezeichnung, Einheit: string;
      const Zeilen: TStueckZeilen);
    function ZeilenErgebnis(out Bezeichnung, Einheit: string;
      out Zeilen: TStueckZeilen): Boolean;
  end;

procedure StuecklisteStammZeigen;
function StuecklisteWaehlen(out Id: Int64; const Kontext: string = '';
  const KiWeg: string = ''): Boolean;
function StuecklisteBearbeiten(Id: Int64; const Gruppe: string): Int64;
function StuecklisteZeilenBearbeiten(var Bezeichnung, Einheit, Positionstext: string;
  var Zeilen: TStueckZeilen): Boolean;
function StueckEinstellen(Formular: TCustomForm): Boolean;
procedure StueckNeu(Formular: TCustomForm);
function StueckgruppeBearbeiten(const Bezeichnung: string): Boolean;

implementation

{$R *.lfm}

uses
  ufenster, ufensterprobe, ufensterdaten, usuche, ubeleg, uartikel, uartikelwahl, uartikelfenster,
  udatenbank, ueinstellung, ueinstellfenster, ubenutzer, uki;

type
  TStueckEinstellForm = class(TForm)
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
  end;

  TStueckWahl = class(TForm)
    procedure Erzeugen(Sender: TObject);
    procedure Zeigen(Sender: TObject);
    procedure Groesse(Sender: TObject);
    procedure Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FilterTaste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure GruppeKlick(Sender: TObject);
    procedure ListeKlick(Sender: TObject);
    procedure ListeDoppel(Sender: TObject);
    procedure NeuKlick(Sender: TObject);
    procedure KopierenKlick(Sender: TObject);
    procedure AendernKlick(Sender: TObject);
    procedure LoeschenKlick(Sender: TObject);
    procedure GruppenKlick(Sender: TObject);
    procedure UebernehmenKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
  private
    FKontext: string;
    FKiWeg: string;
    FAuswahl: Boolean;
    FId: Int64;
    FGruppen: array of string;
    FIds: array of Int64;
    FFuellen: Boolean;
    EditFilter: TEdit;
    PanelGruppe: TPanel;
    GridGruppe: TStringGrid;
    ButtonGruppen: TButton;
    PanelListe: TPanel;
    GridListe: TStringGrid;
    ButtonNeu: TButton;
    ButtonKopieren: TButton;
    ButtonAendern: TButton;
    ButtonLoeschen: TButton;
    ButtonUebernehmen: TButton;
    ButtonZurueck: TButton;
    LabelNeu: TLabel;
    LabelKopieren: TLabel;
    LabelAendern: TLabel;
    LabelLoeschen: TLabel;
    LabelEsc: TLabel;
    FLabelF10: TLabel;
    procedure GruppenLaden;
    procedure ListeLaden;
    procedure KnoepfeSetzen;
    procedure FokusSetzen;
    function GewaehlteId: Int64;
    function GewaehlteGruppe(out Gruppenname: string; out Alle: Boolean): Boolean;
  public
    property Gewaehlt: Int64 read FId;
  end;

function WahlZeigen(const Kontext: string; Auswahl: Boolean; out Id: Int64;
  const KiWeg: string = ''): Boolean;
var
  Fenster: TStueckWahl;
begin
  Id := 0;
  Fenster := TStueckWahl.CreateNew(Application);
  try
    Fenster.FKontext := Kontext;
    Fenster.FKiWeg := KiWeg;
    Fenster.FAuswahl := Auswahl;
    Fenster.Erzeugen(nil);
    Fenster.OnShow := @Fenster.Zeigen;
    Fenster.OnResize := @Fenster.Groesse;
    Fenster.OnKeyDown := @Fenster.Taste;
    Fenster.KeyPreview := True;
    Fenster.Position := poScreenCenter;
    Fenster.Width := 780;
    Fenster.Height := 520;
    Fenster.Caption := 'Stückliste aussuchen';
    FensterMerken(Fenster, 'stuecklistewahl', Kontext);
    if FensterStattModal(Fenster) then
      Result := False
    else
      Result := Fenster.ShowModal = mrOk;
    if Result then
      Id := Fenster.Gewaehlt;
  finally
    Fenster.Free;
  end;
end;

procedure StuecklisteStammZeigen;
var
  Id: Int64;
begin
  WahlZeigen('', False, Id);
end;

function StuecklisteWaehlen(out Id: Int64; const Kontext: string = '';
  const KiWeg: string = ''): Boolean;
begin
  Result := WahlZeigen(Kontext, True, Id, KiWeg) and (Id > 0);
end;

function StuecklisteBearbeiten(Id: Int64; const Gruppe: string): Int64;
var
  Fenster: TStuecklisteFenster;
  Liste: TStueckliste;
begin
  Result := 0;
  Fenster := TStuecklisteFenster.Create(Application);
  try
    Fenster.FGruppe := Gruppe;
    if (Id > 0) and StuecklisteLaden(Id, Liste) then
    begin
      Fenster.FId := Liste.Id;
      Fenster.FGruppe := Liste.Gruppe;
      Fenster.EditName.Text := Liste.Bezeichnung;
      Fenster.EditEinheit.Text := Liste.Einheit;
      Fenster.MemoText.Text := Liste.Positionstext;
      Fenster.FZeilen := Liste.Zeilen;
    end;
    if FensterStattModal(Fenster) then
      Result := 0
    else if Fenster.ShowModal = mrOk then
      Result := Fenster.FId;
  finally
    Fenster.Free;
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
  KiEingabeLeiste(Self, 'Stückliste');
  if PanelKopf <> nil then
    PanelKopf.Top := 40;
  GridZeilen.ColCount := 7;
  GridZeilen.Cells[0, 0] := 'Bezeichnung';
  GridZeilen.Cells[1, 0] := 'Menge';
  GridZeilen.Cells[2, 0] := 'Einheit';
  GridZeilen.Cells[3, 0] := 'EK';
  GridZeilen.Cells[4, 0] := 'Aufschlag';
  GridZeilen.Cells[5, 0] := 'VK';
  GridZeilen.Cells[6, 0] := 'Gewicht';
  GridZeilen.ColWidths[0] := 180;
  GridZeilen.ColWidths[1] := 64;
  GridZeilen.ColWidths[2] := 70;
  GridZeilen.ColWidths[3] := 64;
  GridZeilen.ColWidths[4] := 70;
  GridZeilen.ColWidths[5] := 64;
  GridZeilen.ColWidths[6] := 70;
  GridZeilen.OnSelectCell := @ZelleWaehlen;
  EditEinheit.OnDblClick := @EinheitFeld;
  if LabelEinheit <> nil then
    LabelEinheit.OnClick := @EinheitFeld;
  ButtonHoch.ParentFont := True;
  ButtonHoch.Caption := 'nach oben';
  ButtonRunter.ParentFont := True;
  ButtonRunter.Caption := 'nach unten';
  ButtonHoch.Parent := PanelKnopf;
  ButtonRunter.Parent := PanelKnopf;
  FSchildHoch := PfeilSchildErzeugen(Self, True);
  FSchildHoch.Parent := PanelKnopf;
  FSchildRunter := PfeilSchildErzeugen(Self, False);
  FSchildRunter.Parent := PanelKnopf;
  ButtonSpeichern.Anchors := [akTop];
  LabelF10.Anchors := [akTop];
  FTastenOffen := True;
  LabelTasten := TLabel.Create(Self);
  LabelTasten.Parent := Self;
  LabelTasten.Align := alBottom;
  LabelTasten.AutoSize := False;
  LabelTasten.Height := 18;
  PanelSumme.Top := 100;
  LabelTasten.Top := 200;
  PanelZeile.Top := 300;
  PanelKnopf.Top := 400;
  LabelTasten.Caption := '▾ Tasten';
  LabelTasten.Font.Color := clNavy;
  LabelTasten.Font.Style := [fsBold];
  LabelTasten.ParentFont := False;
  LabelTasten.Layout := tlCenter;
  LabelTasten.OnClick := @TastenKlappen;
  OnResize := @LeistenOrdnen;
end;

procedure TStuecklisteFenster.TastenAnwenden;
begin
  if LabelTasten <> nil then
  begin
    if FTastenOffen then
      LabelTasten.Caption := '▾ Tasten'
    else
      LabelTasten.Caption := '▸ Tasten';
  end;
  if PanelZeile <> nil then
    PanelZeile.Visible := FTastenOffen;
  if PanelKnopf <> nil then
    PanelKnopf.Visible := FTastenOffen;
end;

procedure TStuecklisteFenster.TastenKlappen(Sender: TObject);
var
  Benutzer: string;
begin
  FTastenOffen := not FTastenOffen;
  Benutzer := Sitzung.Name;
  if Benutzer = '' then
    Benutzer := 'Standard';
  KlappMerken(Benutzer, 0, 'tasten', FTastenOffen);
  TastenAnwenden;
end;

procedure TStuecklisteFenster.LeistenOrdnen(Sender: TObject);
var
  Zeigen: Boolean;
begin
  Zeigen := FTastenOffen or (LabelTasten = nil);
  if not Zeigen then
  begin
    PanelZeile.Visible := True;
    PanelKnopf.Visible := True;
  end;
  KnopfgruppenRichten(PanelZeile);
  KnopfgruppenRichten(PanelKnopf);
  ZweiZeilenLegen(PanelZeile, PanelKnopf,
    [ButtonNeu, ButtonAendern, ButtonLoeschen],
    [LabelF2, LabelF6, LabelF8],
    [ButtonAbbrechen, ButtonHoch, ButtonRunter, ButtonSpeichern],
    [LabelEsc, FSchildHoch, FSchildRunter, LabelF10],
    ButtonHoch, ButtonRunter, nil, nil);
  if not Zeigen then
    TastenAnwenden;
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
      for i := 0 to 6 do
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
        if ZeilenGewichtMilli(FZeilen[i]) <> 0 then
          GridZeilen.Cells[6, i + 1] := MilliAlsText(ZeilenGewichtMilli(FZeilen[i]))
        else
          GridZeilen.Cells[6, i + 1] := '';
      end;
    end;
  finally
    FFuellen := False;
  end;
  SummeZeigen;
end;

procedure TStuecklisteFenster.SummeZeigen;
var
  Gewicht: Int64;
  Anzeige: string;
begin
  Anzeige := 'EK-Summe ' + CentAlsText(SummeEkCent(FZeilen)) + ' €    VK-Summe ' +
    CentAlsText(SummeVkCent(FZeilen)) + ' €';
  if GruppenFlag(FGruppe, 'gewicht_summe', GewichtSummeAn) then
  begin
    Gewicht := SummeGewichtMilli(FZeilen);
    Anzeige := Anzeige + '    Gewicht ' + MilliAlsText(Gewicht) + ' kg';
  end;
  if GruppenFlag(FGruppe, 'stunden_summe', StundenSummeAn) then
    Anzeige := Anzeige + '    Stunden ' + MilliAlsText(SummeStundenMilli(FZeilen));
  LabelSumme.Caption := Anzeige;
end;

procedure TStuecklisteFenster.AusMaske;
var
  i: Integer;
  Cent, Milli: Int64;
  Bp: Integer;
  Neu: TStueckZeilen;
  Ids: array of Int64;
begin
  SetLength(Neu, 0);
  SetLength(Ids, 0);
  for i := 1 to GridZeilen.RowCount - 1 do
  begin
    if Trim(GridZeilen.Cells[0, i]) = '' then
      Continue;
    SetLength(Neu, Length(Neu) + 1);
    SetLength(Ids, Length(Ids) + 1);
    Neu[High(Neu)].Bezeichnung := Trim(GridZeilen.Cells[0, i]);
    if i - 1 <= High(FArtikelIds) then
      Neu[High(Neu)].ArtikelId := FArtikelIds[i - 1];
    if MilliAusText(GridZeilen.Cells[1, i], Milli) then
      Neu[High(Neu)].MengeMilli := Milli
    else
      Neu[High(Neu)].MengeMilli := 0;
    Neu[High(Neu)].Einheit := Trim(GridZeilen.Cells[2, i]);
    if CentAusText(GridZeilen.Cells[3, i], Cent) then
      Neu[High(Neu)].EkCent := Cent
    else
      Neu[High(Neu)].EkCent := 0;
    if AufschlagAusText(GridZeilen.Cells[4, i], Bp) then
      Neu[High(Neu)].AufschlagBp := Bp
    else
      Neu[High(Neu)].AufschlagBp := 0;
    if (Neu[High(Neu)].ArtikelId <= 0) and
       MilliAusText(GridZeilen.Cells[6, i], Milli) then
      Neu[High(Neu)].GewichtMilli := Milli
    else
      Neu[High(Neu)].GewichtMilli := 0;
    Ids[High(Ids)] := Neu[High(Neu)].ArtikelId;
  end;
  FZeilen := Neu;
  FArtikelIds := Ids;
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
var
  Index: Integer;
begin
  FensterMerken(Self, 'stueckliste', '');
  if FNurZeilen then
  begin
    Caption := 'Stückliste der Position';
    ButtonSpeichern.Caption := 'übernehmen';
    ButtonAbbrechen.Caption := 'abbrechen';
  end
  else if FId = 0 then
    Caption := 'Stückliste neu'
  else
    Caption := 'Stückliste ändern';
  SetLength(FArtikelIds, Length(FZeilen));
  for Index := 0 to High(FZeilen) do
    FArtikelIds[Index] := FZeilen[Index].ArtikelId;
  Gitter;
  KiKontextSetzen(Self, 'stueckliste', IntToStr(FId));
  if Sitzung.Name = '' then
    FTastenOffen := KlappOffen('Standard', 0, 'tasten', True)
  else
    FTastenOffen := KlappOffen(Sitzung.Name, 0, 'tasten', True);
  TastenAnwenden;
  LeistenOrdnen(nil);
  KnopfleistenQuelle(Self, QStuecklisteMaske, BelegartHaupt);
end;

procedure TStuecklisteFenster.ZeileKlick(Sender: TObject);
var
  Id: Int64;
  Artikel: TArtikel;
begin
  if not ArtikelWaehlen(Id, 'stueckliste',
    KiAuswahlWeg('Stückliste', 'Artikel', 'Artikel aussuchen')) then
    Exit;
  if not ArtikelLaden(Id, Artikel) then
    Exit;
  AusMaske;
  SetLength(FZeilen, Length(FZeilen) + 1);
  SetLength(FArtikelIds, Length(FZeilen));
  FZeilen[High(FZeilen)].ArtikelId := Artikel.Id;
  FZeilen[High(FZeilen)].Bezeichnung := Artikel.Bezeichnung;
  FZeilen[High(FZeilen)].MengeMilli := 1000;
  FZeilen[High(FZeilen)].Einheit := Artikel.EinheitMenge;
  FZeilen[High(FZeilen)].EkCent := Artikel.EkCent;
  FZeilen[High(FZeilen)].AufschlagBp := Artikel.AufschlagBp;
  FArtikelIds[High(FArtikelIds)] := Artikel.Id;
  Gitter;
  GridZeilen.Row := GridZeilen.RowCount - 1;
end;

procedure TStuecklisteFenster.AendernKlick(Sender: TObject);
var
  Index: Integer;
  Artikel: TArtikel;
begin
  AusMaske;
  Index := GridZeilen.Row - 1;
  if (Index < 0) or (Index > High(FZeilen)) or (FZeilen[Index].ArtikelId <= 0) then
  begin
    ShowMessage('Die Zeile hat keinen Artikel aus den Stammdaten.');
    Exit;
  end;
  if ArtikelBearbeiten(FZeilen[Index].ArtikelId) <= 0 then
    Exit;
  if not ArtikelLaden(FZeilen[Index].ArtikelId, Artikel) then
    Exit;
  FZeilen[Index].Bezeichnung := Artikel.Bezeichnung;
  FZeilen[Index].Einheit := Artikel.EinheitMenge;
  FZeilen[Index].EkCent := Artikel.EkCent;
  FZeilen[Index].AufschlagBp := Artikel.AufschlagBp;
  Gitter;
  if Index + 1 < GridZeilen.RowCount then
    GridZeilen.Row := Index + 1;
end;

procedure TStuecklisteFenster.ZeileWegKlick(Sender: TObject);
var
  Index, i: Integer;
begin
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
  SetLength(FArtikelIds, Length(FZeilen));
  for Index := 0 to High(FZeilen) do
    FArtikelIds[Index] := FZeilen[Index].ArtikelId;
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
begin
  AusMaske;
  if Trim(EditName.Text) = '' then
  begin
    ShowMessage('Die Stückliste braucht einen Namen.');
    Exit;
  end;
  if FNurZeilen then
  begin
    ModalResult := mrOk;
    Exit;
  end;
  Liste.Id := FId;
  Liste.Bezeichnung := Trim(EditName.Text);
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
  ModalResult := mrOk;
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

procedure TStuecklisteFenster.ZelleWaehlen(Sender: TObject; aCol, aRow: Integer;
  var CanSelect: Boolean);
var
  Index: Integer;
begin
  CanSelect := True;
  if not (goEditing in GridZeilen.Options) then
    GridZeilen.Options := GridZeilen.Options + [goEditing];
  Index := aRow - 1;
  if (aCol = 5) or
     ((aCol = 6) and (Index >= 0) and (Index <= High(FZeilen)) and
      (FZeilen[Index].ArtikelId > 0)) then
    GridZeilen.Options := GridZeilen.Options - [goEditing];
end;

procedure TStuecklisteFenster.VerkaufseinheitSetzen;
var
  Id: Int64;
  Einheitsname: string;
begin
  Id := AdressSucheWaehlen('einheit', QEinheitStueck, BelegartHaupt,
    KiAuswahlWeg('Stückliste', 'Verkaufseinheit', 'Einheit aussuchen'));
  if Id <= 0 then
    Exit;
  if PlanlosDB = nil then
    Exit;
  Einheitsname := PlanlosDB.Skalar(
    'SELECT bezeichnung FROM einheit WHERE id = ' + IntToStr(Id));
  if Einheitsname <> '' then
    EditEinheit.Text := Einheitsname;
end;

procedure TStuecklisteFenster.EinheitFeld(Sender: TObject);
begin
  if EditEinheit <> nil then
    SicherFokus(EditEinheit);
  VerkaufseinheitSetzen;
end;

procedure TStuecklisteFenster.EinheitWaehlen;
var
  Id: Int64;
  Einheitsname: string;
  Zeile: Integer;
begin
  if (ActiveControl <> GridZeilen) or (GridZeilen.Col <> 2) then
  begin
    VerkaufseinheitSetzen;
    Exit;
  end;
  Id := AdressSucheWaehlen('einheit', QEinheitStueck, BelegartHaupt,
    KiAuswahlWeg('Stückliste', 'Einheit', 'Einheit aussuchen'));
  if Id <= 0 then
    Exit;
  if PlanlosDB = nil then
    Exit;
  Einheitsname := PlanlosDB.Skalar(
    'SELECT bezeichnung FROM einheit WHERE id = ' + IntToStr(Id));
  if Einheitsname = '' then
    Exit;
  Zeile := GridZeilen.Row;
  if Zeile < 1 then
    Exit;
  GridZeilen.Cells[2, Zeile] := Einheitsname;
  AusMaske;
  Gitter;
  if Zeile < GridZeilen.RowCount then
  begin
    GridZeilen.Col := 2;
    GridZeilen.Row := Zeile;
  end;
end;

procedure TStuecklisteFenster.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_F4 then
  begin
    EinheitWaehlen;
    Key := 0;
  end
  else if Key = VK_F2 then
  begin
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

function Schild(Eltern: TWinControl; const Text: string; Links: Integer): TLabel;
begin
  Result := TLabel.Create(Eltern);
  Result.Parent := Eltern;
  Result.Caption := Text;
  Result.Alignment := taCenter;
  Result.AutoSize := False;
  Result.Font.Color := clTeal;
  Result.SetBounds(Links, 0, 72, 14);
end;

procedure TStueckWahl.Erzeugen(Sender: TObject);
var
  Unten, GruppenKnopf, ListenKnopf: TPanel;
  Abbruch: TButton;
begin
  EditFilter := TEdit.Create(Self);
  EditFilter.Parent := Self;
  EditFilter.Align := alTop;
  EditFilter.TextHint := 'Stückliste';
  EditFilter.BorderSpacing.Left := 8;
  EditFilter.BorderSpacing.Top := 8;
  EditFilter.BorderSpacing.Right := 36;
  EditFilter.BorderSpacing.Bottom := 4;
  EditFilter.OnKeyDown := @FilterTaste;

  PanelGruppe := TPanel.Create(Self);
  PanelGruppe.Parent := Self;
  PanelGruppe.Align := alLeft;
  PanelGruppe.Width := 280;
  PanelGruppe.BevelOuter := bvNone;
  GruppenKnopf := TPanel.Create(Self);
  GruppenKnopf.Parent := PanelGruppe;
  GruppenKnopf.Align := alBottom;
  GruppenKnopf.Height := 40;
  GruppenKnopf.BevelOuter := bvNone;
  ButtonGruppen := TButton.Create(Self);
  ButtonGruppen.Parent := GruppenKnopf;
  ButtonGruppen.Name := 'ButtonGruppen';
  ButtonGruppen.SetBounds(8, 12, 200, 22);
  ButtonGruppen.Caption := 'Stücklistengruppen pflegen';
  ButtonGruppen.OnClick := @GruppenKlick;
  GridGruppe := TStringGrid.Create(Self);
  GridGruppe.Parent := PanelGruppe;
  GridGruppe.Align := alClient;
  GridGruppe.ColCount := 1;
  GridGruppe.FixedCols := 0;
  GridGruppe.RowCount := 2;
  GridGruppe.Options := [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine,
    goRowSelect, goColSizing, goThumbTracking];
  GridGruppe.OnClick := @GruppeKlick;

  PanelListe := TPanel.Create(Self);
  PanelListe.Parent := Self;
  PanelListe.Align := alClient;
  PanelListe.BevelOuter := bvNone;
  ListenKnopf := TPanel.Create(Self);
  ListenKnopf.Parent := PanelListe;
  ListenKnopf.Align := alBottom;
  ListenKnopf.Height := 40;
  ListenKnopf.BevelOuter := bvNone;
  ListenKnopf.OnResize := @Groesse;
  TastenleisteKennzeichnen(ListenKnopf);
  LabelNeu := Schild(ListenKnopf, 'F2', 8);
  ButtonNeu := TButton.Create(Self);
  ButtonNeu.Parent := ListenKnopf;
  ButtonNeu.Name := 'ButtonNeu';
  ButtonNeu.SetBounds(8, 16, 72, 22);
  ButtonNeu.Caption := 'Neu';
  ButtonNeu.OnClick := @NeuKlick;
  LabelKopieren := Schild(ListenKnopf, 'F5', 88);
  ButtonKopieren := TButton.Create(Self);
  ButtonKopieren.Parent := ListenKnopf;
  ButtonKopieren.Name := 'ButtonKopieren';
  ButtonKopieren.SetBounds(88, 16, 80, 22);
  ButtonKopieren.Caption := 'Kopieren';
  ButtonKopieren.OnClick := @KopierenKlick;
  LabelAendern := Schild(ListenKnopf, 'F6', 176);
  ButtonAendern := TButton.Create(Self);
  ButtonAendern.Parent := ListenKnopf;
  ButtonAendern.Name := 'ButtonAendern';
  ButtonAendern.SetBounds(176, 16, 72, 22);
  ButtonAendern.Caption := 'Ändern';
  ButtonAendern.OnClick := @AendernKlick;
  LabelLoeschen := Schild(ListenKnopf, 'F8', 256);
  ButtonLoeschen := TButton.Create(Self);
  ButtonLoeschen.Parent := ListenKnopf;
  ButtonLoeschen.Name := 'ButtonLoeschen';
  ButtonLoeschen.SetBounds(256, 16, 72, 22);
  ButtonLoeschen.Caption := 'Löschen';
  ButtonLoeschen.OnClick := @LoeschenKlick;
  GridListe := TStringGrid.Create(Self);
  GridListe.Parent := PanelListe;
  GridListe.Align := alClient;
  GridListe.ColCount := 2;
  GridListe.FixedCols := 0;
  GridListe.RowCount := 2;
  GridListe.Options := [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine,
    goRowSelect, goColSizing, goThumbTracking];
  GridListe.OnClick := @ListeKlick;
  GridListe.OnDblClick := @ListeDoppel;

  Unten := TPanel.Create(Self);
  Unten.Parent := Self;
  Unten.Align := alBottom;
  Unten.Height := 40;
  Unten.BevelOuter := bvNone;
  TastenleisteKennzeichnen(Unten);
  LabelEsc := Schild(Unten, 'ESC', 8);
  Abbruch := TButton.Create(Self);
  ButtonZurueck := Abbruch;
  Abbruch.Parent := Unten;
  Abbruch.SetBounds(8, 16, 92, 22);
  Abbruch.Cancel := True;
  Abbruch.Caption := 'abbrechen';
  Abbruch.OnClick := @AbbrechenKlick;
  FLabelF10 := Schild(Unten, 'F10', 8);
  FLabelF10.Anchors := [akTop, akRight];
  ButtonUebernehmen := TButton.Create(Self);
  ButtonUebernehmen.Parent := Unten;
  ButtonUebernehmen.Name := 'ButtonUebernehmen';
  ButtonUebernehmen.SetBounds(8, 16, 120, 22);
  ButtonUebernehmen.Anchors := [akTop, akRight];
  ButtonUebernehmen.Caption := 'übernehmen';
  ButtonUebernehmen.OnClick := @UebernehmenKlick;
  Unten.BringToFront;
  OnResize := @Groesse;
end;

procedure TStueckWahl.KnoepfeSetzen;

  procedure An(Knopf: TButton; const Element: string);
  var
    Zustand: string;
  begin
    Zustand := ufensterdaten.ElementZustand('stuecklistewahl', FKontext, Element);
    if Zustand = '' then
      Zustand := 'sichtbar';
    Knopf.Visible := Zustand <> 'unsichtbar';
    Knopf.Enabled := Zustand <> 'ausgegraut';
  end;

begin
  An(ButtonNeu, 'neu');
  An(ButtonAendern, 'aendern');
  An(ButtonKopieren, 'kopieren');
  An(ButtonLoeschen, 'loeschen');
  An(ButtonGruppen, 'gruppen');
  SichtAnwenden(Self, 'stuecklistewahl', FKontext);
end;

function TStueckWahl.GewaehlteGruppe(out Gruppenname: string; out Alle: Boolean): Boolean;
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

procedure TStueckWahl.GruppenLaden;
var
  Namen: TStringList;
  i, Bisher: Integer;
begin
  Bisher := GridGruppe.Row;
  Namen := TStringList.Create;
  try
    StueckGruppenHolen(Namen);
    FFuellen := True;
    try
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
      if (Bisher >= 1) and (Bisher < GridGruppe.RowCount) then
        GridGruppe.Row := Bisher
      else
        GridGruppe.Row := 1;
    finally
      FFuellen := False;
    end;
  finally
    Namen.Free;
  end;
end;

procedure TStueckWahl.ListeLaden;
var
  Namen, Nummern: TStringList;
  i, Zahl: Integer;
  Gruppe, Gesucht: string;
  Alle: Boolean;
begin
  Namen := TStringList.Create;
  Nummern := TStringList.Create;
  try
    if not GewaehlteGruppe(Gruppe, Alle) then
      Alle := True;
    StuecklistenDerGruppe(Gruppe, Alle, Namen, Nummern);
    Gesucht := LowerCase(Trim(EditFilter.Text));
    Zahl := 0;
    SetLength(FIds, Nummern.Count);
    GridListe.RowCount := 2;
    GridListe.Cells[0, 0] := 'Stückliste';
    GridListe.Cells[1, 0] := 'Gruppe';
    GridListe.Cells[0, 1] := '';
    GridListe.Cells[1, 1] := '';
    for i := 0 to Nummern.Count - 1 do
    begin
      if (Gesucht <> '') and (Pos(Gesucht, LowerCase(Namen[i])) = 0) then
        Continue;
      Inc(Zahl);
      if GridListe.RowCount < Zahl + 1 then
        GridListe.RowCount := Zahl + 1;
      FIds[Zahl - 1] := StrToInt64Def(Nummern[i], 0);
      GridListe.Cells[0, Zahl] := Namen[i];
      if Alle then
        GridListe.Cells[1, Zahl] := ''
      else
        GridListe.Cells[1, Zahl] := Gruppe;
    end;
    SetLength(FIds, Zahl);
    if Zahl = 0 then
      GridListe.RowCount := 2;
    if ufensterdaten.ElementZustand('stuecklistewahl', FKontext, 'gruppe') = 'unsichtbar' then
      GridListe.ColWidths[1] := 0
    else
      GridListe.ColWidths[1] := 220;
    if GridListe.ClientWidth > 240 then
      GridListe.ColWidths[0] := GridListe.ClientWidth - 240;
  finally
    Nummern.Free;
    Namen.Free;
  end;
  KiKontextSetzen(Self, 'stuecklistewahl', IntToStr(GewaehlteId));
end;

function TStueckWahl.GewaehlteId: Int64;
var
  Zeile: Integer;
begin
  Zeile := GridListe.Row - 1;
  if (Zeile < 0) or (Zeile > High(FIds)) then
    Result := 0
  else
    Result := FIds[Zeile];
end;

procedure TStueckWahl.Zeigen(Sender: TObject);
begin
  FensterSicher('stuecklistewahl', FKontext);
  PanelGruppe.Width := 280;
  KnoepfeSetzen;
  GruppenLaden;
  ListeLaden;
  Groesse(nil);
  if Trim(FKiWeg) <> '' then
    KiHerkunftSetzen(Self, EditFilter, FKiWeg)
  else
    KiHerkunftSetzen(Self, EditFilter, 'Stückliste');
  FokusSetzen;
  KnopfleistenQuelle(Self, QStueckAussuchen, BelegartOderHaupt(FKontext));
  Groesse(nil);
end;

procedure TStueckWahl.FokusSetzen;
var
  Wahl: string;
begin
  GridGruppe.TabStop := True;
  EditFilter.TabStop := True;
  GridListe.TabStop := True;
  ButtonNeu.TabStop := False;
  ButtonAendern.TabStop := False;
  ButtonKopieren.TabStop := False;
  ButtonLoeschen.TabStop := False;
  ButtonGruppen.TabStop := False;
  if ButtonZurueck <> nil then
    ButtonZurueck.TabStop := False;
  if ButtonUebernehmen <> nil then
    ButtonUebernehmen.TabStop := False;
  Wahl := ueinstellung.ElementZustand(QStueckAussuchen, BelegartOderHaupt(FKontext),
    AktuellerBenutzer, 'startfokus');
  if (Wahl = 'suchfeld') and EditFilter.CanFocus then
    SicherFokus(EditFilter)
  else if (Wahl = 'liste') and GridListe.CanFocus then
    SicherFokus(GridListe)
  else if GridGruppe.CanFocus then
    SicherFokus(GridGruppe);
end;

procedure TStueckWahl.Groesse(Sender: TObject);

  procedure Reihe(Eltern: TWinControl; const Knoepfe: array of TButton;
    const Schilder: array of TLabel);
  var
    i, Zahl, Luecke, Breite, Links: Integer;
    Zeigen: array of Boolean;

    function Absolut(Control: TControl): Integer;
    begin
      Result := 0;
      while (Control <> nil) and not (Control is TCustomForm) do
      begin
        Result := Result + Control.Left;
        Control := Control.Parent;
      end;
    end;

  begin
    if Eltern = nil then
      Exit;
    Zahl := 0;
    SetLength(Zeigen, Length(Knoepfe));
    for i := 0 to High(Knoepfe) do
    begin
      Zeigen[i] := (Knoepfe[i] <> nil) and Knoepfe[i].Visible;
      if Zeigen[i] then
        Inc(Zahl);
    end;
    if Zahl = 0 then
      Exit;
    Luecke := 8;
    Breite := Eltern.Scale96ToForm(80);
    Links := Eltern.ClientWidth - Eltern.Scale96ToForm(150);
    if (ButtonUebernehmen <> nil) and (ButtonUebernehmen.Width > 40) and
       (ButtonUebernehmen.Parent <> nil) then
    begin
      Links := Absolut(ButtonUebernehmen) - Absolut(Eltern);
      Breite := ButtonUebernehmen.Width;
    end;
    if Links < Luecke then
      Links := Luecke;
    for i := 0 to High(Knoepfe) do
      if Zeigen[i] and (Knoepfe[i].Width < Breite) then
        Knoepfe[i].Width := Eltern.Scale96ToForm(80);
    if (ButtonUebernehmen <> nil) and (ButtonUebernehmen.Width > 40) then
      for i := High(Knoepfe) downto 0 do
        if Zeigen[i] then
        begin
          Knoepfe[i].Width := ButtonUebernehmen.Width;
          Break;
        end;
    KnopfreiheVerteilen(Knoepfe, Schilder, Luecke, Links, 0);
  end;

begin
  if GridListe = nil then
    Exit;
  if GridGruppe <> nil then
    GridGruppe.ColWidths[0] := GridGruppe.ClientWidth - 4;
  if GridListe.ColCount > 1 then
  begin
    if GridListe.ClientWidth > 220 then
      GridListe.ColWidths[1] := 180
    else
      GridListe.ColWidths[1] := 80;
    GridListe.ColWidths[0] := GridListe.ClientWidth - GridListe.ColWidths[1] - 4;
    if GridListe.ColWidths[0] < 80 then
      GridListe.ColWidths[0] := 80;
  end;
  if (ButtonGruppen <> nil) and (ButtonGruppen.Parent <> nil) then
    ButtonGruppen.Width := ButtonGruppen.Parent.ClientWidth - 16;
  if (ButtonZurueck <> nil) and (ButtonZurueck.Parent <> nil) then
  begin
    TastenknopfPlatz(ButtonZurueck, LabelEsc, ButtonZurueck.Parent.Scale96ToForm(8),
      ButtonZurueck.Parent.Scale96ToForm(110));
    TastenknopfPlatz(ButtonUebernehmen, FLabelF10,
      ButtonZurueck.Parent.ClientWidth - ButtonZurueck.Parent.Scale96ToForm(150),
      ButtonZurueck.Parent.Scale96ToForm(140));
    KnopfgruppenRichten(ButtonZurueck.Parent);
  end;
  if ButtonNeu <> nil then
  begin
    Reihe(ButtonNeu.Parent, [ButtonNeu, ButtonKopieren, ButtonAendern, ButtonLoeschen],
      [LabelNeu, LabelKopieren, LabelAendern, LabelLoeschen]);
    KnopfgruppenRichten(ButtonNeu.Parent);
  end;
end;

procedure TStueckWahl.FilterTaste(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    ListeLaden;
    Key := 0;
  end;
end;

procedure TStueckWahl.GruppeKlick(Sender: TObject);
begin
  if FFuellen then
    Exit;
  ListeLaden;
end;

procedure TStueckWahl.ListeKlick(Sender: TObject);
begin
  KiKontextSetzen(Self, 'stuecklistewahl', IntToStr(GewaehlteId));
end;

procedure TStueckWahl.ListeDoppel(Sender: TObject);
begin
  UebernehmenKlick(nil);
end;

procedure TStueckWahl.NeuKlick(Sender: TObject);
var
  Neu: Int64;
  Gruppe: string;
  Alle: Boolean;
begin
  if not ButtonNeu.Enabled then
    Exit;
  if not GewaehlteGruppe(Gruppe, Alle) or Alle then
    Gruppe := '';
  Neu := StuecklisteBearbeiten(0, Gruppe);
  if Neu > 0 then
  begin
    ListeLaden;
    KiKontextSetzen(Self, 'stuecklistewahl', IntToStr(Neu));
  end;
end;

procedure TStueckWahl.AendernKlick(Sender: TObject);
var
  Id: Int64;
begin
  if not ButtonAendern.Enabled then
    Exit;
  Id := GewaehlteId;
  if Id <= 0 then
  begin
    ShowMessage('Bitte zuerst eine Stückliste auswählen.');
    Exit;
  end;
  if StuecklisteBearbeiten(Id, '') > 0 then
    ListeLaden;
end;

procedure TStueckWahl.KopierenKlick(Sender: TObject);
var
  Id: Int64;
  Liste: TStueckliste;
  Fehler: string;
begin
  if not ButtonKopieren.Enabled then
    Exit;
  Id := GewaehlteId;
  if Id <= 0 then
  begin
    ShowMessage('Bitte zuerst eine Stückliste auswählen.');
    Exit;
  end;
  if not StuecklisteLaden(Id, Liste) then
    Exit;
  Liste.Id := 0;
  Liste.Bezeichnung := Liste.Bezeichnung + ' Kopie';
  if not StuecklisteSpeichern(Liste, Fehler) then
    ShowMessage(Fehler)
  else
    ListeLaden;
end;

procedure TStueckWahl.LoeschenKlick(Sender: TObject);
var
  Id: Int64;
  Fehler, Listenname: string;
begin
  if not ButtonLoeschen.Enabled then
    Exit;
  Id := GewaehlteId;
  if Id <= 0 then
  begin
    ShowMessage('Bitte zuerst eine Stückliste auswählen.');
    Exit;
  end;
  Listenname := GridListe.Cells[0, GridListe.Row];
  if MessageDlg('Stückliste „' + Listenname + '“ löschen?', mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes then
    Exit;
  if not StuecklisteLoeschen(Id, Fehler) then
    ShowMessage(Fehler)
  else
    ListeLaden;
end;

procedure TStueckWahl.GruppenKlick(Sender: TObject);
var
  Id: Int64;
  Gruppenname: string;
  Alle: Boolean;
begin
  if not ButtonGruppen.Enabled then
    Exit;
  if GewaehlteGruppe(Gruppenname, Alle) and not Alle then
    StueckgruppeBearbeiten(Gruppenname)
  else
    ListenWahl('stuecklistengruppe', True, Id, QStueckgruppeStueck, BelegartHaupt,
      KiAuswahlWeg('Stückliste aussuchen', 'Gruppe', 'Stücklistengruppe aussuchen'));
  GruppenLaden;
  ListeLaden;
end;

procedure TStueckWahl.UebernehmenKlick(Sender: TObject);
begin
  FId := GewaehlteId;
  if FAuswahl and (FId <= 0) then
  begin
    ShowMessage('Bitte zuerst eine Stückliste auswählen.');
    Exit;
  end;
  ModalResult := mrOk;
end;

procedure TStueckWahl.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TStueckWahl.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (ActiveControl = GridGruppe) and (Key = VK_TAB) and (ssShift in Shift) then
  begin
    if EditFilter.CanFocus then
      SicherFokus(EditFilter);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = EditFilter) and (Key = VK_TAB) then
  begin
    if ssShift in Shift then
    begin
      if GridGruppe.CanFocus then
        SicherFokus(GridGruppe);
    end
    else if GridListe.CanFocus then
      SicherFokus(GridListe);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = GridListe) and (Key = VK_TAB) then
  begin
    if ssShift in Shift then
    begin
      if EditFilter.CanFocus then
        SicherFokus(EditFilter);
    end
    else if GridGruppe.CanFocus then
      SicherFokus(GridGruppe);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = GridGruppe) and (Shift = []) and
     ((Key = VK_RETURN) or (Key = VK_TAB)) then
  begin
    if GridListe.CanFocus then
      SicherFokus(GridListe);
    Key := 0;
    Exit;
  end;
  if (ActiveControl = GridListe) and (Key = VK_RETURN) and (Shift = []) then
  begin
    Key := 0;
    Exit;
  end;
  if (Key = VK_ESCAPE) or (Key = VK_F12) then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if (Key = VK_F10) and (Shift = []) then
  begin
    UebernehmenKlick(nil);
    Key := 0;
  end
  else if (Key = VK_F2) and (Shift = []) then
  begin
    NeuKlick(nil);
    Key := 0;
  end
  else if (Key = VK_F5) and (Shift = []) then
  begin
    KopierenKlick(nil);
    Key := 0;
  end
  else if (Key = VK_F6) and (Shift = []) then
  begin
    AendernKlick(nil);
    Key := 0;
  end
  else if (Key = VK_F8) and (Shift = []) then
  begin
    LoeschenKlick(nil);
    Key := 0;
  end;
end;

function Haken(Eltern: TWinControl; const Text: string; Oben: Integer;
  An: Boolean): TCheckBox;
begin
  Result := TCheckBox.Create(Eltern);
  Result.Parent := Eltern;
  Result.SetBounds(16, Oben, 420, 22);
  Result.Caption := Text;
  Result.Checked := An;
end;

procedure TStueckEinstellForm.Taste(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_F10 then
  begin
    ModalResult := mrOk;
    Key := 0;
  end;
end;

function StueckgruppeBearbeiten(const Bezeichnung: string): Boolean;
var
  Form: TStueckEinstellForm;
  Abbrechen, Speichern: TButton;
  Name: TEdit;
  GewichtSumme, GewichtBeleg, StundenSumme, StundenBeleg: TCheckBox;
  ZeilenBeleg, ZeilenDruck: TCheckBox;
  Parameter, Zeile: TStringList;
  Wert: string;
  function Spalte(const Feld: string; Standard: Boolean): Boolean;
  begin
    Wert := Zeile.Values[Feld];
    if Wert = '' then
      Result := Standard
    else
      Result := Wert <> '0';
  end;
begin
  Result := False;
  if Trim(Bezeichnung) = '' then
  begin
    ShowMessage('Bitte zuerst eine Stücklistengruppe wählen.');
    Exit;
  end;
  Parameter := TStringList.Create;
  Zeile := TStringList.Create;
  Form := TStueckEinstellForm.CreateNew(nil);
  try
    Parameter.Values['name'] := Trim(Bezeichnung);
    if PlanlosDB <> nil then
      PlanlosDB.ErsteZeile(
        'SELECT gewicht_summe, gewicht_beleg, stunden_summe, stunden_beleg, ' +
        'zeilen_beleg, zeilen_druck FROM stuecklistengruppe WHERE bezeichnung = :name',
        Parameter, Zeile);
    Form.Caption := 'Einstellungen für Stücklistengruppe';
    Form.Position := poScreenCenter;
    Form.Width := 460;
    Form.Height := 340;
    Form.BorderStyle := bsDialog;
    Form.KeyPreview := True;
    Form.OnKeyDown := @Form.Taste;
    Name := TEdit.Create(Form);
    Name.Parent := Form;
    Name.SetBounds(16, 12, 420, 22);
    Name.Text := Trim(Bezeichnung);
    Name.ReadOnly := True;
    GewichtSumme := Haken(Form, 'Gewicht summieren und anzeigen', 44,
      Spalte('gewicht_summe', True));
    GewichtBeleg := Haken(Form, 'Gewicht in den Beleg übernehmen', 70,
      Spalte('gewicht_beleg', False));
    StundenSumme := Haken(Form, 'Stunden summieren und anzeigen', 96,
      Spalte('stunden_summe', True));
    StundenBeleg := Haken(Form, 'Stunden in den Beleg übernehmen', 122,
      Spalte('stunden_beleg', False));
    ZeilenBeleg := Haken(Form, 'Enthaltene Artikel im Beleg auflisten', 148,
      Spalte('zeilen_beleg', False));
    ZeilenDruck := Haken(Form, 'Enthaltene Artikel im Ausdruck auflisten', 174,
      Spalte('zeilen_druck', True));
    Abbrechen := TButton.Create(Form);
    Abbrechen.ModalResult := mrCancel;
    Speichern := TButton.Create(Form);
    Speichern.Default := True;
    Speichern.ModalResult := mrOk;
    EinstellTastenleiste(Form, Abbrechen, Speichern);
    if FensterStattModal(Form) then
      Exit;
    if Form.ShowModal <> mrOk then
      Exit;
    Parameter.Values['gs'] := BoolToStr(GewichtSumme.Checked, '1', '0');
    Parameter.Values['gb'] := BoolToStr(GewichtBeleg.Checked, '1', '0');
    Parameter.Values['ss'] := BoolToStr(StundenSumme.Checked, '1', '0');
    Parameter.Values['sb'] := BoolToStr(StundenBeleg.Checked, '1', '0');
    Parameter.Values['zb'] := BoolToStr(ZeilenBeleg.Checked, '1', '0');
    Parameter.Values['zd'] := BoolToStr(ZeilenDruck.Checked, '1', '0');
    if PlanlosDB.Ausfuehren(
      'UPDATE stuecklistengruppe SET gewicht_summe = :gs, gewicht_beleg = :gb, ' +
      'stunden_summe = :ss, stunden_beleg = :sb, zeilen_beleg = :zb, ' +
      'zeilen_druck = :zd WHERE bezeichnung = :name', Parameter) < 1 then
      PlanlosDB.Ausfuehren(
        'INSERT INTO stuecklistengruppe (bezeichnung, gewicht_summe, gewicht_beleg, ' +
        'stunden_summe, stunden_beleg, zeilen_beleg, zeilen_druck) VALUES (' +
        ':name, :gs, :gb, :ss, :sb, :zb, :zd)', Parameter);
    ufensterdaten.ElementSetzen('stueckliste', '', 'gewicht_summe',
      BoolToStr(GewichtSumme.Checked, 'sichtbar', 'unsichtbar'));
    ufensterdaten.ElementSetzen('stueckliste', '', 'gewicht_beleg',
      BoolToStr(GewichtBeleg.Checked, 'sichtbar', 'unsichtbar'));
    ufensterdaten.ElementSetzen('stueckliste', '', 'stunden_summe',
      BoolToStr(StundenSumme.Checked, 'sichtbar', 'unsichtbar'));
    ufensterdaten.ElementSetzen('stueckliste', '', 'stunden_beleg',
      BoolToStr(StundenBeleg.Checked, 'sichtbar', 'unsichtbar'));
    ufensterdaten.ElementSetzen('stueckliste', '', 'zeilen_beleg',
      BoolToStr(ZeilenBeleg.Checked, 'sichtbar', 'unsichtbar'));
    ufensterdaten.ElementSetzen('stueckliste', '', 'zeilen_druck',
      BoolToStr(ZeilenDruck.Checked, 'sichtbar', 'unsichtbar'));
    Result := True;
  finally
    Form.Free;
    Zeile.Free;
    Parameter.Free;
  end;
end;

function StueckEinstellen(Formular: TCustomForm): Boolean;
var
  Satz: TEinstellung;
  Neu: Boolean;
  Art: string;
begin
  Result := True;
  if Formular is TStuecklisteFenster then
  begin
    if not EinstellungBereit(QStuecklisteMaske, BelegartHaupt, AktuellerBenutzer,
      Satz, Neu) then
      Exit;
    if EinstellungenZeigen(Satz, DarfSqlAendern, Formular) then
      EinstellungenNeuAnwenden(Formular);
  end
  else if Formular is TStueckWahl then
  begin
    Art := BelegartOderHaupt(TStueckWahl(Formular).FKontext);
    if not EinstellungBereit(QStueckAussuchen, Art, AktuellerBenutzer, Satz, Neu) then
      Exit;
    if EinstellungenZeigen(Satz, DarfSqlAendern, Formular) then
      EinstellungenNeuAnwenden(Formular);
  end
  else
    Result := False;
end;

procedure StueckNeu(Formular: TCustomForm);
var
  Satz: TEinstellung;
  Neu: Boolean;
  Art: string;
begin
  if Formular is TStuecklisteFenster then
  begin
    if EinstellungBereit(QStuecklisteMaske, BelegartHaupt, AktuellerBenutzer, Satz, Neu) and
       not Satz.Kaskadiert and (Satz.Breite > 40) and (Satz.Hoehe > 40) then
      Formular.SetBounds(Satz.Links, Satz.Oben, Satz.Breite, Satz.Hoehe);
  end
  else if Formular is TStueckWahl then
  begin
    Art := BelegartOderHaupt(TStueckWahl(Formular).FKontext);
    if EinstellungBereit(QStueckAussuchen, Art, AktuellerBenutzer, Satz, Neu) and
       not Satz.Kaskadiert and (Satz.Breite > 40) and (Satz.Hoehe > 40) then
      Formular.SetBounds(Satz.Links, Satz.Oben, Satz.Breite, Satz.Hoehe);
    TStueckWahl(Formular).KnoepfeSetzen;
    TStueckWahl(Formular).Groesse(nil);
    TStueckWahl(Formular).FokusSetzen;
  end;
end;

end.
