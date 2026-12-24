# App Store privacy labels

Use these answers in App Store Connect → App Privacy. They match
`privacy-policy.md` and the app as shipped.

## Tracking

- Does this app use data for tracking? **No.**

## Data linked to you

None. The app has no account and does not identify the user.

## Data not linked to you

| Apple category | Data type | Collected | Purposes |
| --- | --- | --- | --- |
| Diagnostics | Crash Data | Yes | App Functionality |
| User Content | Other User Content | Yes | App Functionality |

### Crash Data

Collected by the Sentry crash-reporting SDK. Stack trace, app version, operating
system, device model and app state. No identity, API key, word, Reading, Gloss,
Answer, screenshot or view hierarchy. Used only to find and fix crashes.

### Other User Content

The word, Reading, Gloss, part of speech, locally generated kanji candidates
and a few answers from the same Deck. A Suggest request sends the word, Reading
and part of speech plus an optional dictionary hint; decoy generation also
uses the Gloss, locally generated kanji candidates and same-Deck answers.
The app sends them directly to the AI provider the user chose, over HTTPS (a
custom address on the device or a private network may use plain HTTP), only
after the user adds that provider's API key and accepts the in-app consent
notice. The developer never receives this data, and it is not used for tracking.
The user can revoke consent per provider at any time.

The connection test sends only "Reply with OK" and no user content.

## Data collection not used in the app

No contact info, health and fitness, financial info, location, sensitive info,
contacts, user content other than the AI request above, browsing history, search
history, identifiers, purchases, usage data, advertising data or diagnostics
other than crash data.

## Notes

- The Dictionary Pack download from GitHub Releases is a standard HTTPS download;
  GitHub sees connection metadata such as the IP address under its own policy.
- The app has no account, no analytics and no advertising SDK.
- Privacy policy URL: publish `privacy-policy.md` at a public HTTPS URL and use
  that URL in App Store Connect.
