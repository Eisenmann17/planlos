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
  Graphics, LCLType, LCLIntf, Menus, ubeleg, ustueckliste;

type
  TBelegfenster = class(TForm)
    PanelKopf: TPanel;
    LabelKopf: TLabel;
    LabelBriefkopf: TLabel;
    EditBriefkopf: TEdit;
    CheckBriefkopf: TCheckBox;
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
    procedure LogoKlappen(Sender: TObject);
    procedure BildWaehlen(Sender: TObject);
    procedure LogoDateiWaehlen(Sender: TObject);
    procedure KopfKlappen(Sender: TObject);
    procedure InternKlappen(Sender: TObject);
    procedure SummeKlappen(Sender: TObject);
    procedure FussKlappen(Sender: TObject);
    procedure KopftextSuchen(Sender: TObject);
    procedure FusstextSuchen(Sender: TObject);
    procedure DatumHeute(Sender: TObject);
    procedure BearbeiterSuchen(Sender: TObject);
    procedure ProjektSuchen(Sender: TObject);
    procedure AdresseSuchen(Sender: TObject);
    procedure GruppeSuchen(Sender: TObject);
    procedure BriefkopfSuchen(Sender: TObject);
    procedure GrafikImKopf;
    procedure NeuKlick(Sender: TObject);
    procedure AusgabeKlick(Sender: TObject);
    procedure KopfAusMaske;
    procedure BriefkoepfeFuellen;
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
    FLogoOffen: Boolean;
    FInternOffen: Boolean;
    FSummeOffen: Boolean;
    FFussOffen: Boolean;
    FFuellen: Boolean;
    FRand: TPanel;
    FMenuF2: TPopupMenu;
    FMindestZeilen: Integer;
    EditPosText: TMemo;
    PanelLogo: TPanel;
    LabelLogo: TLabel;
    ImageKopf: TImage;
    FLogoVorschau: TImage;
    ButtonBild: TButton;
    PanelKi: TPanel;
    FFolge: array of TButton;
    FFolgeAngelegt: Boolean;
    FSchildHoch: TLabel;
    FSchildRunter: TLabel;
    function BenutzerName: string;
    function Darf(const Aktion: string): Boolean;
    function ZeileNeu: Boolean;
    function ZeileLoeschen: Boolean;
    function Gewaehlt: Integer;
    procedure KlappenLesen;
    procedure Klappe(const Bereich: string);
    procedure Anordnen;
    procedure LeisteOrdnen(Sender: TObject);
    procedure FolgeKnopfe;
    procedure FolgeKlick(Sender: TObject);
    procedure FelderFuellen;
    procedure FeldSichten;
    procedure Gitter;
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
    function SpeichernStill(out Fehler: string): Int64;
    procedure Folge(const ZielKuerzel: string);
  public
    function OeffneNeu(const Kuerzel: string): Boolean;
    function OeffneId(Id: Int64): Boolean;
  end;

function BelegBearbeiten(const Kuerzel: string; Id: Int64): Int64;

procedure BelegNeu(Formular: TCustomForm);

implementation

{$R *.lfm}

uses
  ubenutzer, uartikel, uartikelfenster, usuche, utextbaustein, utextbausteinfenster,
  uprojekt, uartikelwahl, udruck, ufenster, ufensterdaten, ugrafik, ustuecklistefenster,
  ueinstellung;

