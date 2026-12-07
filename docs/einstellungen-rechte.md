# Einstellungen und Rechte

Stand: v0.25.0. Die Quellen stehen in docs/einstellungen-quellen.md.

Paket 2 ist seit v0.25.0 im Programm. Schema 25 sichert vorher
nach `sicherung/planlos-vor-<alte Version>-…sqlite`.

Ein Benutzer hat einen Status: aktiv, gesperrt oder ausgeschieden.
Gesperrte und ausgeschiedene Benutzer können sich nicht anmelden.
Benutzer werden nicht gelöscht, damit alte Belege ihren Bearbeiter
behalten.

Ein Benutzer kann mehrere Rollen haben. Die Rechte werden
zusammengezählt: was eine Rolle erlaubt, bleibt erlaubt. Die Rollen
sind Datensätze. Unter Stammdaten, Benutzer und Rollen, legt nur
Admin weitere an, zum Beispiel Werkstatt oder Buchhaltung.

Vorgegeben sind Admin, DBAdmin, Verkäufer, Einkäufer und Benutzer.
Der bestehende Benutzer Admin trägt die Rolle Admin. DBAdmin pflegt
die Datenbank, die SQL-Felder und Sicherungen und legt Artikel- sowie
Stücklistengruppen an, aber keine Benutzer und Rechte. Der Verkäufer
arbeitet mit Kunden, Angebot, Auftragsbestätigung und Rechnung.
Sein Einkaufspreis ist ausgegraut. Der Einkäufer arbeitet mit
Lieferanten, Bestellung und dem Artikelstamm. Lieferschein, Anfrage,
Wareneingang und ein eigenes Lager gibt es noch nicht als Belegart.
Die Grundrolle Benutzer sieht und druckt, stellt die eigenen Fenster
ein und löscht nichts.

Ein Recht gilt je Rolle und je Belegart oder Quelle. Es kennt ansehen,
neu, ändern, kopieren, löschen und drucken. Ein Feldrecht kann einen
Knopf oder ein Feld auf sichtbar, ausgegraut oder unsichtbar begrenzen.
Die Einstellung zeichnet das Fenster, das Recht nimmt nur weg. Fehlt
das Recht, wird der Knopf ausgegraut, nicht entfernt. Eine Änderung
gilt ab der nächsten Anmeldung.

Stand vorher, v0.24.0: Die Quellen stehen in docs/einstellungen-quellen.md.
Die Tabellen fenstereinstellung und fensterelement gibt es nicht mehr.
Ein Satz ist Quelle plus Belegart plus Benutzer. Paket 2 setzt später
auf diese Sätze auf: ein Recht kann Neu, Ändern, Kopieren und Löschen
nur noch abschalten, nicht einschalten. Das Abfragefeld ist nur für
den Administrator änderbar, sonst ausgegraut.

v0.24.1: Strg+F6 im Hauptfenster öffnet Allgemein (Kaskadier-Abstand).
Die Berechnungsart ist eine Standardliste mit Neu, Kopieren, Ändern und
Löschen. Artikel aussuchen und Stückliste aussuchen schalten ihre
Knöpfe und Spalten (Einheit, EK, VK, Positionstext, Gruppe) über
sichtbar, ausgegraut und unsichtbar.

Seit v0.23.0:
Die acht Punkte unten sind entschieden. Punkt 1 (eine Zeile
Artikel aussuchen je Belegart) gilt seit v0.23.0 nicht mehr:
die Aussuch-Einstellungen gehören zur Artikelgruppe.
Paket 2 und 3 bleiben Plan und setzen auf die drei Orte auf.

## Drei Orte ab v0.23.0

Es gibt drei Einstellungsorte. Jeder Eintrag ist eine Zeile.

| Ort | Zeile | Strg+F6 öffnet |
| --- | --- | --- |
| Belegart | eine Zeile in `modulart` | im Beleg diese Belegart |
| Artikelgruppe | die vorhandene Maske | in Artikel aussuchen die gewählte Gruppe |
| Stücklistengruppe | eine Zeile in `stuecklistengruppe` | in der Stückliste die gewählte Gruppe |

