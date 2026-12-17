program leisten_spalt_pruefen;

{ Prüft nach dem Anzeigen, dass zwischen Beschriftung und Knopf
  wirklich Leistenfläche frei bleibt.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Graphics, SysUtils, ufenster,
  ustuecklistefenster, ubelegfenster;

type
  TMaler = class
    procedure Malen(Sender: TObject);
  end;

procedure TMaler.Malen(Sender: TObject);
begin
  if Sender is TPanel then
    with TPanel(Sender) do
    begin
      Canvas.Brush.Color := RGBToColor(0, 130, 132);
      Canvas.FillRect(ClientRect);
    end;
end;

function Paar(Leiste: TWinControl; const Name: string; Links, Breite: Integer;
  Rechts: Boolean): TButton;
var
  Schild: TLabel;
begin
  Schild := TLabel.Create(Leiste);
  Schild.Parent := Leiste;
  Schild.AutoSize := False;
  Schild.Caption := Name;
  Schild.SetBounds(Links, 0, Breite, 14);
  if Rechts then
    Schild.Anchors := [akTop, akRight];
  Result := TButton.Create(Leiste);
  Result.Parent := Leiste;
  Result.Caption := 'knopf';
  Result.SetBounds(Links, 16, Breite, 22);
  if Rechts then
    Result.Anchors := [akTop, akRight];
end;

var
  Form: TForm;
  Leiste, Oben: TPanel;
  Maler: TMaler;
  Bild: TBitmap;
  Png: TPortableNetworkGraphic;
  Datei: string;
  i, Luecke, Opt, Mwst, Summe, RandOben, RandUnten: Integer;
  Stueck: TStuecklisteFenster;
  Beleg: TBelegfenster;
  Farbe: TColor;
  Soll: Integer;

procedure BildSpeichern(Ziel: TForm; const Name: string);
begin
  Datei := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + Name;
  Bild := Ziel.GetFormImage;
  Png := TPortableNetworkGraphic.Create;
  try
    Png.Assign(Bild);
    Png.SaveToFile(Datei);
    WriteLn('Bild: ', Datei);
  finally
    Png.Free;
    Bild.Free;
  end;
end;

function Leistenfarbe(Ziel: TForm; X, Y: Integer): TColor;
var
  Aufnahme: TBitmap;
begin
  Aufnahme := Ziel.GetFormImage;
  try
    if (X < 0) or (Y < 0) or (X >= Aufnahme.Width) or (Y >= Aufnahme.Height) then
      Result := clNone
    else
      Result := Aufnahme.Canvas.Pixels[X, Y];
  finally
    Aufnahme.Free;
  end;
end;
begin
  Application.Initialize;
  Application.Scaled := True;
  Form := TForm.CreateNew(nil);
  Maler := TMaler.Create;
  try
    Form.Width := 420;
    Form.Height := 220;
    Form.Caption := 'Spaltprüfung';
    Leiste := TPanel.Create(Form);
    Leiste.Parent := Form;
    Leiste.Align := alBottom;
    Leiste.BevelOuter := bvNone;
    Leiste.Height := 40;
    Leiste.OnPaint := @Maler.Malen;
    TastenleisteKennzeichnen(Leiste);
    Oben := TPanel.Create(Form);
    Oben.Parent := Form;
    Oben.Align := alBottom;
    Oben.BevelOuter := bvNone;
    Oben.Height := 40;
    Oben.OnPaint := @Maler.Malen;
    TastenleisteKennzeichnen(Oben);
    Paar(Oben, 'F2', 8, 72, False);
    Paar(Oben, 'F6', 88, 72, False);
    Paar(Leiste, 'ESC', 8, 84, False);
    Paar(Leiste, 'F4', 112, 84, False);
    Paar(Leiste, 'Return', 220, 92, True);
    KnopfgruppenRichten(Leiste);
    Form.Show;
    Application.ProcessMessages;
    Form.Width := 560;
    Application.ProcessMessages;
    KnopfgruppenRichten(Leiste);
    KnopfgruppenRichten(Oben);
    Application.ProcessMessages;
    if Leiste.Top >= Oben.Top + Oben.Height then
      Luecke := Leiste.Top - (Oben.Top + Oben.Height)
    else
      Luecke := Oben.Top - (Leiste.Top + Leiste.Height);
    WriteLn('Leistenluecke=', Luecke, ' leiste=', Leiste.Top, ' oben=', Oben.Top);
    for i := 0 to Leiste.ControlCount - 1 do
      if Leiste.Controls[i] is TButton then
        WriteLn(Format('Knopf %s Top=%d Height=%d Left=%d Width=%d',
          [TButton(Leiste.Controls[i]).Caption, TButton(Leiste.Controls[i]).Top,
           TButton(Leiste.Controls[i]).Height, TButton(Leiste.Controls[i]).Left,
           TButton(Leiste.Controls[i]).Width]))
      else if Leiste.Controls[i] is TLabel then
        WriteLn(Format('Schild %s Top=%d Height=%d Left=%d Width=%d',
          [TLabel(Leiste.Controls[i]).Caption, TLabel(Leiste.Controls[i]).Top,
           TLabel(Leiste.Controls[i]).Height, TLabel(Leiste.Controls[i]).Left,
           TLabel(Leiste.Controls[i]).Width]));
    WriteLn('Spalt ok: ', LeistenSpaltOk(Leiste));
    { Das Anzeigen setzt das gemalte Leistenbild zurück, wenn keins
      gespeichert ist. Für das Prüfbild kommt es danach wieder hin,
      damit der Spalt die Leiste zeigt. }
    Leiste.OnPaint := @Maler.Malen;
    Oben.OnPaint := @Maler.Malen;
    Leiste.Invalidate;
    Oben.Invalidate;
    Application.ProcessMessages;
    BildSpeichern(Form, 'leisten-spalt.png');
    Farbe := Leistenfarbe(Form, 2, Oben.Top + Oben.Height - 1);
    WriteLn('Farbe oben=', Red(Farbe), ',', Green(Farbe), ',', Blue(Farbe));
    if (Abs(Red(Farbe) - 0) > 20) or (Abs(Green(Farbe) - 130) > 30) or
       (Abs(Blue(Farbe) - 132) > 30) then
    begin
      WriteLn('Die obere Leiste zeigt nicht die Leistenfarbe.');
      Halt(1);
    end;
    Farbe := Leistenfarbe(Form, 2, Leiste.Top);
    WriteLn('Farbe unten=', Red(Farbe), ',', Green(Farbe), ',', Blue(Farbe));
    if (Abs(Red(Farbe) - 0) > 20) or (Abs(Green(Farbe) - 130) > 30) or
       (Abs(Blue(Farbe) - 132) > 30) then
    begin
      WriteLn('Zwischen den Leisten liegt keine Leiste.');
      Halt(1);
    end;
    if not LeistenSpaltOk(Leiste) or not LeistenSpaltOk(Oben) or (Luecke <> 0) then
    begin
      WriteLn('Der Spalt zwischen Beschriftung und Knopf fehlt.');
      Halt(1);
    end;
    Stueck := TStuecklisteFenster.Create(Application);
    try
      Stueck.Show;
      Application.ProcessMessages;
      Stueck.Width := 760;
      Application.ProcessMessages;
      WriteLn(Format('Abbrechen Top=%d Width=%d',
        [Stueck.ButtonAbbrechen.Top, Stueck.ButtonAbbrechen.Width]));
      WriteLn(Format('Hoch Top=%d Width=%d Caption=%s',
        [Stueck.ButtonHoch.Top, Stueck.ButtonHoch.Width, Stueck.ButtonHoch.Caption]));
      WriteLn(Format('Runter Top=%d Width=%d Caption=%s',
        [Stueck.ButtonRunter.Top, Stueck.ButtonRunter.Width,
         Stueck.ButtonRunter.Caption]));
      Luecke := Stueck.PanelKnopf.Top -
        (Stueck.PanelZeile.Top + Stueck.PanelZeile.Height);
      WriteLn('Stueckluecke=', Luecke,
        ' AbstandOben=', Stueck.PanelZeile.BorderSpacing.Top,
        ' AbstandUnten=', Stueck.PanelKnopf.BorderSpacing.Top);
      if (Stueck.PanelZeile.BorderSpacing.Top < 1) or
         (Stueck.PanelKnopf.BorderSpacing.Top <> 0) then
      begin
        WriteLn('Der Abstand über der oberen Leiste oder zwischen den Leisten stimmt nicht.');
        Halt(1);
      end;
      Stueck.PanelZeile.OnPaint := @Maler.Malen;
      Stueck.PanelKnopf.OnPaint := @Maler.Malen;
      Stueck.PanelZeile.Invalidate;
      Stueck.PanelKnopf.Invalidate;
      Application.ProcessMessages;
      BildSpeichern(Stueck, 'stueckliste-leisten.png');
      Soll := Stueck.Scale96ToForm(77);
      WriteLn('Sollbreite=', Soll);
      if (Stueck.ButtonHoch.Top <> Stueck.ButtonAbbrechen.Top) or
         (Stueck.ButtonRunter.Top <> Stueck.ButtonAbbrechen.Top) or
         (Stueck.ButtonHoch.Width > Soll) or
         (Stueck.ButtonRunter.Width > Soll) or
         (Stueck.ButtonAbbrechen.Width > Soll) or
         (Stueck.ButtonNeu.Width > Soll) or
         (Luecke <> 0) or
         (Stueck.ButtonHoch.Caption <> 'nach oben') or
         (Stueck.ButtonRunter.Caption <> 'nach unten') or
         (fsBold in Stueck.ButtonHoch.Font.Style) or
         not LeistenSpaltOk(Stueck.PanelKnopf) or
         not LeistenSpaltOk(Stueck.PanelZeile) or
         (Stueck.ButtonNeu.Left <> Stueck.ButtonAbbrechen.Left) or
         (Stueck.ButtonLoeschen.Left + Stueck.ButtonLoeschen.Width <>
          Stueck.ButtonSpeichern.Left + Stueck.ButtonSpeichern.Width) or
         (Abs((Stueck.ButtonHoch.Left + Stueck.ButtonRunter.Left +
           Stueck.ButtonRunter.Width) div 2 -
           (Stueck.ButtonAendern.Left + Stueck.ButtonAendern.Width div 2)) > 2) then
      begin
        WriteLn('Die Stückliste-Leisten stimmen nicht.');
        Halt(1);
      end;
    finally
      Stueck.Free;
    end;
    Beleg := TBelegfenster.Create(Application);
    try
      Beleg.Show;
      Application.ProcessMessages;
      Beleg.Width := 785;
      Application.ProcessMessages;
      WriteLn(Format('Beleg abbrechen Top=%d Width=%d speichern=%d',
        [Beleg.ButtonAbbrechen.Top, Beleg.ButtonAbbrechen.Width,
         Beleg.ButtonSpeichern.Width]));
      WriteLn(Format('Beleg hoch Top=%d Width=%d Left=%d',
        [Beleg.ButtonHoch.Top, Beleg.ButtonHoch.Width, Beleg.ButtonHoch.Left]));
      WriteLn(Format('Beleg runter Top=%d Width=%d Left=%d',
        [Beleg.ButtonRunter.Top, Beleg.ButtonRunter.Width, Beleg.ButtonRunter.Left]));
      WriteLn(Format('Beleg neu Left=%d loeschen Left=%d breite=%d',
        [Beleg.ButtonNeu.Left, Beleg.ButtonLoeschen.Left, Beleg.PanelLeiste.ClientWidth]));
      Luecke := Beleg.PanelSchieben.Top -
        (Beleg.PanelLeiste.Top + Beleg.PanelLeiste.Height);
      if Luecke < 0 then
        Luecke := Beleg.PanelLeiste.Top -
          (Beleg.PanelSchieben.Top + Beleg.PanelSchieben.Height);
      WriteLn('Belegluecke=', Luecke);
      RandOben := Beleg.LabelF8.Top;
      RandUnten := Beleg.PanelSchieben.ClientHeight -
        (Beleg.ButtonSpeichern.Top + Beleg.ButtonSpeichern.Height);
      WriteLn('RandOben=', RandOben, ' RandUnten=', RandUnten);
      Beleg.PanelMitte.Visible := True;
      Beleg.PanelMitte.Align := alClient;
      Beleg.GridPos.Visible := True;
      Beleg.PanelLeiste.OnPaint := @Maler.Malen;
      Beleg.PanelSchieben.OnPaint := @Maler.Malen;
      Beleg.PanelLeiste.Invalidate;
      Beleg.PanelSchieben.Invalidate;
      Application.ProcessMessages;
      BildSpeichern(Beleg, 'beleg-leisten.png');
      Soll := Beleg.Scale96ToForm(77);
      Opt := -1;
      Mwst := -1;
      Summe := -1;
      for i := 0 to Beleg.GridPos.ColCount - 1 do
      begin
        if Beleg.GridPos.Cells[i, 0] = 'Opt.' then
          Opt := i;
        if Beleg.GridPos.Cells[i, 0] = 'MwSt' then
          Mwst := i;
        if Beleg.GridPos.Cells[i, 0] = 'Summe' then
          Summe := i;
      end;
      WriteLn('Opt=', Opt, ' MwSt=', Mwst, ' Summe=', Summe,
        ' OptBreite=', Beleg.GridPos.ColWidths[Opt]);
      if (Beleg.ButtonAbbrechen.Parent <> Beleg.PanelSchieben) or
         (Beleg.ButtonSpeichern.Parent <> Beleg.PanelSchieben) or
         (Beleg.ButtonNeu.Parent <> Beleg.PanelLeiste) or
         (Beleg.ButtonHoch.Top <> Beleg.ButtonRunter.Top) or
         (Beleg.ButtonHoch.Top <> Beleg.ButtonAbbrechen.Top) or
         (Beleg.ButtonHoch.Width > Soll) or (Beleg.ButtonRunter.Width > Soll) or
         (Beleg.ButtonAbbrechen.Width > Soll) or (Beleg.ButtonSpeichern.Width > Soll) or
         (Beleg.ButtonNeu.Width > Soll) or (Luecke <> 0) or
         (Beleg.ButtonNeu.Left <> Beleg.ButtonAbbrechen.Left) or
         (Beleg.ButtonLoeschen.Left + Beleg.ButtonLoeschen.Width <>
          Beleg.ButtonSpeichern.Left + Beleg.ButtonSpeichern.Width) or
         (Beleg.ButtonHoch.Left <> Beleg.ButtonSuchen.Left) or
         (Beleg.ButtonRunter.Left <> Beleg.ButtonKopieren.Left) or
         (Beleg.ButtonRunter.Left < Beleg.ButtonHoch.Left + Beleg.ButtonHoch.Width) or
         (Beleg.ButtonSpeichern.Left < Beleg.ButtonRunter.Left + Beleg.ButtonRunter.Width) or
         (Opt <> Mwst + 1) or (Summe <> Opt + 1) or
         (Beleg.GridPos.ColWidths[Opt] < 24) or
         not LeistenSpaltOk(Beleg.PanelLeiste) or
         not LeistenSpaltOk(Beleg.PanelSchieben) or
         (RandUnten < RandOben) then
      begin
        WriteLn('Die Beleg-Leisten stimmen nicht.');
        Halt(1);
      end;
    finally
      Beleg.Free;
    end;
    WriteLn('OK');
  finally
    Form.Free;
    Maler.Free;
  end;
end.