const
  CPos = 0;
  CGruppe = 1;
  CArtikel = 2;
  CMenge = 3;
  CEinheit = 4;
  CEk = 5;
  CAuf = 6;
  CRab = 7;
  CVk = 8;
  CSatz = 9;
  COpt = 10;
  CSumme = 11;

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
  FRand := TPanel.Create(Self);
  FRand.Parent := Self;
  FRand.Align := alBottom;
  FRand.BevelOuter := bvNone;
  FRand.Caption := '';
  PanelLeiste.BorderSpacing.Top := 8;
  PanelSchieben := TPanel.Create(Self);
  PanelSchieben.Parent := FRand;
  PanelSchieben.Align := alBottom;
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
  FRand.Height := PanelUnten.Height + PanelLeiste.Height + PanelSchieben.Height + 8;
  PanelLeiste.Parent := FRand;
  PanelLeiste.Align := alBottom;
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
  GridPos.Cells[CPos, 0] := 'Pos';
  GridPos.Cells[CGruppe, 0] := 'Gruppe';
  GridPos.Cells[CArtikel, 0] := 'Artikel';
  GridPos.Cells[CMenge, 0] := 'Menge';
  GridPos.Cells[CEinheit, 0] := 'Einheit';
  GridPos.Cells[CEk, 0] := 'EK';
  GridPos.Cells[CAuf, 0] := 'Aufschlag';
  GridPos.Cells[CRab, 0] := 'Rabatt';
  GridPos.Cells[CVk, 0] := 'VK';
  GridPos.Cells[CSatz, 0] := 'MwSt';
  GridPos.ColCount := CSumme + 1;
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
  PanelLogo := TPanel.Create(Self);
  PanelLogo.Parent := Self;
  PanelLogo.Name := 'PanelLogo';
  PanelLogo.BevelOuter := bvNone;
  PanelLogo.Caption := '';
  PanelLogo.Height := 17;
  PanelLogo.Align := alTop;
  PanelLogo.Top := 0;
  LabelLogo := TLabel.Create(Self);
  LabelLogo.Parent := PanelLogo;
  LabelLogo.Name := 'LabelLogo';
  LabelLogo.Align := alTop;
  LabelLogo.Height := 17;
  LabelLogo.AutoSize := False;
  LabelLogo.Caption := '▸ Briefkopf/Logo';
  LabelLogo.Font.Color := clNavy;
  LabelLogo.Font.Style := [fsBold];
  LabelLogo.OnClick := @LogoKlappen;
  ImageKopf := TImage.Create(Self);
  ImageKopf.Parent := PanelLogo;
  ImageKopf.Name := 'ImageKopf';
  ImageKopf.SetBounds(8, 22, 240, 68);
  ImageKopf.Proportional := True;
  ImageKopf.Stretch := True;
  ImageKopf.Center := True;
  LabelBriefkopf.Parent := PanelLogo;
  LabelBriefkopf.SetBounds(260, 24, 90, 16);
  LabelBriefkopf.Caption := 'Briefkopf >';
  LabelBriefkopf.OnClick := @BriefkopfSuchen;
  EditBriefkopf.Parent := PanelLogo;
  EditBriefkopf.Anchors := [akLeft, akTop];
  EditBriefkopf.ReadOnly := True;
  EditBriefkopf.SetBounds(260, 42, 160, 21);
  CheckBriefkopf.Parent := PanelLogo;
  CheckBriefkopf.Anchors := [akLeft, akTop];
  CheckBriefkopf.SetBounds(432, 42, 90, 19);
  ButtonBild := TButton.Create(Self);
  ButtonBild.Parent := PanelLogo;
  ButtonBild.Name := 'ButtonBild';
  ButtonBild.SetBounds(260, 70, 90, 22);
  ButtonBild.Caption := 'Bild…';
  ButtonBild.OnClick := @BildWaehlen;
  PanelKi := TPanel.Create(Self);
  PanelKi.Parent := PanelKopf;
  PanelKi.Name := 'PanelKi';
  PanelKi.SetBounds(8, 186, 760, 18);
  PanelKi.Caption := 'KI';
  PanelKi.BevelOuter := bvNone;
  PanelKi.Color := clBtnFace;
  PanelKi.ParentBackground := False;
  EditBriefkopf.OnClick := @BriefkopfSuchen;
  GridPos.ColWidths[CPos] := 36;
  GridPos.ColWidths[CGruppe] := 90;
  GridPos.ColWidths[CArtikel] := 150;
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
  if Trim(Positionstext) <> '' then
    FZeilen[Index].Text := Positionstext
  else
    FZeilen[Index].Text := Bezeichnung;
  FZeilen[Index].ArtikelName := Bezeichnung;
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

procedure TBelegfenster.BriefkoepfeFuellen;
var
  Namen, Nummern: TStringList;
  i: Integer;
