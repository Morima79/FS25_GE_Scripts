# Tasks

- Nach dem einfügen eines neuen Zaunabschnitts wird die vorschau nicht geladen
- Toolkit Tree wird zweimal hintereinander neu aufgebaut, nachdem laden der Vorschau
- Vertikale Toolbar braucht eine Optimierung, es gibt vertikal keinen platz mehr für Buttons
- ist Load selected Preview nicht überflüssig geworden?
- Beim verschieben von Zaunpunkten und Gates sollte die Vorschau automatisch aktualisiert werden.
- Das Pefix bei der Konsolen Ausgabe kürzen von `ModPlaceableToolkit:` zu `[MPT]`
- Das Fenster für das auswählen eines Tores ist niedrig, sollte mind. doppelt so hoch sein.
- Schön wäre es, wenn der Zaunname für die Torliste aus den storeitems gelesen wird, ideal wäre der Anzeigename wie im Spiel.
- Prüfen ob die icon Bilder im Fenster angezeigt werden können wenn ein tor ausgewählt wird. Problem bei den jetzigen Bezeichnungen hat man keine Ahnung um welchen Zaun es sich handelt
- Einfügen eines neuen Zauns über dieselbe ähnliche liste wie die Zauntore einfügen, anstatt über Add Placeable
- Die richtung eines Zaunabschnitts wechseln, Startpunkt wird zum end Punkt
- Vielleicht wäre es besser die Zaunbearbeitung inkl. Tree mit den Zäunen in einem seperaten Tab im Toolkit anzuzeigen, im kompletten tree werden die zäune weiterhin angezeigt aber nur zum auswählen, Zum berabeiten wechselt man auf das Zaun Tab. Würde das Button platz problem entschärfen.
- Warum sind die mptPreview_* unter Fences keine gesperrten transformgruppen? Wenn diese nicht gesperrt sind wird in der szene beim selektieren immer fenceGeometry selektiert anstatt mptPreview_
- Das merken und wieder selektieren muss dringend verbessert werden, ich erwarte eigentlich nach jeder aktion, dass meine auswahl erhalten bleibt. egal was ich gerade ausgewählt habe.
- Nach dem einfügen eines Tores wird der komplette toolkit tree neu aufgebaut, finde ich völlig übertrieben, und optisch sieht es sogar aus als würde er auch hier zweimal aufgebaut. und die selektion im scenepraph nach dem einfügen funktioniert immer noch nicht. Wenn ich ein placeable hizufüge funktioniert die scenegraph auswahl auch, warum als bei zauntoren und abschnitten nicht. der toolkit tree ist nicht das problem
