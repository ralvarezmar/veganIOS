# Changelog

All notable changes to VeganLens (iOS) are documented in this file.

This is the primary changelog in English. `CHANGELOG.es.md` is its Spanish
translation. Update both changelog files together when adding or publishing a
version so that App Store Connect can provide notes in both languages.

## [Unreleased]

### Changed
- The contact email in the privacy policy, support pages and store listings is now ramivisuals1@gmail.com.

## [2.0.13 (98)] - 2026-12-29

### Changed
- "Wrong verdict?" reports are now addressed to ramivisuals1@gmail.com.

- Settings now start with "Allergens and alerts": your allergens with a summary of the ones you watch, the option to also warn about traces, and the ingredient and additive watchlists, which can be collapsed. Accessibility and appearance moved to the end, just before data and storage.

### Fixed
- Vegan verdict: flavourings named after meat or fish (for example "condimento preparado sabor a ternera", "aroma de pollo" or "beef flavouring") are now doubtful instead of non-vegan, because they are usually synthetic or plant-based. Meat followed by a flavour ("carne de pollo con sabor a barbacoa") is still non-vegan.

## [2.0.12 (97)] - 2026-12-29

### Added
- Settings lets you choose the system, light or dark theme, preview accessibility changes and switch between simple and detailed product views. You can also enable continuous scanning and turn off alternative searches.
- B12 and vitamin D reminders show the next scheduled notification, let you test alerts and link to iOS notification permissions when disabled.
- Check the last successful export date, the number of cached products and the size of their data. About VeganLens explains the analysis and its sources.
- When a product is missing or lacks ingredients, you can analyze a photo of the label directly from the result. Finish a continuous scan to review uncertain, unknown and non-vegan products in a shopping summary.
- Product pages flag changes in the verdict or recorded composition between complete lookups and let you compare the previous and current data. A data update does not confirm a recipe change.
- Tap a highlighted ingredient to check its origin and the glossary. You can add ingredients and additives to your watchlist from their details.

### Changed
- Settings groups options under Personalization, Wellbeing, Tools, Data and Storage, and Information. The profile shows allergen and watchlist counts. Scheduling controls only appear for enabled reminders.
- Vegan results no longer repeat the ingredient list as evidence. Other results show up to three reasons first, with an option to see the rest. Product pages prioritize personal alerts and let you expand ingredients, additives, allergens and nutrition.
- Verdict titles, icons and colors are more consistent, with improved VoiceOver navigation. Statistics are also accessible from history and the glossary from additives.

### Fixed
- Automatic barcode detection respects vibration and sound preferences.
- If you have not set a B12 reminder time, notifications default to 09:00 as shown in Settings instead of midnight.
- Products that Open Food Facts classifies as vegan and whose animal ingredients are only traces explain that they are traces. Identified traces are distinguished from added ingredients.

## [2.0.11 (96)] - 2026-12-28

### Fixed
- Settings: the vitamin D reminder showed "b12_reminder_frequency" instead of "How often", and the scanner vibration and sound options showed their internal names. The vitamin D day picker is now labelled "Day of the week".

## [2.0.10 (95)] - 2026-12-28

### Added
- Vitamin D reminder in Settings: every week, every 2 weeks or every month, with the time and the day of the week or month you choose. In shorter months it comes on the last day. The notification has a "Taken it ✅" button that skips the reminder until the next period.

## [2.0.9 (94)] - 2026-12-17

### Changed
- "Wrong verdict?" is now a small exclamation-mark button inside the verdict, and it opens your email app with the report addressed to r.alvarezmar@gmail.com; if there is no email app, the share menu opens as before.
- Ingredient analysis: product titles, "Ingredients" headings and nutrition facts that Open Food Facts lists as ingredients are no longer shown as unconfirmed ingredients (for example "Ingredientes", "Por" or "valor energético").

## [2.0.8 (93)] - 2026-12-16

### Added
- "Wrong verdict?" button on the product page: it shares a ready-made report with the barcode, the verdict, its reason and the ingredients, so wrong verdicts can be fixed with real cases.