begin
  EditBriefkopf.Text := '';
  Namen := TStringList.Create;
  Nummern := TStringList.Create;
  try
    BriefkoepfeHolen(Namen, Nummern);
    for i := 0 to Nummern.Count - 1 do
      if StrToInt64Def(Nummern[i], 0) = FKopf.BriefkopfId then
        EditBriefkopf.Text := Namen[i];
  finally
    Namen.Free;
    Nummern.Free;
  end;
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
  FLogoOffen := FArt.LogoAn;
  FKopfOffen := FArt.KopfAn;
  FInternOffen := FArt.InternAn;
  FSummeOffen := FArt.SummeAn;
  FFussOffen := FArt.FussAn;
end;

procedure TBelegfenster.Klappe(const Bereich: string);
var
  Offen: Boolean;
begin
  if Bereich = 'logo' then
  begin
    FLogoOffen := not FLogoOffen;
    Offen := FLogoOffen;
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
  else
  begin
    if not FArt.Fuss then
      Exit;
    FFussOffen := not FFussOffen;
    Offen := FFussOffen;
  end;
  BelegartBereichSetzen(FArt.Id, Bereich, Offen);
  if Bereich = 'logo' then
    FArt.LogoAn := Offen
  else if Bereich = 'kopf' then
    FArt.KopfAn := Offen
  else if Bereich = 'intern' then
    FArt.InternAn := Offen
  else if Bereich = 'summe' then
    FArt.SummeAn := Offen
  else if Bereich = 'fuss' then
    FArt.FussAn := Offen;
  Anordnen;
end;

procedure TBelegfenster.LogoKlappen(Sender: TObject);
begin
  Klappe('logo');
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

procedure TBelegfenster.Anordnen;
var
  Unten, SummeH, FussH: Integer;
begin
  if PanelLogo <> nil then
  begin
    PanelLogo.Visible := True;
    if FLogoOffen then
      PanelLogo.Height := 108
    else
      PanelLogo.Height := 17;
    PanelLogo.Top := 0;
    if LabelLogo <> nil then
      LabelLogo.Caption := Pfeil(FLogoOffen) + 'Briefkopf/Logo';
  end;
  PanelKopf.Visible := FArt.Kopf;
  if FArt.Kopf then
    PanelKopf.Height := BereichHoehe('kopf', FKopfOffen);
  LabelKopf.Caption := Pfeil(FKopfOffen) + 'Kopf';
  PanelIntern.Visible := FArt.Intern;
  if FArt.Intern then
    PanelIntern.Height := BereichHoehe('intern', FInternOffen);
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
  FRand.Height := Unten + PanelLeiste.Height + 8;
  if PanelSchieben <> nil then
    FRand.Height := FRand.Height + PanelSchieben.Height;
  FeldSichten;
  PanelMitte.Visible := FArt.Positionen;
  if FUeberschrift <> nil then
  begin
    FUeberschrift.Caption := FArt.ArtikelUeberschrift;
    FUeberschrift.Visible := (FArt.ArtikelUeberschrift <> '') and FArt.Positionen;
  end;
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
  LabelBriefkopf.Visible := FLogoOffen;
  EditBriefkopf.Visible := FLogoOffen;
  CheckBriefkopf.Visible := FLogoOffen;
  if ButtonBild <> nil then
    ButtonBild.Visible := FLogoOffen;
  if ImageKopf <> nil then
    ImageKopf.Visible := FLogoOffen;
  if PanelKi <> nil then
    PanelKi.Visible := KopfAuf;
  if KopfAuf then
    SichtAnwenden(Self, 'beleg', FArt.Kuerzel);
  if not FLogoOffen then
  begin
    LabelBriefkopf.Visible := False;
    EditBriefkopf.Visible := False;
    CheckBriefkopf.Visible := False;
    if ButtonBild <> nil then
      ButtonBild.Visible := False;
    if ImageKopf <> nil then
      ImageKopf.Visible := False;
  end
  else if ButtonBild <> nil then
    ButtonBild.Visible := EditBriefkopf.Visible;
  if FArt.ZeichenText <> '' then
    LabelZeichen.Caption := FArt.ZeichenText;
  LabelProjekt.Visible := InternAuf and FArt.ZeigeProjekt;
  EditProjekt.Visible := InternAuf and FArt.ZeigeProjekt;
  LabelAdresse.Visible := InternAuf and FArt.ZeigeInternAdresse;
  EditAdresse.Visible := InternAuf and FArt.ZeigeInternAdresse;
  LabelBezeichnungTitel.Visible := InternAuf and FArt.ZeigeBezeichnung;
  EditBezeichnung.Visible := InternAuf and FArt.ZeigeBezeichnung;
  LabelGruppe.Visible := InternAuf and FArt.ZeigeGruppierung;
  EditGruppe.Visible := InternAuf and FArt.ZeigeGruppierung;
  LabelNotiz.Visible := InternAuf and FArt.ZeigeNotiz;
  MemoNotiz.Visible := InternAuf and FArt.ZeigeNotiz;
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
    if FKopf.BriefkopfId = 0 then
      FKopf.BriefkopfId := BriefkopfStandard;
    BriefkoepfeFuellen;
    CheckBriefkopf.Checked := FKopf.BriefkopfAn;
    GrafikImKopf;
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
    MemoNotiz.Text := FKopf.Notiz;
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
  if (FZeilen[Index].StuecklisteId > 0) or
     (Length(FZeilen[Index].Unterzeilen) > 0) then
    Artikeltext := 'Stückliste: ' + Artikeltext
  else if FZeilen[Index].ArtikelId > 0 then
    Artikeltext := 'Artikel: ' + Artikeltext;
  GridPos.Cells[CArtikel, Daten] := Artikeltext;
  GridPos.Cells[CMenge, Daten] := MilliAlsText(FZeilen[Index].MengeMilli);
  GridPos.Cells[CEinheit, Daten] := FZeilen[Index].Einheit;
  GridPos.Cells[CEk, Daten] := CentAlsText(FZeilen[Index].EkCent);
  GridPos.Cells[CAuf, Daten] := TextAusAufschlag(FZeilen[Index].AufschlagBp);
  GridPos.Cells[CRab, Daten] := TextAusAufschlag(FZeilen[Index].RabattBp);
  GridPos.Cells[CVk, Daten] := CentAlsText(FZeilen[Index].EinzelpreisCent);
  GridPos.Cells[CSatz, Daten] := IntToStr(FZeilen[Index].MwstSatz);
  GridPos.Cells[COpt, Daten] := '';
  GridPos.Cells[CSumme, Daten] := CentAlsText(PositionNetto(FZeilen[Index]));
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
  if GridPos.EditorMode then
    GridPos.EditorMode := False;