Die Belegart ist das Gehirn des Belegs: Bereiche, Klappzustand,
Fensterort und -größe, Textzeilen, MwSt, Druckvorlage, Empfänger
und die Befehle Neu, Kopieren, Ändern, Löschen, Suchen, Speichern,
Ausgabe. Das Hauptfenster hat keine eigenen Einstellungen.

Die Stücklistengruppe trägt die Schalter für Gewicht und Stunden
und ob die enthaltenen Artikel im Beleg und im Ausdruck stehen.
Die Artikelgruppe behält ihre bisherige Maske. Strg+F6 dort öffnet
genau diese Gruppe.

Fenstergrößen: die des Belegs liegt auf der Belegart, weil ein
Belegfenster immer zu einer Belegart gehört. Die Aussuchfenster
zeigen mehrere Gruppen nacheinander in demselben Fenster, deshalb
bleibt ihre Größe vorerst an `fenstereinstellung`. Eine Größe je
Gruppe würde das Fenster bei jedem Gruppenwechsel springen lassen.

`fenstereinstellung` und `fensterelement` bleiben. Suche,
Datenbankpflege, Nachschlage und die Knopf-Sichtbarkeit lesen sie
noch. Vor dem Umbau kopiert Schema 23 die Beleg-Werte (Lage, wenn
gespeichert, Textzeilen, Klappzustand) auf die Belegart und die
Stücklisten-Schalter auf jede Stücklistengruppe. Sicherung
`planlos-vor-23`. Die alten Zeilen werden nicht gelöscht, damit
nichts verloren geht, was der neue Ort noch nicht abbildet.

Paket 2 (Rechte) soll später an diesen drei Orten ansetzen: ein
Recht nimmt weg, es blendet nichts wieder ein. Was hier fehlt, ist
im Bericht zu v0.23.0 genannt.

Zwei Dinge bleiben getrennt. Die Einstellung sagt, wie ein Fenster
aussieht. Das Recht sagt, was eine Person tun darf. Beim Öffnen eines
Belegs gilt zuerst die Einstellung, danach das Recht. Was das Recht
verbietet, kann die Einstellung nicht erlauben.

## Was schon da ist

Die Tabelle `fenstereinstellung` merkt sich ein Fenster zusammen mit
einem Aufrufkontext. Der Kontext ist heute meist die Belegart, also
Angebot, Rechnung oder Bestellung. Gespeichert werden Lage, Größe,
Spalten und, seit dem Artikel-Paket, welche Knöpfe sichtbar sind.
Strg+F6 speichert die Stellung aus dem offenen Fenster. Alt+F6 ist die
Verwaltungsansicht für den Administrator.

Die Tabelle `recht` hängt an einer Rolle und an einer Belegart. Sie
kennt sehen, anlegen, ändern, löschen, drucken und kopieren. Dieselbe
Idee gibt es für Stammdaten in `maskenrecht`. Die drei mitgelieferten
Rollen gelten bisher für alle Belegarten gleich. Bei jedem Klick fragt
das Programm die Datenbank neu.

Die Belegart selbst kann eine Funktion für alle abschalten, zum
Beispiel „diesen Beleg darf niemand löschen“. Das ist keine Rolle.

## Die Einstellungsmaske

Jedes Fenster bekommt einen eigenen Reiter: Beleg, Artikel aussuchen,
Suche, und die weiteren Fenster, die man aus einem Beleg öffnet.

Auf dem Reiter liegen die Schalter möglichst dort, wo das Element im
echten Fenster sitzt. Der Knopf „Löschen“ wird also unten bei den
Knöpfen eingestellt, nicht in einer alphabetischen Liste weit weg.

Aufgerufen wird das aus dem Fenster, das gerade offen ist. Strg+F6
bleibt der Aufruf für alle. Alt+F6 bleibt dem Administrator vorbehalten.

Ein Element kann drei Zustände haben:

- sichtbar
- unsichtbar
- ausgegraut, also zu sehen, aber nicht benutzbar

Das gilt für Knöpfe und Felder. Die KI-Zeile ist zusätzlich
aufklappbar: sie kann zu sein und sich auf- und zuklappen lassen.

Die Sätze liegen weiter in `fenstereinstellung`. Eine Zeile bleibt der
Kopf: welches Fenster, welche Belegart, Lage und Größe. Die einzelnen
Elemente kommen in eine kleine Tochtertabelle, ein Element je Zeile,
mit dem Zustand sichtbar, unsichtbar oder ausgegraut. Die heutige
Knopfzeile `knoepfe` geht in diese Tabelle über. Dafür gibt es eine
Migration mit Sicherung, wie bisher: Schemaversion hoch, vorher eine
Kopie `planlos-vor-…`.

