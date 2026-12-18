unit ubelegfenster;

{ Belegfenster nach der alten Artikelsammlung: Kopf, Intern, Positionen,
  Fuß und Summen. Beträge in Cent.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, Grids,
  Graphics, LCLType, LCLIntf, Menus, ubeleg, ustueckliste, ubrief, uerechnung,
  upostfach, upostfachfenster;

type
  TBelegfenster = class(TForm)
    PanelKopf: TPanel;
    LabelKopf: TLabel;
    MemoAdresse: TMemo;
    LabelKopftext: TLabel;
    MemoKopf: TMemo;
    LabelNrTitel: TLabel;
    LabelNr: TLabel;
    LabelDatum: TLabel;
    EditDatum: TEdit;
    LabelBearbeiter: TLabel;
    EditBearbeiter: TEdit;
    LabelZeichen: TLabel;
    EditZeichen: TEdit;
    LabelFremdNr: TLabel;
    EditFremdNr: TEdit;
    LabelFremdDatum: TLabel;
    EditFremdDatum: TEdit;
    PanelIntern: TPanel;
    LabelIntern: TLabel;
    LabelProjekt: TLabel;
    EditProjekt: TEdit;
    LabelAdresse: TLabel;
    EditAdresse: TEdit;
    LabelBezeichnungTitel: TLabel;
    EditBezeichnung: TEdit;
    LabelGruppe: TLabel;
    EditGruppe: TEdit;
    LabelNotiz: TLabel;
    MemoNotiz: TMemo;
    PanelUnten: TPanel;
    PanelSumme: TPanel;
    LabelSumme: TLabel;
    LabelExtern: TLabel;
    MemoExtern: TMemo;
    LabelInternSumme: TLabel;
    MemoIntern: TMemo;
    PanelFuss: TPanel;
    LabelFuss: TLabel;
    LabelFusstext: TLabel;
    MemoFuss: TMemo;
    PanelLeiste: TPanel;
    LabelEsc: TLabel;
    ButtonAbbrechen: TButton;
    LabelF2: TLabel;
    ButtonNeu: TButton;
    LabelF3: TLabel;
    ButtonAusgabe: TButton;
    LabelF4: TLabel;
    ButtonSuchen: TButton;
    LabelF5: TLabel;
    ButtonKopieren: TButton;
    LabelF6: TLabel;
    ButtonAendern: TButton;
    LabelF8: TLabel;
    ButtonLoeschen: TButton;
    LabelF10: TLabel;
    ButtonSpeichern: TButton;
    PanelSchieben: TPanel;
    ButtonHoch: TButton;
    ButtonRunter: TButton;
    PanelMitte: TPanel;
    GridPos: TStringGrid;
    procedure FormErzeugen(Sender: TObject);
    procedure FormZeigen(Sender: TObject);
    procedure FormZerstoeren(Sender: TObject);
    procedure FormGeaendert(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure KopfKlappen(Sender: TObject);
    procedure InternKlappen(Sender: TObject);
    procedure SummeKlappen(Sender: TObject);
    procedure FussKlappen(Sender: TObject);
    procedure TastenKlappen(Sender: TObject);
    procedure BriefKlappen(Sender: TObject);
    procedure BriefMalen(Sender: TObject);
    procedure KopftextSuchen(Sender: TObject);
    procedure FusstextSuchen(Sender: TObject);
    procedure DatumHeute(Sender: TObject);
    procedure FremdDatumHeute(Sender: TObject);
    procedure BearbeiterSuchen(Sender: TObject);
    procedure ProjektSuchen(Sender: TObject);
    procedure AdresseSuchen(Sender: TObject);
    procedure GruppeSuchen(Sender: TObject);
    procedure NeuKlick(Sender: TObject);
    procedure AusgabeKlick(Sender: TObject);
    procedure AusgabePdf(Sender: TObject);
    procedure AusgabeMail(Sender: TObject);
    procedure OriginalOeffnen(Sender: TObject);
    procedure AusgabeZugferd(Sender: TObject);
    procedure AusgabeXRechnung(Sender: TObject);
    procedure ERechnungSpeichern(Art: TRechnungsArt; const Endung: string);
    procedure KopfAusMaske;
    procedure HaushaltPosition;
    procedure MenuArtikel(Sender: TObject);
    procedure MenuStueckliste(Sender: TObject);
    procedure MenuNeueStueckliste(Sender: TObject);
    procedure MenuOhneVorgabe(Sender: TObject);
    procedure StueckUebernehmen(Index: Integer; const Bezeichnung, Einheit,
      Positionstext, Gruppe: string; const Zeilen: TStueckZeilen;
      StuecklisteId: Int64);
    procedure StueckAendern(Sender: TObject);
    procedure SuchenKlick(Sender: TObject);
    procedure KopierenKlick(Sender: TObject);
    procedure AendernKlick(Sender: TObject);
    procedure LoeschenKlick(Sender: TObject);
    procedure AbbrechenKlick(Sender: TObject);
    procedure SpeichernKlick(Sender: TObject);
    procedure ZelleFertig(Sender: TObject);
    procedure ZelleWahl(Sender: TObject; aCol, aRow: Integer; var CanSelect: Boolean);
  private
    FArt: TBelegart;
    FKopf: TBelegKopf;
    FZeilen: TPosListe;
    FZeile: Integer;
    FUeberschrift: TLabel;
    FKopfOffen: Boolean;
    FInternOffen: Boolean;
    FSummeOffen: Boolean;
    FFussOffen: Boolean;
    FTastenOffen: Boolean;
    FBriefOffen: Boolean;
    FBrief: TBriefkopf;
    FBriefStand: string;
    PanelBrief: TPanel;
    LabelBrief: TLabel;
    PaintBrief: TPaintBox;
    FBriefBild: TPicture;
    FBriefPixelB: Integer;
    FBriefPixelH: Integer;
    FFuellen: Boolean;
    FInZelle: Boolean;
    FRand: TPanel;
    PanelLeisten: TPanel;
    LabelTasten: TLabel;
    LabelBetrag: TLabel;
    EditBetrag: TEdit;
    FMenuF2: TPopupMenu;
    FMenuAusgabe: TPopupMenu;
    FZugferd: TMenuItem;
    FXrechnung: TMenuItem;
    LabelVersand: TLabel;
    ButtonOriginal: TButton;
    FMindestZeilen: Integer;
    EditPosText: TMemo;
    LabelUebernahme: TLabel;
    ComboUebernahme: TComboBox;
    FUeberKuerzel: TStringList;
    FUeberSperre: Boolean;
    FLeisteSperre: Boolean;
    FAnordne: Boolean;
    FSchildHoch: TLabel;
    FSchildRunter: TLabel;
    function BenutzerName: string;
    function Darf(const Aktion: string): Boolean;
    function LeistenHoch: Integer;
    procedure RandSetzen(UntenHoch: Integer);
    function ZeileNeu: Boolean;
    function ZeileLoeschen: Boolean;
    function Gewaehlt: Integer;
    procedure KlappenLesen;
    procedure Klappe(const Bereich: string);
    procedure BriefHolen;
    function BriefHoehe: Integer;
    procedure Anordnen;
    procedure LeisteOrdnen(Sender: TObject);
    procedure UebernahmeLaden;
    procedure UebernahmeWahl(Sender: TObject);
    procedure FelderFuellen;
    procedure FeldSichten;
    procedure Gitter;
    procedure SpaltenZeigen;
    procedure ZeileSchreiben(Index: Integer);
    procedure ZelleLesen;
    procedure PosTextSichern;
    procedure SummenZeigen;
    procedure Knoepfe;
    procedure Suchen;
    procedure ArtikelHolen;
    procedure ZeileAnlegen;
    procedure ZeileFokussieren(Index: Integer);
    function PositionsIndex(GridZeile: Integer): Integer;
    function IstTextzeile(GridZeile: Integer): Boolean;
    procedure ZelleZeichnen(Sender: TObject; aCol, aRow: Integer; aRect: TRect;
      aState: TGridDrawState);
    procedure ZelleVorbereiten(Sender: TObject; aCol, aRow: Integer;
      aState: TGridDrawState);
    procedure GitterTaste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TextfeldTaste(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TextfeldNachziehen(Data: PtrInt);
    procedure TextfeldSpeichern;
    procedure TextfeldZeigen;
    procedure OptionalUmschalten(Index: Integer);
    procedure OptionaleNachUnten;
    procedure EditorWaehlen(Sender: TObject; aCol, aRow: Integer;
      var Editor: TWinControl);
    procedure GitterMaus(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure PositionVerschieben(Delta: Integer);
    procedure HochKlick(Sender: TObject);
    procedure RunterKlick(Sender: TObject);
    procedure LageSetzen;
    procedure LageNachziehen(Data: PtrInt);
    procedure ZeilenHoeheNeu;
    function SpeichernStill(out Fehler: string): Int64;
    procedure Folge(const ZielKuerzel: string);
  public
    function OeffneNeu(const Kuerzel: string): Boolean;
    function OeffneId(Id: Int64): Boolean;
  end;

function BelegBearbeiten(const Kuerzel: string; Id: Int64): Int64;

procedure BelegNeu(Formular: TCustomForm);
procedure BelegeNachEinstellung(const Kuerzel: string);

implementation

{$R *.lfm}

uses
  ubenutzer, uartikel, uartikelfenster, usuche, utextbaustein, utextbausteinfenster,
  udatenbank, udialog,
  uprojekt, uartikelwahl,   udruck, ufenster, ufensterdaten, ustuecklistefenster,
  ueinstellung, ugrafik, umodulart, ueingang, unachschlage;

function LetzteVersandZeile(const Notiz: string): string; forward;

const
  CPos = 0;
  CGruppe = 1;
  CArtikel = 2;
  CHerkunft = 3;
  CMenge = 4;
  CEinheit = 5;
  CEk = 6;
  CAuf = 7;
  CRab = 8;
  CVk = 9;
  CSatz = 10;
  COpt = 11;
  CSumme = 12;

function BelegBearbeiten(const Kuerzel: string; Id: Int64): Int64;
var
  Fenster: TBelegfenster;
  Meldung, Art: string;
begin
  Result := 0;
  if Id = 0 then
    Art := Kuerzel
  else
    Art := BelegArtKuerzel(Id);
  if Id = 0 then
  begin
    if not AktionZulaessig('beleg', Art, 'neu', Meldung) then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
  end
  else if not AktionZulaessig('beleg', Art, 'sehen', Meldung) then
  begin
    ShowMessage(Meldung);
    Exit;
  end;
  Fenster := TBelegfenster.Create(Application);
  try
    if Id = 0 then
    begin
      if not Fenster.OeffneNeu(Kuerzel) then
        Exit;
    end
    else if not Fenster.OeffneId(Id) then
      Exit;
    if Fenster.ShowModal = mrOk then
      Result := Fenster.FKopf.Id;
  finally
    Fenster.Free;
  end;
end;

function Pfeil(Offen: Boolean): string;
begin
  if Offen then
    Result := '▾ '
  else
    Result := '▸ ';
end;

function TBelegfenster.BenutzerName: string;
begin
  Result := Sitzung.Name;
  if Result = '' then
    Result := 'Standard';
end;

function TBelegfenster.Darf(const Aktion: string): Boolean;
var
  Meldung: string;
begin
  Result := AktionZulaessig('beleg', FArt.Kuerzel, Aktion, Meldung);
end;

function TBelegfenster.ZeileNeu: Boolean;
begin
  if FKopf.Id = 0 then
    Result := Darf('neu')
  else
    Result := Darf('aendern');
end;

function TBelegfenster.ZeileLoeschen: Boolean;
begin
  if FKopf.Id = 0 then
    Result := Darf('neu')
  else
    Result := Darf('loeschen');
end;

function TBelegfenster.PositionsIndex(GridZeile: Integer): Integer;
begin
  if GridZeile < 1 then
    Result := -1
  else
    Result := (GridZeile - 1) div 2;
end;

function TBelegfenster.IstTextzeile(GridZeile: Integer): Boolean;
begin
  Result := (GridZeile >= 2) and (GridZeile mod 2 = 0);
end;

function TextzeilenHoehe(const Anzeige: string; Mindest: Integer): Integer; forward;

function Zusatztext(const Position: TBelegPosition): string;
begin
  Result := Trim(Position.Text);
  if (Trim(Position.ArtikelName) <> '') and (Result = Trim(Position.ArtikelName)) then
    Result := '';
end;

function TextMitZeilen(const Text: string; const Zeilen: TStueckZeilen): string;
var
  i: Integer;
begin
  Result := Text;
  if not StueckZeilenImBeleg then
    Exit;
  for i := 0 to High(Zeilen) do
    if Trim(Zeilen[i].Bezeichnung) <> '' then
    begin
      if Result <> '' then
        Result := Result + LineEnding;
      Result := Result + '· ' + Zeilen[i].Bezeichnung;
    end;
end;

function TBelegfenster.Gewaehlt: Integer;
begin
  Result := PositionsIndex(GridPos.Row);
  if (Result < 0) or (Result > High(FZeilen)) then
    Result := -1;
end;

procedure TBelegfenster.FormErzeugen(Sender: TObject);
var
  Eintrag: TMenuItem;
begin
  FBriefBild := TPicture.Create;
  PanelBrief := TPanel.Create(Self);
  PanelBrief.Parent := Self;
  PanelBrief.Name := 'PanelBrief';
  PanelBrief.Align := alTop;
  PanelBrief.BevelOuter := bvNone;
  PanelBrief.Caption := '';
  PanelBrief.Height := 17;
  PanelBrief.Top := 0;
  with TPanel.Create(Self) do
  begin
    Name := 'PanelKiZeile';
    Parent := PanelBrief;
    Align := alTop;
    Height := 26;
    BevelOuter := bvNone;
    Caption := '';
  end;
  LabelBrief := TLabel.Create(Self);
  LabelBrief.Parent := TWinControl(FindComponent('PanelKiZeile'));
  LabelBrief.Align := alLeft;
  LabelBrief.AutoSize := False;
  LabelBrief.Width := 120;
  LabelBrief.Layout := tlCenter;
  LabelBrief.Caption := '▾ Briefkopf';
  LabelBrief.Font.Color := clNavy;
  LabelBrief.Font.Style := [fsBold];
  LabelBrief.ParentFont := False;
  LabelBrief.OnClick := @BriefKlappen;
  PaintBrief := TPaintBox.Create(Self);
  PaintBrief.Parent := PanelBrief;
  PaintBrief.OnPaint := @BriefMalen;
  PanelKopf.Top := 20;
  FRand := TPanel.Create(Self);
  FRand.Parent := Self;
  FRand.Align := alBottom;
  FRand.BevelOuter := bvNone;
  FRand.Caption := '';
  PanelLeiste.BorderSpacing.Top := 8;
  PanelLeisten := TPanel.Create(Self);
  PanelLeisten.Parent := FRand;
  PanelLeisten.Align := alBottom;
  PanelLeisten.BevelOuter := bvNone;
  PanelLeisten.Caption := '';
  PanelSchieben := TPanel.Create(Self);
  PanelSchieben.Parent := PanelLeisten;
  PanelSchieben.Align := alClient;
  PanelSchieben.BevelOuter := bvNone;
  PanelSchieben.Caption := '';
  PanelSchieben.Height := 40;
  PanelSchieben.Top := 10000;
  TastenleisteKennzeichnen(PanelSchieben);
  ButtonHoch := TButton.Create(Self);
  ButtonHoch.Parent := PanelSchieben;
  ButtonHoch.Caption := 'nach oben';
  ButtonHoch.Height := 22;
  ButtonHoch.Width := 77;
  ButtonHoch.OnClick := @HochKlick;
  ButtonRunter := TButton.Create(Self);
  ButtonRunter.Parent := PanelSchieben;
  ButtonRunter.Caption := 'nach unten';
  ButtonRunter.Height := 22;
  ButtonRunter.Width := 77;
  ButtonRunter.OnClick := @RunterKlick;
  FSchildHoch := PfeilSchildErzeugen(Self, True);
  FSchildHoch.Parent := PanelSchieben;
  FSchildRunter := PfeilSchildErzeugen(Self, False);
  FSchildRunter.Parent := PanelSchieben;
  PanelLeiste.Parent := PanelLeisten;
  PanelLeiste.Align := alTop;
  FTastenOffen := True;
  LabelTasten := TLabel.Create(Self);
  LabelTasten.Parent := FRand;
  LabelTasten.Align := alBottom;
  LabelTasten.AutoSize := False;
  LabelTasten.Height := 18;
  LabelTasten.Top := 0;
  LabelTasten.Caption := '▾ Tasten';
  LabelTasten.Font.Color := clNavy;
  LabelTasten.Font.Style := [fsBold];
  LabelTasten.ParentFont := False;
  LabelTasten.Layout := tlCenter;
  LabelTasten.OnClick := @TastenKlappen;
  LabelBetrag := TLabel.Create(Self);
  LabelBetrag.Parent := PanelIntern;
  LabelBetrag.SetBounds(8, 18, 80, 16);
  LabelBetrag.Caption := 'Betrag';
  LabelBetrag.Visible := False;
  EditBetrag := TEdit.Create(Self);
  EditBetrag.Parent := PanelIntern;
  EditBetrag.SetBounds(100, 14, 120, 21);
  EditBetrag.Visible := False;
  EditBetrag.Text := '';
  PanelLeisten.Height := PanelLeiste.Height + PanelLeiste.BorderSpacing.Top +
    PanelSchieben.Height;
  FRand.Height := PanelUnten.Height + PanelLeisten.Height + LabelTasten.Height;
  PanelLeiste.OnResize := @LeisteOrdnen;
  FUeberschrift := TLabel.Create(Self);
  FUeberschrift.Parent := PanelMitte;
  FUeberschrift.Align := alTop;
  FUeberschrift.Height := 18;
  FUeberschrift.Layout := tlCenter;
  FUeberschrift.BorderSpacing.Left := 8;
  FUeberschrift.Font.Color := clNavy;
  PanelUnten.Parent := FRand;
  PanelUnten.Align := alClient;
  FZeile := -1;
  FMindestZeilen := 3;
  GridPos.ColCount := CSumme + 1;
  GridPos.Cells[CPos, 0] := 'Pos';
  GridPos.Cells[CGruppe, 0] := 'Gruppe';
  GridPos.Cells[CArtikel, 0] := 'Artikel';
  GridPos.Cells[CHerkunft, 0] := 'Artikelherkunft';
  GridPos.Cells[CMenge, 0] := 'Menge';
  GridPos.Cells[CEinheit, 0] := 'Einheit';
  GridPos.Cells[CEk, 0] := 'EK';
  GridPos.Cells[CAuf, 0] := 'Aufschlag';
  GridPos.Cells[CRab, 0] := 'Rabatt';
  GridPos.Cells[CVk, 0] := 'VK';
  GridPos.Cells[CSatz, 0] := 'MwSt';
  GridPos.Cells[COpt, 0] := 'Opt.';
  GridPos.Cells[CSumme, 0] := 'Summe';
  GridPos.OnDblClick := @StueckAendern;
  GridPos.OnDrawCell := @ZelleZeichnen;
  GridPos.OnPrepareCanvas := @ZelleVorbereiten;
  GridPos.OnKeyDown := @GitterTaste;
  GridPos.OnMouseDown := @GitterMaus;
  GridPos.OnSelectEditor := @EditorWaehlen;
  GridPos.Options := GridPos.Options + [goTabs] - [goVertLine];
  EditPosText := TMemo.Create(Self);
  EditPosText.Parent := GridPos;
  EditPosText.Visible := False;
  EditPosText.WantReturns := True;
  EditPosText.WantTabs := False;
  EditPosText.WordWrap := True;
  EditPosText.ScrollBars := ssAutoVertical;
  EditPosText.OnKeyDown := @TextfeldTaste;
  GridPos.ColWidths[CPos] := 36;
  GridPos.ColWidths[CGruppe] := 90;
  GridPos.ColWidths[CArtikel] := 150;
  GridPos.ColWidths[CHerkunft] := 36;
  GridPos.ColWidths[CMenge] := 60;
  GridPos.ColWidths[CEinheit] := 60;
  GridPos.ColWidths[CEk] := 70;
  GridPos.ColWidths[CAuf] := 70;
  GridPos.ColWidths[CRab] := 60;
  GridPos.ColWidths[CVk] := 70;
  GridPos.ColWidths[CSatz] := 45;
  GridPos.ColWidths[COpt] := 36;
  GridPos.ColWidths[CSumme] := 70;
  LabelEsc.Parent := PanelSchieben;
  ButtonAbbrechen.Parent := PanelSchieben;
  LabelF10.Parent := PanelSchieben;
  ButtonSpeichern.Parent := PanelSchieben;
  LabelF10.Anchors := [akTop];
  ButtonSpeichern.Anchors := [akTop];
  FUeberKuerzel := TStringList.Create;
  LabelUebernahme := TLabel.Create(Self);
  LabelUebernahme.Parent := PanelLeiste;
  LabelUebernahme.Caption := 'Übernahme';
  LabelUebernahme.Alignment := taCenter;
  LabelUebernahme.AutoSize := False;
  LabelUebernahme.ParentFont := False;
  LabelUebernahme.Font.Name := 'MS Sans Serif';
  LabelUebernahme.Font.Color := clTeal;
  LabelUebernahme.Font.Height := -11;
  ComboUebernahme := TComboBox.Create(Self);
  ComboUebernahme.Parent := PanelLeiste;
  ComboUebernahme.Style := csDropDownList;
  ComboUebernahme.ItemIndex := -1;
  ComboUebernahme.OnChange := @UebernahmeWahl;
  OnDestroy := @FormZerstoeren;
  FMenuF2 := TPopupMenu.Create(Self);
  Eintrag := TMenuItem.Create(FMenuF2);
  Eintrag.Caption := 'Artikel aus Stammdaten';
  Eintrag.OnClick := @MenuArtikel;
  FMenuF2.Items.Add(Eintrag);
  Eintrag := TMenuItem.Create(FMenuF2);
  Eintrag.Caption := 'Stückliste aus Stammdaten';
  Eintrag.OnClick := @MenuStueckliste;
  FMenuF2.Items.Add(Eintrag);
  Eintrag := TMenuItem.Create(FMenuF2);
  Eintrag.Caption := 'Neue Stückliste';
  Eintrag.OnClick := @MenuNeueStueckliste;
  FMenuF2.Items.Add(Eintrag);
  Eintrag := TMenuItem.Create(FMenuF2);
  Eintrag.Caption := 'Artikel ohne Vorgabe';
  Eintrag.OnClick := @MenuOhneVorgabe;
  FMenuF2.Items.Add(Eintrag);
  FMenuAusgabe := TPopupMenu.Create(Self);
  Eintrag := TMenuItem.Create(FMenuAusgabe);
  Eintrag.Caption := 'PDF';
  Eintrag.OnClick := @AusgabePdf;
  FMenuAusgabe.Items.Add(Eintrag);
  FZugferd := TMenuItem.Create(FMenuAusgabe);
  FZugferd.Caption := 'ZUGFeRD-PDF';
  FZugferd.OnClick := @AusgabeZugferd;
  FMenuAusgabe.Items.Add(FZugferd);
  FXrechnung := TMenuItem.Create(FMenuAusgabe);
  FXrechnung.Caption := 'XRechnung';
  FXrechnung.OnClick := @AusgabeXRechnung;
  FMenuAusgabe.Items.Add(FXrechnung);
  Eintrag := TMenuItem.Create(FMenuAusgabe);
  Eintrag.Caption := 'Per E-Mail senden';
  Eintrag.OnClick := @AusgabeMail;
  FMenuAusgabe.Items.Add(Eintrag);
  LabelVersand := TLabel.Create(Self);
  LabelVersand.Parent := PanelIntern;
  LabelVersand.AutoSize := False;
  LabelVersand.ParentFont := False;
  LabelVersand.Font.Name := 'MS Sans Serif';
  LabelVersand.Font.Height := -11;
  LabelVersand.Font.Color := clNavy;
  LabelVersand.Caption := '';
  LabelVersand.Visible := False;
  ButtonOriginal := TButton.Create(Self);
  ButtonOriginal.Parent := PanelIntern;
  ButtonOriginal.Caption := 'Original öffnen';
  ButtonOriginal.SetBounds(560, 0, 130, 20);
  ButtonOriginal.Anchors := [akTop, akRight];
  ButtonOriginal.OnClick := @OriginalOeffnen;
  ButtonOriginal.Visible := False;
end;

procedure TBelegfenster.MenuArtikel(Sender: TObject);
begin
  ArtikelHolen;
end;

function SummeInText(const Text, Titel, Wert: string; An: Boolean): string;
var
  Zeilen: TStringList;
  i: Integer;
  Gefunden: Boolean;
begin
  Zeilen := TStringList.Create;
  try
    Zeilen.Text := Text;
    Gefunden := False;
    for i := Zeilen.Count - 1 downto 0 do
      if Copy(Zeilen[i], 1, Length(Titel)) = Titel then
      begin
        if An and not Gefunden then
        begin
          Zeilen[i] := Titel + Wert;
          Gefunden := True;
        end
        else
          Zeilen.Delete(i);
      end;
    if An and not Gefunden then
      Zeilen.Add(Titel + Wert);
    Result := Trim(Zeilen.Text);
  finally
    Zeilen.Free;
  end;
end;

procedure TBelegfenster.StueckUebernehmen(Index: Integer; const Bezeichnung,
  Einheit, Positionstext, Gruppe: string; const Zeilen: TStueckZeilen;
  StuecklisteId: Int64);
begin
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  FZeilen[Index].StuecklisteId := StuecklisteId;
  FZeilen[Index].Herkunft := 'S';
  if Trim(Positionstext) <> '' then
    FZeilen[Index].Text := Positionstext
  else
    FZeilen[Index].Text := Bezeichnung;
  FZeilen[Index].ArtikelName := VorspannWeg(Bezeichnung);
  if Einheit <> '' then
    FZeilen[Index].Einheit := Einheit;
  if FZeilen[Index].MengeMilli = 0 then
    FZeilen[Index].MengeMilli := 1000;
  FZeilen[Index].Unterzeilen := Zeilen;
  FZeilen[Index].EkCent := SummeEkCent(Zeilen);
  FZeilen[Index].AufschlagBp := 0;
  FZeilen[Index].RabattBp := 0;
  FZeilen[Index].EinzelpreisCent := SummeVkCent(Zeilen);
  FZeilen[Index].Text := SummeInText(FZeilen[Index].Text, 'Gewicht: ',
    MilliAlsText(SummeGewichtMilli(Zeilen)) + ' kg',
    GruppenFlag(Gruppe, 'gewicht_beleg', GewichtInBeleg) and
    (SummeGewichtMilli(Zeilen) <> 0));
  FZeilen[Index].Text := SummeInText(FZeilen[Index].Text, 'Stunden: ',
    MilliAlsText(SummeStundenMilli(Zeilen)),
    GruppenFlag(Gruppe, 'stunden_beleg', StundenInBeleg) and
    (SummeStundenMilli(Zeilen) <> 0));
  FZeile := Index;
  Gitter;
  SummenZeigen;
  ZeileFokussieren(Index);
end;

procedure TBelegfenster.MenuStueckliste(Sender: TObject);
var
  Id: Int64;
  Index: Integer;
  Liste: TStueckliste;
begin
  if not ZeileNeu then
  begin
    ShowMessage('Dafür fehlt das Recht.');
    Exit;
  end;
  if not StuecklisteWaehlen(Id, FArt.Kuerzel) then
    Exit;
  if not StuecklisteLaden(Id, Liste) then
  begin
    ShowMessage('Die Stückliste wurde nicht gefunden.');
    Exit;
  end;
  ZeileAnlegen;
  Index := FZeile;
  StueckUebernehmen(Index, Liste.Bezeichnung, Liste.Einheit, Liste.Positionstext,
    Liste.Gruppe, Liste.Zeilen, Id);
end;

procedure TBelegfenster.MenuNeueStueckliste(Sender: TObject);
var
  Bezeichnung, Einheit, Positionstext: string;
  Zeilen: TStueckZeilen;
  Index: Integer;
begin
  if not ZeileNeu then
  begin
    ShowMessage('Dafür fehlt das Recht.');
    Exit;
  end;
  Bezeichnung := '';
  Einheit := 'Stück';
  Positionstext := '';
  SetLength(Zeilen, 0);
  if not StuecklisteZeilenBearbeiten(Bezeichnung, Einheit, Positionstext, Zeilen) then
    Exit;
  ZeileAnlegen;
  Index := FZeile;
  StueckUebernehmen(Index, Bezeichnung, Einheit, Positionstext, '', Zeilen, 0);
end;

procedure TBelegfenster.StueckAendern(Sender: TObject);
var
  Index: Integer;
  Bezeichnung, Einheit, Positionstext: string;
  Zeilen: TStueckZeilen;
  Liste: TStueckliste;
  Id: Int64;
begin
  Index := Gewaehlt;
  if Index < 0 then
    Exit;
  if GridPos.Col = COpt then
    Exit;
  if not ZeileNeu then
    Exit;
  if FZeilen[Index].StuecklisteId > 0 then
  begin
    Id := StuecklisteBearbeiten(FZeilen[Index].StuecklisteId, '');
    if Id <= 0 then
      Exit;
    if not StuecklisteLaden(Id, Liste) then
      Exit;
    StueckUebernehmen(Index, Liste.Bezeichnung, Liste.Einheit, Liste.Positionstext,
      Liste.Gruppe, Liste.Zeilen, Id);
    Exit;
  end;
  if Length(FZeilen[Index].Unterzeilen) = 0 then
    Exit;
  if FZeilen[Index].ArtikelName <> '' then
    Bezeichnung := FZeilen[Index].ArtikelName
  else
    Bezeichnung := FZeilen[Index].Text;
  Einheit := FZeilen[Index].Einheit;
  if FZeilen[Index].Text <> FZeilen[Index].ArtikelName then
    Positionstext := FZeilen[Index].Text
  else
    Positionstext := '';
  Zeilen := FZeilen[Index].Unterzeilen;
  if StuecklisteZeilenBearbeiten(Bezeichnung, Einheit, Positionstext, Zeilen) then
    StueckUebernehmen(Index, Bezeichnung, Einheit, Positionstext, '', Zeilen, 0);
end;

procedure TBelegfenster.MenuOhneVorgabe(Sender: TObject);
begin
  ZeileAnlegen;
end;

function TBelegfenster.OeffneNeu(const Kuerzel: string): Boolean;
begin
  Result := BelegartLaden(Kuerzel, FArt);
  if not Result then
    Exit;
  FKopf := Default(TBelegKopf);
  FKopf.Modulart := Kuerzel;
  FKopf.MwstRechnen := FArt.Mwst;
  FKopf.BearbeiterId := AngemeldeterMitarbeiter;
  FKopf.Erfasst := FormatDateTime('yyyy-mm-dd', Now);
  FKopf.BriefkopfAn := True;
  FKopf.BriefkopfId := BriefkopfStandard;
  FKopf.LogoLinksMm := -1;
  FKopf.LogoObenMm := -1;
  SetLength(FZeilen, 0);
  FensterMerken(Self, 'beleg', Kuerzel);
end;

function TBelegfenster.OeffneId(Id: Int64): Boolean;
begin
  Result := BelegLaden(Id, FKopf, FZeilen);
  if not Result then
    Exit;
  Result := BelegartLaden(FKopf.Modulart, FArt);
  if Result then
    FensterMerken(Self, 'beleg', FArt.Kuerzel);
end;

procedure TBelegfenster.KlappenLesen;
begin
  FBriefOffen := FArt.BriefAn;
  FKopfOffen := FArt.KopfAn;
  FInternOffen := FArt.InternAn;
  FSummeOffen := FArt.SummeAn;
  FFussOffen := FArt.FussAn;
  if FArt.Id > 0 then
    FTastenOffen := FArt.TastenAn
  else
    FTastenOffen := True;
end;

procedure TBelegfenster.Klappe(const Bereich: string);
var
  Offen: Boolean;
begin
  if Bereich = 'brief' then
  begin
    FBriefOffen := not FBriefOffen;
    Offen := FBriefOffen;
  end
  else if Bereich = 'kopf' then
  begin
    if not FArt.Kopf then
      Exit;
    FKopfOffen := not FKopfOffen;
    Offen := FKopfOffen;
  end
  else if Bereich = 'intern' then
  begin
    if not FArt.Intern then
      Exit;
    FInternOffen := not FInternOffen;
    Offen := FInternOffen;
  end
  else if Bereich = 'summe' then
  begin
    if not FArt.Summe then
      Exit;
    FSummeOffen := not FSummeOffen;
    Offen := FSummeOffen;
  end
  else if Bereich = 'tasten' then
  begin
    FTastenOffen := not FTastenOffen;
    Offen := FTastenOffen;
  end
  else
  begin
    if not FArt.Fuss then
      Exit;
    FFussOffen := not FFussOffen;
    Offen := FFussOffen;
  end;
  BelegartBereichSetzen(FArt.Id, Bereich, Offen);
  if Bereich = 'brief' then
    FArt.BriefAn := Offen
  else if Bereich = 'kopf' then
    FArt.KopfAn := Offen
  else if Bereich = 'intern' then
    FArt.InternAn := Offen
  else if Bereich = 'summe' then
    FArt.SummeAn := Offen
  else if Bereich = 'fuss' then
    FArt.FussAn := Offen
  else if Bereich = 'tasten' then
    FArt.TastenAn := Offen;
  Anordnen;
end;

procedure TBelegfenster.KopfKlappen(Sender: TObject);
begin
  Klappe('kopf');
end;

procedure TBelegfenster.InternKlappen(Sender: TObject);
begin
  Klappe('intern');
end;

procedure TBelegfenster.SummeKlappen(Sender: TObject);
begin
  Klappe('summe');
end;

procedure TBelegfenster.FussKlappen(Sender: TObject);
begin
  Klappe('fuss');
end;

procedure TBelegfenster.TastenKlappen(Sender: TObject);
begin
  Klappe('tasten');
end;

procedure TBelegfenster.RandSetzen(UntenHoch: Integer);
var
  Leisten, Abstand: Integer;
begin
  if FRand = nil then
    Exit;
  if LabelTasten <> nil then
    LabelTasten.Caption := Pfeil(FTastenOffen) + 'Tasten';
  if PanelLeisten <> nil then
    PanelLeisten.Visible := FTastenOffen;
  Leisten := 0;
  Abstand := 0;
  if FTastenOffen and (PanelLeisten <> nil) then
  begin
    Leisten := PanelLeisten.Height;
    Abstand := PanelLeisten.BorderSpacing.Top + PanelLeisten.BorderSpacing.Bottom;
  end;
  if LabelTasten <> nil then
    Leisten := Leisten + LabelTasten.Height;
  if FRand.Height <> UntenHoch + Leisten + Abstand then
    FRand.Height := UntenHoch + Leisten + Abstand;
end;

procedure TBelegfenster.BriefKlappen(Sender: TObject);
begin
  Klappe('brief');
end;

procedure TBelegfenster.BriefHolen;
var
  Art: string;
  Daten: RawByteString;
  Strom: TMemoryStream;
  Grafik: TGraphic;
begin
  if FBriefStand = FArt.Kuerzel then
    Exit;
  FBriefStand := FArt.Kuerzel;
  if not BriefkopfVonKuerzel(FArt.Kuerzel, FBrief) then
    FBrief := Default(TBriefkopf);
  FBriefPixelB := 0;
  FBriefPixelH := 0;
  if FBriefBild = nil then
    Exit;
  FBriefBild.Clear;
  if (FBrief.LogoId <= 0) or not GrafikInhalt(FBrief.LogoId, Art, Daten) or
     (Daten = '') then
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
      FBriefBild.Assign(Grafik);
      FBriefPixelB := FBriefBild.Width;
      FBriefPixelH := FBriefBild.Height;
    except
      FBriefBild.Clear;
    end;
  finally
    Grafik.Free;
    Strom.Free;
  end;
end;

function TBelegfenster.BriefHoehe: Integer;
var
  Breite: Integer;
begin
  if not FBriefOffen then
    Exit(26);
  Breite := ClientWidth - 16;
  if Breite < 80 then
    Breite := 80;
  Result := 26 + 8 + Round(Breite * BriefKopfMm / BriefSeiteMm);
end;

procedure TBelegfenster.BriefMalen(Sender: TObject);
var
  C: TCanvas;
  Mass: Single;
  L, O, B, H, Pixel, Zeile, Schnitt: Integer;
  Schriftname, Rest, Teil: string;
  Groesse, Stil, Rot, Gruen, Blau: Integer;
  Bmm, Hmm: Single;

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
  if PaintBrief.Width <= 0 then
    Mass := 1
  else
    Mass := PaintBrief.Width / BriefSeiteMm;
  C.Brush.Color := clWhite;
  C.Brush.Style := bsSolid;
  C.Pen.Color := clSilver;
  C.Rectangle(0, 0, PaintBrief.Width, PaintBrief.Height);
  if (FBriefBild <> nil) and (FBriefBild.Width > 0) and (FBrief.LogoId > 0) then
  begin
    LogoMass(FBriefPixelB, FBriefPixelH, Bmm, Hmm);
    L := Round(FBrief.LogoX * Mass);
    O := Round(FBrief.LogoY * Mass);
    B := Round(Bmm * Mass);
    H := Round(Hmm * Mass);
    if B < 1 then
      B := 1;
    if H < 1 then
      H := 1;
    C.StretchDraw(Rect(L, O, L + B, O + H), FBriefBild.Graphic);
  end;
  ZugMalen(FBrief.Zug1);
  ZugMalen(FBrief.Zug2);
end;

procedure TBelegfenster.Anordnen;
var
  Unten, SummeH, FussH, Hoch: Integer;
begin
  if FAnordne then
    Exit;
  FAnordne := True;
  try
  BriefHolen;
  if PanelBrief <> nil then
  begin
    PanelBrief.Visible := True;
    PanelBrief.Align := alTop;
    PanelBrief.Top := 0;
    Hoch := BriefHoehe;
    if PanelBrief.Height <> Hoch then
      PanelBrief.Height := Hoch;
    if LabelBrief <> nil then
      LabelBrief.Caption := Pfeil(FBriefOffen) + 'Briefkopf';
    if PaintBrief <> nil then
    begin
      PaintBrief.Visible := FBriefOffen;
      if FBriefOffen then
        PaintBrief.SetBounds(8, 30, PanelBrief.ClientWidth - 16, PanelBrief.Height - 38);
    end;
    PanelKopf.Top := PanelBrief.Height + 1;
  end;
  PanelKopf.Visible := FArt.Kopf;
  if FArt.Kopf then
  begin
    Hoch := BereichHoehe('kopf', FKopfOffen);
    if FKopfOffen and FArt.FremdAn then
      Hoch := Hoch + 28;
    PanelKopf.Height := Hoch;
  end;
  LabelKopf.Caption := Pfeil(FKopfOffen) + 'Kopf';
  PanelIntern.Visible := FArt.Intern;
  if FArt.Intern then
  begin
    Hoch := BereichHoehe('intern', FInternOffen);
    if FInternOffen and (LabelVersand <> nil) and (LabelVersand.Caption <> '') then
      Hoch := Hoch + 22;
    PanelIntern.Height := Hoch;
  end;
  if LabelVersand <> nil then
  begin
    LabelVersand.Visible := FArt.Intern and FInternOffen and (LabelVersand.Caption <> '');
    if LabelVersand.Visible then
      LabelVersand.SetBounds(8, 100, PanelIntern.ClientWidth - 16, 16);
  end;
  LabelIntern.Caption := Pfeil(FInternOffen) + 'Intern';
  SummeH := 0;
  FussH := 0;
  PanelSumme.Visible := FArt.Summe;
  if FArt.Summe then
  begin
    SummeH := BereichHoehe('summe', FSummeOffen);
    PanelSumme.Height := SummeH;
  end;
  LabelSumme.Caption := Pfeil(FSummeOffen) + 'Summen';
  PanelFuss.Visible := FArt.Fuss;
  if FArt.Fuss then
    FussH := BereichHoehe('fuss', FFussOffen);
  LabelFuss.Caption := Pfeil(FFussOffen) + 'Fuß';
  Unten := SummeH + FussH;
  PanelUnten.Visible := Unten > 0;
  if FRand <> nil then
    PanelLeiste.BorderSpacing.Top := 8;
  if PanelLeisten <> nil then
  begin
    Hoch := LeistenHoch;
    if PanelLeisten.Height <> Hoch then
      PanelLeisten.Height := Hoch;
    RandSetzen(Unten);
  end
  else
    FRand.Height := Unten + PanelLeiste.Height + 8;
  FeldSichten;
  PanelMitte.Visible := FArt.Positionen;
  if FUeberschrift <> nil then
  begin
    FUeberschrift.Caption := FArt.ArtikelUeberschrift;
    FUeberschrift.Visible := (FArt.ArtikelUeberschrift <> '') and FArt.Positionen;
  end;
  SpaltenZeigen;
  finally
    FAnordne := False;
  end;
end;

procedure TBelegfenster.SpaltenZeigen;

  procedure Breite(Spalte: Integer; const Name: string; Normal: Integer);
  var
    Soll: Integer;
  begin
    if PosSpalteSichtbar(FArt.PosSpalten, Name) then
    begin
      if GridPos.ColWidths[Spalte] < 8 then
        Soll := Normal
      else
        Exit;
    end
    else
      Soll := 0;
    if GridPos.ColWidths[Spalte] <> Soll then
      GridPos.ColWidths[Spalte] := Soll;
  end;

begin
  if GridPos = nil then
    Exit;
  Breite(CPos, 'pos', 36);
  Breite(CGruppe, 'gruppe', 90);
  Breite(CArtikel, 'artikel', 150);
  Breite(CHerkunft, 'herkunft', 36);
  Breite(CMenge, 'menge', 60);
  Breite(CEinheit, 'einheit', 60);
  Breite(CEk, 'ek', 70);
  Breite(CAuf, 'aufschlag', 70);
  Breite(CRab, 'rabatt', 60);
  Breite(CVk, 'vk', 70);
  Breite(CSatz, 'mwst', 45);
  Breite(COpt, 'opt', 36);
  Breite(CSumme, 'summe', 70);
end;

procedure TBelegfenster.FeldSichten;
var
  KopfAuf, InternAuf, FussAuf, SummeAuf: Boolean;
begin
  KopfAuf := FArt.Kopf and FKopfOffen;
  InternAuf := FArt.Intern and FInternOffen;
  FussAuf := FArt.Fuss and FFussOffen;
  SummeAuf := FArt.Summe and FSummeOffen;
  MemoAdresse.Visible := KopfAuf and FArt.ZeigeKopfAdresse;
  LabelKopftext.Visible := KopfAuf and FArt.ZeigeKopftext;
  MemoKopf.Visible := KopfAuf and FArt.ZeigeKopftext;
  LabelNrTitel.Visible := KopfAuf and FArt.ZeigeNr;
  LabelNr.Visible := KopfAuf and FArt.ZeigeNr;
  LabelDatum.Visible := KopfAuf and FArt.ZeigeDatum;
  EditDatum.Visible := KopfAuf and FArt.ZeigeDatum;
  LabelBearbeiter.Visible := KopfAuf and FArt.ZeigeBearbeiter;
  EditBearbeiter.Visible := KopfAuf and FArt.ZeigeBearbeiter;
  LabelZeichen.Visible := KopfAuf and FArt.ZeigeZeichen;
  EditZeichen.Visible := KopfAuf and FArt.ZeigeZeichen;
  if LabelFremdNr <> nil then
  begin
    LabelFremdNr.Visible := KopfAuf and FArt.FremdAn;
    EditFremdNr.Visible := KopfAuf and FArt.FremdAn;
    LabelFremdDatum.Visible := KopfAuf and FArt.FremdAn;
    EditFremdDatum.Visible := KopfAuf and FArt.FremdAn;
    if FArt.FremdNrText <> '' then
      LabelFremdNr.Caption := FArt.FremdNrText;
    if FArt.FremdDatumText <> '' then
      LabelFremdDatum.Caption := FArt.FremdDatumText + ' >';
  end;
  if KopfAuf then
    SichtAnwenden(Self, 'beleg', FArt.Kuerzel);
  if FArt.ZeichenText <> '' then
    LabelZeichen.Caption := FArt.ZeichenText;
  LabelProjekt.Visible := InternAuf and FArt.ZeigeProjekt;
  EditProjekt.Visible := InternAuf and FArt.ZeigeProjekt;
  LabelAdresse.Visible := InternAuf and FArt.ZeigeInternAdresse;
  EditAdresse.Visible := InternAuf and FArt.ZeigeInternAdresse;
  if Trim(FArt.BeschriftungEmpfaenger) = '' then
    LabelAdresse.Caption := 'Empfänger >'
  else
    LabelAdresse.Caption := Trim(FArt.BeschriftungEmpfaenger) + ' >';
  LabelAdresse.AutoSize := False;
  LabelAdresse.Alignment := taRightJustify;
  LabelAdresse.Width := 112;
  LabelAdresse.Left := EditAdresse.Left - LabelAdresse.Width - 8;
  LabelBezeichnungTitel.Visible := InternAuf and FArt.ZeigeBezeichnung;
  EditBezeichnung.Visible := InternAuf and FArt.ZeigeBezeichnung;
  LabelGruppe.Visible := InternAuf and FArt.ZeigeGruppierung;
  EditGruppe.Visible := InternAuf and FArt.ZeigeGruppierung;
  LabelNotiz.Visible := InternAuf and FArt.ZeigeNotiz;
  MemoNotiz.Visible := InternAuf and FArt.ZeigeNotiz;
  if FArt.Haushalt then
  begin
    LabelBezeichnungTitel.Caption := 'Wofür';
    LabelGruppe.Caption := 'Kategorie >';
    EditGruppe.ReadOnly := False;
  end
  else
  begin
    LabelBezeichnungTitel.Caption := 'Bezeichnung';
    LabelGruppe.Caption := 'Gruppierung >';
    EditGruppe.ReadOnly := True;
  end;
  if LabelBetrag <> nil then
  begin
    LabelBetrag.Visible := InternAuf and FArt.Haushalt;
    EditBetrag.Visible := InternAuf and FArt.Haushalt;
  end;
  LabelFusstext.Visible := FussAuf and FArt.ZeigeFusstext;
  MemoFuss.Visible := FussAuf and FArt.ZeigeFusstext;
  LabelExtern.Visible := SummeAuf;
  MemoExtern.Visible := SummeAuf;
  LabelInternSumme.Visible := SummeAuf;
  MemoIntern.Visible := SummeAuf;
end;

procedure TBelegfenster.FelderFuellen;
var
  Projekt: TProjekt;
begin
  FFuellen := True;
  try
    MemoAdresse.Text := FKopf.AdresseText;
    MemoKopf.Text := FKopf.Kopftext;
    if FKopf.Nummer = '' then
      LabelNr.Caption := 'neu'
    else
      LabelNr.Caption := FKopf.Nummer;
    EditDatum.Text := FKopf.Erfasst;
    if FKopf.BearbeiterId > 0 then
      EditBearbeiter.Text := StammBezeichnung('lieferant', FKopf.BearbeiterId)
    else
      EditBearbeiter.Text := '';
    EditZeichen.Text := FKopf.IhrZeichen;
    if EditFremdNr <> nil then
    begin
      EditFremdNr.Text := FKopf.FremdNr;
      EditFremdDatum.Text := FKopf.FremdDatum;
    end;
    if FKopf.ProjektStammId > 0 then
    begin
      if ProjektLaden(FKopf.ProjektStammId, Projekt) then
        EditProjekt.Text := Projekt.Bezeichnung;
    end
    else
      EditProjekt.Text := '';
    if FKopf.AdresseId > 0 then
      EditAdresse.Text := StammBezeichnung('lieferant', FKopf.AdresseId)
    else
      EditAdresse.Text := '';
    EditBezeichnung.Text := FKopf.Bezeichnung;
    EditGruppe.Text := FKopf.Gruppierung;
    if (EditBetrag <> nil) and FArt.Haushalt then
    begin
      if Length(FZeilen) > 0 then
        EditBetrag.Text := CentAlsText(FZeilen[0].EinzelpreisCent)
      else
        EditBetrag.Text := '';
    end;
    MemoNotiz.Text := FKopf.Notiz;
    if LabelVersand <> nil then
      LabelVersand.Caption := LetzteVersandZeile(MemoNotiz.Text);
    if ButtonOriginal <> nil then
      ButtonOriginal.Visible := FKopf.OriginalDatei <> '';
    MemoFuss.Text := FKopf.Fusstext;
    if FKopf.Nummer = '' then
      Caption := FArt.Bezeichnung + ' neu'
    else
      Caption := FArt.Bezeichnung + ' ' + FKopf.Nummer;
  finally
    FFuellen := False;
  end;
end;

procedure TBelegfenster.ZeileSchreiben(Index: Integer);
var
  Daten, TextZeile, Spalte: Integer;
  Artikeltext: string;
begin
  Daten := Index * 2 + 1;
  TextZeile := Daten + 1;
  if GridPos.RowCount <= TextZeile then
    GridPos.RowCount := TextZeile + 1;
  if FZeilen[Index].Optional then
    GridPos.Cells[CPos, Daten] := IntToStr(Index + 1) + ' opt'
  else
    GridPos.Cells[CPos, Daten] := IntToStr(Index + 1);
  GridPos.Cells[CGruppe, Daten] := FZeilen[Index].Gruppe;
  if FZeilen[Index].ArtikelName <> '' then
    Artikeltext := FZeilen[Index].ArtikelName
  else
    Artikeltext := FZeilen[Index].Text;
  Artikeltext := VorspannWeg(Artikeltext);
  GridPos.Cells[CArtikel, Daten] := Artikeltext;
  GridPos.Cells[CHerkunft, Daten] := HerkunftCode(FZeilen[Index]);
  GridPos.Cells[CMenge, Daten] := Tausenderpunkte(MilliAlsText(FZeilen[Index].MengeMilli));
  GridPos.Cells[CEinheit, Daten] := FZeilen[Index].Einheit;
  GridPos.Cells[CEk, Daten] := Tausenderpunkte(CentAlsText(FZeilen[Index].EkCent));
  GridPos.Cells[CAuf, Daten] := Tausenderpunkte(TextAusAufschlag(FZeilen[Index].AufschlagBp));
  GridPos.Cells[CRab, Daten] := Tausenderpunkte(TextAusAufschlag(FZeilen[Index].RabattBp));
  GridPos.Cells[CVk, Daten] := Tausenderpunkte(CentAlsText(FZeilen[Index].EinzelpreisCent));
  GridPos.Cells[CSatz, Daten] := IntToStr(FZeilen[Index].MwstSatz);
  GridPos.Cells[COpt, Daten] := '';
  GridPos.Cells[CSumme, Daten] := Tausenderpunkte(CentAlsText(PositionNetto(FZeilen[Index])));
  for Spalte := 0 to GridPos.ColCount - 1 do
    GridPos.Cells[Spalte, TextZeile] := '';
  GridPos.Cells[CGruppe, TextZeile] := TextMitZeilen(Zusatztext(FZeilen[Index]),
    FZeilen[Index].Unterzeilen);
  GridPos.RowHeights[TextZeile] := TextzeilenHoehe(GridPos.Cells[CGruppe, TextZeile],
    FMindestZeilen);
end;

function TextzeilenHoehe(const Anzeige: string; Mindest: Integer): Integer;
var
  i, Zeilen, Umbruch: Integer;
begin
  if Mindest < 1 then
    Mindest := 3;
  Zeilen := 1;
  for i := 1 to Length(Anzeige) do
    if Anzeige[i] = #10 then
      Inc(Zeilen);
  Umbruch := (Length(Anzeige) + 47) div 48;
  if Umbruch > Zeilen then
    Zeilen := Umbruch;
  if Zeilen < Mindest then
    Zeilen := Mindest;
  if Zeilen > 30 then
    Zeilen := 30;
  Result := 8 + Zeilen * 18;
end;

procedure TBelegfenster.Gitter;
var
  i: Integer;
begin
  if FArt.Kuerzel <> '' then
    FMindestZeilen := FArt.Textzeilen;
  if (EditPosText <> nil) and EditPosText.Visible then
    TextfeldSpeichern;
  if EditPosText <> nil then
    EditPosText.Visible := False;
  FFuellen := True;
  try
    if Length(FZeilen) = 0 then
    begin
      GridPos.RowCount := 2;
      for i := 0 to GridPos.ColCount - 1 do
        GridPos.Cells[i, 1] := '';
      FZeile := -1;
    end
    else
    begin
      GridPos.RowCount := Length(FZeilen) * 2 + 1;
      for i := 0 to High(FZeilen) do
        ZeileSchreiben(i);
      if (FZeile < 0) or (FZeile > High(FZeilen)) then
        FZeile := 0;
      GridPos.Row := FZeile * 2 + 1;
    end;
  finally
    FFuellen := False;
  end;
end;

procedure TBelegfenster.PosTextSichern;
begin
  if not FInZelle and GridPos.EditorMode and (GridPos.Editor <> nil) and
     GridPos.Editor.Visible and not IstTextzeile(GridPos.Row) then
    ZelleLesen;
  if GridPos.EditorMode then
    GridPos.EditorMode := False;
end;

function Editortext(Gitter: TStringGrid; Spalte, Zeile: Integer): string;
begin
  if (Gitter.Editor <> nil) and Gitter.Editor.Visible and (Gitter.Col = Spalte) and
     (Gitter.Row = Zeile) and (Gitter.Editor is TCustomEdit) then
    Result := Trim(TCustomEdit(Gitter.Editor).Text)
  else
    Result := Trim(Gitter.Cells[Spalte, Zeile]);
end;

procedure TBelegfenster.ZelleLesen;
var
  Index, Spalte, Zeile: Integer;
  Cent: Int64;
  Milli: Int64;
  Bp, Satz: Integer;
  Zahl: string;
begin
  if FFuellen or FInZelle then
    Exit;
  if IstTextzeile(GridPos.Row) then
    Exit;
  Index := PositionsIndex(GridPos.Row);
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  Zeile := PositionsDatenzeile(Index);
  if (Zeile < 1) or (Zeile >= GridPos.RowCount) then
    Exit;
  Spalte := GridPos.Col;
  Zahl := Editortext(GridPos, Spalte, Zeile);
  FInZelle := True;
  try
  case Spalte of
    CGruppe: FZeilen[Index].Gruppe := Zahl;
    CHerkunft: ;
    CArtikel:
      begin
        FZeilen[Index].ArtikelName := VorspannWeg(Zahl);
      end;
    CSumme, COpt: ;
    CMenge:
      if ubeleg.MilliAusText(Zahl, Milli) then
        FZeilen[Index].MengeMilli := Milli;
    CEinheit: FZeilen[Index].Einheit := Zahl;
    CEk:
      if ubeleg.CentAusText(Zahl, Cent) then
        FZeilen[Index].EkCent := Cent;
    CAuf:
      if uartikel.AufschlagAusText(Zahl, Bp) then
        FZeilen[Index].AufschlagBp := Bp;
    CRab:
      if uartikel.AufschlagAusText(Zahl, Bp) then
        FZeilen[Index].RabattBp := Bp;
    CVk:
      if ubeleg.CentAusText(Zahl, Cent) then
        FZeilen[Index].EinzelpreisCent := Cent;
    CSatz:
      begin
        Satz := StrToIntDef(Zahl, -1);
        if (Satz = 0) or (Satz = 7) or (Satz = 19) then
          FZeilen[Index].MwstSatz := Satz;
      end;
  end;
  if (Spalte = CEk) or (Spalte = CAuf) or (Spalte = CRab) then
    FZeilen[Index].EinzelpreisCent := VkCent(FZeilen[Index].EkCent,
      FZeilen[Index].AufschlagBp, FZeilen[Index].RabattBp);
  FFuellen := True;
  try
    ZeileSchreiben(Index);
  finally
    FFuellen := False;
  end;
  SummenZeigen;
  finally
    FInZelle := False;
  end;
end;

procedure TBelegfenster.ZelleFertig(Sender: TObject);
begin
  ZelleLesen;
end;

procedure TBelegfenster.ZelleWahl(Sender: TObject; aCol, aRow: Integer;
  var CanSelect: Boolean);
begin
  CanSelect := True;
  if FFuellen then
    Exit;
  PosTextSichern;
  FZeile := PositionsIndex(aRow);
  Application.QueueAsyncCall(@TextfeldNachziehen, 0);
end;

procedure TBelegfenster.SummenZeigen;
var
  Summe: TBelegSumme;
  Intern: TInternSumme;
  Anzeige: string;
  i: Integer;
begin
  PosTextSichern;
  Summe := SummeRechnen(FZeilen, FKopf.MwstRechnen and FArt.Mwst);
  Anzeige := 'Netto: ' + CentAlsText(Summe.NettoCent) + ' €';
  if FArt.Mwst and FKopf.MwstRechnen then
    for i := 0 to High(Summe.Gruppen) do
      if Summe.Gruppen[i].Satz <> 0 then
        Anzeige := Anzeige + LineEnding + 'MwSt ' + IntToStr(Summe.Gruppen[i].Satz) +
          ' %: ' + CentAlsText(Summe.Gruppen[i].SteuerCent) + ' €';
  Anzeige := Anzeige + LineEnding + 'Brutto: ' + CentAlsText(Summe.BruttoCent) + ' €';
  MemoExtern.Text := Anzeige;
  Intern := InternRechnen(FZeilen);
  MemoIntern.Text := 'EK: ' + CentAlsText(Intern.EkCent) + ' €' + LineEnding +
    'VK: ' + CentAlsText(Intern.VkCent) + ' €' + LineEnding +
    'Gewinn: ' + CentAlsText(Intern.GewinnCent) + ' €';
end;

procedure TBelegfenster.Knoepfe;
var
  Aendern: Boolean;
begin
  Aendern := ZeileNeu;
  ButtonNeu.Enabled := Aendern and FArt.Positionen;
  ButtonKopieren.Enabled := Aendern and Darf('kopieren') and (Gewaehlt >= 0);
  ButtonAendern.Enabled := Aendern and (Gewaehlt >= 0);
  ButtonLoeschen.Enabled := ZeileLoeschen and (Gewaehlt >= 0);
  ButtonSuchen.Enabled := Aendern and FArt.Suchen;
  MemoKopf.ReadOnly := not Aendern;
  MemoFuss.ReadOnly := not Aendern;
  MemoNotiz.ReadOnly := not Aendern;
  EditBezeichnung.ReadOnly := not Aendern;
  if EditBetrag <> nil then
    EditBetrag.ReadOnly := not Aendern;
  EditZeichen.ReadOnly := not Aendern;
  EditDatum.ReadOnly := not Aendern;
  if EditFremdNr <> nil then
  begin
    EditFremdNr.ReadOnly := not Aendern;
    EditFremdDatum.ReadOnly := not Aendern;
  end;
  if Aendern then
    GridPos.Options := GridPos.Options + [goEditing]
  else
    GridPos.Options := GridPos.Options - [goEditing];
  if FKopf.Id = 0 then
    ButtonSpeichern.Enabled := Darf('neu') and FArt.Speichern
  else
    ButtonSpeichern.Enabled := Darf('aendern') and FArt.Speichern;
  ButtonAusgabe.Enabled := Darf('drucken') and FArt.Ausgabe;
  if ButtonHoch <> nil then
    ButtonHoch.Enabled := Aendern and FArt.Positionen and (Gewaehlt >= 0);
  if ButtonRunter <> nil then
    ButtonRunter.Enabled := Aendern and FArt.Positionen and (Gewaehlt >= 0);
  if FArt.Kuerzel <> '' then
    SichtAnwenden(Self, 'beleg', FArt.Kuerzel);
end;

procedure TBelegfenster.UebernahmeLaden;
var
  Parameter, Spalten, Zeilen: TStringList;
  i, Tab: Integer;
  Kuerzel, Titel, Rest, Meldung: string;
begin
  if ComboUebernahme = nil then
    Exit;
  FUeberSperre := True;
  try
    ComboUebernahme.Items.Clear;
    FUeberKuerzel.Clear;
    if (PlanlosDB <> nil) and PlanlosDB.Verbunden and (FArt.Kuerzel <> '') then
    begin
      Parameter := TStringList.Create;
      Spalten := TStringList.Create;
      Zeilen := TStringList.Create;
      try
        Parameter.Values['kuerzel'] := FArt.Kuerzel;
        PlanlosDB.AlleZeilen(
          'SELECT m.kuerzel, m.bezeichnung FROM folgebeleg f ' +
          'JOIN modulart v ON v.id = f.von_modulart_id ' +
          'JOIN modulart m ON m.id = f.nach_modulart_id ' +
          'WHERE v.kuerzel = :kuerzel ORDER BY m.sortierung, m.bezeichnung',
          Parameter, Spalten, Zeilen);
        for i := 0 to Zeilen.Count - 1 do
        begin
          Rest := Zeilen[i];
          Tab := Pos(#9, Rest);
          if Tab < 2 then
            Continue;
          Kuerzel := Copy(Rest, 1, Tab - 1);
          Titel := Trim(Copy(Rest, Tab + 1, Length(Rest)));
          if Titel = '' then
            Titel := Kuerzel;
          if not AktionZulaessig('beleg', Kuerzel, 'neu', Meldung) then
            Continue;
          ComboUebernahme.Items.Add(Titel);
          FUeberKuerzel.Add(Kuerzel);
        end;
      finally
        Zeilen.Free;
        Spalten.Free;
        Parameter.Free;
      end;
    end;
    ComboUebernahme.ItemIndex := -1;
    ComboUebernahme.Enabled := ComboUebernahme.Items.Count > 0;
  finally
    FUeberSperre := False;
  end;
end;

procedure TBelegfenster.UebernahmeWahl(Sender: TObject);
var
  Index: Integer;
  Kuerzel, Bezeichnung: string;
begin
  if FUeberSperre or (ComboUebernahme = nil) then
    Exit;
  Index := ComboUebernahme.ItemIndex;
  if (Index < 0) or (Index > FUeberKuerzel.Count - 1) then
    Exit;
  Kuerzel := FUeberKuerzel[Index];
  Bezeichnung := Trim(ComboUebernahme.Items[Index]);
  if Bezeichnung = '' then
    Bezeichnung := Kuerzel;
  FUeberSperre := True;
  try
    ComboUebernahme.ItemIndex := -1;
  finally
    FUeberSperre := False;
  end;
  if not Bestaetigen(Bezeichnung + ' aus diesem Beleg erstellen?') then
    Exit;
  Folge(Kuerzel);
end;

function TBelegfenster.LeistenHoch: Integer;
var
  Oben, Innen: Integer;
begin
  Oben := Scale96ToForm(6);
  if (LabelF8 <> nil) and (LabelF8.Top > 0) then
    Oben := LabelF8.Top;
  if (ButtonSpeichern <> nil) and (PanelSchieben <> nil) then
    Innen := ButtonSpeichern.Top + ButtonSpeichern.Height + Oben
  else if PanelSchieben <> nil then
    Innen := PanelSchieben.Height
  else
    Innen := Scale96ToForm(40);
  if (PanelLeiste = nil) then
    Exit(Innen);
  Result := PanelLeiste.Height + PanelLeiste.BorderSpacing.Top +
    PanelLeiste.BorderSpacing.Bottom + Innen;
  if PanelSchieben <> nil then
    Result := Result + PanelSchieben.BorderSpacing.Top +
      PanelSchieben.BorderSpacing.Bottom;
end;

procedure TBelegfenster.LeisteOrdnen(Sender: TObject);
var
  ObenK: array[0..16] of TButton;
  ObenS: array[0..16] of TLabel;
  Anzahl, Links, Breite: Integer;
begin
  if FLeisteSperre or (PanelLeiste = nil) or (PanelSchieben = nil) then
    Exit;
  FLeisteSperre := True;
  try
  Anzahl := 0;
  ObenK[Anzahl] := ButtonNeu;
  ObenS[Anzahl] := LabelF2;
  Inc(Anzahl);
  ObenK[Anzahl] := ButtonAusgabe;
  ObenS[Anzahl] := LabelF3;
  Inc(Anzahl);
  ObenK[Anzahl] := ButtonSuchen;
  ObenS[Anzahl] := LabelF4;
  Inc(Anzahl);
  ObenK[Anzahl] := ButtonKopieren;
  ObenS[Anzahl] := LabelF5;
  Inc(Anzahl);
  ObenK[Anzahl] := ButtonAendern;
  ObenS[Anzahl] := LabelF6;
  Inc(Anzahl);
  ObenK[Anzahl] := ButtonLoeschen;
  ObenS[Anzahl] := LabelF8;
  Inc(Anzahl);
  KnopfgruppenRichten(PanelLeiste);
  KnopfgruppenRichten(PanelSchieben);
  ZweiZeilenLegen(PanelLeiste, PanelSchieben, Slice(ObenK, Anzahl),
    Slice(ObenS, Anzahl),
    [ButtonAbbrechen, ButtonHoch, ButtonRunter, ButtonSpeichern],
    [LabelEsc, FSchildHoch, FSchildRunter, LabelF10],
    ButtonHoch, ButtonRunter, ButtonSuchen, ButtonKopieren, Scale96ToForm(166));
  if (LabelUebernahme <> nil) and (ComboUebernahme <> nil) and
     (LabelF8 <> nil) and (ButtonLoeschen <> nil) then
  begin
    Links := PanelLeiste.ClientWidth - Scale96ToForm(162);
    Breite := Scale96ToForm(154);
    if Links < ButtonLoeschen.Left + ButtonLoeschen.Width + Scale96ToForm(8) then
      Links := ButtonLoeschen.Left + ButtonLoeschen.Width + Scale96ToForm(8);
    LabelUebernahme.SetBounds(Links, LabelF8.Top, Breite, LabelF8.Height);
    ComboUebernahme.SetBounds(Links, ButtonLoeschen.Top, Breite,
      ButtonLoeschen.Height);
    LabelUebernahme.BringToFront;
    ComboUebernahme.BringToFront;
  end;
  if (PanelLeisten <> nil) and (FRand <> nil) then
  begin
    PanelLeisten.Height := LeistenHoch;
    if (PanelUnten <> nil) and PanelUnten.Visible then
      RandSetzen(PanelUnten.Height)
    else
      RandSetzen(0);
  end;
  finally
    FLeisteSperre := False;
  end;
end;

procedure TBelegfenster.LageSetzen;
var
  Satz: TFensterSatz;
  Breite, Hoehe, i: Integer;
  HauptDa: Boolean;
begin
  if FArt.Kuerzel = '' then
    Exit;
  FensterMerken(Self, 'beleg', FArt.Kuerzel);
  Breite := Width;
  Hoehe := Height;
  if FArt.Breite >= 515 then
    Breite := FArt.Breite;
  if FArt.Hoehe >= 360 then
    Hoehe := FArt.Hoehe;
  Position := poDesigned;
  HauptDa := False;
  for i := 0 to Screen.FormCount - 1 do
    if Screen.Forms[i].ClassName = 'THauptfenster' then
      HauptDa := True;
  if FArt.Kaskadiert then
  begin
    Width := Breite;
    Height := Hoehe;
    FensterStaffeln(Self);
  end
  else if (FArt.Breite > 40) and (FArt.Hoehe > 40) then
    SetBounds(FArt.Links, FArt.Oben, FArt.Breite, FArt.Hoehe)
  else if HauptDa then
  begin
    Width := Breite;
    Height := Hoehe;
    FensterStaffeln(Self);
  end
  else if FensterlageBewusst(FArt.Links, FArt.Oben) then
    SetBounds(FArt.Links, FArt.Oben, Breite, Hoehe)
  else
  begin
    Width := Breite;
    Height := Hoehe;
    FensterStaffeln(Self);
  end;
end;

procedure TBelegfenster.LageNachziehen(Data: PtrInt);
begin
  if csDestroying in ComponentState then
    Exit;
  LageSetzen;
end;

procedure TBelegfenster.FormZerstoeren(Sender: TObject);
begin
  Application.RemoveAsyncCalls(Self);
  FreeAndNil(FBriefBild);
  FreeAndNil(FUeberKuerzel);
end;

procedure TBelegfenster.ZeilenHoeheNeu;
var
  i, TextZeile: Integer;
  Links, Rechts: TRect;
begin
  if FArt.Textzeilen > 0 then
    FMindestZeilen := FArt.Textzeilen;
  if GridPos = nil then
    Exit;
  for i := 0 to High(FZeilen) do
  begin
    TextZeile := i * 2 + 2;
    if (TextZeile > 0) and (TextZeile < GridPos.RowCount) then
      GridPos.RowHeights[TextZeile] := TextzeilenHoehe(
        GridPos.Cells[CGruppe, TextZeile], FMindestZeilen);
  end;
  if (EditPosText <> nil) and EditPosText.Visible and IstTextzeile(GridPos.Row) then
  begin
    Links := GridPos.CellRect(CGruppe, GridPos.Row);
    Rechts := GridPos.CellRect(CSatz, GridPos.Row);
    if (Links.Bottom > Links.Top) and (Rechts.Right > Links.Left) then
      EditPosText.SetBounds(Links.Left + 1, Links.Top + 1,
        Rechts.Right - Links.Left - 2, Links.Bottom - Links.Top - 2);
  end;
  GridPos.Invalidate;
end;

procedure BelegNeu(Formular: TCustomForm);
var
  Fenster: TBelegfenster;
  Art: TBelegart;
begin
  if not (Formular is TBelegfenster) then
    Exit;
  Fenster := TBelegfenster(Formular);
  if BelegartLaden(Fenster.FArt.Kuerzel, Art) then
    Fenster.FArt := Art;
  Fenster.FBriefStand := '';
  Fenster.ZeilenHoeheNeu;
  Fenster.Anordnen;
  if (Fenster.PaintBrief <> nil) and Fenster.FBriefOffen then
  begin
    Fenster.PaintBrief.Invalidate;
    Fenster.PaintBrief.Repaint;
  end;
  Fenster.Knoepfe;
  Fenster.UebernahmeLaden;
  Fenster.LageSetzen;
  Fenster.LeisteOrdnen(nil);
end;

procedure BelegeNachEinstellung(const Kuerzel: string);
var
  i: Integer;
  Formular: TCustomForm;
begin
  if Kuerzel = '' then
    Exit;
  for i := 0 to Screen.CustomFormCount - 1 do
  begin
    Formular := Screen.CustomForms[i];
    if (Formular is TBelegfenster) and
       (TBelegfenster(Formular).FArt.Kuerzel = Kuerzel) then
      BelegNeu(Formular);
  end;
end;

procedure TBelegfenster.FormZeigen(Sender: TObject);
begin
  FensterSicher('beleg', FArt.Kuerzel);
  FensterSicher('artikelwahl', FArt.Kuerzel);
  FMindestZeilen := FArt.Textzeilen;
  KiKontextSetzen(Self, 'beleg', IntToStr(FKopf.Id));
  if Trim(FArt.Bezeichnung) = '' then
    KiEingabeLeiste(Self, 'Beleg')
  else
    KiEingabeLeiste(Self, 'Beleg: ' + FArt.Bezeichnung);
  LageSetzen;
  Application.QueueAsyncCall(@LageNachziehen, 0);
  KlappenLesen;
  FBriefStand := '';
  FelderFuellen;
  Gitter;
  Anordnen;
  SummenZeigen;
  UebernahmeLaden;
  Knoepfe;
  LeisteOrdnen(nil);
  KnopfleistenQuelle(Self, QBeleg, FArt.Kuerzel);
  if FArt.Positionen and (GridPos <> nil) and GridPos.Visible then
    ActiveControl := GridPos
  else if (EditBezeichnung <> nil) and EditBezeichnung.Visible then
    ActiveControl := EditBezeichnung
  else if (EditDatum <> nil) and EditDatum.Visible then
    ActiveControl := EditDatum;
end;

procedure TBelegfenster.FormGeaendert(Sender: TObject);
var
  Hoch, Rest: Integer;
begin
  if FRand <> nil then
    LeisteOrdnen(nil);
  if (PanelLeisten <> nil) and (PanelLeiste <> nil) and (PanelSchieben <> nil) then
  begin
    Hoch := LeistenHoch;
    if PanelLeisten.Height <> Hoch then
      PanelLeisten.Height := Hoch;
    Rest := 0;
    if (PanelUnten <> nil) and PanelUnten.Visible then
      Rest := PanelUnten.Height;
    RandSetzen(Rest);
  end;
  if (PanelBrief <> nil) and FBriefOffen then
    Anordnen;
end;

procedure TBelegfenster.ZeileAnlegen;
var
  Index: Integer;
begin
  if not ZeileNeu then
  begin
    ShowMessage('Dafür fehlt das Recht.');
    Exit;
  end;
  PosTextSichern;
  Index := Length(FZeilen);
  SetLength(FZeilen, Index + 1);
  FZeilen[Index] := Default(TBelegPosition);
  FZeilen[Index].Herkunft := 'F';
  FZeilen[Index].MengeMilli := 1000;
  FZeilen[Index].Einheit := 'Stück';
  if FArt.Mwst then
    FZeilen[Index].MwstSatz := FArt.MwstSatz
  else
    FZeilen[Index].MwstSatz := 0;
  FZeile := Index;
  Gitter;
  Knoepfe;
  ZeileFokussieren(Index);
end;

procedure TBelegfenster.ZeileFokussieren(Index: Integer);
begin
  if not FArt.Positionen or (GridPos = nil) or not GridPos.Visible then
    Exit;
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  FZeile := Index;
  GridPos.Row := Index * 2 + 1;
  GridPos.Col := CArtikel;
  if GridPos.CanFocus then
    SicherFokus(GridPos);
end;

procedure TBelegfenster.TextfeldSpeichern;
var
  Index: Integer;
  Geschrieben: string;
begin
  if (EditPosText = nil) or not EditPosText.Visible then
    Exit;
  Index := PositionsIndex(GridPos.Row);
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  Geschrieben := Trim(EditPosText.Text);
  if (Trim(FZeilen[Index].ArtikelName) <> '') and
     (Geschrieben = Trim(FZeilen[Index].ArtikelName)) then
    Geschrieben := '';
  FZeilen[Index].Text := Geschrieben;
  ZeileSchreiben(Index);
end;

procedure TBelegfenster.TextfeldZeigen;
var
  Index: Integer;
  Links, Rechts: TRect;
begin
  Index := PositionsIndex(GridPos.Row);
  if not IstTextzeile(GridPos.Row) or (Index < 0) or
     (Index > High(FZeilen)) or not ZeileNeu then
  begin
    EditPosText.Visible := False;
    Exit;
  end;
  Links := GridPos.CellRect(CGruppe, GridPos.Row);
  Rechts := GridPos.CellRect(CSatz, GridPos.Row);
  if (Links.Bottom <= Links.Top) or (Rechts.Right <= Links.Left) then
  begin
    EditPosText.Visible := False;
    Exit;
  end;
  EditPosText.SetBounds(Links.Left + 1, Links.Top + 1,
    Rechts.Right - Links.Left - 2, Links.Bottom - Links.Top - 2);
  EditPosText.Text := Zusatztext(FZeilen[Index]);
  EditPosText.Visible := True;
  if EditPosText.CanFocus then
    SicherFokus(EditPosText);
end;

procedure TBelegfenster.TextfeldNachziehen(Data: PtrInt);
begin
  if EditPosText = nil then
    Exit;
  if IstTextzeile(GridPos.Row) then
    TextfeldZeigen
  else
  begin
    if EditPosText.Visible then
      TextfeldSpeichern;
    EditPosText.Visible := False;
  end;
end;

procedure TBelegfenster.TextfeldTaste(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Index: Integer;
begin
  if (Key = VK_RETURN) and (ssCtrl in Shift) then
  begin
    EditPosText.SelText := LineEnding;
    Key := 0;
    Exit;
  end;
  if Key <> VK_TAB then
    Exit;
  Index := PositionsIndex(GridPos.Row);
  TextfeldSpeichern;
  EditPosText.Visible := False;
  if (Index >= 0) and (Index < High(FZeilen)) then
    ZeileFokussieren(Index + 1)
  else if Index >= 0 then
    ZeileFokussieren(Index);
  Key := 0;
end;

procedure TBelegfenster.GitterTaste(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Index: Integer;
begin
  if (Key = VK_SPACE) and (GridPos.Col = COpt) and not IstTextzeile(GridPos.Row) then
  begin
    OptionalUmschalten(PositionsIndex(GridPos.Row));
    Key := 0;
    Exit;
  end;
  if IstTextzeile(GridPos.Row) then
    Exit;
  if (Key <> VK_RETURN) and not ((Key = VK_TAB) and (GridPos.Col >= CSumme)) then
    Exit;
  Index := PositionsIndex(GridPos.Row);
  if Index < 0 then
    Exit;
  PosTextSichern;
  GridPos.Row := Index * 2 + 2;
  Key := 0;
end;

procedure TBelegfenster.ZelleVorbereiten(Sender: TObject; aCol, aRow: Integer;
  aState: TGridDrawState);
var
  Index: Integer;
begin
  Index := PositionsIndex(aRow);
  if (aCol = CEk) and (FeldRecht('beleg', FArt.Kuerzel, 'ek') = 'ausgegraut') and
     not (gdSelected in aState) then
    GridPos.Canvas.Font.Color := clGrayText;
  if (Index < 0) or (Index > High(FZeilen)) or not FZeilen[Index].Optional then
    Exit;
  GridPos.Canvas.Font.Style := [fsItalic];
  if not (gdSelected in aState) then
    GridPos.Canvas.Font.Color := clGrayText;
end;

procedure TBelegfenster.ZelleZeichnen(Sender: TObject; aCol, aRow: Integer;
  aRect: TRect; aState: TGridDrawState);
var
  Bereich: TRect;
  Anzeige: string;
  Index: Integer;
  Stil: TTextStyle;

  procedure Senkrecht;
  begin
    if IstTextzeile(aRow) and (aCol >= CGruppe) and (aCol < CSatz) then
      Exit;
    GridPos.Canvas.Pen.Color := GridPos.GridLineColor;
    GridPos.Canvas.Line(aRect.Right - 1, aRect.Top, aRect.Right - 1, aRect.Bottom);
  end;

begin
  if (aCol = COpt) and (aRow > 0) and not IstTextzeile(aRow) then
  begin
    GridPos.DefaultDrawCell(aCol, aRow, aRect, aState);
    Index := PositionsIndex(aRow);
    if (Index >= 0) and (Index <= High(FZeilen)) then
    begin
      Bereich.Left := aRect.Left + (aRect.Right - aRect.Left - 13) div 2;
      Bereich.Top := aRect.Top + (aRect.Bottom - aRect.Top - 13) div 2;
      if Bereich.Left < aRect.Left + 2 then
        Bereich.Left := aRect.Left + 2;
      if Bereich.Top < aRect.Top + 2 then
        Bereich.Top := aRect.Top + 2;
      Bereich.Right := Bereich.Left + 13;
      Bereich.Bottom := Bereich.Top + 13;
      GridPos.Canvas.Brush.Color := clWindow;
      GridPos.Canvas.Pen.Color := clGrayText;
      GridPos.Canvas.Rectangle(Bereich);
      if FZeilen[Index].Optional then
      begin
        GridPos.Canvas.Pen.Color := clWindowText;
        GridPos.Canvas.Pen.Width := 2;
        GridPos.Canvas.Line(Bereich.Left + 3, Bereich.Top + 7,
          Bereich.Left + 6, Bereich.Top + 10);
        GridPos.Canvas.Line(Bereich.Left + 6, Bereich.Top + 10,
          Bereich.Left + 10, Bereich.Top + 3);
        GridPos.Canvas.Pen.Width := 1;
      end;
    end;
    Senkrecht;
    Exit;
  end;
  if not IstTextzeile(aRow) or (aCol < CGruppe) or (aCol > CSatz) then
  begin
    GridPos.DefaultDrawCell(aCol, aRow, aRect, aState);
    Senkrecht;
    Exit;
  end;
  if gdSelected in aState then
  begin
    if GridPos.Focused then
      GridPos.Canvas.Brush.Color := clHighlight
    else
      GridPos.Canvas.Brush.Color := $00E6E6E6;
  end
  else
    GridPos.Canvas.Brush.Color := clWindow;
  GridPos.Canvas.FillRect(aRect);
  if aCol <> CGruppe then
  begin
    Senkrecht;
    Exit;
  end;
  Index := PositionsIndex(aRow);
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  Anzeige := TextMitZeilen(Zusatztext(FZeilen[Index]), FZeilen[Index].Unterzeilen);
  if (Anzeige = '') and FZeilen[Index].Optional then
    Anzeige := 'optional';
  if Anzeige = '' then
    Exit;
  Bereich.Left := aRect.Left + 4;
  Bereich.Top := aRect.Top + 2;
  Bereich.Right := GridPos.CellRect(CSatz, aRow).Right - 2;
  Bereich.Bottom := aRect.Bottom - 1;
  if Bereich.Right <= Bereich.Left then
    Exit;
  if FZeilen[Index].Optional then
    GridPos.Canvas.Font.Style := [fsItalic];
  if (gdSelected in aState) and GridPos.Focused then
    GridPos.Canvas.Font.Color := clHighlightText
  else if FZeilen[Index].Optional then
    GridPos.Canvas.Font.Color := clGrayText
  else
    GridPos.Canvas.Font.Color := clWindowText;
  GridPos.Canvas.Brush.Style := bsClear;
  Stil := Default(TTextStyle);
  Stil.SingleLine := False;
  Stil.Wordbreak := True;
  Stil.Layout := tlTop;
  Stil.Clipping := True;
  GridPos.Canvas.TextRect(Bereich, Bereich.Left, Bereich.Top, Anzeige, Stil);
  Senkrecht;
end;

procedure TBelegfenster.NeuKlick(Sender: TObject);
var
  Punkt: TPoint;
begin
  Punkt := MenueAnAktuellerZeile(Self);
  FMenuF2.PopUp(Punkt.X, Punkt.Y);
end;

procedure TBelegfenster.KopierenKlick(Sender: TObject);
var
  Quelle, Index: Integer;
begin
  Quelle := Gewaehlt;
  if Quelle < 0 then
  begin
    ShowMessage('Bitte zuerst eine Position auswählen.');
    Exit;
  end;
  if not (ZeileNeu and Darf('kopieren')) then
  begin
    ShowMessage('Dafür fehlt das Recht.');
    Exit;
  end;
  PosTextSichern;
  Index := Length(FZeilen);
  SetLength(FZeilen, Index + 1);
  FZeilen[Index] := FZeilen[Quelle];
  FZeilen[Index].Id := 0;
  FZeile := Index;
  Gitter;
  Knoepfe;
  SummenZeigen;
end;

procedure HinweisZeigen(const Text: string);
var
  Form: TForm;
  Anzeige: TLabel;
  Knopf: TButton;
begin
  Form := TForm.CreateNew(nil);
  try
    Form.Caption := 'Planlos';
    Form.BorderStyle := bsDialog;
    Form.Position := poScreenCenter;
    Form.ClientWidth := 480;
    Form.ClientHeight := 150;
    Anzeige := TLabel.Create(Form);
    Anzeige.Parent := Form;
    Anzeige.SetBounds(16, 16, 448, 80);
    Anzeige.AutoSize := False;
    Anzeige.WordWrap := True;
    Anzeige.Caption := Text;
    Knopf := TButton.Create(Form);
    Knopf.Parent := Form;
    Knopf.SetBounds(190, 108, 100, 28);
    Knopf.Caption := 'OK';
    Knopf.ModalResult := mrOk;
    Knopf.Default := True;
    Form.ShowModal;
  finally
    Form.Free;
  end;
end;

procedure TBelegfenster.AendernKlick(Sender: TObject);
var
  Index: Integer;
  Meldung: string;
begin
  Index := Gewaehlt;
  if Index < 0 then
  begin
    HinweisZeigen('Bitte zuerst eine Position auswählen.');
    Exit;
  end;
  if (FZeilen[Index].StuecklisteId > 0) or
     (Length(FZeilen[Index].Unterzeilen) > 0) then
  begin
    StueckAendern(nil);
    Exit;
  end;
  if FZeilen[Index].ArtikelId <= 0 then
  begin
    HinweisZeigen('Zu dieser Position gibt es keinen Artikel in den Stammdaten.');
    Exit;
  end;
  if not AktionZulaessig('maske', 'artikel', 'aendern', Meldung) then
  begin
    HinweisZeigen(Meldung);
    Exit;
  end;
  ArtikelBearbeiten(FZeilen[Index].ArtikelId);
end;

procedure TBelegfenster.LoeschenKlick(Sender: TObject);
var
  Index, i: Integer;
begin
  Index := Gewaehlt;
  if Index < 0 then
    Exit;
  if not ZeileLoeschen then
  begin
    ShowMessage('Dafür fehlt das Recht.');
    Exit;
  end;
  if MessageDlg('Position ' + IntToStr(Index + 1) + ' löschen?',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  for i := Index to High(FZeilen) - 1 do
    FZeilen[i] := FZeilen[i + 1];
  SetLength(FZeilen, Length(FZeilen) - 1);
  if Index > High(FZeilen) then
    FZeile := High(FZeilen)
  else
    FZeile := Index;
  Gitter;
  Knoepfe;
  SummenZeigen;
end;

procedure TBelegfenster.HaushaltPosition;
var
  Cent: Int64;
  Wofuer, Art: string;
begin
  if not FArt.Haushalt then
    Exit;
  Wofuer := Trim(EditBezeichnung.Text);
  Cent := 0;
  if (EditBetrag <> nil) and not CentAusText(Trim(EditBetrag.Text), Cent) then
    Cent := 0;
  if (Wofuer = '') and (Cent = 0) and (Trim(EditGruppe.Text) = '') then
  begin
    SetLength(FZeilen, 0);
    Exit;
  end;
  SetLength(FZeilen, 1);
  FZeilen[0] := Default(TBelegPosition);
  FZeilen[0].PositionNr := 1;
  FZeilen[0].ArtikelName := Wofuer;
  FZeilen[0].MengeMilli := 1000;
  FZeilen[0].EinzelpreisCent := Cent;
  FZeilen[0].MwstSatz := 0;
  FZeilen[0].Herkunft := 'F';
  if FArt.Kuerzel = 'einnahme' then
    Art := 'haushalt_einnahme'
  else
    Art := 'haushalt_ausgabe';
  NachschlageSicher(Art, Trim(EditGruppe.Text));
end;

procedure TBelegfenster.KopfAusMaske;
begin
  FKopf.Modulart := FArt.Kuerzel;
  FKopf.Bezeichnung := Trim(EditBezeichnung.Text);
  if FArt.Haushalt then
    FKopf.Gruppierung := Trim(EditGruppe.Text);
  FKopf.Kopftext := MemoKopf.Text;
  FKopf.Fusstext := MemoFuss.Text;
  FKopf.Notiz := MemoNotiz.Text;
  FKopf.IhrZeichen := Trim(EditZeichen.Text);
  FKopf.Erfasst := Trim(EditDatum.Text);
  if EditFremdNr <> nil then
  begin
    FKopf.FremdNr := Trim(EditFremdNr.Text);
    FKopf.FremdDatum := Trim(EditFremdDatum.Text);
  end;
  if FKopf.Gruppierung = '' then
    FKopf.Gruppierung := Trim(EditGruppe.Text);
end;

function DateinameRein(const Text: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(Text) do
    if Text[i] in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_'] then
      Result := Result + Text[i];
  if Result = '' then
    Result := 'Rechnung';
end;

procedure TBelegfenster.AusgabePdf(Sender: TObject);
var
  Vorlage: TDruckvorlage;
  Datei, Fehler, Meldung: string;
  Seiten: Integer;
begin
  if not AktionZulaessig('beleg', FArt.Kuerzel, 'drucken', Meldung) then
  begin
    ShowMessage(Meldung);
    Exit;
  end;
  if not DruckvorlageFuer(FArt.Kuerzel, Vorlage) then
  begin
    ShowMessage('Für diese Belegart gibt es keine Druckvorlage.');
    Exit;
  end;
  PosTextSichern;
  KopfAusMaske;
  if FKopf.Nummer = '' then
    Datei := GetTempDir + 'planlos-neu.pdf'
  else
    Datei := GetTempDir + 'planlos-' + DateinameRein(FKopf.Nummer) + '.pdf';
  if not BelegPdfSchreiben(FKopf, FZeilen, Vorlage, FArt.Bezeichnung,
    EditBearbeiter.Text, Datei, Seiten, Fehler) then
    ShowMessage(Fehler)
  else
  begin
    if Layouthinweis <> '' then
      ShowMessage('Das Drucklayout ist ungültig. Es gilt die bisherige Anordnung.' +
        LineEnding + Layouthinweis);
    if not OpenDocument(Datei) then
      ShowMessage('Die PDF-Datei liegt unter ' + Datei + ' (' + IntToStr(Seiten) +
        ' Seiten).');
  end;
end;

procedure TBelegfenster.ERechnungSpeichern(Art: TRechnungsArt; const Endung: string);
var
  Dialog: TSaveDialog;
  Fehler, Stamm, Meldung: string;
begin
  if not AktionZulaessig('beleg', FArt.Kuerzel, 'drucken', Meldung) then
  begin
    ShowMessage(Meldung);
    Exit;
  end;
  PosTextSichern;
  KopfAusMaske;
  if not ERechnungPruefen(FKopf, FZeilen, Fehler) then
  begin
    MessageDlg(Fehler, mtInformation, [mbOK], 0);
    Exit;
  end;
  Stamm := DateinameRein(FKopf.Nummer);
  if Copy(UpperCase(Stamm), 1, 3) <> 'RE-' then
    Stamm := 'RE-' + Stamm;
  Dialog := TSaveDialog.Create(Self);
  try
    Dialog.Title := 'E-Rechnung speichern';
    Dialog.FileName := Stamm + Endung;
    Dialog.Options := Dialog.Options + [ofOverwritePrompt];
    if Art = raXRechnung then
      Dialog.Filter := 'XRechnung (*.xml)|*.xml'
    else
      Dialog.Filter := 'ZUGFeRD-PDF (*.pdf)|*.pdf';
    if not Dialog.Execute then
      Exit;
    if not ERechnungSchreiben(FKopf, FZeilen, Art, Dialog.FileName, Fehler) then
      ShowMessage(Fehler)
    else
      ShowMessage('Die E-Rechnung liegt unter ' + Dialog.FileName);
  finally
    Dialog.Free;
  end;
end;

procedure TBelegfenster.AusgabeZugferd(Sender: TObject);
begin
  ERechnungSpeichern(raZugferd, '.pdf');
end;

procedure TBelegfenster.AusgabeXRechnung(Sender: TObject);
begin
  ERechnungSpeichern(raXRechnung, '-xrechnung.xml');
end;

function LetzteVersandZeile(const Notiz: string): string;
var
  Zeilen: TStringList;
  i: Integer;
begin
  Result := '';
  Zeilen := TStringList.Create;
  try
    Zeilen.Text := Notiz;
    for i := Zeilen.Count - 1 downto 0 do
      if Copy(Zeilen[i], 1, 19) = 'E-Mail gesendet am ' then
      begin
        Result := Zeilen[i];
        Exit;
      end;
  finally
    Zeilen.Free;
  end;
end;

procedure TBelegfenster.AusgabeKlick(Sender: TObject);
var
  Stelle: TPoint;
begin
  if FZugferd <> nil then
    FZugferd.Visible := FArt.ERechnung;
  if FXrechnung <> nil then
    FXrechnung.Visible := FArt.ERechnung;
  Stelle := ButtonAusgabe.ClientToScreen(Point(0, ButtonAusgabe.Height));
  FMenuAusgabe.PopUp(Stelle.X, Stelle.Y);
end;

procedure TBelegfenster.OriginalOeffnen(Sender: TObject);
var
  Pfad: string;
begin
  Pfad := OriginalPfad(FKopf.Id);
  if (Pfad = '') or not FileExists(Pfad) then
  begin
    MessageDlg('Die Originaldatei liegt nicht mehr vor.', mtError, [mbOK], 0);
    Exit;
  end;
  if not OpenDocument(Pfad) then
    MessageDlg('Die Datei liegt unter ' + Pfad + '.', mtInformation, [mbOK], 0);
end;

procedure TBelegfenster.AusgabeMail(Sender: TObject);
const
  VersandPrefix = 'E-Mail gesendet am ';
var
  Meldung, Fehler, Betreff, Nachricht, An, AnhangName, AnhangArt, Datei, Zeile: string;
  Fach: TPostfach;
  Vorlage: TDruckvorlage;
  Seiten: Integer;
  Anhang: RawByteString;
  DateiStrom: TFileStream;
  Parameter: TStringList;
  DarfSichern: Boolean;
begin
  if not AktionZulaessig('beleg', FArt.Kuerzel, 'drucken', Meldung) then
  begin
    ShowMessage(Meldung);
    Exit;
  end;
  PosTextSichern;
  KopfAusMaske;
  if not PostfachLaden(Fach) then
    Fehler := 'Das Postfach ist nicht eingerichtet. Bitte unter Einstellungen das Postfach eintragen.'
  else
    PostfachSmtpBereit(Fach, Fehler);
  if Fehler <> '' then
  begin
    MessageDlg(Fehler, mtInformation, [mbOK], 0);
    Exit;
  end;
  if FKopf.Id = 0 then
    DarfSichern := Darf('neu')
  else
    DarfSichern := Darf('aendern');
  if DarfSichern then
  begin
    if SpeichernStill(Meldung) = 0 then
    begin
      ShowMessage(Meldung);
      Exit;
    end;
  end;
  if FArt.ERechnung then
  begin
    if not ERechnungPruefen(FKopf, FZeilen, Fehler) then
    begin
      MessageDlg(Fehler, mtInformation, [mbOK], 0);
      Exit;
    end;
    AnhangArt := 'ZUGFeRD-PDF';
    AnhangName := DateinameRein(FKopf.Nummer);
    if Copy(UpperCase(AnhangName), 1, 3) <> 'RE-' then
      AnhangName := 'RE-' + AnhangName;
    AnhangName := AnhangName + '.pdf';
  end
  else
  begin
    AnhangArt := 'PDF';
    if FKopf.Nummer = '' then
      AnhangName := 'beleg.pdf'
    else
      AnhangName := DateinameRein(FKopf.Nummer) + '.pdf';
  end;
  MailVorlage(FArt.Kuerzel, Betreff, Nachricht);
  Betreff := BelegPlatzhalter(Betreff, FKopf, FZeilen, FArt.Bezeichnung);
  Nachricht := BelegPlatzhalter(Nachricht, FKopf, FZeilen, FArt.Bezeichnung);
  An := EmpfaengerMail(FKopf.AdresseId);
  if not MailVorschau(An, Betreff, Nachricht, AnhangName) then
    Exit;
  Datei := GetTempDir + 'planlos-mail-' + IntToStr(GetProcessID) + '.pdf';
  try
    if FArt.ERechnung then
    begin
      if not ERechnungSchreiben(FKopf, FZeilen, raZugferd, Datei, Fehler) then
      begin
        MessageDlg(Fehler, mtError, [mbOK], 0);
        Exit;
      end;
    end
    else
    begin
      if not DruckvorlageFuer(FArt.Kuerzel, Vorlage) then
      begin
        MessageDlg('Für diese Belegart gibt es keine Druckvorlage.', mtError, [mbOK], 0);
        Exit;
      end;
      if not BelegPdfSchreiben(FKopf, FZeilen, Vorlage, FArt.Bezeichnung,
        EditBearbeiter.Text, Datei, Seiten, Fehler) then
      begin
        MessageDlg(Fehler, mtError, [mbOK], 0);
        Exit;
      end;
    end;
    Anhang := '';
    DateiStrom := TFileStream.Create(Datei, fmOpenRead or fmShareDenyNone);
    try
      SetLength(Anhang, DateiStrom.Size);
      if DateiStrom.Size > 0 then
        DateiStrom.ReadBuffer(Anhang[1], DateiStrom.Size);
    finally
      DateiStrom.Free;
    end;
    if not PostfachSenden(Fach, An, Betreff, Nachricht, AnhangName, Anhang, Fehler) then
    begin
      MessageDlg(Fehler, mtError, [mbOK], 0);
      Exit;
    end;
    Zeile := VersandPrefix + FormatDateTime('dd.mm.yyyy hh:nn', Now) + ' an ' + An +
      ' (' + AnhangArt + ')';
    if Trim(MemoNotiz.Text) = '' then
      MemoNotiz.Text := Zeile
    else
      MemoNotiz.Text := MemoNotiz.Text + LineEnding + Zeile;
    FKopf.Notiz := MemoNotiz.Text;
    if LabelVersand <> nil then
      LabelVersand.Caption := Zeile;
    FInternOffen := True;
    if FKopf.Id > 0 then
    begin
      Parameter := TStringList.Create;
      try
        Parameter.Values['id'] := IntToStr(FKopf.Id);
        Parameter.Values['notiz'] := FKopf.Notiz;
        if PlanlosDB.Ausfuehren(
          'UPDATE beleg SET notiz = :notiz WHERE id = :id', Parameter) < 1 then
          MessageDlg('Die E-Mail wurde gesendet. Der Vermerk im Beleg konnte nicht gespeichert werden.',
            mtError, [mbOK], 0)
        else
          MessageDlg('Die E-Mail wurde gesendet.', mtInformation, [mbOK], 0);
      finally
        Parameter.Free;
      end;
    end
    else
      MessageDlg('Die E-Mail wurde gesendet. Der Vermerk steht in der Notiz und wird beim Speichern übernommen.',
        mtInformation, [mbOK], 0);
    Anordnen;
    FeldSichten;
  finally
    if FileExists(Datei) then
      DeleteFile(Datei);
  end;
end;

procedure TBelegfenster.ArtikelHolen;
var
  Id: Int64;
  Index: Integer;
  Artikel: TArtikel;
begin
  if not ZeileNeu then
  begin
    ShowMessage('Dafür fehlt das Recht.');
    Exit;
  end;
  if not ArtikelWaehlen(Id, FArt.Kuerzel) then
    Exit;
  if not uartikel.ArtikelLaden(Id, Artikel) then
    Exit;
  ZeileAnlegen;
  Index := FZeile;
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  FZeilen[Index].ArtikelId := Artikel.Id;
  FZeilen[Index].Herkunft := 'A';
  FZeilen[Index].Gruppe := Artikel.Gruppe;
  FZeilen[Index].ArtikelName := Artikel.Bezeichnung;
  FZeilen[Index].Text := Trim(Artikel.PosText);
  FZeilen[Index].EkCent := Artikel.EkCent;
  FZeilen[Index].EinheitEk := Artikel.EinheitEk;
  FZeilen[Index].AufschlagBp := Artikel.AufschlagBp;
  FZeilen[Index].RabattBp := 0;
  FZeilen[Index].EinzelpreisCent := VkCent(Artikel.EkCent, Artikel.AufschlagBp, 0);
  if Artikel.EinheitMenge <> '' then
    FZeilen[Index].Einheit := Artikel.EinheitMenge;
  if FArt.Mwst then
    FZeilen[Index].MwstSatz := Artikel.MwstSatz;
  if FZeilen[Index].MengeMilli = 0 then
    FZeilen[Index].MengeMilli := 1000;
  FZeile := Index;
  Gitter;
  SummenZeigen;
  ZeileFokussieren(Index);
end;

procedure TBelegfenster.ProjektSuchen(Sender: TObject);
var
  Id: Int64;
  Projekt: TProjekt;
begin
  if not ZeileNeu then
    Exit;
  if not ListenWahl('projekt', False, Id, QProjektBeleg, FArt.Kuerzel) then
    Exit;
  FKopf.ProjektStammId := Id;
  if ProjektLaden(Id, Projekt) then
    EditProjekt.Text := Projekt.Bezeichnung;
end;

procedure TBelegfenster.AdresseSuchen(Sender: TObject);
var
  Id: Int64;
  Maske: string;
begin
  if not ZeileNeu then
    Exit;
  Maske := FArt.EmpfaengerMaske;
  if Maske = '' then
    Maske := 'kunde';
  if not ListenWahl(Maske, False, Id, QEmpfaengerBeleg, FArt.Kuerzel) then
    Exit;
  FKopf.AdresseId := Id;
  FKopf.AdresseText := AdressBlock(Id);
  EditAdresse.Text := StammBezeichnung('lieferant', Id);
  MemoAdresse.Text := FKopf.AdresseText;
end;

procedure TBelegfenster.GruppeSuchen(Sender: TObject);
var
  Id: Int64;
begin
  if not ZeileNeu then
    Exit;
  if FArt.Haushalt and (FArt.Kuerzel = 'einnahme') then
  begin
    if not ListenWahl('haushalt_einnahme', True, Id, QGruppierungBeleg, FArt.Kuerzel) then
      Exit;
    FKopf.Gruppierung := NachschlageName(Id);
  end
  else if FArt.Haushalt then
  begin
    if not ListenWahl('haushalt_ausgabe', True, Id, QGruppierungBeleg, FArt.Kuerzel) then
      Exit;
    FKopf.Gruppierung := NachschlageName(Id);
  end
  else
  begin
    if not ListenWahl('gruppierung', False, Id, QGruppierungBeleg, FArt.Kuerzel) then
      Exit;
    FKopf.Gruppierung := StammBezeichnung('gruppierung', Id);
  end;
  EditGruppe.Text := FKopf.Gruppierung;
end;

procedure TBelegfenster.BearbeiterSuchen(Sender: TObject);
var
  Id: Int64;
begin
  if not ZeileNeu then
    Exit;
  if not ListenWahl('mitarbeiter', False, Id, QBearbeiterBeleg, FArt.Kuerzel) then
    Exit;
  FKopf.BearbeiterId := Id;
  EditBearbeiter.Text := StammBezeichnung('lieferant', Id);
end;

procedure TBelegfenster.KopftextSuchen(Sender: TObject);
var
  Id: Int64;
begin
  if not ZeileNeu then
    Exit;
  if not TextbausteinWaehlen('Kopftext', Id) then
    Exit;
  FKopf.KopfBausteinId := Id;
  MemoKopf.Text := TextbausteinInhalt(Id);
end;

procedure TBelegfenster.FusstextSuchen(Sender: TObject);
var
  Id: Int64;
begin
  if not ZeileNeu then
    Exit;
  if not TextbausteinWaehlen('Fusstext', Id) then
    Exit;
  FKopf.FussBausteinId := Id;
  MemoFuss.Text := TextbausteinInhalt(Id);
end;

procedure TBelegfenster.DatumHeute(Sender: TObject);
begin
  if not ZeileNeu then
    Exit;
  FKopf.Erfasst := FormatDateTime('yyyy-mm-dd', Now);
  EditDatum.Text := FKopf.Erfasst;
end;

procedure TBelegfenster.FremdDatumHeute(Sender: TObject);
begin
  if not ZeileNeu then
    Exit;
  FKopf.FremdDatum := FormatDateTime('yyyy-mm-dd', Now);
  EditFremdDatum.Text := FKopf.FremdDatum;
end;

procedure TBelegfenster.Suchen;
var
  Ziel: TWinControl;
begin
  Ziel := ActiveControl;
  if Ziel = EditProjekt then
    ProjektSuchen(nil)
  else if (Ziel = EditAdresse) or (Ziel = MemoAdresse) then
    AdresseSuchen(nil)
  else if Ziel = EditGruppe then
    GruppeSuchen(nil)
  else if Ziel = EditBearbeiter then
    BearbeiterSuchen(nil)
  else if Ziel = EditDatum then
    DatumHeute(nil)
  else if Ziel = EditFremdDatum then
    FremdDatumHeute(nil)
  else if Ziel = MemoKopf then
    KopftextSuchen(nil)
  else if Ziel = MemoFuss then
    FusstextSuchen(nil)
  else if FArt.Positionen then
    ArtikelHolen
  else
    AdresseSuchen(nil);
end;

procedure TBelegfenster.SuchenKlick(Sender: TObject);
begin
  Suchen;
end;

function TBelegfenster.SpeichernStill(out Fehler: string): Int64;
begin
  Result := 0;
  PosTextSichern;
  OptionaleNachUnten;
  if FArt.Haushalt then
    HaushaltPosition;
  PositionenAufraeumen(FZeilen);
  if (FZeile < 0) or (FZeile > High(FZeilen)) then
    FZeile := High(FZeilen);
  Gitter;
  KopfAusMaske;
  Result := BelegSpeichern(FKopf, FZeilen, Fehler);
  if Result > 0 then
    Caption := FArt.Bezeichnung + ' ' + FKopf.Nummer;
end;

procedure TBelegfenster.HochKlick(Sender: TObject);
begin
  PositionVerschieben(-1);
end;

procedure TBelegfenster.RunterKlick(Sender: TObject);
begin
  PositionVerschieben(1);
end;

procedure TBelegfenster.PositionVerschieben(Delta: Integer);
var
  Index, Ziel: Integer;
  Tausch: TBelegPosition;
begin
  if not ZeileNeu or not FArt.Positionen then
    Exit;
  PosTextSichern;
  TextfeldSpeichern;
  ZelleLesen;
  Index := Gewaehlt;
  Ziel := Index + Delta;
  if (Index < 0) or (Ziel < 0) or (Ziel > High(FZeilen)) then
    Exit;
  Tausch := FZeilen[Index];
  FZeilen[Index] := FZeilen[Ziel];
  FZeilen[Ziel] := Tausch;
  FZeile := Ziel;
  Gitter;
  SummenZeigen;
  Knoepfe;
end;

procedure TBelegfenster.OptionaleNachUnten;
var
  i, Ziel: Integer;
  Offen: TPosListe;
  Geschlossen: TPosListe;
  Frage: string;
begin
  SetLength(Offen, 0);
  SetLength(Geschlossen, 0);
  for i := 0 to High(FZeilen) do
    if FZeilen[i].Optional and not PositionLeer(FZeilen[i]) then
    begin
      SetLength(Offen, Length(Offen) + 1);
      Offen[High(Offen)] := FZeilen[i];
    end
    else
    begin
      SetLength(Geschlossen, Length(Geschlossen) + 1);
      Geschlossen[High(Geschlossen)] := FZeilen[i];
    end;
  if Length(Offen) = 0 then
    Exit;
  if Length(Offen) = 1 then
    Frage := 'Eine Position ist optional. Soll sie nach unten verschoben werden?'
  else
    Frage := 'Es gibt optionale Positionen. Sollen sie nach unten verschoben werden?';
  if MessageDlg(Frage, mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  for i := 0 to High(Geschlossen) do
    FZeilen[i] := Geschlossen[i];
  Ziel := Length(Geschlossen);
  for i := 0 to High(Offen) do
    FZeilen[Ziel + i] := Offen[i];
  Gitter;
  SummenZeigen;
end;

procedure TBelegfenster.SpeichernKlick(Sender: TObject);
var
  Fehler: string;
begin
  if FKopf.Id = 0 then
  begin
    if not Darf('neu') then
    begin
      ShowMessage('Dafür fehlt das Recht.');
      Exit;
    end;
  end
  else if not Darf('aendern') then
  begin
    ShowMessage('Dafür fehlt das Recht.');
    Exit;
  end;
  if SpeichernStill(Fehler) = 0 then
    ShowMessage(Fehler)
  else
    ModalResult := mrOk;
end;

procedure TBelegfenster.AbbrechenKlick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TBelegfenster.OptionalUmschalten(Index: Integer);
begin
  if FFuellen or not ZeileNeu or not FArt.Positionen then
    Exit;
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  FZeilen[Index].Optional := not FZeilen[Index].Optional;
  ZeileSchreiben(Index);
  SummenZeigen;
  GridPos.Invalidate;
end;

procedure TBelegfenster.EditorWaehlen(Sender: TObject; aCol, aRow: Integer;
  var Editor: TWinControl);
begin
  if (aCol = COpt) or (aCol = CHerkunft) then
    Editor := nil;
end;

procedure TBelegfenster.GitterMaus(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  Spalte, Zeile, Index: Integer;
begin
  if (Button <> mbLeft) or (ssDouble in Shift) then
    Exit;
  GridPos.MouseToCell(X, Y, Spalte, Zeile);
  if (Spalte <> COpt) or IstTextzeile(Zeile) then
    Exit;
  Index := PositionsIndex(Zeile);
  if Index < 0 then
    Exit;
  OptionalUmschalten(Index);
end;

procedure TBelegfenster.Folge(const ZielKuerzel: string);
var
  Fehler: string;
  Neu, Bisher: Int64;
  i: Integer;
  Ohne, Echt: Boolean;
begin
  Bisher := SpeichernStill(Fehler);
  if Bisher = 0 then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  if not AktionZulaessig('beleg', ZielKuerzel, 'neu', Fehler) then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  Ohne := False;
  Echt := False;
  if ZielKuerzel = 'rechnung' then
    for i := 0 to High(FZeilen) do
      if FZeilen[i].Optional and not PositionLeer(FZeilen[i]) then
      begin
        if MessageDlg(
          'Optionale Positionen in die Rechnung übernehmen? Sie zählen dann mit.',
          mtConfirmation, [mbYes, mbNo], 0) = mrYes then
          Echt := True
        else
          Ohne := True;
        Break;
      end;
  Neu := FolgebelegErzeugen(Bisher, ZielKuerzel, Fehler, Ohne, Echt);
  if Neu = 0 then
    ShowMessage(Fehler)
  else
    BelegBearbeiten('', Neu);
end;

procedure TBelegfenster.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
var
  Memo: Boolean;
begin
  Memo := (ActiveControl = MemoKopf) or (ActiveControl = MemoFuss) or
    (ActiveControl = MemoNotiz) or (ActiveControl = MemoAdresse) or
    (ActiveControl = MemoExtern) or (ActiveControl = MemoIntern);
  if (ssCtrl in Shift) and (Key = VK_UP) then
  begin
    PositionVerschieben(-1);
    Key := 0;
  end
  else if (ssCtrl in Shift) and (Key = VK_DOWN) then
  begin
    PositionVerschieben(1);
    Key := 0;
  end
  else if (Key = VK_ESCAPE) or ((ssShift in Shift) and (Key = VK_ESCAPE)) then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end
  else if Key = VK_F12 then
    Key := 0
  else if (ssShift in Shift) and (Key = VK_F6) then
  begin
    ShowMessage('Die Einstellung der Belegart folgt später.');
    Key := 0;
  end
  else if Key = VK_F2 then
  begin
    NeuKlick(nil);
    Key := 0;
  end
  else if Key = VK_F3 then
  begin
    AusgabeKlick(nil);
    Key := 0;
  end
  else if Key = VK_F4 then
  begin
    Suchen;
    Key := 0;
  end
  else if Key = VK_F5 then
  begin
    KopierenKlick(nil);
    Key := 0;
  end
  else if Key = VK_F6 then
  begin
    AendernKlick(nil);
    Key := 0;
  end
  else if Key = VK_F8 then
  begin
    LoeschenKlick(nil);
    Key := 0;
  end
  else if Key = VK_F10 then
  begin
    SpeichernKlick(nil);
    Key := 0;
  end
  else if (Key = VK_TAB) and (ActiveControl = EditPosText) then
  begin
    TextfeldTaste(Sender, Key, Shift);
    Key := 0;
  end
  else if (Key = VK_RETURN) and (Shift = []) and not Memo and
          (ActiveControl <> GridPos) and (ActiveControl <> EditPosText) and
          (ActiveControl <> nil) then
  begin
    SelectNext(ActiveControl, True, True);
    Key := 0;
  end;
end;

end.