end;

procedure TBelegfenster.ZelleLesen;
var
  Index, Spalte: Integer;
  Cent: Int64;
  Milli: Int64;
  Bp, Satz: Integer;
  Zahl: string;
begin
  if FFuellen then
    Exit;
  if IstTextzeile(GridPos.Row) then
    Exit;
  Index := PositionsIndex(GridPos.Row);
  if (Index < 0) or (Index > High(FZeilen)) then
    Exit;
  Spalte := GridPos.Col;
  Zahl := Trim(GridPos.Cells[Spalte, Index + 1]);
  case Spalte of
    CGruppe: FZeilen[Index].Gruppe := Zahl;
    CArtikel:
      begin
        if Copy(Zahl, 1, 12) = 'Stückliste: ' then
          Delete(Zahl, 1, 12)
        else if Copy(Zahl, 1, 9) = 'Artikel: ' then
          Delete(Zahl, 1, 9);
        FZeilen[Index].ArtikelName := Zahl;
      end;
    CSumme, COpt: ;
    CMenge:
      if MilliAusText(Zahl, Milli) then
        FZeilen[Index].MengeMilli := Milli;
    CEinheit: FZeilen[Index].Einheit := Zahl;
    CEk:
      if CentAusText(Zahl, Cent) then
        FZeilen[Index].EkCent := Cent;
    CAuf:
      if AufschlagAusText(Zahl, Bp) then
        FZeilen[Index].AufschlagBp := Bp;
    CRab:
      if AufschlagAusText(Zahl, Bp) then
        FZeilen[Index].RabattBp := Bp;
    CVk:
      if CentAusText(Zahl, Cent) then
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
  EditZeichen.ReadOnly := not Aendern;
  EditDatum.ReadOnly := not Aendern;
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

