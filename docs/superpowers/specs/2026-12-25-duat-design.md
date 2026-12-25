# Kemetic companion app: design

Working title only. The name is still to be chosen.

## Why

For a fairly new Kemetic practitioner who keeps an altar to Bast, Aset and Anpu
and wants to deepen their practice. Opening the app should answer two questions
at a glance: what day is it, and what can I do today?

## Goals

- Show the Kemetic date and the day's meaning without any tapping
- Give one doable suggestion a day: what to offer, why, how, and words to say
- Teach heka from the beginning
- Work fully offline, with all notes kept on the phone

## Not in version one

- Accounts, sync, social features, App Store release
- Home Screen widget (version two, needs a direct SideStore install)
- Other traditions' calendars (the code should leave room for them)

## What would make it a failure

- A cluttered screen where today's date is hard to find
- Presenting modern or newly written material as ancient
- Streaks, or guilt for missed days

## Screens

1. **Today**: Kemetic date, ordinary date, season, day of the 10-day week, day
   type, and one altar suggestion (Offer / Why / How / Say). Buttons: Mark as
   done, Add note.
2. **Calendar**: month grid, colour on special days only. Tapping a day opens
   what it is, why it matters and how to observe it.
3. **My altar**: Bast, Aset, Anpu. Each has a short profile, offerings, prayers
   and what to do with offerings afterwards. Others can be added.
4. **Heka**: short lessons on words, intention and action, then simple rites for
   protection, blessing water and dream work.
5. **Journal**: notes and past offerings by date.

Settings: reminder on/off and time, deity rotation, year-start correction.

## Calendar rules

- 12 months of 30 days, then 5 extra days (6 before a leap year)
- Year starts 11 September, or 12 September before a Gregorian leap year
- Year number = Gregorian year at the start minus 1600 (2026 gives 426)
- Check: 10 December 2026 = 1 Kairika 426; 25 December 2026 = 16 Kairika 426
- Within each 10-day week: day 4 rest, day 5 ancestral, day 9 divine holy day,
  day 10 rest

The month dates and day types come from one screenshot of Kairika 426. The
leap-year rule and the pattern in other months are assumptions, to be compared
with the user's current app before relying on them.

## Content rules

- Every entry is labelled: ancient source, modern practice, or written for this app
- Ancient texts only from public-domain translations, with the source named
- Nothing copied from KEBTAH / Rising Firefly or other modern groups
- Say so where traditions disagree
- Rites stay safe: nothing to swallow beyond ordinary food and water, and
  fire and pet safety notes for candles, incense and oils

## Behaviour

- One deity suggested per day, in rotation
- One optional daily reminder, at a time the user picks, off by default
- If reminders are unavailable (possible in LiveContainer), say so plainly;
  everything else still works
- Journal can be exported, so reinstalling never has to lose notes

## Motion (0.2)

- Faint twinkling stars behind Today, a lamp that lights when an offering is
  marked done, and grain that grows from 12 to 30 Kairika
- Small and calm, never covering text, and still when Reduce Motion is on
- Development happens in LiveContainer; widget and direct install come later

## Approaches considered

1. **Native iPhone app (chosen)**: offline, reminders, a widget later. Each
   change needs a rebuild.
2. **Home Screen web app**: faster to update, but no widget and weaker reminders.

## How it gets made

- SwiftUI, iOS 17 or later, no third-party libraries
- Text content in data files, separate from code, so wording is easy to change
- Calendar logic covered by automated tests, including year ends and leap years
- GitHub Actions builds an unsigned .ipa on a Mac runner and attaches it to a release
- Same app identifier in every version, so updates install over the old one
