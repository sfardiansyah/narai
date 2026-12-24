# Google Play data safety answers

Use these answers in Play Console → App content → Data safety. They match
`privacy-policy.md` and the app as shipped.

## Overview

- Does your app collect or share any of the required user data types? **Yes.**
- Is all of the user data collected by your app encrypted in transit? **Yes.**
- Do you provide a way for users to request that their data is deleted? **Yes**
  (the developer holds no user content; uninstalling the app deletes the local
  data, the user can delete an Android backup copy from their own Google account,
  and can delete providers and revoke AI consent in the app).
- Is any collected data used for tracking or advertising? **No.**
- Does the app use an account? **No.**

## Data types

| Play category | Data type | Collected | Shared | Optional | Purpose |
| --- | --- | --- | --- | --- | --- |
| App info and performance | Crash logs | Yes | No | No | App functionality (diagnostics) |
| App activity | Other user-generated content | Yes | Yes | Yes | App functionality |

### Crash logs

Collected by the Sentry crash-reporting SDK. Contains a stack trace, app
version, operating system, device model and app state. No user identity,
account, API key, word, Reading, Gloss, Answer or screen content. Not linked to
the user, not used for tracking.

### Other user-generated content

The word, Reading, Gloss, part of speech, locally generated kanji candidates
and a few answers from the same Deck. A Suggest request sends the word, Reading
and part of speech plus an optional dictionary hint; decoy generation also uses
the Gloss, locally generated kanji candidates and same-Deck answers.
The app sends them directly to the AI provider the user chose, only after the
user adds that provider's API key and accepts the in-app consent notice. The
data is shared with that third-party provider for app functionality; the
developer never receives it. The user can revoke consent per provider at any
time, and AI features are optional. Data is encrypted in transit (HTTPS),
except to a custom provider address the user enters on the device or a private
network, which may use plain HTTP.

## Data types that are not collected

No location, personal info, financial info, health data, messages, photos,
videos, audio, files, calendar, contacts, web browsing history, app activity
other than the user content above, in-app search history, installed apps, device
or other IDs, or advertising data. The Dictionary Pack download and the local
notification schedule do not collect data.

## Store listing notes

- AI features require the user's own API key.
- The app has no account and no developer backend.
- Privacy policy URL: publish `privacy-policy.md` at a public HTTPS URL and use
  that URL in Play Console.