procedure TBelegfenster.FolgeKnopfe;
var
  Tasten: TBelegTasten;
  i, n: Integer;
  Knopf: TButton;
begin
  if FFolgeAngelegt then
    Exit;
  FFolgeAngelegt := True;
  Tasten := BelegTasten(FArt.Kuerzel, 'beleg');
  n := 0;
  for i := 0 to High(Tasten) do
    if Copy(Tasten[i].Aktion, 1, 6) = 'folge:' then
    begin
      Knopf := TButton.Create(Self);
      Knopf.Parent := PanelLeiste;
      Knopf.Height := 22;
      Knopf.Top := 16;
      Knopf.Width := 78;
      Knopf.Caption := Tasten[i].Beschriftung;
      Knopf.Hint := Copy(Tasten[i].Aktion, 7, 80);
      Knopf.OnClick := @FolgeKlick;
      Knopf.Enabled := Tasten[i].Erlaubt;
      SetLength(FFolge, n + 1);
      FFolge[n] := Knopf;
      Inc(n);
    end;
end;

procedure TBelegfenster.FolgeKlick(Sender: TObject);
begin
  Folge(TButton(Sender).Hint);
end;

procedure TBelegfenster.LeisteOrdnen(Sender: TObject);
var
  Knopfe: array[0..16] of TButton;
  Schilder: array[0..16] of TLabel;
  Anzahl, i, Slot, Breite, Links, Luecke, Paar, Frei: Integer;

  procedure Dazu(Knopf: TButton; Schild: TLabel);
  begin
    if (Knopf = nil) or (Anzahl > High(Knopfe)) then
      Exit;
    Knopfe[Anzahl] := Knopf;
    Schilder[Anzahl] := Schild;
    Inc(Anzahl);
  end;

begin
  if PanelLeiste = nil then
    Exit;
  Anzahl := 0;
  Dazu(ButtonNeu, LabelF2);
  Dazu(ButtonAusgabe, LabelF3);
  Dazu(ButtonSuchen, LabelF4);
  Dazu(ButtonKopieren, LabelF5);
  Dazu(ButtonAendern, LabelF6);
  Dazu(ButtonLoeschen, LabelF8);
  for i := 0 to High(FFolge) do
    Dazu(FFolge[i], nil);
  if (Anzahl > 0) and (PanelLeiste.ClientWidth > 8) then
  begin
    Slot := PanelLeiste.ClientWidth div Anzahl;
    Breite := PanelLeiste.Scale96ToForm(77);
    if Slot - 4 < Breite then
      Breite := Slot - 4;
    if Breite < 36 then
      Breite := 36;
    for i := 0 to Anzahl - 1 do
    begin
      Links := i * Slot + (Slot - Breite) div 2;
      if Links < 0 then
        Links := 0;
      TastenknopfPlatz(Knopfe[i], Schilder[i], Links, Breite);
    end;
  end;
  KnopfgruppenRichten(PanelLeiste);
  if (PanelSchieben = nil) or (ButtonAbbrechen = nil) or (ButtonSpeichern = nil) or
     (ButtonHoch = nil) or (ButtonRunter = nil) then
    Exit;
  Breite := PanelSchieben.Scale96ToForm(77);
  Luecke := PanelSchieben.Scale96ToForm(8);
  TastenknopfPlatz(ButtonAbbrechen, LabelEsc, Luecke, Breite);
  TastenknopfPlatz(ButtonSpeichern, LabelF10, 0, Breite);
  TastenknopfPlatz(ButtonHoch, FSchildHoch, 0, Breite);
  TastenknopfPlatz(ButtonRunter, FSchildRunter, 0, Breite);
  Paar := ButtonHoch.Width + Luecke + ButtonRunter.Width;
  Frei := ButtonSpeichern.Left - (ButtonAbbrechen.Left + ButtonAbbrechen.Width);
  Links := ButtonAbbrechen.Left + ButtonAbbrechen.Width + (Frei - Paar) div 2;
  if Links < ButtonAbbrechen.Left + ButtonAbbrechen.Width + Luecke then
    Links := ButtonAbbrechen.Left + ButtonAbbrechen.Width + Luecke;
  TastenknopfPlatz(ButtonHoch, FSchildHoch, Links, ButtonHoch.Width);
  Links := ButtonHoch.Left + ButtonHoch.Width + Luecke;
  if Links + ButtonRunter.Width > ButtonSpeichern.Left - Luecke then
    Links := ButtonSpeichern.Left - Luecke - ButtonRunter.Width;
  TastenknopfPlatz(ButtonRunter, FSchildRunter, Links, ButtonRunter.Width);
  KnopfgruppenRichten(PanelSchieben);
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
  if (FArt.Breite > 40) and (FArt.Hoehe > 40) then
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
end;