### Changed
- Ingredient analysis: product titles, "Ingredients:" headings, nutrition facts and percentages in the ingredient text no longer leave a product as "uncertain origin", and more plant ingredients are recognised (orange, cinnamon, palm, walnuts, almonds, vanillin…). When an ingredient's origin still cannot be confirmed, the reason now names it. Products with only an ingredient text and no Open Food Facts classification are shown as vegan (indicative) when every ingredient is plant-based or neutral.

## [2.0.7 (92)] - 2026-12-11

### Added
- B12 reminder: a "Taken it ✅" button on the notification and an "I took it today" button in Statistics, which also shows your current and best streak. If you have already marked it, that day’s reminder is skipped.

## [2.0.6 (91)] - 2026-12-09

### Added
- Analyse ingredients with a photo: you can now choose a photo from the gallery as well as take one.

### Changed
- The app is now built with Xcode 27 and the iOS 27 SDK, as required by the App Store.
- B12 reminder: 12 new messages, for example "B12 won’t take itself." or "Hi, it’s your nervous system. Are we taking that B12 or what?". There are now 20 in rotation.

## [2.0.5 (90)] - 2026-12-01

### Changed
- B12 reminder: each notification now shows a random, friendlier message (for example "Your B12 misses you! 💊") instead of "It is time for your reminder", never the same one twice in a row.

## [2.0.4 (89)] - 2026-11-30

### Fixed
- Verdict reason: doubtful ingredients such as sugar, flavourings, vitamin D, wine or glycerol are now shown in the app language instead of the language of the product label (for example "Sucre" on a French label).

## [2.0.3 (88)] - 2026-11-30

### Changed
- Product page: the product photo is now shown large at the top of the page, next to the name, instead of further down below the buttons.

## [2.0.2 (87)] - 2026-11-27

### Fixed
- Scanner: the camera frame and the card under it are laid out between the top bar and the bottom navigation again, so the card is no longer partly hidden behind the tabs and the frame is centred in the visible area.

## [2.0.1 (86)] - 2026-11-26

### Added
- B12 reminder: you now choose the days of the week for the reminder, for example Monday and Thursday, instead of every 1, 2, 3 or 7 days. All days are selected by default; a weekly reminder keeps its current day.

## [2.0.0 (85)] - 2026-11-26

### Added
- Bottom navigation with Scan, Library (history and favourites), Shopping and Settings, as on Android. Each tab keeps its own screens when you switch.
- Shopping list: shows how many products are saved for offline use, with a button to prepare the rest before going to the shop.
- Compare: allergens, traces, flagged ingredients and nutrition per 100 g, with a "Differences only" switch. Medicines are shown as not comparable.
- Favourites: new "What changed" screen with the verdict before and after each automatic check and the reason for each.

### Changed
- Contributions are a draft on the device. Nothing, not even photos, is published until you tick the consent box and tap "Publish contribution". Parts already sent are not sent again when retrying.
- A product only counts as having verdict data when it has a vegan seal, a decisive Open Food Facts tag or ingredients with a known status. If a lookup is incomplete, the saved copy with verdict data is shown instead.
- Automatic checks of favourites and recent scans retry unfinished checks every 15 minutes instead of waiting a day.
- Product result: the allergens card separates declared allergens from "may contain" traces and reminds you that a vegan verdict does not rule out allergens. The header says whether the data was retrieved online or comes from a saved copy, and how old it is.
- Medicines: the search says when CIMA or openFDA could not be checked, the verdict only uses the listed excipients (words in the description are shown as mentions to check in the leaflet), and the result reminds you to read the leaflet and ask your doctor or pharmacist.

### Fixed
- Scanner: the card under the camera fits above the new bottom navigation, so it no longer scrolls on phones such as the iPhone 16.
- Products in the shopping list and favourites are no longer removed from the offline cache.
- A "may contain" warning in brackets no longer turns the following ingredients into traces, additives written as "E 120" or "E-120" are recognised, and a "meat substitute" category is no longer treated as proof that a product is vegan.

## [1.27.2 (84)] - 2026-11-25

### Changed
- The message sent when sharing a medicine is a single line, like for products, for example "Ibuprofen Cinfa 600 mg: Suitable ✅". The card does not change.

