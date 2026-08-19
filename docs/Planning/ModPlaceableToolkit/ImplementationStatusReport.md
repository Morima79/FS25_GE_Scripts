# ModPlaceableToolkit – Implementations-Statusbericht

Stand: 2026-08-19

## Kurzfazit

Geschlossene gerichtete Zaunabschnitte werden ausdrücklich erkannt und als `Zaunabs. ### (geschlossen)` dargestellt. `Open/Close Fence at Point` teilt einen ausgewählten normalen Joint ohne XML-Schreibzugriff in zwei deckungsgleiche Randpunkte oder schliesst eine unveränderte temporäre Öffnung wieder. Start und Ende derselben dauerhaft offenen mehrsegmentigen Serie dürfen horizontal einschnappen und den Ring beim anschliessenden Speichern schliessen. Gate-Joints und Stallzäune bleiben für das Öffnen ausgeschlossen. Das automatische Zusammenführen wird bereits in der Vorschau sichtbar, prüft die 0,5-m-Toleranz nur in X/Z und übernimmt beim Snap alle XYZ-Koordinaten des Zielpunkts. Es unterstützt starre Gates am Start oder Ende einer echten mehrsegmentigen Serie desselben Fence-Placeables und verschiebt beim Einrasten Gate, Partnerpunkt und innere Anschlussseite translationsgleich. Zwei direkt verbundene Gates bleiben dabei in einer gemeinsamen Serie als getrennte vollständige `gate_###`-Einheiten erhalten; ihr gemeinsamer XML-Joint verwendet zwei deckungsgleiche gate-lokale Handles. Isolierte, überlagerte sowie fremde Einsegment-Gates bleiben getrennt. Fixtures decken den Berechnungskern einschliesslich offener und geschlossener Doppel-Gate-Serien ab; die Doppel-Gate-Nacharbeit benötigt nach dem real beobachteten `[LOCKED]`-Neuaufbau eine erneute GE-Abnahme.

Das letzte `uniqueId`-Thema aus den Verbesserungsvorschlägen ist umgesetzt und mit T74 im GE bestätigt. Beim Konvertieren wird eine generierte `placeable<Hash>`-ID auf das von `Add Placeable` verwendete Schema `preplaced_<Name>_0<Hash>` umgestellt; der abschliessende 32-stellige Hash bleibt als stabile Identität erhalten. `Import Savegame` ordnet alle generierten `placeable...`- und `preplaced_...`-Varianten anhand dieses Hashes zu, während benutzerdefinierte IDs ohne diese Präfixe weiterhin exakt verglichen werden. Mehrdeutige Hashes markieren bereits beim Cache-Aufbau beide Einträge als Fehler und sperren Konvertierung sowie Import. Die drei FS25-Basegame-Maps und Testkarte A enthalten zusammen `314` erkannte generierte IDs; innerhalb der jeweiligen Map trat keine Hashkollision auf. Nach der Korrektur des real beobachteten `placeable_<Name>_0<Hash>`-Grenzfalls bestätigte der Benutzer die vollständige T74-Abnahme; der GE-Smoke-Test bestand mit `39 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

Die abschliessende Zaunbearbeitung ergänzt objektbezogene Strukturaktionen. `Delete Segment at Point` unterscheidet Fencepoint, vollständiges Gate und `fenceSeries_###`: Innere Punkte verschmelzen nur kompatible angrenzende Segmentseiten; ausgewählte Start- und Endpunkte verschwinden samt Randsegment, ohne den Nachbarpunkt an die alte Aussenposition zu ziehen. Gates beziehungsweise Zaunabschnitte entfernen genau ihre eigenen XML-Segmente. `Insert New Fence Section` erzeugt im ausgewählten normalen Zaun ein unabhängiges 2-m-Einzelsegment am gemeinsamen Kamera-/Terrain-Spawnpunkt und selektiert den neuen Abschnitts-Root. Neu erzeugte Gate- und Abschnittsknoten öffnen bei der Auswahl ihre eingeklappten Toolkit-Tree-Eltern und verwenden sofortige plus verzögerte Scenegraph-Auswahl. Beim Hinzufügen einer Fence-Definition über die drei `Add Placeable`-Pfade wird derselbe erste 2-m-Abschnitt automatisch am Terrain-Spawnpunkt erzeugt. Der GE-Lauf vom 2026-08-14 bestätigte vor dieser Auswahl-Nacharbeit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`; die gezielte reale Wiederholungsprüfung für Gate- und Abschnittsauswahl steht noch aus.

Das in `FenceSeriesModel.md` definierte sichere Zaunabschnitt-Grundmodell ist implementiert. Die Vorschau leitet maximale Serien ausschliesslich aus reziprok eindeutigen gerichteten `end → start`-Beziehungen ab; gleichgerichtete Kontakte, mehrdeutige Verzweigungen und enthaltene Gates bleiben getrennt. Jeder Zaunabschnitt besitzt einen eigenen `fenceSeries_###`-Root am Abschnittsstart, dessen Y-Ausrichtung dem ersten Segment folgt, sowie eine nach dem vollständigen Tree-Aufbau eingeklappte Gruppe `Zaunabs. ###`. Abschnitts-Translation und Y-Rotation werden auf die zugeordneten XML-Seiten begrenzt, während Skalierung und X-/Z-Neigung zurückgesetzt werden. Überlagerte Abschnitte erhalten rechteckige Farbumrandungen mit unterschiedlichen Breiten sowie Höhen- und Seitenversatz. Die Root-Solltransforms behalten neun Dezimalstellen, damit ihre erneute Verwendung in Koordinatenumrechnungen keinen längenabhängigen Versatz erzeugt. Der Speicherpfad übernimmt ausschliesslich die zuvor erkannten Kandidaten und erweitert diese nicht nochmals auf alle Punkte des Zauns. Ein vollständig geladener Preview-Satz wird beim erneuten Öffnen desselben Toolkits wiederverwendet. Nach `Save All Changes` und dem separaten Zaunpfad von `Save Selected Changes` wird ein zuvor ausgewählter Zaunabschnitt anhand von Runtime-Key und Abschnittsindex im neu aufgebauten Scenegraph und Toolkit-Tree wiederhergestellt. Der GE-Lauf vom 2026-08-13 bestätigte die bereinigte Änderungserkennung mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`; beide Speicherpfade erhielten die Abschnittsauswahl im realen Test korrekt. Eine automatische oder manuelle Zusammenführung wurde entsprechend den offenen Produktentscheidungen nicht implementiert.

Das ModPlaceableToolkit ist als Arbeitswerkzeug für bestehende `placeables.xml`-Einträge bereits weitgehend implementiert. Cache, temporärer Preview-Lifecycle, Pfad- und Parent-Auflösung, zentrale GUI, Transform-Sync, Backup, Validierung und Dependency-Abgleich sind im aktuellen Code vorhanden.

Das Gate-Einfügen ist implementiert und in der realen GE-Abnahme T68 teilweise bestätigt. `Insert Gate at Point` sammelt Tore aus der aktuellen Fence-Definition, Basegame- und Map-StoreItems, Map-Dateien, bereits verwendeten Fence-Placeables und dem extrahierten Mod-Ordner. Die Liste kennzeichnet aktuelle, fremde Basegame-/Map- und Mod-Tore eindeutig. Zwei Tore des jeweils aktuellen Basegame-Zauns wurden auf Testkarte A erfolgreich mit ihrer definierten Breite eingefügt; die Korrektur der anschliessenden Gate-Auswahl ist noch nicht nachgetestet. Fremde Gates, Mod-Gates, Stallzäune und die restlichen Schutzpfade bleiben offen. Das zuvor am synthetischen XML-Backup gescheiterte Gate-Fixture besteht im aktuellen GE-Smoke-Test; die noch offenen realen T68-Nachweise werden dadurch nicht ersetzt.

Der Feinschliff vom 2026-08-07 ergänzt die Konvertierung einfacher Basegame- und Map-Placeables sowie die orange Hervorhebung des Löschbuttons. Die durchgeführten T48-Prüfungen einschliesslich Basegame- und Map-Konvertierung, XML-/Scenegraph-Kontrolle, Sub-Element-Erhalt, Ablehnungsfällen, Map-Save, GE-Neustart, Löschbutton, Smoke-Test und GE-Log wurden vom Benutzer ohne Fehler bestätigt.

Die anschliessende Freigabe für Basegame- und Map-Ställe mit `husbandryFence` wurde im GE für einen Basegame-Stall bestätigt: Stall und XML-Unterbaum blieben bei der Konvertierung korrekt erhalten, und der korrigierte Konvertierungspfad lud den Stallzaun danach gezielt mit 7 Segmenten unter dem neuen Preplaced-Stall nach. Der Map-Stall bleibt mangels Testobjekt offen. Mod-Ställe bleiben durch die Quellenprüfung ausgeschlossen, normale Zäune und Reisfelder weiterhin gesperrt.

Der Savegame-Import normalisiert neu map-lokale `$moddir$`-Placeables: Existiert der relative Quelldateipfad innerhalb des aktuellen Map-Mod-Roots, wird `modName` entfernt und `filename` map-relativ gespeichert. Der reale Nachtest bestätigte das map-eigene `nl1622_2000`-Silo als Map-Placeable, den vollständigen Erhalt seines Silo-Unterbaums, einen unveränderten echten externen Mod sowie den Dependency-Abgleich ohne Abhängigkeit zur eigenen Map.

Die Validierung gleicht neu echte `Placeable.onCreate`-Objekte und `isPreplaced`-XML-Einträge bidirektional über die vollständige `uniqueId` ab. Fehlende Gegenstücke, fehlende Scenegraph-IDs und doppelte Scenegraph-IDs erhalten getrennte Fehlercodes. Ein fehlender XML-Eintrag kann nach einer Abfrage mit Backup aus den Benutzerattributen des vorhandenen Scenegraph-Objekts rekonstruiert werden; bei Ablehnung wird das verwaiste Scenegraph-Objekt gelöscht. Fehlt umgekehrt das Scenegraph-Objekt, bietet das Toolkit nur das gesicherte Löschen des XML-Eintrags an, weil dieser weder Geometrie noch Position oder Rotation enthält. `Import Savegame` lädt den Map-Cache vor der Analyse neu und bricht bei einem verbleibenden Befund sowohl vor der Vorschau als auch unmittelbar vor dem Schreiben ab. T50 wurde vollständig bestätigt: Der Log belegt sämtliche Befunde und Reparaturrichtungen, funktionierende Import-Sperren sowie `32 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne Lua-Laufzeitfehler im abschliessenden Testabschnitt.