procedure TBelegfenster.GrafikImKopf;
var
  Art: string;
  Daten: RawByteString;
  Strom: TMemoryStream;
  Bild: TGraphic;
begin
  if ImageKopf = nil then
    Exit;
  ImageKopf.Picture.Clear;
  Daten := '';
  if (FKopf.LogoGrafikId <= 0) or
     not GrafikInhalt(FKopf.LogoGrafikId, Art, Daten) or (Daten = '') then
  begin
    Daten := '';
    GrafikVonBriefkopf(FKopf.BriefkopfId, Art, Daten);
  end;
  if Daten = '' then
    Exit;
  if Art = 'png' then
    Bild := TPortableNetworkGraphic.Create
  else
    Bild := TJPEGImage.Create;
  Strom := TMemoryStream.Create;
  try
    try
      Strom.WriteBuffer(Daten[1], Length(Daten));
      Strom.Position := 0;
      Bild.LoadFromStream(Strom);
      ImageKopf.Picture.Assign(Bild);
    except
      ImageKopf.Picture.Clear;
    end;
  finally
    Bild.Free;
    Strom.Free;
  end;
end;

procedure TBelegfenster.LogoDateiWaehlen(Sender: TObject);
var
  Dialog: TOpenDialog;
  Strom: TFileStream;
  Daten: RawByteString;
  Art, Fehler, Bildname: string;
  Id: Int64;
begin
  Dialog := TOpenDialog.Create(Self);
  try
    Dialog.Title := 'Logo';
    Dialog.Filter := 'Bilder (*.png;*.jpg;*.jpeg)|*.png;*.jpg;*.jpeg';
    Dialog.InitialDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) +
      'bilder' + PathDelim + 'logo';
    if not Dialog.Execute then
      Exit;
    Strom := TFileStream.Create(Dialog.FileName, fmOpenRead or fmShareDenyNone);
    try
      SetLength(Daten, Strom.Size);
      if Length(Daten) > 0 then
        Strom.ReadBuffer(Daten[1], Length(Daten));
    finally
      Strom.Free;
    end;
  finally
    Dialog.Free;
  end;
  Art := GrafikArtErkennen(Daten);
  if Art = '' then
  begin
    ShowMessage('Erlaubt sind PNG und JPG.');
    Exit;
  end;
  Id := 0;
  Bildname := 'Logo ' + FormatDateTime('yyyymmddhhnnss', Now);
  if not GrafikSpeichern(Id, Bildname, Art, Daten, Fehler) then
  begin
    ShowMessage(Fehler);
    Exit;
  end;
  FKopf.LogoGrafikId := Id;
  GrafikImKopf;
  if FLogoVorschau <> nil then
    FLogoVorschau.Picture.Assign(ImageKopf.Picture);
end;

procedure TBelegfenster.BildWaehlen(Sender: TObject);
var
  Form: TForm;
  Vorschau: TImage;
  Links, Oben: TEdit;
  DateiKnopf: TButton;
  Bisher: Int64;
  LinksMm, ObenMm: Integer;