### Fixed
- Search by name: the search box looked inactive because it had the same colour as the card around it, and it only reacted when tapping right on the text. It now looks like a text field, with a border that lights up while typing, and tapping anywhere on it opens the keyboard. Choosing "Food" or "Medicines" also puts the cursor in it.

## [1.27.1 (83)] - 2026-11-24

### Changed
- Shared results have much less text. The card shows the photo, name, brand and verdict, plus the "no dairy, no eggs…" checks when it is vegan or the ingredients that cause the verdict when it is not. The message sent with the card is a single line, for example "Oat cookies: Suitable ✅".

## [1.27.0 (82)] - 2026-11-24

### Added
- The scanner now reads the DataMatrix (the small square code) on Spanish prescription and funded medicines, which no longer carry a regular barcode, and opens the medicine card from its national code.

### Fixed
- Food search by name works again: it now uses the new Open Food Facts search engine, because the old one was failing with "service unavailable" in more than half of the searches. The old one is still used as a backup.

## [1.26.0 (81)] - 2026-11-20

### Added
- Search by name now has a Food / Medicines selector. Medicines are searched in CIMA (Spain) and openFDA (US) and open the blue medicine card.
- When a food search finds nothing, a "Search medicines" button repeats the search among medicines.

## [1.25.16 (80)] - 2026-11-19

### Fixed
- Medicine share card: the background cross no longer sits right behind the "Medicine" badge.

## [1.25.15 (79)] - 2026-11-19

### Changed
- What to test: scan a medicine box (Spanish codes start with 847000; US codes are UPCs starting with 3).
- Check the blue medicine card: excipients, animal-origin, gluten and lactose warnings, profile allergen alerts, leaflet link and sharing.
- The pill character must appear only on medicines, never on food.
- If a code isn't found, try "Search as a product".
- Built with the newest Xcode and iOS SDK available on the build machines.

## [1.25.14 (78)] - 2026-11-19

### Added
- Medicine scanning: scan a medicine barcode to check its excipients. Spanish medicines are looked up in CIMA (AEMPS) and US medicines in openFDA.
- Medicine results flag animal-derived excipients (gelatin, lactose, shellac…), ingredients of doubtful origin (magnesium stearate, glycerol…), gluten, lactose and the allergens in your profile, with a reminder to check with your doctor or pharmacist.
- Medicines get their own blue result and share card with a new pill character, which only appears on medicine scans.

### Changed
- The Spanish nickname of the chickpea is now "Garbancid Campeador".

## [1.25.13 (77)] - 2026-11-17

### Added
- 15 new characters in the rotation: chickpea, lentil, edamame, tempeh, almond, peanut, walnut, oat, an oat milk carton, tomato, garlic, cauliflower, beetroot, olive and fig.

### Changed
- Character nicknames ending in "-chu" have been renamed (for example, Manzachu is now Manzaflor and Fresachu is now Fresalix).

## [1.25.12 (76)] - 2026-11-17

### Added
- New green melon character, with arms and legs, added to the character rotation.
- Favorites are rechecked in the daily update check when the app opens (up to 10 per day, taking turns), and a notification tells you when a favorite's vegan verdict changes, for example after a recipe change.

### Changed
- Zucchini character repainted with smooth, even shading and a glossy highlight: no more blotchy patches, more volume, a fresher stem, and its arms and legs now match the body colour.

## [1.25.9 (75)] - 2026-11-16

### Changed
- Zucchini character has a friendlier face: new bright eyes with highlights, a cute smile and rosy cheeks, the dark streak under its eye removed and a fresher green.

## [1.25.8 (74)] - 2026-11-12

### Added
- Share card fills its free space with an allergens note, an "Analyzed with VeganLens" footer and, for vegan products, a short verdict reason, a larger product photo and a "No dairy · No eggs · No meat or fish · No honey" checklist.

### Changed
- Zucchini character redrawn: clean outline without the white halo, stray marks removed, double resolution and a sharp VEGAN badge.

## [1.25.6 (72)] - 2026-11-12

### Added
- Share card shows quantity, Nutri-Score, Green Score and NOVA chips, plus vegan label, traces and palm oil notes when available.

### Changed
- Character VEGAN badges redrawn as sharp, evenly proportioned badges.

## [1.25.5 (71)] - 2026-11-12

