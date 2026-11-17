# Finderly

Finderly is a Flutter app for finding good places near you: restaurants, cafes, turfs, fast food, bakeries, gyms, parks, pharmacies and ATMs. It puts what's around you on a live radar, lists the closest picks, gives each place a details page with directions, and lets you save the ones you like.

Places and map tiles come from OpenStreetMap, so the app needs no paid places or maps key. Accounts and cloud sync for saved places use Firebase.

## Screenshots

| Landing | Explore | Explore (dark) | Place details |
| --- | --- | --- | --- |
| ![Landing](docs/screenshots/1_landing.png) | ![Explore](docs/screenshots/2_explore.png) | ![Explore dark](docs/screenshots/3_explore_dark.png) | ![Details](docs/screenshots/5_place_details.png) |

| Your spots | Profile | Location off | Filters |
| --- | --- | --- | --- |
| ![Saved](docs/screenshots/6_saved.png) | ![Profile](docs/screenshots/7_profile.png) | ![Location off](docs/screenshots/8_location_off.png) | ![Filters](docs/screenshots/9_filters.png) |

| Choose an area | Surprise me |
| --- | --- |
| ![Location picker](docs/screenshots/10_location_picker.png) | ![Surprise me](docs/screenshots/11_surprise.png) |

Screenshots are rendered with sample data by `flutter test screenshots --update-goldens`. The Map tab needs live map tiles, so it is not part of that set.

## Features

- **Nearby radar:** Explore opens on a radar with you in the middle and every nearby place as a pin in its real direction and distance. It zooms to fit what it finds and works without map tiles.
- **Choosing where to look:** use your current location, search any area, landmark or city, drop a pin on the map (the spot is named for you), jump back to a recent area, or pick a popular city.
- **Open now:** opening hours from OpenStreetMap are read to show "Open · till 11 PM" or "Closed · opens 8 AM tomorrow" on every place, with an Open now filter.
- **Categories:** restaurants, cafes, turfs, fast food, bakeries, gyms, parks, pharmacies and ATMs, each with its own colour and icon.
- **Closest picks and the full list:** the nearest five as big cards, then everything nearby with walking time and open status.
- **Quick filters:** one tap for Open now, Walkable (within 1 km) or Can call; the full filter sheet adds radius, sort and opening hours listed.
- **Surprise me:** can't decide? Finderly picks a spot for you, preferring places that are open, and you can spin again.
- **Map:** the same places as Finderly pins on an OpenStreetMap map, with the search radius drawn around you.
- **Place details:** a hero in the category's colour, distance, walk time and open status at a glance, one-tap Go, Walk, Call, Website and Share, readable hours, and more places of the same kind nearby.
- **Your spots:** saved places (save with a heart, remove with a swipe and undo) and recently viewed places. Saved places sync to Firestore when you are signed in.
- **Accounts:** email sign-up, log-in and password reset with Firebase Auth, or explore as a guest.
- **Clear states:** loading placeholders, nothing nearby, no matches, location off or blocked (with a shortcut to settings or picking an area), and network errors with retry.
- **Light and dark themes** that follow the system or your choice in Profile.

## Design

Finderly uses its own "Ultraviolet & Marigold" look, picked up from the violet logo and the yellow and lavender landing illustration.

| Role | Colour |
| --- | --- |
| Brand (ultraviolet) | `#4B2C82` |
| Accent (marigold) | `#FFB224` |
| Soft violet | `#E9E1F7` |
| Paper background | `#FBF8F3` |
| Ink text | `#1C1530` |
| Night background | `#141020` |

The layout is built around finding things nearby rather than a list of cards: a violet header with radar rings, round category buttons, marigold highlights for what matters (you, the active tab, the main action) and a floating dock for navigation.

Headings use **Outfit** and body text uses **Work Sans**. Both are bundled under `assets/fonts` with their OFL licences, so the app looks the same offline. Each category has its own pin colour, for example tomato for restaurants, coffee brown for cafes and grass green for turfs.