begin
  Bisher := FKopf.LogoGrafikId;
  LinksMm := FKopf.LogoLinksMm;
  ObenMm := FKopf.LogoObenMm;
  Form := TForm.CreateNew(nil);
  try
    Form.Caption := 'Logo';
    Form.Position := poScreenCenter;
    Form.BorderStyle := bsDialog;
    Form.Width := 420;
    Form.Height := 280;
    Vorschau := TImage.Create(Form);
    Vorschau.Parent := Form;
    Vorschau.SetBounds(16, 12, 240, 80);
    Vorschau.Proportional := True;
    Vorschau.Stretch := True;
    Vorschau.Center := True;
    Vorschau.Picture.Assign(ImageKopf.Picture);
    DateiKnopf := TButton.Create(Form);
    DateiKnopf.Parent := Form;
    DateiKnopf.SetBounds(270, 36, 120, 26);
    DateiKnopf.Caption := 'Bild…';
    DateiKnopf.OnClick := @LogoDateiWaehlen;
    FLogoVorschau := Vorschau;
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 112, 160, 16);
      Caption := 'Links, mm';
    end;
    Links := TEdit.Create(Form);
    Links.Parent := Form;
    Links.SetBounds(180, 108, 60, 22);
    if LinksMm >= 0 then
      Links.Text := IntToStr(LinksMm);
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 144, 160, 16);
      Caption := 'Oben, mm';
    end;
    Oben := TEdit.Create(Form);
    Oben.Parent := Form;
    Oben.SetBounds(180, 140, 60, 22);
    if ObenMm >= 0 then
      Oben.Text := IntToStr(ObenMm);
    with TLabel.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 172, 380, 28);
      AutoSize := False;
      WordWrap := True;
      Caption := 'Leer lässt das Logo an der bisherigen Stelle.';
    end;
    with TButton.Create(Form) do
    begin
      Parent := Form;
      SetBounds(16, 210, 110, 26);
      Caption := 'abbrechen';
      Cancel := True;
      ModalResult := mrCancel;
    end;
    with TButton.Create(Form) do
    begin
      Parent := Form;
      SetBounds(270, 210, 120, 26);
      Caption := 'übernehmen';
      Default := True;
      ModalResult := mrOk;
    end;
    if Form.ShowModal <> mrOk then
    begin
      FKopf.LogoGrafikId := Bisher;
      GrafikImKopf;
      Exit;
    end;
    if Trim(Links.Text) = '' then
      FKopf.LogoLinksMm := -1
    else
      FKopf.LogoLinksMm := StrToIntDef(Trim(Links.Text), -1);
    if Trim(Oben.Text) = '' then
      FKopf.LogoObenMm := -1
    else
      FKopf.LogoObenMm := StrToIntDef(Trim(Oben.Text), -1);
  finally
    FLogoVorschau := nil;
    Form.Free;
  end;
end;

procedure TBelegfenster.BriefkopfSuchen(Sender: TObject);
var
  Form: TForm;
  Liste: TListBox;
  Namen, Nummern: TStringList;
  i: Integer;
  Id, GrafikId: Int64;
  Bezeichnung, Absender, Fuss: string;
  Standard: Boolean;
begin
  if not ZeileNeu then
    Exit;
  Namen := TStringList.Create;
  Nummern := TStringList.Create;
  Form := TForm.CreateNew(nil);
  try
    BriefkoepfeHolen(Namen, Nummern);
    Form.Caption := 'Briefkopf aussuchen';
    Form.Position := poScreenCenter;
    Form.BorderStyle := bsDialog;
    Form.Width := 360;
    Form.Height := 320;
    Liste := TListBox.Create(Form);
    Liste.Parent := Form;
    Liste.SetBounds(12, 12, 330, 220);
    Liste.Items.Assign(Namen);
    for i := 0 to Nummern.Count - 1 do
      if StrToInt64Def(Nummern[i], 0) = FKopf.BriefkopfId then
        Liste.ItemIndex := i;
    with TButton.Create(Form) do
    begin
      Parent := Form;
      SetBounds(12, 246, 110, 26);
      Caption := 'abbrechen';
      Cancel := True;
      ModalResult := mrCancel;
    end;
    with TButton.Create(Form) do
    begin
      Parent := Form;
      SetBounds(220, 246, 120, 26);
      Caption := 'übernehmen';
      Default := True;
      ModalResult := mrOk;
    end;
    if (Form.ShowModal <> mrOk) or (Liste.ItemIndex < 0) or
       (Liste.ItemIndex > Nummern.Count - 1) then
      Exit;
    Id := StrToInt64Def(Nummern[Liste.ItemIndex], 0);
    FKopf.BriefkopfId := Id;
    EditBriefkopf.Text := Namen[Liste.ItemIndex];
    GrafikId := 0;
    if BriefkopfDaten(Id, Bezeichnung, Absender, Fuss, GrafikId, Standard) then
      FKopf.LogoGrafikId := GrafikId;
    GrafikImKopf;
  finally
    Form.Free;
    Nummern.Free;
    Namen.Free;
  end;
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
  Fenster.Anordnen;
  Fenster.Knoepfe;
  Fenster.LageSetzen;
  Fenster.LeisteOrdnen(nil);