### Changed
- Share card layout: smaller verdict icon, headline and character; larger product card with the product photo next to its name.

## [1.25.4 (70)] - 2026-11-12

### Changed
- The share card now includes a small photo of the product when one is available.

## [1.25.3 (69)] - 2026-11-11

### Changed
- Verdict reasons now show animal ingredients in the app language (e.g. Dutch "garnaal" appears as "shrimp"), using Open Food Facts ingredient ids and a catalogue shared by Android and iOS.
- Redesigned share card: fixed 4:5 format with a large verdict icon, product card and a random VeganLens character each time you share.

## [1.25.2 (68)] - 2026-11-11

### Added
- Dish photo: recognises many more foods (bread, rice, soup, sushi, meat, fish, cheese, egg, legumes…), shows calories per food with a portion selector (small, normal, large), gives a non-binding animal/plant hint and can analyse a photo from the gallery.

### Fixed
- Dish photo food names were shown as untranslated keys.

### Changed
- Additive names and explanations (glossary and result) are now available in all 6 app languages, from a catalogue shared by Android and iOS.

## [1.25.1 (67)] - 2026-11-11

### Added
- Cherry character back in the cover rotation and mascot gallery, with the new artwork.

## [1.25.0 (66)] - 2026-11-05

### Added
- Ingredient and additive glossary: searchable list of animal-derived ingredients and E numbers with origin and plant alternatives; flagged ingredients in a result now explain why.
- Backup: export history, favorites and shopping list to a JSON file and import it on another device (shared format between Android and iOS; importing never deletes existing data).
- Share the shopping list as text.
- Your stats: products scanned, verdict breakdown, last 30 days and most scanned categories, calculated on the device.
- Chain-scan sessions show a running summary of suitable, not suitable, doubtful and no-data products.
- Shopping list: add products from their result with the cart button, tick them off and remove the checked ones.
- Sharing a result now sends a generated card image with the verdict, product and reason instead of the product photo.
- Products in your history that had no information are rechecked once a day; you get a notification when Open Food Facts adds data.

- The scanner screenshot now highlights faster barcode detection with an in-flow analysis state.

- The scanner store artwork now uses a clean VeganLens header instead of overlaying text on the older screenshot.

- The promotional set now includes a complete positive-result screen with verdict, confidence, evidence, ingredients, and allergens.

- iOS store screenshots now use the requested 1242×2688 px dimensions, and the scanner artwork uses the VeganLens name.

### Changed
- The iOS store screenshots now use a more promotional layout with clearer benefits, stronger hierarchy, and consistent privacy messaging.

### Added
- Product analyses now expose explicit high, medium, or low confidence.
- A separate experimental dish-photo flow reports probable visible foods and a deliberately broad calorie range.
- Eight 1080×1920 Google Play screenshots and a 1024×500 feature graphic are included as store assets.

### Removed
- Removed the cherries character from the gallery and splash screen.

## [1.21.0 (52)] - 2026-09-14

### Changed
- The portada now offers 30 cooking and vegan nutrition tips instead of 16.
- The portada stays visible for 7 seconds so there is more time to read each tip.

## [1.20.0 (51)] - 2026-09-14

### Changed
- Cover tips now share cooking and vegan nutrition tricks, and Spanish devices display them again.

## [1.19.0 (50)] - 2026-09-14

### Fixed
- Keep scanning now resolves products one at a time, so scanning several products in a row no longer fails with a connection error.
- A busy Open Food Facts server is now reported as such instead of a generic connection error.

## [1.17.0 (48)] - 2026-09-11

### Changed
- Stale cached products remain available offline with their cache age shown.
- Cache eviction now protects favourite products.

### Fixed
- Scanner help cards stay compact and keep the viewfinder clear with large fonts.

### Fixed
- History and favourite cards keep their compact layout when verdict filters show long labels.

## [1.16.0 (47)] - 2026-09-10

### Changed
- History and favourites now keep the vegan verdict and can be filtered by verdict.
- Keep scanning now shows a capped, deduplicated list of results and history keeps the 300 most recent scans.

## [1.15.0 (46)] - 2026-09-10

### Changed
- The reason for a doubtful verdict names the ingredient and asks you to check its origin.
- The scanner viewfinder is no longer stuck to the help card.

