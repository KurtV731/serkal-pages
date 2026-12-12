# SerKal Website – Entwicklerhandbuch

Stand: 12.12.2026

## Zuständigkeit und Arbeitsstand

- Website und öffentliche Downloads: `KurtV731/serkal-pages`, Zweig `main`, Veröffentlichungsordner `up`.
- Aktuelle Aufträge stehen am [Schwarzen Brett](https://github.com/KurtV731/serkal_desktop/blob/main/1%20docs/schwarzes_brett.md). Die [Website-Kurzübergabe](website-uebergabe-2026-11-20.md) ergänzt dieses Handbuch.
- Der CE betreut die App- und Desktop-Fachlogik. Der Installer baut und signiert die Pakete und betreut die Windows-Protokollregistrierung. HASA liegt in einem eigenen Repository.
- Vor Änderungen die aktuelle Datei aus GitHub holen. GitHub-Stand, lokale Dateien, Upload und öffentlich geprüften Stand ausdrücklich auseinanderhalten.

## Seiten und Navigation

- Die kanonischen Startseiten sind `/index.html` und `/index-en.html`. `/` ist der deutsche Einstieg per Weiterleitung.
- Die sieben Hauptpunkte stehen oben und unten: Start, Download, Hilfe, FAQ, Über, Rechtliches, Werkstatt. DE und EN verwenden entsprechende Zielseiten und dieselbe Struktur.
- Gemeinsame Gestaltung über `up/serkal-shell.css`. Im Kopf bleiben SerKal-, ChatGPT- und TMDB-Logo aus `/icon/logo/` sowie die Sprachumschaltung. In der Fußzeile stehen direkte Links zu Impressum und Datenschutz.
- Inhalte und Links in beiden Sprachen pflegen. Bei Änderungen Navigation, Sprachwechsel, Rückwege und Mobilansicht prüfen.
- `/start` ist der Aufruf für das installierte Windows-Programm über `serkal://start/`. Die Browser-Rückkehr gehört zur Komfortfunktion dieser Brücke.

## Installationsseiten, Downloads und Veröffentlichung

- Die Installationsseiten sind `/serkal-installieren.html` und `/install-serkal.html`. Dateien und Prüfsummen liegen unter `up/dl` und sind öffentlich unter `/dl/` mit Dateinamen erreichbar. Alte Downloadadressen richten sich nach den Regeln in `up/.htaccess`.
- Die Windows-Installationshilfe steht unter `/installation.html` und `/installation-en.html`. Der öffentliche Download für Windows ist das Squirrel-Setup `serkal-desktop.exe`. Es installiert für das aktuelle Windows-Konto ohne Zielordnerdialog. Die Hilfe beschreibt ein manuell gestartetes Setup für spätere Updates.
- Prüfsummen und Freigabe prüfen, bevor Installationsdateien veröffentlicht werden. Windows-Installer, Website-APK und Play-Test sind getrennte Veröffentlichungen.
- Auf Kurts PC liegt die Website unter `C:\ppd\serkal\serkal-pages`. `PULL-PD.BAT` prüft den Arbeitsbaum, holt Git und Git LFS, prüft die Installationsdateien und synchronisiert `up` per WinSCP nach `/serkal.de/`. `NUR-WEBSITE-HOCHLADEN.BAT` lädt den lokalen Stand ohne Pull hoch.
- Bei blockiertem Pull zuerst die lokalen Änderungen ermitteln. Für einen freigegebenen Einzelupload die betreffende Datei aus dem geprüften Commit gezielt per WinSCP übertragen. Schlüssel, Tokens und Inhalte aus `up/privat` gehören weder in Git noch in einen allgemeinen Website-Upload.
- Nach dem Upload die betroffenen öffentlichen URLs sowie bei Bedarf Downloads, Prüfsummen, Sitemap, Weiterleitungen und Sicherheits-Header prüfen. Die Google-Bestätigungsdatei `up/google911c81a59d3d0a4d.html` mit ihrem Namen und Inhalt erhalten.

## Hilfe und Diagnose

- Die App-Hilfe liegt unter `/serkal-app-hilfe.html` und `/serkal-app-help.html`. Sie erklärt die Bedienung direkt, trägt `noindex` und bleibt außerhalb der Sitemap. Die öffentliche Hilfe und FAQ haben eigene Seiten.
- Wenn der zentrale TMDB-Zugang angeboten wird, stellt SerKal den erforderlichen Schlüssel bereit. Ein eigener API-Key ist optional. Die gesonderten Anleitungen stehen unter `/tmdb-hilfe.html` und `/tmdb-help.html`. Google-Kalender-Hilfe steht unter `/google-kalender-hilfe.html` und `/google-calendar-help.html`. Endnutzer brauchen dafür keine eigene Google-Cloud-Konfiguration.
- `up/serkal-diagnose.php` nimmt bewusst gesendete Berichte entgegen. Kurze Berichte stehen im Mailtext, lange werden als TXT angehängt. Eine freiwillige Antwortadresse setzt den Antwortempfänger. HTTP 202 belegt die Annahme durch den Mailtransport. Die tatsächliche Zustellung, der Anhang und die Antwortadresse werden im Support-Postfach geprüft.
- Android-Meilensteine mit Quellstand und tatsächlichen Testergebnissen in der [Entwicklungschronik](werkstatt/serkal-android-entwicklung.md) dokumentieren. Interne Testbauten und öffentliche Fassungen eindeutig kennzeichnen.

## Google Search Console und alte Adressen

- Die Sitemap enthält die gewünschten öffentlichen Zielseiten mit ihren kanonischen Adressen. Interne Links führen direkt dorthin.
- Eine alte Adresse mit gleichwertigem Nachfolger erhält bei Bedarf eine 301-Weiterleitung. Dauerhaft entfernte Inhalte ohne Ersatz dürfen 404 oder 410 liefern. Ein Eintrag in der Search Console dokumentiert den Google bekannten Zustand. Bei älterem Crawl-Datum zuerst die Live-Antwort und danach den Bericht vergleichen.
- Die fünf Adressen vom 08.12.2026 lieferten beim Live-Abruf: `/index-en.html` und `/index-en` jeweils 200, `/skdevhmb/` und `/helpfordevelopement.the.half.mailbox/sk25/sk25-index.html` jeweils 410, `/download/doku.pdf` 404. Der Server meldete für `/index-en` per Inhaltsaushandlung `Content-Location: index-en.html`. Die eingecheckten Regeln sehen für diesen Alias 301 und für das alte PDF 410 vor. Vor Änderungen zuerst die wirksame Serverkonfiguration prüfen.