## Wann die Sätze entstehen

Vorschlag: eine Zeile „Artikel aussuchen“ je Belegart, egal ob man
über F2 oder über Suchen hinkommt. Der Aufrufkontext ist die Belegart,
nicht der Knopf.

| Fenster | Aufrufkontext | Bedeutung |
| --- | --- | --- |
| Beleg | angebot | das Angebotsfenster |
| Artikel aussuchen | Artikelgruppe | ab v0.23.0 die Gruppe, nicht mehr die Belegart |
| Artikel aussuchen | (leer) | Aufruf ohne gewählte Gruppe |

Eine zweite Zeile nur dort, wo das Fenster wirklich anders ist. Der
Aufruf aus den Stammdaten hat keine Belegart, deshalb bleibt der
Kontext leer.

Die Zeilen entstehen, sobald eine Belegart angelegt wird. Sie werden
von einer Vorlage kopiert, zum Beispiel vom Angebot oder von einem
neutralen Satz. Ein einzelner neuer Beleg, also eine konkrete
Rechnung, bekommt keine eigenen Einstellungen. Fehlt bei einem alten
Bestand eine Zeile, wird sie beim ersten Öffnen einmal von der
Vorlage angelegt.

## Rechte

Die Tabelle `recht` bleibt die eine Stelle. Neu ist, dass jede Rolle
je Belegart eigene Haken bekommt. Ein Einkäufer darf Bestellungen
anlegen und damit Geld ausgeben. Ein Verkäufer darf Rechnungen
schreiben. Beide dürfen nicht automatisch alles, was die andere Rolle
darf.

Beim Anmelden liest das Programm die Rechte dieser Rolle einmal und
behält sie bis zum Abmelden. Ein Klick fragt die Datenbank nicht
mehr danach.

Beim Öffnen eines Belegs:

1. Die Einstellung zeichnet das Fenster: sichtbar, unsichtbar, ausgegraut.
2. Das Recht geht darüber. Eine Aktion, die die Rolle nicht hat, wird
   unbenutzbar, auch wenn die Einstellung sie sichtbar haben will.

Vorschlag dazu: das Recht nimmt weg, es blendet nichts wieder ein.
Was die Firma in der Einstellung versteckt hat, bleibt versteckt.

## Drei Pakete

1. **Sichtbarkeit.** Reiter je Fenster, Schalter an der Stelle des
   Elements, die drei Zustände, Tochtertabelle, Sätze beim Anlegen
   einer Belegart. Noch ohne neue Rollen.
2. **Rechte.** Rollen feiner je Belegart und Aktion, Laden beim
   Anmelden, Vorhalten in der Sitzung. Die Maske dafür ist eine
   Tabelle: Zeilen sind Rollen, Spalten sind Belegart und Aktion.
3. **Zusammenspiel.** Beim Öffnen erst Einstellung, dann Recht.
   Die KI-Zeile wird sichtbar und aufklappbar. Stammdaten folgen
   demselben Muster, wenn Paket 2 sich bewährt hat.

## Entscheidungen

Günther hat alle acht Punkte mit Ja beantwortet.

1. Eine Zeile „Artikel aussuchen“ je Belegart, unabhängig vom Knopf.
   Der Aufruf aus den Stammdaten bekommt einen eigenen Satz mit leerem
   Kontext.
2. Eine konkrete Rechnung bekommt keine eigenen Einstellungen, nur
   ihre Belegart.
3. Das Recht nimmt eine erlaubte Ansicht weg. Es blendet nichts wieder
   ein, was die Einstellung versteckt hat.
4. Fehlt das Recht, wird der Knopf ausgegraut, nicht entfernt.
5. Die KI-Zeile ist vorerst nur ein Platz, im Beleg und in der
   Artikelmaske.
6. „Geld ausgeben“ ist das Anlegen einer Bestellung. Dafür gibt es
   kein eigenes Recht.
7. Zuerst die Belege. Stammdaten folgen später.
8. Eine Rechteänderung gilt ab der nächsten Anmeldung.