## [1.14.0 (45)] - 2026-09-09

- Optional local B12 reminder, with the time and frequency you choose.
- Illustrated characters in onboarding and empty states.
- Undo when deleting from history and favourites, and the verdict is now announced by screen readers.
- Scanner: flashlight and zoom, with pinch-to-zoom.
- Dairy-named flavourings no longer trigger a non-vegan verdict; they are reported as doubtful.

## [1.13.0 (44)] - 2026-09-08

- Scan loading now shows the current data-source phase and can be cancelled.
- A different vegan tip appears on the portada at each app start.

## [1.12.1 (43)] - 2026-09-07

### Changed
- Environmental impact cards are simplified and omit sections without data.
- Green Score details moved to the badge sheet.
- The Strawberries mascot (Fresados) now shows two strawberries.
- The mascot gallery detail no longer crops tall characters.

## [1.12.0 (42)] - 2026-09-04

### Added
- Environmental impact cards now explain the footprint scale and stages, Green Score adjustments, packaging recyclability, and data quality.

### Fixed
- Products without ingredient data now explain why an automatic vegan verdict is unavailable.

## [1.11.1 (41)] - 2026-09-03

### Fixed
- Network failures are no longer mistaken for missing products, and the offline cache is used when available.
- The Open Products Facts domain is now correct.
- Photo uploads no longer report false errors and explain the reason when they fail.

## [1.11.0 (40)] - 2026-09-02

### Added
- Product results now show carbon-footprint levels and estimated packaging and transportation impacts.

### Changed
- Release notes are now published in English as well as Spanish.

## [1.10.3 (38)] - 2026-09-02

### Fixed
- Vegan seals take precedence over non-vegan tags, cross-contamination traces do not condemn the product, and conflicting ingredients are named.
- Non-vegan analysis tags are now checked against the ingredient list before condemning the product.
- The mascot gallery keeps detail nicknames and the last row clear of system bars.

## [1.10.2 (37)] - 2026-09-01

### Fixed
- Product results use prepared nutrition values when Open Food Facts has no as-sold values, and indicate the nutrition basis shown.

## [1.10.1 (36)] - 2026-09-01

### Fixed
- Carbon-footprint data is now also read from Open Food Facts' legacy `ecoscore_data` block.

## [1.10.0 (35)] - 2026-08-31

### Added
- Product results show the Green Score with its numeric value, Open Food Facts nutrient levels, added sugars, and the carbon footprint, indicating whether it is declared on the packaging or estimated from Agribalyse.

## [1.8.0 (33)] - 2026-08-26
- Gallery mascots now have their own names.

## [1.5.0 (29)] - 2026-08-25

### Added
- Twenty-eight new characters from the new artwork sheet join the welcome-cover rotation, for a total of forty-three.
- The welcome-cover character artwork has been improved and its «VEGAN» badges redrawn.
- A little hidden mascot gallery is waiting for curious people who want to meet all the welcome-cover characters.
- A visible acknowledgements row thanks the people who test the app before each release.

## [1.4.1 (28)] - 2026-08-24

### Added
- The VeganLens mascot is added as the app icon, along with a rotating illustrated welcome cover.

- The iOS additive catalogue is synchronized with Android, including E-codes of animal and uncertain origin.
- Sharing a result includes the product image when available and keeps the Open Food Facts link.

### Changed
- The welcome cover remains visible for up to five seconds, and its crops together with the recentered icon use the revised artwork.
- The `citrus` character is removed from the welcome-cover rotation.
- Photo ingredient analysis extracts the relevant section, supports all six OCR languages, and handles multilingual packs and German compounds more safely.

## [1.2.0 (24)] - 2026-08-20

### Added
- E270 and E428 are added to the catalogue, with information about their origin.
- Ingredient lists can be photographed and analyzed locally with editable OCR, conservative verdicts, and warnings about unrecognized segments.

### Changed
- The offline cache keeps products for 14 days before considering them expired.
- Ingredients identified as animal-derived cause the product to be marked as non-vegan and are shown as the reason for the verdict.

## [1.1.0 (23)] - 2026-08-12