Als T50-UX-Nacharbeit lädt nun auch `Validate Data` den aktuellen XML-Cache vor dem Scan automatisch neu, ohne die Preview-Nodes neu aufzubauen oder zu löschen. Damit entfällt der beim Test störende manuelle Zwischenschritt über `Reload XML Data`. Die automatisierte Fixture prüft die Aufrufreihenfolge; T51 bestätigte zusätzlich im GIANTS Editor, dass externe XML-Änderungen ohne manuellen Reload direkt erkannt werden.

Informations-, Fehler- und Ja/Nein-Dialoge laufen neu zentral über `MPTDialog`. Eine gemeinsame Innenbreite und ein kontrollierter Umbruch für normale Texte, lange Pfade und `uniqueId`s ersetzen die unterschiedlichen festen Breiten der GE-Standarddialoge. Ohne gespeicherten Versatz werden sie über dem aktuellen Toolkit-Fenster zentriert. Ein manuell veränderter relativer Versatz wird in `modPlaceableToolkit.xml` gespeichert, sodass die Dialoge einem verschobenen Hauptfenster folgen; die Grösse bleibt passend zum Inhalt automatisch. `Lua/Testing/TestMPTDialogs.lua` bestätigte sechs aufeinanderfolgende visuelle Prüffälle einschliesslich Schliessen über `X`; der Toolkit-Neustart verlief danach ohne neuen Lua-Laufzeitfehler. In T52 bleibt nur ein gezielt ausgelöster echter langer Toolkit-Fehler- oder Sicherheitsdialog offen.

Sämtliche Einstellungen einschliesslich Fensterposition/-grösse, Dialogposition und `Jump to` werden pro Map gespeichert; Dialogposition und Fenstergeometrie bleiben als kompakte XML-Attribute gruppiert. Das Toolkit ordnet ein Profil zuerst über den normalisierten vollständigen Scene-Pfad und zusätzlich über `modDesc.maps.map#id` zu, sodass auch ein verschobenes Map-Verzeichnis seine Einstellungen behält. Bestehende globale Werte werden bewusst nicht übernommen. Vor jedem Schreiben wird der Profilbestand erneut von Disk eingelesen und nur das aktuelle Mapprofil aktualisiert; dadurch bleiben zwischen parallel laufenden GE-Instanzen gespeicherte Profile anderer Maps erhalten. Das XML-Roundtrip-Fixture deckt getrennte vollständige Profile, die ID-Zuordnung nach einer Pfadänderung, den Pfad-Fallback ohne Map-ID und das Zusammenführen einer absichtlich veralteten zweiten Profilkopie ab. Der vollständige Testlauf verwendet zusätzlich eine isolierte Kopie der Settings-Datei, damit temporäre Testpfade nie das aktive Mapprofil überschreiben. Zwei abschliessende GE-Läufe bestanden mit jeweils `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`; die übrigen manuellen T53-Wechseltests bleiben separat dokumentiert.

Normale Zaun-Einträge und vollständige `[STALL]`-Nodes mit Stallzaun werden beim Neuaufbau des Toolkit-Trees initial zugeklappt. Damit zeigen grosse Maps nicht ungefragt sämtliche Fencepoints. Reine Tree-Refreshes können einen Joint-Punkt über Runtime-Key und Index wiederherstellen; `Reload XML Data` verwirft nach dem vollständigen Preview-Neuaufbau bewusst die alte Punktselektion und wählt nur den zugehörigen Zaun beziehungsweise Stall. T54 bestätigte die Übersicht auf der Map mit über 300 Placeables, beide Zuklappziele, Auswahl und Synchronisierung, den Smoke-Test sowie ein sauberes GE-Log.

Die Testkarte B-Nacharbeit korrigiert reale Lade- und Validierungsfälle. Ein unpräfigierter `data/...`-Pfad in einer Mod- oder Map-XML wird gegen deren Quell-Root aufgelöst; `$data...` und Basegame-Quellen bleiben spielrelativ. Die Ziel-Dateien sämtlicher 41 im bisherigen Log falsch gegen das Spielverzeichnis aufgelösten I3D-Referenzen sind in den entpackten Abhängigkeiten vorhanden. Mehrere räumlich getrennte Zaunläufe in einem `newFence`- oder `husbandryFence`-Block werden als getrennte Läufe statt als defekte Kette behandelt; unlesbare Segmentkoordinaten bleiben ein Validierungsfehler. Direkte numerische I3D-Nodepfade in Fence-Definitionen werden für Pole und Panels unterstützt. Quaternion-Rundungsrauschen nahe ±90 Grad wird bis zur halben Einheit der zweistelligen Speicherpräzision ignoriert. Der erste reale Nachlauf bestätigte bereits `375 geladen, 0 fehlgeschlagen`, acht geladene Stallzäune und den Smoke-Test mit `33 bestanden, 0 fehlgeschlagen, 1` erwartetem Skip; die Nachprüfung der beiden ergänzten Restkorrekturen steht noch aus.

Der Parallelbetrieb mit Testkarte A und Testkarte C zeigte eine davon getrennte Lücke bei echten Preplaced-Nodes: Ihre Scenegraph-`xmlFilename` wurden zwar übernommen, erbten aber die Quellenart des dateilosen `isPreplaced`-XML-Eintrags. Dadurch wurden drei offizielle `data/...`-Definitionen unter dem Testkarte A-Map-Root gesucht und sechs `$moddir$FS25_ExampleProductionPack/...`-Definitionen ohne Mod-Root weiterverarbeitet. Die Scenegraph-Datei klassifiziert ihre Quelle nun selbst; interne unpräfigierte `data/...`-Referenzen aus Map- und Mod-XMLs behalten weiterhin die für Testkarte B benötigte Quell-Root-Priorität.