end;

procedure TBelegfenster.FormZeigen(Sender: TObject);
begin
  FensterSicher('beleg', FArt.Kuerzel);
  FensterSicher('artikelwahl', FArt.Kuerzel);
  FMindestZeilen := FArt.Textzeilen;
  KiKontextSetzen(Self, 'beleg', IntToStr(FKopf.Id));
  LageSetzen;
  Application.QueueAsyncCall(@LageNachziehen, 0);
  KlappenLesen;
  FelderFuellen;
  Gitter;
  Anordnen;
  SummenZeigen;
  FolgeKnopfe;
  Knoepfe;
  LeisteOrdnen(nil);
  KnopfleistenQuelle(Self, QBeleg, FArt.Kuerzel);
end;

procedure TBelegfenster.FormGeaendert(Sender: TObject);
begin
  if FRand <> nil then
    LeisteOrdnen(nil);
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
  if GridPos.EditorMode then
    GridPos.EditorMode := False;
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

procedure TBelegfenster.KopfAusMaske;
begin
  FKopf.Modulart := FArt.Kuerzel;
  FKopf.Bezeichnung := Trim(EditBezeichnung.Text);
  FKopf.Kopftext := MemoKopf.Text;
  FKopf.Fusstext := MemoFuss.Text;
  FKopf.Notiz := MemoNotiz.Text;
  FKopf.IhrZeichen := Trim(EditZeichen.Text);
  FKopf.Erfasst := Trim(EditDatum.Text);
  FKopf.BriefkopfAn := CheckBriefkopf.Checked;
  if FKopf.Gruppierung = '' then
    FKopf.Gruppierung := Trim(EditGruppe.Text);
end;

procedure TBelegfenster.AusgabeKlick(Sender: TObject);
var
  Vorlage: TDruckvorlage;
  Datei, Fehler, Meldung, Absender, Fusszeile: string;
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
    Datei := GetTempDir + 'planlos-' + FKopf.Nummer + '.pdf';
  Vorlage.LogoLinksMm := FKopf.LogoLinksMm;
  Vorlage.LogoObenMm := FKopf.LogoObenMm;
  if FKopf.BriefkopfAn and BriefkopfLesen(FKopf.BriefkopfId, Absender, Fusszeile) then
  begin
    if Absender <> '' then
      Vorlage.Absender := Absender;
    if Fusszeile <> '' then
      Vorlage.Fusszeile := Fusszeile;
    if (FKopf.LogoGrafikId <= 0) or
       not GrafikInhalt(FKopf.LogoGrafikId, Vorlage.GrafikArt, Vorlage.GrafikDaten) then
      GrafikVonBriefkopf(FKopf.BriefkopfId, Vorlage.GrafikArt, Vorlage.GrafikDaten);
  end
  else if not FKopf.BriefkopfAn then
  begin
    Vorlage.Absender := '';
    Vorlage.GrafikArt := '';
    Vorlage.GrafikDaten := '';
  end;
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
  if not ListenWahl('gruppierung', False, Id, QGruppierungBeleg, FArt.Kuerzel) then
    Exit;
  FKopf.Gruppierung := StammBezeichnung('gruppierung', Id);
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
  else if Ziel = EditBriefkopf then
    BriefkopfSuchen(nil)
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
  if GridPos.EditorMode then
    GridPos.EditorMode := False;
  PosTextSichern;
  OptionaleNachUnten;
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
  if GridPos.EditorMode then
    GridPos.EditorMode := False;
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
  if aCol = COpt then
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
