# README, website and user guide

- The website repo is `~/roulibrr-webstie` (spelled that way on disk), Hugo. Its Justfile points at this repo as `../cyckling-project`.
- Home page screenshots: names in `data/screenshots.yaml`, images in `static/img/<name>.jpg` (1280×720), and `shot_<name>_title` / `shot_<name>_alt` in all 7 `i18n/*.yaml`. Feature bullets: `data/features/<lang>.yaml`, one per language.
- User guide: `content/docs.md`, English only. Screens use `{{< shot "name" "alt" >}}` with one `x y w h` line per numbered box (pixels of the 1280×720 shot); box n matches list item n.
- Translate with the app's own words: look the term up in `assets/i18n/strings.csv` (fr: "carte" for map pack, "parcours" for route; pt: "percurso").
- Build check without touching the tracked `public/`: `hugo --gc --minify --panicOnWarning -d <scratchpad>/site` (or `nix run nixpkgs#hugo --`).
- README screenshots live in `docs/screenshots/*.jpg`, in a 2-column table under "## Screenshots". Captures: the `menu-screenshots` skill.