`boughtWithFarmlandOverwrite` verwendet neu dieselbe optionale Drei-Zustands-Logik wie `canBeDeletedOverwrite`: Ein fehlendes XML-Attribut bleibt im normalen Preview und am zugeordneten Preplaced-Root abwesend, während explizites `false` und `true` erhalten bleiben. Damit erzeugen die 48 unveränderten Testkarte B-Einträge ohne dieses Attribut beim Reload keine angenommenen `true`-Werte und keine falschen Metadatenänderungen mehr. Die ausdrücklich auf `true` normalisierenden Creator- und Savegame-Import-Pfade bleiben unverändert.

Der reale Testkarte B-Nachtest bestätigte diese Metadatenkorrektur: Ein unveränderter Reload zeigte keine Speichermeldung mehr. Für Hecken-Preview-Roots verwendet `Jump to` neu direkt den bereits am ersten Segmentstart liegenden Wrapper-Anker. Die Gesamt-Bounding-Box bleibt für diese Auswahl unberücksichtigt, weil beispielsweise die 59 Läufe aus `hedges01.xml` über rund 843 × 1405 Meter verteilt sind und die Kamera sonst weit von jedem einzelnen Startpunkt entfernt positionieren. Der Benutzer bestätigte den korrigierten Kamerafokus für beide Hecken-Previews.

Die geplanten manuellen Tests T11–T34 und der abschliessende Real-Map-Regressionstest sind bestanden. Der Real-Map-Lauf vom 2026-07-30 bestätigte Basegame-, Map-, Mod-, Parent- und echte Preplaced-Placeables, `deletedNodes`, terrainadaptive Zäune, Mehrfachspeicherung mit Backups, Fehlerisolation, Clear, Map-Save, GE-Neustart, Abschlussvalidierung und einen sauberen XML-Diff. Die GE-Nachtests vom 2026-07-31 bestätigten zusätzlich die atomare XML-Transaktion aus den Optimierungen A und B sowie die anschliessenden kleinen Lade- und UX-Anpassungen. Die Nachtests vom 2026-08-01 bestätigten pro `field`-Block eine eigene RiceField-Pumpe, Bounding-Boxes ausschliesslich aus dem direkten `placeable`-Teilbaum sowie die spielkonforme Transformpräzision ohne Scheinspeicherungen nach Öffnen oder Reload.

Bewertung auf Basis einer statischen Code- und Dokumentationsprüfung mit gezielten GE-Nachweisen. Der aktuelle GE-Nachtest vom 2026-08-07 bestätigte den korrigierten Stallzaun-Reload und T49; der Smoke-Test bestand mit `31 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

Die Transformformatierung entspricht der geprüften Savegame-Referenz: `position` wird mit drei und `rotation` mit zwei Dezimalstellen gespeichert. Äquivalente `180`-/`-180`-Eulerwerte gelten im Vergleich als unverändert; direkt nach Öffnen oder Reload sowie bei einem identischen Folgesave wird keine Scheinspeicherung ausgelöst.

Die statische Codekontrolle vom 2026-07-30 entfernte vier nachweislich unreferenzierte Altmethoden und korrigierte veraltete README- sowie Checklistenangaben. Diese Bereinigung verändert keinen registrierten UI-, Hook- oder Testpfad; der anschliessende GE-Nachtest war vollständig erfolgreich.

Die Optimierungen A und B aus der Codekontrolle sind am 2026-07-31 implementiert und im GE bestätigt: `Save All Changes` verwendet nun eine einzige atomare XML-Transaktion für Transforms, Metadaten und Fencepoints. `MPTXmlTransaction.lua` zentralisiert Snapshot, Backup, Konfliktprüfung, Schreiben, Restore und Nachverifikation auch für Creator, Savegame-Import, Delete und die übrigen Placeables-Schreibpfade. Der Real-Map-Nachtest speicherte zwei Placeable-Transforms und einen Fencepoint mit genau einem Backup; ein unveränderter Folgesave schrieb nichts erneut. Der vollständige Smoke-Test bestand mit `27 bestanden, 0 fehlgeschlagen, 0 übersprungen` und bestätigte zusätzlich genau einen Schreib-Handle, genau einen Save und den Rollback nach einer synthetisch fehlgeschlagenen Nachverifikation.

Die neuen kleinen Vorschlagspunkte sind im Code umgesetzt und im GE bestätigt: `aiSpline`, `pipeEffect` und `pipeEffectSmoke` werden in geladenen Vorschauen sowie bestehenden oder neu erstellten Preplaced-Objekten rekursiv unsichtbar gesetzt. Bei Auswahl eines bestehenden Preplaced-Nodes oder eines seiner Kinder übernimmt der Creator automatisch dessen direkten Parent und weist im Bestätigungsdialog darauf hin. Reine Erfolgs- und Ergebnisfenster sind entfernt; Statuszeile und Konsole übernehmen ihre Ausgabe, während Sicherheitsbestätigungen und echte Fehlerdialoge bestehen bleiben. Die Sperre für temporäre Toolkit-Parents blieb wirksam; im GE-Log traten keine neuen Lua-Laufzeitfehler auf.

Priorität C der Codekontrolle ist am 2026-08-01 umgesetzt. `FeatureTransferAnalysis.md` und `ImplementationPlan.md` sind ausdrücklich als historische Grundlagen gekennzeichnet; aktueller Funktions- und Teststatus wird weiterhin nur in diesem Bericht und in `ManualTestChecklist.md` geführt. `Test-ModPlaceableToolkitReferences.ps1` prüft automatisiert alle öffentlichen Toolkit-Funktionen auf statische Referenzen und schützt ereignisgesteuerte UI-Callbacks sowie GE-Hooks über eine explizite, auf veraltete Einträge geprüfte Allowlist.

Die erneute Codekontrolle vom 2026-08-08 trennt im Referenzcheck Produktionsaufrufe, dynamische Callbacks und bewusstes Test-API. Exportierte lokale Helfer sowie korrekte Fundstellen werden ebenfalls erfasst. Zwei verwaiste Zaun-Transformhelfer, die nicht mehr befüllte Pending-ID-Queue samt Map-Save-Hook und ein redundanter Metadaten-Testexport sind entfernt; der atomare Preplaced-Reparaturpfad bleibt unter neutraler Bezeichnung erhalten. Preview- und Preplaced-Neuindexierung teilen nun einen vollständigen Scenegraph-Durchlauf, `Sync Selected` vermeidet einen doppelten Cache-Reload und fehlgeschlagene Modtitel-Auflösungen werden pro Mod negativ gecacht. Der statische Referenzcheck besteht mit `263 öffentlichen Funktionen, 7 expliziten dynamischen Callbacks und 9 expliziten Testexporten`; `Lua/Testing/Test.lua` behält 34 Smoke-Test-Aufrufe. Der reale GE-Nachtest bestätigte beide neuen Totcode-Fixtures, Preview-Lifecycle und Preplaced-Indexierung mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

Die Testkarte B-Gate-Korrektur behandelt jede räumlich getrennte Segmentfolge eines normalen `newFence` als eigenen logischen Zaunzug. Offene Enden an inneren Lücken sind dadurch wie die äusseren Enden editierbar. Ein Gate am Ende eines Teilstücks oder ein vollständig isoliertes Gate behält beide editierbaren Kontrollpunkte und damit seinen starren `gate_###`-Transform. Der Toolkit-Tree bildet diesen Transform wie der Scenegraph als genau ein `gate_###`-Element ab und blendet dessen zwei überlappende interne Gatepoints als separate Tree-Ziele aus. Tree-, Scenegraph- und Refresh-Auswahl verwenden gemeinsam die Gate-Segmentnummer. Reine Stallzaun-Laufgrenzen bleiben gesperrt; vollständige Stallgates verwenden dagegen denselben starren Gate-Transform wie normale Zäune. Synthetische Fixtures decken beide Gate-Lagen, die Abgrenzung eines benachbarten normalen Endpunkts und die Auswahl in beide Richtungen ab. Die reale GE-Abnahme T58/T59 wurde mit fünf Testkarte B-Stallgates und einem frisch geladenen Testlauf mit `34 passed, 0 failed, 0 skipped` abgeschlossen.

