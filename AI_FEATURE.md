# AI Recommendations Feature

## Feature overview

The Flutter app provides a consent-gated recommendation flow. Users select
preferred menu categories, a maximum price, and optional excluded ingredients.
Only after explicitly accepting the disclosure may the app invoke the selected
recommendation repository.

The default repository is a local fake that ranks menu items already available
to the app without network access. The API repository is implemented and can
be selected, but it requires the agreed backend endpoint and authentication.

## Architecture

- `RecommendationRepository` is the UI-facing interface.
- `ApiRecommendationRepository` implements the HTTP contract.
- `FakeRecommendationRepository` implements local fallback ranking from the
  current in-memory menu catalog.
- `RecommendationRequest`, `RecommendationItem`, and `RecommendationResponse`
  define the Flutter-side data contract.
- The recommendations screen owns preference and consent UI state.
- The UI resolves menu item IDs against the existing menu model and skips
  missing or invalid references.

```mermaid
flowchart LR
    U[User preferences] --> C[Consent disclosure]
    C -->|Agree| R[RecommendationRepository]
    C -->|Cancel| I[Inactive]
    R --> F[FakeRecommendationRepository]
    R --> A[ApiRecommendationRepository]
    A --> B[POST /api/v1/recommendations]
    B --> P[Response items and source]
    F --> P
    P --> M[Existing MenuItem lookup]
    M --> UI[Recommendation cards]
```

## Repository abstraction

`RecommendationRepository.getRecommendations(request)` accepts a
`RecommendationRequest` containing preferred categories, maximum price, and
excluded ingredients. Implementations return a `RecommendationResponse`
containing recommendations and a source value.

The Riverpod provider in `recommendation_providers.dart` selects the fake
repository by default. It can be switched to the API repository through the
repository mode provider. The disclosure is based on that active mode.

## API implementation

`ApiRecommendationRepository`:

- Uses `POST /api/v1/recommendations`.
- Sends JSON with the agreed field names.
- Uses the existing FastAPI base URL resolution.
- Reuses the application's Firebase ID-token convention for protected
  requests.
- Handles timeout, network, HTTP, unauthorized, and invalid-response failures.
- Parses `gemini` and `fallback` source values.
- Parses empty `items` arrays successfully.

The Flutter repository never contains or exposes API keys. The API
implementation is not active by default.

## Fake implementation

`FakeRecommendationRepository`:

- Uses existing `MenuItem` objects only.
- Filters unavailable items and items above the requested maximum price.
- Uses category preferences and preparation time to rank candidates.
- Attempts to honor comma-separated excluded ingredients by checking item name
  and description text.
- Returns valid existing menu item IDs and meaningful reasons.
- Identifies its source as `fallback`.

The menu model does not contain structured ingredient data, so ingredient
exclusion in the fake is a text-based approximation.

## Exact API contract

Request:

```json
{
  "preferredCategories": ["Meals"],
  "maxPrice": 250,
  "excludedIngredients": []
}
```

Response:

```json
{
  "items": [
    {
      "menuItemId": "...",
      "reason": "..."
    }
  ],
  "source": "gemini"
}
```

The `source` value is either `gemini` or `fallback`.

## Data sent to the cafeteria backend

The recommendation request contains only:

- Selected preferred categories.
- Maximum price.
- Excluded ingredients entered by the user.

The UI does not send authentication credentials, passwords, phone numbers,
cart contents, order details, or pickup information in the request body.

## Data potentially sent to Google Gemini

When the backend uses Gemini, the backend may forward relevant menu
information and the selected preferences needed to create recommendations.
Gemini must not receive passwords, authentication tokens, or phone numbers.

The Flutter app does not call Gemini directly and does not contain Gemini
credentials.

## Third-party processing

The agreed backend is the cafeteria service boundary. If the backend selects
Gemini, Google receives the backend-submitted recommendation context needed for
AI processing. The app's consent disclosure informs the user before preferences
are sent.

## Consent and disclosure UX

Opening the recommendations screen is not consent. The screen first explains
the feature and collects preferences. It then displays a disclosure based on
the active repository mode:

When fake mode is active, the disclosure states that the local fallback
recommender ranks menu items already available on the device and sends no
preferences to the cafeteria backend or Gemini.

When API mode is active, the disclosure states:

- AI is used to recommend cafeteria meals.
- Selected preferences are sent to the cafeteria backend.
- Relevant menu information and preferences may be sent to Gemini.
- Passwords, authentication tokens, and phone numbers must not be sent to
  Gemini.
- The user may decline.

The request starts only after **Agree and Continue**. **Cancel / Not Now**
keeps AI inactive and sends no request. Flutter does not call Gemini directly.

## Camera and app settings

The QR screen uses `mobile_scanner` for camera permission, preview, and QR
capture. Permission denial, unavailable cameras, initialization failures,
and scan failures display retryable error states.

The Flutter screen also contains a settings button that calls the
`cafeteria/camera` MethodChannel. No native Android or iOS implementation for
that channel was found in this repository, so direct settings opening is not
verified. The call fails gracefully and directs the user to enable Camera
from device Settings manually. Native settings behavior is outside the
ownership scope of this change.

## Fallback behavior

The fake repository can return local fallback recommendations without the
backend. API responses with `source: "fallback"` are shown with a visible
fallback explanation. Empty item lists show an empty state.

## Error and loading behavior

The UI prevents duplicate in-flight requests, shows a loading state, and
handles invalid inputs, network failures, HTTP failures, invalid responses,
missing menu references, and empty results. Retry actions return the user to
preference selection.

## Security considerations

- Explicit consent gates every request.
- No API keys or Gemini credentials are stored in Flutter.
- Authentication tokens are used only as authorization headers, not in the
  recommendation request body.
- Request and response fields are validated.
- Recommendation IDs are resolved to existing menu items before display.
- The fake repository does not invent menu items.

## Known limitations

- The fake repository approximates ingredient exclusions using name and
  description text because the current menu model has no structured ingredient
  field.
- Live Gemini behavior depends on the backend implementation and is not
  verified in this Flutter repository.
- The QR settings MethodChannel has no verified native implementation in this
  repository. The UI reports failure and provides manual settings guidance.
- A live HTTP server and authenticated user are required to exercise the API
  repository.
