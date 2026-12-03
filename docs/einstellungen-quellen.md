# Quellen der Einstellungen

Stand: v0.24.0. Jede Aufrufstelle einer Liste oder Maske hat eine
feste Nummer, die Quelle. Der Datensatz dazu ist Quelle plus Belegart
plus Benutzer. Außerhalb einer Belegart heißt die Belegart
`hauptfenster`.

Fehlt der Satz beim Öffnen, legt das Programm ihn an (Kopie des
Admin-Satzes) und zeigt das Einstellungsfenster. Bricht man dort ab,
geht die Liste wieder zu. Die Migration legt für jede Quelle einen
Satz für den Benutzer Admin und die Belegart hauptfenster an.

| Quelle | Name | Aufruf | Typ |
| --- | --- | --- | --- |
| 1 | Kunde, Hauptfenster | Menü und F4 im Hauptfenster | Kontaktliste |
| 2 | Lieferant, Hauptfenster | Menü im Hauptfenster | Kontaktliste |
| 3 | Kontakt, Hauptfenster | Menü im Hauptfenster | Kontaktliste |
| 4 | Mitarbeiter, Hauptfenster | Menü im Hauptfenster | Kontaktliste |
| 5 | Artikel, Hauptfenster | Menü im Hauptfenster | Standardliste |
| 6 | Artikelgruppe, Hauptfenster | Menü im Hauptfenster | Standardliste |
| 7 | Einheit, Hauptfenster | Menü im Hauptfenster | Standardliste, einfache Maske |
| 8 | Kategorie, Hauptfenster | Menü im Hauptfenster | Standardliste, einfache Maske |
| 9 | Gruppierung, Hauptfenster | Menü im Hauptfenster | Standardliste, einfache Maske |
| 10 | Stücklistengruppe, Hauptfenster | Menü im Hauptfenster | Standardliste |
| 11 | Projektstamm, Hauptfenster | Menü im Hauptfenster | Standardliste |
| 12 | Textbaustein, Hauptfenster | Menü im Hauptfenster | Standardliste |
| 13 | Belegart, Hauptfenster | Menü im Hauptfenster | Standardliste, die Maske ist das große Belegartfenster |
| 14 | Kunde im Projekt | Projektmaske | Kontaktliste |
| 15 | Gruppierung im Projekt | Projektmaske | Standardliste |
| 16 | Mitarbeiter im Projekt | Projektmaske | Kontaktliste |
| 17 | Artikelgruppe im Artikel | Artikelmaske | Standardliste |
| 18 | Einheit im Artikel | Artikelmaske | Standardliste |
| 19 | Lieferant im Artikel | Artikelmaske | Kontaktliste |
| 20 | Berechnungsart | Stammdaten und Artikelgruppe | Standardliste, Neu/Kopieren/Ändern/Löschen. Feldbezeichnungen: Menge, EK, Aufschlag |
| 21 | Einheit in der Artikelgruppe | Artikelgruppe | Standardliste |
| 22 | Lieferant in der Artikelgruppe | Artikelgruppe | Kontaktliste |
| 23 | Projekt im Beleg | Beleg | Standardliste |
| 24 | Empfänger im Beleg | Beleg | Kontaktliste |
| 25 | Gruppierung im Beleg | Beleg | Standardliste |
| 26 | Bearbeiter im Beleg | Beleg | Kontaktliste |
| 27 | Textbaustein im Beleg | Beleg | Standardliste |
| 28 | Einheit in der Stückliste | Stückliste | Standardliste |
| 29 | Stücklistengruppe in der Stückliste | Stückliste pflegen | Standardliste |
| 30 | Belegart im Textbaustein | Textbaustein | Standardliste |
| 31 | Benutzer im Textbaustein | Textbaustein | Standardliste |
| 40 | Belegfenster | Beleg | Sondermaske, Einstellung bleibt das Belegartfenster |
| 41 | Artikelmaske | Artikel ändern | Sondermaske |
| 42 | Maske Artikelgruppe | Gruppe anlegen | Ausnahme: richtet sich nach der Gruppe |
| 43 | Stücklistenmaske | Stückliste ändern | Sondermaske |
| 44 | Maske Stücklistengruppe | Gruppe pflegen | Ausnahme: richtet sich nach der Gruppe |
| 45 | Artikel aussuchen | Beleg und Stammdaten | eigenes Fenster, nicht die Artikelgruppe |
| 46 | Stückliste aussuchen | Beleg | eigenes Fenster, nicht die Stücklistengruppe |
| 47 | Briefkopf | Wartung | Sondermaske |
| 48 | Grafik | Wartung | Sondermaske |
| 49 | Datenbankpflege | Wartung | Sondermaske |
| 50 | Kontaktmaske | Kunde, Lieferant, Mitarbeiter | Kontaktmaske, Kategorie beim Ändern fest |
| 51 | Einfache Nachschlagemaske | Einheit, Kategorie | einfache Maske, ein Wort |
| 52 | Projektmaske | Projektstamm | Sondermaske |
| 53 | Textbausteinmaske | Textbaustein | Sondermaske |
| 54 | Allgemein | Strg+F6 im Hauptfenster | Abstand der Kaskade nach rechts und unten |

Die Konstanten stehen in `src/ueinstellung.pas`.

Kontaktlisten filtern die Standardliste über die Kategorie. Einfache
Masken pflegen ein Wort. Die Belegart legt der Benutzer an; die
Quellnummern stehen fest im Programm.

Zukunft, nicht gebaut: der Import einer exportierten Belegart braucht
neue Beleg-IDs, damit zwei Installationen sich nicht in die Quere kommen.