Die Zauntransform-Erweiterung vom 2026-08-04 ist nach mehreren gezielten GE-Teilläufen vollständig abgenommen. Der finale Lauf bestätigte Einzelpunkt- und Ganzzaun-Speicherung, Geometrie-Refresh, Gate-Rotation, Umrandung, Reload-Schutz, Löschen ohne falsche Fencepoint-Bewegungen, vollständigen Stallzaun-Root-Reset, automatische X-/Z-Bereinigung von Root und Joint-Nodes sowie den direkten Fence-Save ohne redundante Bestätigung. Der anschliessende Smoke-Test bestand sauber mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`; die frühere rote `$data/placeables/wholeFence.xml`-Fixture-Meldung trat nicht mehr auf. T42 ist damit abgeschlossen.

Die Optimierung vom 2026-08-05 ist vollständig abgenommen. Im dritten T43-Lauf wurden sämtliche manuellen Prüfungen erfolgreich bestätigt, darunter der Stall- und Gate-X-/Z-Reset sowie das gemeinsame ausgewählte Speichern von Stall und Stallzaun. Stallzaun-Vorschauen werden direkt unter dem zugehörigen Stallobjekt als temporäre, vom I3D-Speichern ausgeschlossene Unterhierarchie geladen und übernehmen ausschliesslich dessen Gesamttransform. Dies gilt auch für Tierhaltungen, die erst über `Import Savegame` als temporäre Placeable-Vorschau geladen wurden. Normale Gates werden als vollständige starre `gate_###`-Einheit ausgewählt, verschoben und um Y gedreht; Breite und Skalierung bleiben geschützt. Eine reale Pferdeweide belegte zusätzlich, dass das Spiel benachbarte Zaunkoordinaten mit 7 mm Abstand speichern kann; die Verknüpfung benachbarter Steuerpunkte verwendet deshalb eine Toleranz von knapp 1 cm, während Änderungs- und Speichervergleiche millimetergenau bleiben. Nach der Korrektur des lokalen Testkontexts bestand der abschliessende Smoke-Test mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. T43 ist damit abgeschlossen.

Die am 2026-08-06 entfernte Kompatibilitätslogik für den unveröffentlichten alten Scenegraph-Root `ModPlaceables` ist nach Benutzerbestätigung erfolgreich getestet. Preview-Traversierung, Indexierung und Validierung kennen nur noch die aktuelle markierte Preview-Struktur; T44 ist damit abgeschlossen.

Die drei konkreten Fehler aus der Codekontrolle sind korrigiert und mit T45 im GE bestätigt: Rootlos eingebettete Stallzaun-Vorschauen erreichen den bestehenden sicheren Clear-Pfad, `getPreplacedConfigEntries()` schliesst seinen XML-Handle und die Validierung dedupliziert Befunde einheitlich pro Fehlercode und Runtime-Eintrag. Der Lauf mit geladenen Vorschauen endete mit `29 bestanden, 0 fehlgeschlagen, 1` erwartungsgemäss übersprungenen Lifecycle-Test. Nach `Clear All Previews` bestand der vollständige Lauf mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`; der neue Randfall meldete `Cleared 1 temporary preview nodes`, und im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

Die Skalierungs- und Laufzeitprüfung vom 2026-08-06 hat die dominanten vermeidbaren Mehrfacharbeiten korrigiert. Preview-Indexierung und Runtime-Key-Remapping teilen einen Scenegraph-Fundbestand; Validierung und Clear reduzieren ihre vollständigen Preview-Traversierungen ebenfalls. Stallzaun-Vorschauen werden über den bestehenden Runtime-Key-Index statt mit einer vollständigen Scenegraph-Suche pro Stall gefunden. Die Preplaced-Zuordnung wurde von einer Kandidatensuche pro XML-Eintrag auf lineare Indizes für `uniqueId` und Dateiname umgestellt. Cache-Reload und initialer Preview-Load vermeiden wiederholte Mod-Verzeichnisprüfungen, negative Mod-Titel-Auflösungen, Placeable-Definitionen und einen doppelten initialen Index-Refresh. Die per Frame gezeichnete Zaunumrandung transformiert verschobene Segmente direkt numerisch, ohne temporäre Segmenttabellen und Koordinatenstrings anzulegen. T46 ist vollständig bestanden: Der Benutzer bemerkte keine funktionale oder visuelle Regression und empfand die Abläufe eher als schneller. Das GE-Log belegt `29 bestanden, 0 fehlgeschlagen, 1` erwarteten Skip mit geladenen Vorschauen, `50 geladen, 44 vorhanden, 0 fehlgeschlagen` beim Reload, einen korrekten Validate-Befund für `50` vorhandene temporäre Vorschauen, deren vollständigen Clear sowie abschliessend `30 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.

Der verbleibende kleine UX-/Robustheitsumfang ist umgesetzt und mit T47 vollständig im GE bestätigt. `Clear All Previews` entfernt Vorschauen ohne ungespeicherte Änderungen direkt. Bei Änderungen fragt genau ein Dialog nach dem Speichern; `Yes` speichert und löscht, `No` verwirft und löscht. Ein optionaler Completion-Callback erhält nach dem tatsächlichen Abschluss das Resultat. Die vollständig sichtbare Mod-Ordner-Einstellung verwendet `Extracted Mod Folder` und `Select Mod Folder`; nach der Auswahl zeigen Status und Konsole einen tatsächlichen Mod-Unterordner als Beispiel. Die zusätzliche Dependency-Bestätigung wurde auf Benutzerentscheid entfernt, weil der bestehende Abgleich bereits explizit ausgelöst, gesichert und konservativ begrenzt ist.

## Gesamtstatus

| Bereich | Status | Bewertung |
| --- | --- | --- |
| M1 – stabile Basis | abgeschlossen | Pending-Deduplizierung, Save-Early-Return, robuste IDs und portable Includes vorhanden |
| M2 – Daten und Lifecycle | abgeschlossen | vollständiger Cache, Runtime-Keys, Preview-Gruppen, Markierung und sicheres Clear vorhanden |
| M3 – robustes Laden | abgeschlossen | absolute, Map-, Mod-, relative und Basegame-Pfade sowie Parent/deletedNodes umgesetzt |
| M4 – bedienbarer Workflow | weitgehend abgeschlossen | Listen, Filter, Auswahl, Preview, Savegame-Import, sicheres Löschen, Einzel-/Batch-Sync, Clear, Validate und Dependencies vorhanden |
| M5 – release-tauglich | weitgehend abgeschlossen | Validierung mit Preplaced-Abgleich und gerichteter Reparatur, Backup, verifizierter Savegame-Import, sicherer Transform-Sync und abschliessender Real-Map-Regressionstest vorhanden; T50 und T51 bestanden |
| M6 – Komfort | abgeschlossen | OBBs für normale und echte Preplaced-Gebäude, kontrastreich hinterlegte Placeable-Namenslabels, segmentbasierte Fence-Umrandung, Debug-Draw-Aktion und Kamera-`Jump to` mit T15/T29 bestanden |

Einordnung: Der bisherige Kernumfang M1–M5 und die bisherigen GE-Regressionstests sind nachgewiesen. Der Preplaced-Abgleich mit gerichteter Reparatur und der automatische Cache-Refresh vor `Validate Data` sind durch T50 und T51 bestätigt.

## Implementierter Funktionsumfang

### Datenmodell und Startverhalten

- Die komplette konfigurierte `placeables.xml` wird in `placeablesCache` eingelesen.
- Quelle, Mod-Zuordnung, Validierungsstatus und sitzungsinterner Runtime-Key werden zentral geführt.
- Fehlende und doppelte `uniqueId` blockieren Anzeige und Preview nicht; XML-Sync bleibt richtigerweise gesperrt.
- Vorhandene echte Preplaced-Nodes werden im Scenegraph erkannt und nicht als temporäre Vorschau dupliziert.
- Auflösbare Einträge werden beim Toolkit-Start als Vorschau geladen.

