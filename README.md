# DPPL HRMS

Rebuilt Flutter client for **Devendran Plastic Private Limited** attendance and HR.

The original source was lost. This project recreates the live app at [https://dpplhrms.netlify.app/](https://dpplhrms.netlify.app/) and talks to the existing Supabase project **DPPL HRMS**. It does not replace the live Netlify site.

## What this rebuild does

- Login with username or email. A bare username is mapped to `<username>@dpplhrms.local`, matching the live app.
- Role-based menus for Employee, Manager, HR, Admin, CEO, Factory Manager, and Gate Kiosk.
- Attendance, leave, balances, opening balances, direct leave entry, Comp Off, payroll, training, roster, reports, and settings screens wired to the existing table and RPC names.
- New admin/HR **EL Encashment** screen.
- Employee home popup for EL encashment, with a server-side “don’t show again” acknowledgement.
- Corporate navy / grey theme with centralised colours in `lib/theme/app_theme.dart`.

## Safety rules followed

- Existing Supabase tables, RPCs, auth users, RLS policies, and rows were not changed from this rebuild.
- No migration was applied to the live database.
- Nothing was deployed to Netlify or Google Play.

## Run locally

```bash
flutter pub get
flutter run -d chrome
```

Optional overrides:

```bash
flutter run -d chrome \
  --dart-define=SUPABASE_URL=https://nbztouydfouvxkqlzcfb.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_KEY
```

Public client settings also live in `assets/config/supabase.env`. Never put a service-role or secret key in the app.

Android application id defaults to `in.dppl.dppl_hrms` and can be changed in `android/app/build.gradle.kts` before any future Play upload. This rebuild does not publish an Android build.

## EL encashment

1. Apply `supabase/migrations/20270101_el_encashment.sql` in the Supabase SQL editor after review. See `docs/MIGRATIONS.md`.
2. Sign in as Admin or HR.
3. Open **Leave → EL Encashment**.
4. Leave the dates at **01 Jan 2027** and **07 Jan 2027**, or change them.
5. Enter encash days per employee and press **POST ENCASHMENT**.
6. Rows that exceed available EL are skipped and reported. Successful rows write a ledger entry and reduce EL.
7. Each affected employee sees a home-page popup from the encashment date through the show-until date, unless they tick **I have seen this, don't show again**.

## Parity

See `docs/PARITY.md` for every live-app screen found in the compiled build and whether this rebuild covers it.
