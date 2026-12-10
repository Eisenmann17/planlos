program leisten_spalt_pruefen;

{ Prüft nach dem Anzeigen, dass zwischen Beschriftung und Knopf
  wirklich Leistenfläche frei bleibt.
  Copyright (C) 2026 Günther Stadtler
  Lizenz: GNU GPL, Version 3. Text in der Datei LICENSE. }

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Graphics, SysUtils, ufenster,
  ustuecklistefenster;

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
  i, Luecke: Integer;
  Stueck: TStuecklisteFenster;
  Farbe: TColor;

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
      if (Stueck.ButtonHoch.Top <> Stueck.ButtonAbbrechen.Top) or
         (Stueck.ButtonRunter.Top <> Stueck.ButtonAbbrechen.Top) or
         (Abs(Stueck.ButtonHoch.Width - Stueck.ButtonAbbrechen.Width) > 1) or
         (Abs(Stueck.ButtonRunter.Width - Stueck.ButtonAbbrechen.Width) > 1) or
         (Luecke <> 0) or
         (Stueck.ButtonHoch.Caption <> 'nach oben') or
         (Stueck.ButtonRunter.Caption <> 'nach unten') or
         (fsBold in Stueck.ButtonHoch.Font.Style) or
         not LeistenSpaltOk(Stueck.PanelKnopf) or
         not LeistenSpaltOk(Stueck.PanelZeile) then
      begin
        WriteLn('Die Stückliste-Leisten stimmen nicht.');
        Halt(1);
      end;
    finally
      Stueck.Free;
    end;
    WriteLn('OK');
  finally
    Form.Free;
    Maler.Free;
  end;
end.
