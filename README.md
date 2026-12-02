# MovieShelf

**420-N52-LA Mobile Application Development 2: iOS, Final Project**

## Team Members

- Saurya Tatineni
- Dan Moraru
- Viktoria Penkova Zlateva

## Project Purpose

Movie fans juggle titles they want to watch, titles they've seen, and opinions about them across notes apps, screenshots and memory. **MovieShelf** puts all of that in one place. You can discover movies through the TMDB API, keep a Watchlist and a Watched shelf, rate and review what you've seen, group movies into your own lists, see charts of your viewing habits, and find movie theaters nearby.

## Main Features

1. **Search & browse movies (TMDB API).** Trending, Popular, Top Rated, In Theaters and Upcoming lists, a genre filter, debounced search and infinite scroll.
2. **Movie details.** Backdrop, poster, tagline, year, runtime, genres, TMDB score, synopsis and cast.
3. **My Shelf (SwiftData).** Watchlist and Watched shelves. Swipe to move or remove a movie, sort, and filter.
4. **Ratings & reviews.** A 1–5 star rating, the date you watched it, and a written review, all in a sheet.
5. **Custom lists (SwiftData).** Create, rename, re-icon and delete your own lists (e.g. "Date Night"), and add or remove movies from the detail screen.
6. **Stats (Swift Charts).** Movies watched per month, how you rate movies, top genres and totals.
7. **Nearby theaters (MapKit + Core Location).** Theater pins around you, a "Search Here" button for any area, directions, website and phone.

## Technologies Used

| Requirement | How MovieShelf uses it |
|---|---|
| **SwiftUI** | Every screen, plus reusable components (`PosterImage`, `StarRatingView`, `LibraryRow`, `FilterChip`, …) |
| **MVVM** | A ViewModel for every screen and sheet (`ViewModels/`). Views only display data and forward user actions |
| **SwiftData** | Two related `@Model` types: `SavedMovie` ↔ `MovieList` (many-to-many) |
| **CRUD** | Full Create / Read / Update / Delete on both models (see table below) |
| **NavigationStack** | One per tab, with value-based `navigationDestination` |
| **Sheets / modals** | Rate & Review, Add to List, New/Edit List, delete confirmation |
| **REST API** | TMDB v3 with `URLSession`, `async/await`, `Codable`, JSON |
| **MapKit / Core Location** | `Map`, `MKLocalPointsOfInterestRequest`, `CLLocationManager` |
| **Swift Charts** | `BarMark` and `SectorMark` charts on the Stats tab |
| **Observation** | `@Observable` ViewModels |

### CRUD on both models

| | `SavedMovie` | `MovieList` |
|---|---|---|
| **Create** | Watchlist / Mark Watched on a movie | New List (Lists tab, or from Add to List) |
| **Read** | My Shelf, detail screen, Stats | Lists tab, list detail |
| **Update** | Move between shelves, rating & review | Rename, change icon/description, add/remove movies |
| **Delete** | Swipe to remove, or Remove from My Shelf | Swipe to delete (movies stay on the shelf) |

## Architecture (MVVM)

```
View  ──calls──▶  ViewModel  ──calls──▶  Repository / Service  ──▶  SwiftData / TMDB / MapKit
  ▲                    │
  └──── observes ──────┘  (@Observable)
```

- **Models:** `SavedMovie` and `MovieList` (`@Model`), plus the `Codable` TMDB response types.
- **Data:** `MovieRepository` performs **every** SwiftData write. `DataController` builds the `ModelContainer`.
- **Services:** `TMDBService` (networking) and `LocationManager` (Core Location).
- **ViewModels:** screen logic, state, validation and error handling. Writes go through the repository.
- **Views:** layout only. Views use `@Query` just to *read* live data, and pass it to their ViewModel for filtering, sorting and actions.

### Data model

```
SavedMovie                              MovieList
──────────                              ─────────
tmdbID (unique)                         name
title, overview, posterPath, …          emoji
status (watchlist / watched)            notes
userRating, review, dateWatched         dateCreated
lists: [MovieList]  ◀── many-to-many ──▶ movies: [SavedMovie]
```

Deleting a list keeps its movies (`.nullify`). Deleting a movie removes it from every list.

## Project Structure

```
MovieShelf/
├── App/          MovieShelfApp (container + repository), ContentView (tab bar)
├── Config/       APIConfig, Secrets.example.plist   (Secrets.plist is git-ignored)
├── Data/         DataController, MovieRepository, PreviewData
├── Models/       SavedMovie, MovieList, TMDB Codable models
├── Services/     TMDBService, LocationManager
├── ViewModels/   Discover, MovieDetail, RatingReview, Library, Stats, Theaters,
│                 Lists / ListDetail / ListEditor / AddToList, PagedMovieLoader
├── Views/        Discover, Detail, Library, Lists, Stats, Theaters, Components
└── Assets.xcassets
```

## Run / Setup Instructions

**Requirements:** a Mac with Xcode 16 or newer, and the iOS 17+ simulator or an iPhone.

1. Clone the repo:
   ```bash
   git clone <repo-url>
   cd MovieShelf
   ```
2. Add your TMDB API key (see the next section).
3. Open `MovieShelf.xcodeproj`, pick an iPhone simulator, and press **Run (⌘R)**.
4. To run on a real iPhone, select the *MovieShelf* target → *Signing & Capabilities* → choose your Team.
5. To test the Theaters tab in the Simulator, use *Features → Location → Apple* (or *Custom Location…*).

> If the app crashes on launch after you update from an older version, delete it from the simulator and run again (the stored data format changed).

## API Setup (TMDB)

The API key is **never** committed. It lives in `MovieShelf/Config/Secrets.plist`, which is listed in `.gitignore`.

1. Create a free account at themoviedb.org and verify your email.
2. Go to **Settings → API → Create → Developer**, fill in the form (type of use: Education), and copy the **API Key**.
3. In Finder, duplicate `MovieShelf/Config/Secrets.example.plist` and rename the copy to **`Secrets.plist`**.
4. Open `Secrets.plist` in Xcode and replace `YOUR_TMDB_API_KEY` with your key.
5. Build and run. Xcode picks up the new file automatically.

As an alternative to steps 3–4, you can add a `TMDB_API_KEY` environment variable in *Product → Scheme → Edit Scheme → Run → Arguments*.

To check that your key works, open `https://api.themoviedb.org/3/movie/550?api_key=YOUR_KEY` in a browser. You should see JSON for *Fight Club*.

## Attribution

This product uses the TMDB API but is not endorsed or certified by TMDB.