### Changed
- The verdict explains which ingredient causes it and whether the conclusion comes from Open Food Facts data or an indicative text detection; it also recognizes vegan seals and meat-substitute categories.
- A shared corpus checks that the analyzer's key cases continue to produce consistent results.
- Ingredient normalization removes Open Food Facts HTML markup before resolving its entities.

## [1.0.1 (22)] - 2026-08-07

### Changed
- Open Food Facts contributions are explained correctly: they do not require an account or sign-in and are published through the app account.
- The offline cache expires after 60 days, and expired data is no longer shown.
- Nutritional data and the verdict are read as complete units by screen readers, including their values and units.
- Distribution, automated testing, localization, and screenshot processes are improved; the app and its documentation now use the VeganLens name.

## [1.0.0 (20)] - 2026-08-06

### Changed
- The changelog and TestFlight testing notes are split by published version.

## [0.1.2] - 2026-08-05

### Added
- Energy is shown in kJ when the product does not provide kilocalories.
- Model decoding tests use example responses from Open Food Facts.

### Changed
- The CI flow is adjusted to assign builds to the TestFlight group correctly.
- Network timeouts are shorter and reads have a single retry; writes are not retried.

### Fixed
- Tolerant decoding of Open Food Facts responses means a malformed field no longer discards the whole product, and `nova_group` accepts a number or text.
- Contribution status is interpreted whether it arrives as a number or text, with clearer error messages.

## [0.1.1] - 2026-08-05

### Fixed
- Nutritional values were not shown on the result screen: the complete product is now requested from Open Food Facts and numeric values delivered as text are accepted, as on Android.
- Contributions to Open Food Facts failed because OFF no longer accepts anonymous submissions; they are now authenticated with a shared app account configured by CI.

## [0.1.0] - 2026-08-04

### Added
- Ingredient-based verdicts with accessibility improvements and a new app icon.

## [0.0.2] - 2026-08-04

### Changed
- Signing, export, and distribution-validation flow adjustments for the App Store.

## [0.0.1] - 2026-08-03

### Added
- Italian and Portuguese languages, on-device ingredient translation, score explanations, a palm-oil warning, and a scanning widget on the home screen.
- macOS build CI in GitHub Actions.
- A contact email, Spanish and English privacy policies on GitHub Pages, and a link from the app.
- The app is renamed to VeganLens, with the identifier updated to `com.ralvarezmar.vcheck`.
- Macronutrient distribution and a Nutri-Score badge on the result screen.
- Visible attribution to Open Food Facts (ODbL), accessibility with underlining and reading of highlighted ingredients, complete ES/EN localization, and an MIT license.
- An App Store description in the README (subtitle, promotional text, and full description).
- Open Pet Food Facts as a fourth fallback database.
- A loading state while databases are queried.
- Color highlighting of animal-derived or doubtful ingredients in the list.
- A focus frame, help text, haptic feedback, and visual confirmation in the scanner.
- Clearer empty and error states, with a “Retry” button for network failures.
- History in cards with a product thumbnail.
- Better dark-mode support with system colors and materials.
- A privacy policy (`PRIVACY.md` and a `/docs` page for GitHub Pages).

### Changed
- A lavender accent in dark mode while keeping green in light mode.
- The app is renamed to **VeganLens**.
- A general interface redesign: a verdict banner with a subtitle and source indicator.
- The ingredient list is shown as flowing text; only doubtful and unsuitable items are highlighted.
- More robust ingredient-name cleanup, including HTML entities, markers, and spaces.
- Search continues querying the remaining databases when one source does not provide vegan data; “Not enough data” is shown only if none of them do.

## [2026-07-03]

### Added
- A SwiftUI app for iOS 17+ with an EAN/UPC barcode scanner using AVFoundation.
- Product queries to Open Food Facts (ingredients, additives, allergens, and nutrition).
- A vegan verdict (Suitable / Not suitable / Doubtful / No data) based on ingredient analysis.
- Open Beauty Facts and Open Product Facts as fallback sources.
- A message with the databases consulted when there is not enough information.
- A local scan history with SwiftData.

### Changed
- The verdict wording is changed to “product suitable for vegans”.

### Fixed
- HTTP 404 responses are treated as “product not found” instead of a network error.