### Preview-Lifecycle

- Temporäre Nodes liegen unter `ModPlaceableToolkit_Temporary` und werden nach Basegame, Map und Mod gruppiert.
- Preview-Nodes verwenden `mptPreview_` und die Attribute `mptTemporary`/`mptPreviewOnly` statt des GIANTS-Präfixes `preplaced_`.
- Der Root wird mit `excludeFromSave` geschützt.
- `Clear All Previews` entfernt ohne ungespeicherte Änderungen direkt nur die markierten temporären Vorschauen und lässt echte Preplaced-Nodes unangetastet. Bei Änderungen fragt ein einzelner Dialog, ob diese vor dem Löschen gespeichert werden sollen.
- `newFence`- und `husbandryFence`-Vorschauen richten Pfosten und Panelenden renderseitig am Terrain aus. Gates bleiben starr und breitenstabil; XML- und Steuerpunktkoordinaten bleiben unverändert.

### Laden und Pfadauflösung

- Unterstützt werden absolute Pfade, `$mapdir$`, `$moddir$`, `$dataS`/`$data` und relative Quellen. Scenegraph-`xmlFilename` echter Preplaced-Nodes werden unabhängig vom dateilosen Map-XML-Eintrag als Basegame-, Mod- oder Map-Quelle klassifiziert.
- Fehlgeschlagene Auflösungen liefern eine Kandidatenliste zur Diagnose.
- `placeable.parentFile#xmlFilename` wird rekursiv und mit Zyklenschutz verarbeitet.
- Geerbte I3D-Dateien und `deletedNodes` werden berücksichtigt.
- Der aktuelle Stand erwartet entpackte Mods; frühere ZIP- und Altcodepfade wurden bewusst entfernt.

### Oberfläche und Bedienung

- Quellen-/Modfilter und Placeable-Liste sind vorhanden.
- Der Toolkit-Tree behält innerhalb aller Filter die Reihenfolge aus `placeables.xml` bei.
- Auswahl springt zum geladenen Node im Scenegraph.
- Neu hinzugefügte Mod- und Preplaced-Placeables werden nach dem Cache-/Tree-Refresh automatisch ausgewählt.
- Die drei Creator-Dateidialoge, `Browse XML` und der Savegame-Import führen getrennte zuletzt verwendete Pfade. Die Fallbacks sind Mod: Extract-Ordner/Map, Preplaced: Map/Game-`data`, Browse XML: letztes Verzeichnis/sichtbare Map-XML/Map, Savegame: letzter Savegame-Ordner/Verzeichnis der Map-`placeables.xml`. Erfolgreiche Creator-Aktionen verwenden Statuszeile und Konsole statt eines zusätzlichen Erfolgsdialogs. Creator-Fehler werden genau einmal mit `printError` protokolliert und danach ohne zweite Konsolenzeile im Status und Dialog angezeigt. Nach der Mod-XML-Auswahl entfällt die doppelte Bestätigung, während Referenz/Import weiterhin den Scenegraph-Parent bestätigen.
- Die Toolbar ist als linke Seitenleiste mit dem reinen, fetten Mapnamen über `Data` sowie den Gruppen `Data`, `Add Placeable`, `Selected Placeable`, `boughtWithFarmlandOverwrite`, `canBeDeletedOverwrite` und `All Placeables` angeordnet. Die beiden optionalen Attributabschnitte trennen Boolean-Wert, Hinzufügen/Aktualisieren und vollständiges Entfernen für sämtliche Placeables. `Import Savegame` befindet sich unter `Add Placeable`; die Aktionen für fehlende Unique IDs und das Zurücksetzen der Fenstergrösse befinden sich am unteren Rand.
- Fehlende Mods/Dateien und nicht geladene Vorschauen werden über Status und Validierung sichtbar.
- XML- und Extract-Ordner lassen sich über die Oberfläche konfigurieren.
- Der Backup-Ordner lässt sich über eine dritte Pfadzeile konfigurieren; ohne eigenen Wert wird das Verzeichnis der aktiven Map-`placeables.xml` verwendet.

### XML- und Release-Sicherheit

- Bestehende XML-Einträge werden über `uniqueId` gefunden.
- Beim normalen Sync werden nur `position` und `rotation` geändert; bestehende Metadaten und Sub-Tags bleiben erhalten.
- Bei echten Preplaced-Einträgen synchronisiert `Save Selected Changes` vorhandenes `boughtWithFarmlandOverwrite` und `customImageFilename` über denselben zentralen Metadatenpfad wie bei den übrigen Placeables; Position und Rotation bleiben unverändert.
- `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` unterscheiden XML-Abwesenheit, explizites `false` und explizites `true`. Ohne XML-Attribut wird kein Scenegraph-Benutzerattribut erzeugt. Für beide Attribute setzen oder entfernen die separaten UI-Aktionen den Wert transaktional an Node und XML. Ist eines der Attribute am Node vorhanden, übernehmen die normalen Speicherpfade Wertänderungen.
- Beim Start und beim expliziten XML-Reload werden die optionalen Zustände von `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` eindeutig zugeordneter Preplaced-Nodes vollständig aus der XML synchronisiert; XML-Abwesenheit entfernt dabei ein veraltetes Scenegraph-Attribut.
- Beim Preplaced-Laden werden eindeutig zugeordnete XML-Werte vor den Standardattributen nicht zugeordneter `Placeable.onCreate`-Roots ergänzt. Die vollständige Metadaten-Nachverifikation erhält zudem ein explizites `canBeDeletedOverwrite=false`, damit der Speichern-und-Löschen-Pfad für Vorschauen nicht fälschlich zurückrollt.
- Alle schreibenden Placeables-Aktionen verwenden die zentrale XML-Transaktion mit timestamp-basiertem Backup und brechen bei fehlgeschlagenem Backup ab. Schreib- und Nachverifikationsfehler lösen automatisch einen Restore aus.
- Pro konfiguriertem Backup-Ordner bleiben die zehn neuesten eindeutigen Toolkit-Backups erhalten. Nur der Bestand über zehn wird vom ältesten Eintrag aus gelöscht; das neue Backup ist geschützt und Aufräumfehler werden als Warnung protokolliert.
- Neue Mod- und Preplaced-Placeables werden jeweils sofort nach einem Backup als einzelner Eintrag angefügt; bestehende Einträge werden anschliessend gegen den vorherigen Zustand geprüft.
- Der Savegame-Import ergänzt nur in der Map-XML fehlende `uniqueId`s, kopiert die Sub-Tags vollständig und verifiziert bestehende sowie normalisierte importierte Einträge nach dem Schreiben. Die Savegame-Attribute `age`, `price` und `farmId` entfallen im gesamten importierten Teilbaum; dafür wird am Placeable-Wurzelknoten `boughtWithFarmlandOverwrite="true"` gesetzt. Nach erfolgreichem Import werden fehlende Mod-Abhängigkeiten in der `modDesc.xml` ergänzt. Fehlende oder doppelte IDs blockieren den Import.
- Das ausgewählte Placeable kann nach Bestätigung und Backup anhand seiner eindeutigen `uniqueId` aus der Map-XML entfernt werden. Alle verbleibenden XML-Teilbäume werden nach dem Schreiben verifiziert; bei Mod-Placeables folgt ein Dependency-Abgleich, bei Preplaced-Placeables wird zusätzlich der echte Scenegraph-Node gelöscht. Der Löschpfad entfernt nur die betroffenen Preview-Nodes und ordnet die erhaltenen Vorschauen nach verschobenen XML-Indizes über `uniqueId` neu zu, sodass deren ungespeicherte Transforms bestehen bleiben. Danach wird im Toolkit-Tree der nächste sichtbare Nachbareintrag beziehungsweise beim Listenende der vorherige ausgewählt.
- `Save All Changes` schreibt alle erkannten Placeable- und Fencepoint-Änderungen einschliesslich offizieller Preplaced-Metadaten über genau einen Schreib-Handle und einen Save, verifiziert das Gesamtergebnis und markiert Fencepoints erst danach als gespeichert. Preplaced-Transforms bleiben dabei abwesend beziehungsweise unverändert.
- Batch-Sync zählt `updated`, `unchanged`, `skipped` und `failed`.
- Die Scan-Phase der Validierung ist read-only und meldet unter anderem fehlende/doppelte IDs, fehlende Mods, fehlende Previews, Transformabweichungen, verwaiste Vorschauen, temporäre Release-Nodes, Preplaced-Asynchronitäten und Dependency-Probleme. Erst einzeln bestätigte Reparaturdialoge dürfen danach XML oder Scenegraph ändern.
- Fehlende Placeable- und Fahrzeug-Dependencies werden anhand von `placeables.xml` und der benachbarten `vehicles.xml` ergänzt. Sonstige unbekannte bestehende Dependencies bleiben konservativ erhalten. Entfernt werden Duplikate, die eigene Map-Mod-Dependency und nach einer Placeable-Löschung nur die explizit identifizierte Dependency, sofern weder ein verbleibendes Placeable noch ein Fahrzeug sie benötigt.