## How it works

```
lib/
├── main.dart                  # Startup: Firebase, saved settings, providers, routes
├── landing.dart               # Welcome screen
├── auth/                      # Log-in, sign-up, password reset and shared form pieces
├── dashboard/                 # Home tabs (Explore, Map, Saved, Profile) and sheets
├── place/place_details.dart   # Details for one place
├── models/                    # Place, PlaceCategory, PlaceFilter
├── services/                  # Overpass query and parser, places repository,
│                              # location, area search, Firebase auth, favourites sync
├── state/                     # ChangeNotifier controllers (explore, favourites,
│                              # settings, auth)
├── theme/app_colors.dart      # Palette
├── utils/                     # Distance maths, external links, route names
└── widgets/                   # Theme, place card, loading/empty/error views
```

- Nearby places come from the [Overpass API](https://wiki.openstreetmap.org/wiki/Overpass_API). The app asks for the OpenStreetMap tags of the chosen categories within the radius, tries a second server if the first is busy, sorts by distance and caches each search for ten minutes.
- Typing an area uses OpenStreetMap's [Nominatim](https://nominatim.org/) search.
- Maps use `flutter_map` with OpenStreetMap tiles.
- State is held in `provider` ChangeNotifiers.

## Getting started

### Prerequisites

- Flutter SDK with Dart 3.3 or newer
- Android Studio or Xcode for running on a device
- A Firebase project, if you want accounts and cloud sync

### Setup

1. Clone the repository and install packages:
   ```bash
   git clone https://github.com/riyanachwani/Finderly.git
   cd Finderly
   flutter pub get
   ```
2. Firebase (Android): add your `google-services.json` at `android/app/google-services.json`. It is git-ignored. The Android build applies the Google Services plugin, so it needs this file. The app id is `com.example.finderly`.
3. Firebase (iOS): add `GoogleService-Info.plist` to `ios/Runner` in Xcode.
4. In the Firebase console, turn on **Email/Password** sign-in and create a **Cloud Firestore** database. Saved places are stored in `users/{uid}` under a `favorites` list. Rules that let each person read and write only their own document:
   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{uid} {
         allow read, write: if request.auth != null && request.auth.uid == uid;
       }
     }
   }
   ```
5. Run the app:
   ```bash
   flutter run
   ```

If Firebase is not configured (for example on web without options), the app starts in guest mode: everything works and saved places stay on the device.

No API keys are needed for places or maps. If you ship the app widely, read the usage policies for the public Overpass, Nominatim and OpenStreetMap tile servers, and point `PlacesRepository.defaultEndpoints` and the tile URL at your own or a paid provider when traffic grows.

### Android notes

- Minimum Android version is 6.0 (API 23), as Firebase Auth requires.
- The build uses Gradle 8.10, Android Gradle Plugin 8.7, Kotlin 2.1 and Java 17.
- Location, internet and link-opening permissions are declared in `AndroidManifest.xml`. iOS has the matching location message in `Info.plist`.

## Tests

```bash
flutter test
```

70 tests cover distance maths, categories, the Place model, the Overpass query and parser, the places repository (with a mock server), area search, search and filters, saved places and cloud merging, the explore controller, sign-in validation, guest mode and app links.

To refresh the screenshots:

```bash
flutter test screenshots --update-goldens
```

## Tech stack

- Flutter and Dart
- `provider`, `shared_preferences`
- `geolocator` for location, `flutter_map` and `latlong2` for maps, `http`, `url_launcher`
- Firebase: `firebase_core`, `firebase_auth`, `cloud_firestore`
- OpenStreetMap data through Overpass and Nominatim

## Credits

Map data © OpenStreetMap contributors. Outfit and Work Sans are licensed under the SIL Open Font License.

## Author

**Riya Nachwani** - [github.com/riyanachwani](https://github.com/riyanachwani)