## Test- und Nachweisstand

`Lua/Testing/Test.lua` enthält aktuell 34 Smoke-Test-Aufrufe. Der gemeinsame
Sonderfalltest prüft `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite`
bei normalen und echten Preplaced-Placeables mit explizitem `false`, `true`,
vollständiger Löschung und Preplaced-Transformschutz. Zusätzlich deckt er die vollständige
Metadaten-Nachverifikation mit explizitem `false` ab; der Scenegraph-Test prüft
das Laden eines fehlenden `boughtWithFarmlandOverwrite` aus dem zugeordneten
Preplaced-XML-Eintrag. Der
RiceField-Test prüft zwei `field`-Blöcke mit je einer korrekt positionierten
Pumpe; der Debug-Geometrietest prüft, dass alle Objekte nur den direkten
`placeable`-Teilbaum für ihre Bounding-Box verwenden. Der aktuelle
GE-Lauf vom 2026-08-02 bestand nach T39 mit `30 bestanden, 0
fehlgeschlagen, 0 übersprungen`. Der neue Dependency-Test für `vehicles.xml`
und die konservative Entfernung wurde zuvor ausdrücklich als bestanden
protokolliert. Die nachfolgenden GE-Tests bestätigten die Preplaced-
Benutzerattribute, das ausgewählte und atomische Speichern von
`customImageFilename`, die vollständige Entfernung von `<customImage/>` bei
leerem Wert, die korrigierte Zaunauswahl und den vollständigen optionalen
Workflows für beide optionalen Boolean-Attribute.
Der Transaktionstest kombiniert zwei Placeable-Transforms und einen
Fencepoint, zählt Schreib-Handle und Save und erzwingt danach einen
Verifikationsfehler, dessen Backup-Restore geprüft wird. Der Savegame-Test
prüft Erkennung vorhandener IDs, rekursive Übernahme unbekannter
Sub-Tags, das rekursive Entfernen von `age`, `price` und `farmId`, das Setzen von
`boughtWithFarmlandOverwrite`, unveränderte bestehende Einträge, Backup und
die einmalige Dependency-Aktualisierung sowie einen wiederholten Import ohne
Duplikate, Dependency-Aktualisierung oder unnötiges Backup. Der letzte
bestätigte vollständige GE-Lauf vor diesem Sprint endete am 2026-07-27 mit `22
bestanden, 0 fehlgeschlagen, 0 übersprungen`. T27 bestätigte am 2026-07-28 den
korrigierten Import ohne verschachtelte `storage#farmId` und mit ergänzten
Mod-Abhängigkeiten.
Der neue Löschtest entfernt einen mittleren XML-Eintrag, verifiziert die
unveränderten Teilbäume davor und danach, prüft das Backup und löscht einen
synthetischen Preplaced-Scenegraph-Node.

Stand der im Implementationsplan geforderten Release-/Regressionstests:

- T11: **manuell bestanden** – temporäre Vorschauen wurden vollständig entfernt; echte `preplaced_*`-Nodes und `placeables.xml` blieben unverändert.
- T12: **am 2026-07-20 manuell bestanden** – der temporäre Preview-Root wurde nicht in der Map-I3D gespeichert.
- T13: **manuell bestanden** – die fehlende Dependency wurde genau einmal ergänzt, die eigene Map ausgeschlossen und die XML blieb gültig.
- T14: **am 2026-07-29 nach damaliger Vorgabe bestanden** – die Validierung warnte vor ungenutzten Dependencies; `Update Dependencies` entfernte sie und behielt benötigte Einträge eindeutig bei. Die konservative Nachfolgelogik wurde separat mit T35 geprüft.
- T15: **am 2026-07-29 vollständig bestanden** – Debug-Rendering, OBB-Abgrenzung, Label-Darstellung und Listener-Lifecycle bei Clear/Close wurden bestätigt; im finalen Nachtest traten keine neuen Overlay-Warnungen auf. Der zuvor möglicherweise als T15 gedachte ZIP-Extraktionstest entfällt, weil ZIP-Unterstützung nicht mehr zum Funktionsumfang gehört.
- T16: **am 2026-07-24 bestanden** – normale Zaun- und Stallzaun-Vorschauen folgen unebenem Terrain; XML- und Steuerpunktdaten bleiben von der Renderanpassung unberührt.
- T17: **am 2026-07-26 vollständig bestanden** – Backup, neuer XML-Eintrag, Vorschau, Dependency, Transform-Sync, Wiederöffnungspfad und Ablehnung ausserhalb des Extract-Ordners waren korrekt.
- T18/T19: **am 2026-07-26 vollständig bestanden** – direkter XML-Save, getrennte Backups, unveränderte bestehende Einträge, Tree-Refresh, automatische Auswahl und `boughtWithFarmlandOverwrite=true` sind in beiden Modi korrekt; ohne genau einen ausgewählten Parent wird kein Placeable erstellt.
- T20: **vollständig bestanden** – XML-Reihenfolge, getrennte Creator-Pfade samt Fallbacks, reduzierte Erfolgs- und Bestätigungsdialoge, Statusmeldungen, einmalige rote Creator-Fehlerausgabe sowie die Parent-Sperre für temporäre Toolkit- und bestehende Preplaced-Hierarchien sind bestätigt.
- T21: **vollständig bestanden** – `boughtWithFarmlandOverwrite` wird mit Backup synchronisiert; im `isPreplaced="true"`-Eintrag werden weder `position` noch `rotation` angelegt.
- T22: **am 2026-07-29 bestanden** – der Backup-Prozess behält genau zehn Dateien. Schreibende Smoke-Tests verwenden nun eigene temporäre Backup-Ordner; der erfolgreiche Nachtest veränderte die Benutzer-Backups nicht.
- T23: **am 2026-07-25 bestanden** – Tree-Aufbau, kompakte Preview-Namen, Preplaced-Parent-Gruppierung und Toolkit → Scenegraph wurden im GE bestätigt. Scenegraph → Toolkit verwendet einen änderungsbasierten Selection-Monitor; der Nachtest bestätigte Placeables und Fencepoints ohne String-/Pointer-Fehler.
- T24: **am 2026-07-25 bestanden** – Fence-Umrandung, Validierung ohne False Positives und die detaillierte `TRANSFORM_CHANGED`-Warnung nach einer echten Placeable-Änderung wurden im GE bestätigt.
- T25: **vollständig bestanden** – rohe und bereits übernommene Fencepoint-Änderungen sowie Placeable-Transforms werden vor Clear und Close geschützt; Speichern und Verwerfen, Backup, Validierung nach Clear, Preplaced-Indexierung und sicherer Reload mit Auswahlwiederherstellung sind bestätigt.
- T26: **am 2026-07-25 bestanden** – `Save All Changes` erkannte rohe Scenegraph-Bewegungen aus mehreren Zäunen auswahlunabhängig und speicherte zweimal je zwei Fencepoints aus zwei Zäunen mit einem gemeinsamen Fencepoint-Backup. Konsole und Status meldeten die gespeicherten Änderungen ohne Erfolgsfenster. Der anschliessende Smoke-Test lief mit `17 bestanden, 0 fehlgeschlagen, 1 übersprungen`; im aktuellen GE-Log traten keine Lua-Fehler auf.
- T27: **am 2026-07-28 bestanden** – der reale Import übernahm keine verschachtelte `productionPoint.storage#farmId`, ergänzte fehlende Mod-Abhängigkeiten und bestand alle übrigen Prüfpunkte.
- T28: **am 2026-07-29 vollständig bestanden** – Abbruch, zentrale Backups, exakte XML-Löschung, unveränderte Resteinträge, Preview-Reload und das Löschen eines echten Preplaced-Nodes wurden bestätigt. Nach Map-Save und GE-Neustart blieb das Preplaced-Placeable entfernt; es traten keine neuen Lua-Fehler auf.
- T29: **am 2026-07-29 vollständig bestanden** – `Jump to` bewegt ausschliesslich bei aktiver Checkbox die Kamera zum gewählten Placeable, Fencepoint oder Preplaced-Parent; Auswahl, Persistenz und GE-Log bleiben korrekt.
- T30: **am 2026-07-31 vollständig bestanden** – atomare gemischte `Save All Changes`-Transaktion mit zwei Placeable-Transforms, einem Fencepoint und genau einem Backup; unveränderter Folgesave ohne erneuten Schreibvorgang sowie Smoke-Test mit `27 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- T31: **am 2026-07-31 vollständig bestanden** – rekursive Unsichtbarkeit von `aiSpline`, `pipeEffect` und `pipeEffectSmoke`, automatische Preplaced-Parent-Auswahl, weiterhin gesperrte temporäre Parents sowie entfernte reine Ergebnisfenster bei unveränderten Sicherheits- und Fehlerdialogen; zwei Smoke-Testläufe bestanden mit `28 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- T32: **am 2026-08-01 vollständig bestanden** – das Map-AS-RiceField mit zwei `field`-Blöcken zeigte je eine korrekt zugeordnete Pumpe; Preplaced-Bounding-Boxes verwendeten ausschliesslich den direkten `placeable`-Teilbaum. Der Smoke-Test bestand mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- T33: **am 2026-08-01 vollständig bestanden** – die visuelle Kontrolle bestätigte bei normalen und echten Preplaced-Objekten eine Bounding-Box ausschliesslich aus dem direkten `placeable`-Teilbaum. Der Smoke-Test bestand mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- T34: **am 2026-08-01 vollständig bestanden** – Positionen wurden mit drei und Rotationen mit zwei Dezimalstellen gespeichert. Direkt nach Öffnen/Reload sowie bei einem identischen Folgesave wurde keine Änderung gemeldet; äquivalente `180`-/`-180`-Eulerwerte blieben unverändert. Der Smoke-Test bestand mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- T35: **am 2026-08-02 vollständig bestanden** – `vehicles.xml` wird beim Dependency-Abgleich berücksichtigt, Fahrzeug- und unbekannte Dependencies bleiben geschützt und nach einer Placeable-Löschung wird nur die explizit betroffene, weder von Placeables noch Fahrzeugen benötigte Dependency entfernt. Der Smoke-Test bestand mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- T36: **am 2026-08-02 vollständig bestanden** – Attributergänzung, vorhandene Werte, ausgewähltes und atomisches Speichern, vollständige `customImage`-Elementlöschung, Metadatenschutz, Transformschutz, Smoke-Test und GE-Log waren erfolgreich.
- T37: **am 2026-08-02 vollständig bestanden** – die blaue Zaunmarkierung verschwindet bei leerer Auswahl und toolkitfremden Nodes; erneute Auswahl, interner Auswahlzustand, Smoke-Test und GE-Log waren korrekt.
- T38: **am 2026-08-02 vollständig bestanden** – fehlendes Attribut, explizites `false` und `true`, normale und echte Preplaced-Placeables, beide Scenegraph-Namensvarianten, Metadatensynchronisierung, vollständige Löschung, Preplaced-Transformschutz, korrektes Laden von `boughtWithFarmlandOverwrite=true` sowie Speichern vor dem Löschen der Vorschauen wurden bestätigt. Das Fenster blieb bei `requested 1469 × 1140` und `initialized 1469 × 1140` stabil; der finale Smoke-Test bestand mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- T39: **am 2026-08-02 vollständig bestanden** – extern entfernte `canBeDeletedOverwrite`-Attribute verschwanden nach dem XML-Reload aus normaler Vorschau und echtem Preplaced-Root. Beim gezielten Löschen blieb die ungespeicherte Verschiebung einer anderen Vorschau erhalten und speicherbar; der erwartete Nachbareintrag wurde im Toolkit-Tree und Scenegraph ausgewählt. Der Smoke-Test bestand mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- T40: **am 2026-08-03 vollständig bestanden** – Joint- und Startpunktrotation, normale `mptPreview_*`-Root-Ausrichtung sowie die lokale `fenceGeometry`-Position `0 0 0` wurden manuell bestätigt. Nach der Korrektur des synthetischen Preview-Parent-Fixtures bestanden zwei vollständige Smoke-Testläufe mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- T41: **am 2026-08-03 vollständig bestanden** – Stallzäune verwenden denselben lokalen Preview-Root-, Rotations- und `fenceGeometry`-Aufbau wie normale Zäune; die abweichenden Sperren für Ganzzaun-Verschiebung, offene Endpunkte und Gate-Punkte blieben wirksam. Der Smoke-Test bestand mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- T42: **am 2026-08-04 vollständig bestanden** – Normale Ganzzaun- und Einzelpunktänderungen, Gate-Rotation, Geometrie und Umrandung, Reload-/Delete-Schutz, Stallzaun-Resets, automatische Root-/Joint-X-/Z-Bereinigung und direkter Fence-Save wurden im GE bestätigt. Der finale Smoke-Test bestand sauber mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- T43: **am 2026-08-05 vollständig bestanden** – Stallobjekt-gebundene Zaunvorschau, importierte Pferdeweide, gemeinsame Stall-/Zauntransformation, ausgewähltes Speichern, starre Gate-Auswahl sowie Stall- und Gate-X-/Z-Reset wurden bestätigt. Nach der Fixture-Korrektur bestand der abschliessende Smoke-Test mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- T53: **Implementierung abgeschlossen, GE-Prüfung offen** – sämtliche Einstellungen ausser `window`, `dialog` und `autoJump` liegen in getrennten Map-Profilen. Der normalisierte vollständige Scene-Pfad hat Vorrang; `modDesc.maps.map#id` stellt das Profil nach einer Pfadänderung wieder her. Ein isoliertes XML-Fixture prüft zusätzlich den Pfad-Fallback und die fehlende Legacy-Migration.
- T54: **vollständig bestanden** – normale Zaun-Nodes und vollständige `[STALL]`-Nodes mit Stallzaun werden nach dem Tree-Aufbau zugeklappt. Reine Tree-Refreshes erhalten eine gültige Fencepoint-Auswahl; nach `Reload XML Data` wird sicher der zugehörige Zaun beziehungsweise Stall selektiert. Übersicht, Auswahl, Synchronisierung, Smoke-Test und GE-Log wurden bestätigt.
- T55: **Teilprüfung bestanden, Restprüfung offen** – der erste reale Nachlauf lud alle 375 Placeables und acht Stallzäune ohne Fehler; Segmentkettenfehler traten nicht mehr auf. Direkte Fence-Nodepfade und die erweiterte Rotationstoleranz benötigen noch einen abschliessenden Reload-/Validate-/Smoke-Lauf.
- T56: **am 2026-08-08 vollständig bestanden** – optionaler Drei-Zustandswert, vollständige Löschung, normale und echte Preplaced-Placeables, XML-/Scenegraph-Synchronisierung, Preplaced-Transformschutz, Backup-/Statusausgabe und Fensterstabilität wurden bestätigt. Der Smoke-Test bestand mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- T58: **am 2026-08-08 vollständig bestanden** – getrennte normale Zaunzüge besitzen eigene editierbare offene Enden; Gates an Teilstückenden sowie isolierte Gates bleiben vollständige starre Einheiten. Tree-/Scenegraph-Synchronisierung, Transformationen, Schutzpfade, Save, Backup und Reload wurden auf Testkarte B bestätigt.
- T59: **am 2026-08-08 vollständig bestanden** – Stallzaun-Gates folgen demselben vollständigen `gate_###`-Modell wie normale Gates und dürfen als starre Einheit verschoben beziehungsweise um Y gedreht werden. Alle fünf realen Testkarte B-Gates, stallspezifische Sperren, Konfliktschutz, Save und Reload wurden bestätigt.
- T59-Topologie: Von 157 auf Testkarte B ausgewerteten Stallzaun-Übergängen liegen 154 bei höchstens 1 mm. Die einzigen drei Abstände über 10 cm gehören zum Schweinestall `placeable360210cb082e36b695fa7ec0f897835a` und betragen 26,3 cm, 34,4 cm sowie 69,1 cm. Eine ausschliesslich für die Segmenttopologie verwendete 1-cm-Toleranz verbindet deshalb unter anderem das Pferdestall-Gate von `placeableeff6e01b78f032571f46e517b065e8f6`, ohne echte getrennte Läufe zusammenzuführen; Änderungs- und Speichervergleiche bleiben millimetergenau.
- Testkarte B enthält insgesamt fünf Stallzaun-Gates in vier Placeables: `gate_001`, `gate_002`, `gate_006`, `gate_017` und `gate_052`. T59 prüft alle fünf realen Einheiten sowie die beiden unterschiedlichen Grenzfälle „1 mm verbundener Übergang“ und „34,4 cm abgesetztes Gate“.
- T59-Konfliktschutz: Der reale Ablauf mit offenen Änderungen an `placeable:112`, atomarem Speichern von `placeable:113` und anschliessendem Reload erzeugte fälschlich `Fence point coordinates changed externally`. Backup und aktuelle XML enthielten für `placeable:112` jedoch exakt dieselben 54 Segmente. Ursache war ein einzelner gespeicherter Ausgangswert für zwei innerhalb der Topologietoleranz zusammengefasste, ursprünglich um 1 mm verschiedene Segmentseiten. Getrennte Vorher-/Nachher-Ausgangswerte beseitigen den Fehlalarm, ohne Identitäts-, Segment-ID-, echte Koordinatenkonflikt-, Backup- oder Nachverifikationsprüfungen zu entfernen.
- Gemeinsamer T58-/T59-Abschluss: Nach vollständigem Toolkit-Neustart bestand der Smoke-Test mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Im relevanten GE-Log traten keine neuen Lua-Laufzeitfehler auf.
- Abschliessender Real-Map-Regressionstest: **am 2026-07-30 vollständig bestanden** – alle dokumentierten Lade-, `deletedNodes`-, Terrain-, Backup-, Fehlerisolations-, Clear-, Save-/Neustart-, Validierungs- und XML-Diff-Prüfungen waren erfolgreich.

## Offene Punkte und Risiken

### Priorität A – vor Version 1

- Keine offenen Punkte aus T35–T46 oder dem bisherigen abschliessenden Real-Map-Regressionstest.

### Priorität B – UX und Robustheit

- Keine offenen Implementierungspunkte. Die mapbezogenen Einstellungen benötigen noch die reale T53-Prüfung. Die visuelle T52-Sequenz ist bestätigt; nur ein echter langer Toolkit-Fehler- oder Sicherheitsdialog bleibt als zusätzlicher Realfall offen. Die gerichtete Reparatur und der automatische XML-Cache-Refresh vor `Validate Data` sind mit T50 und T51 bestätigt; ein verwaister `isPreplaced`-XML-Eintrag kann mangels Geometrie und Transform weiterhin nur gelöscht werden. Die zusätzliche Dependency-Bestätigung ist nicht erforderlich.

### Priorität C – optionaler Komfort

1. Längere Lade-/Validierungsvorgänge mit Fortschrittsanzeige versehen.
2. Optionales AutoLoad erst nach stabiler Version 1 bewerten.
3. Plugin-Architektur weiterhin ausserhalb des Version-1-Scopes lassen.

## Empfohlener Feinschliff-Plan

### Sprint A – Release-Sicherheit und Wahrheit in der Doku (0,5–1,5 Tage)

- Testnummerierung T01–T29 beibehalten; der Debug-Listener-Test ist T15, die terrainadaptive Zaunvorschau T16, die Creator-Usability T20, Preplaced-Sperre und Backup-Aufbewahrung T21/T22, Tree-/Scenegraph-Synchronisierung T23, Fence-Draw-/Transformvalidierung T24, Schutz ungespeicherter Preview-Änderungen T25, direktes Multi-Fence-Speichern T26, der Savegame-Import T27, das Löschen eines ausgewählten Placeables T28 und der Kamera-Sprung T29.
- Die bestandenen T11 und T13–T14 im GE-Testskript beibehalten.
- Den bestandenen manuellen I3D-Persistenztest T12 im Testprotokoll führen.
- Szenarien, README und tatsächliche Resultate synchronisieren.
- Akzeptanz: reproduzierbarer Lauf mit 0 Fehlern und dokumentierten XML-/I3D-Diffs.

### Sprint B – geschlossener Benutzerworkflow (1–2 Tage)

- **Umgesetzt:** Der konservative Dependency-Abgleich bleibt eine explizite Aktion ohne zusätzlichen redundanten Bestätigungsdialog.
- **Umgesetzt:** Clear-Status und asynchrones Ergebnis werden korrekt in UI und optionalem Completion-Callback dargestellt.
- **Umgesetzt:** Die UI bezeichnet den gemeinsamen Ordner der entpackten Mods eindeutig und zeigt nach dessen Auswahl einen tatsächlichen Mod-Unterordner als Beispiel.
- Akzeptanz: neues Mod-Placeable lässt sich ohne manuelles XML-Editieren vom Extract-Ordner bis zum sicheren Sync bearbeiten.

### Sprint C – Release Candidate (0,5–1 Tag)

- **Bestanden am 2026-07-30:** Gemischten Real-Map-Test vollständig fahren.
- **Bestanden am 2026-07-30:** GE-Neustart und Map-Save kontrollieren.
- README-Release-Checkliste finalisieren.
- Akzeptanz: M1–M5 und die bereinigte Definition of Done sind nachweislich erfüllt.

### Optionaler Sprint D – Debug Draw (1–2 Tage)

- **Implementiert am 2026-07-29:** `MPTDebugRenderer.lua`, Gebäude-OBB, Placeable-Namenslabel, Auswahlhervorhebung, XML-/Ist-Positionslinie und segmentbasierte Fence-Umrandung.
- **Implementiert:** Listener-Lifecycle für Clear, Close, Reload und XML-Wechsel.
- **Vollständig bestanden am 2026-07-29:** T15 bestätigte Debug Draw, OBB-Abgrenzung, Label-Darstellung und Listener-Lifecycle ohne neue Overlay-Warnungen.

## Empfohlene Version-1-Abnahmekriterien

- Alle Cache-Einträge bleiben trotz einzelner Ladefehler sichtbar und Batch-Aktionen laufen weiter.
- Ein Einzel- oder Batch-Sync verändert bei bestehenden Einträgen ausschließlich `position` und `rotation`.
- Vor Batch-Schreibvorgängen entsteht ein nutzbares Backup.
- Clear entfernt alle temporären Vorschauen, nie echte Preplaced-Nodes.
- Nach Map-Save und GE-Neustart existiert kein temporärer Preview-Root in der I3D.
- Dependencies werden nachvollziehbar ergänzt; ungenutzte Einträge bleiben erhalten.
- Der dokumentierte Import-/Bearbeitungsworkflow entspricht exakt den sichtbaren UI-Aktionen.
- Ein vollständiger GE-Smoke-Test läuft mit 0 Fehlern und 0 ungeklärten Übersprüngen.
