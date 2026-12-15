# GoHarvest

A Flutter app that connects farmers and rice field owners with harvester owners.
It uses Firebase Authentication, Cloud Firestore, Cloudinary (photos) and Provider.

## Two sides in one app

On the first screen, the user picks which side to use.

**Farmer / rice field owner (User side), shown in green and gold**
- Log in, create an account (full name, email, municipality, barangay, password) and forgot password
- **Home ("Find a harvester")**: shows every harvester with its photo, owner, location, price per hectare and an Available or Booked tag. You can search by municipality or barangay.
- **Harvester details**: shows the rate, whether an operator is included, the owner rating, and which dates are Free or Booked. It also has Call and Message buttons.
- **Rent request**: you enter the municipality, barangay, field size, harvest date (booked days can't be picked) and notes. The estimated total is field size × rate.
- **My rentals**: shows a live Pending → Approved → Done progress bar. Declined requests are also shown. **Rate owner** appears only when a rental is Done.
- Profile and log out

**Harvester owner (Admin side), shown in navy and orange**
- Owner log in and register (full name, email, mobile, password, confirm password)
- **Rent**: shows incoming requests. Approve or Decline each one. Approving a request books its date automatically. If that date is already booked, approval is blocked.
- **Rent status**: shows Approved and Done rentals. **Mark as done** adds the rental's total to income.
- **Total income**: the sum of all Done rentals, plus counts of Done rentals, Pending requests and machines, and a list of recent rentals.
- **Harvesters**: upload a new harvester with a photo, edit it, remove it, and **Set dates** to mark each date Free or Booked.

A farmer account can't log in on the owner side, and an owner account can't log in on the farmer side.

## Project structure

```
lib/
  main.dart                    App start + RootGate (picks farmer/owner side)
  config.dart                  Cloudinary keys + municipality/barangay list  <- EDIT
  firebase_options.dart        Placeholder: replaced by `flutterfire configure`
  theme.dart                   Farmer (green) and owner (navy) themes
  models/                      AppUser, Harvester, Rental
  services/db.dart             All Firestore reads/writes
  services/cloudinary_service.dart   Photo upload
  providers/session_provider.dart    Login state (Provider)
  widgets/common.dart          Cards, status chips, progress bar, dropdowns
  screens/role_select_screen.dart
  screens/farmer/              login, register, home, details, rent request, my rentals, profile
  screens/owner/               login, register, rent, rent status, total income, harvesters, form, set dates
firestore.rules                Security rules
```

## Firestore data

| Collection | Fields |
|---|---|
| `users/{uid}` | fullName, email, role (`farmer` or `owner`), municipality, barangay, mobile |
| `harvesters/{id}` | ownerId, ownerName, ownerMobile, name, ratePerHectare, operatorIncluded, municipality, barangay, description, photoUrl, availability `{ "2026-12-03": "free" or "booked" }` |
| `rentals/{id}` | farmerId, farmerName, ownerId, harvesterId, harvesterName, ratePerHectare, municipality, barangay, fieldSize, harvestDate, dateKey, notes, total, status (`pending`, `approved`, `declined` or `done`), rated, rating |
| `ratings/{rentalId}` | ownerId, farmerId, stars (1–5), comment |

Total income = sum of `total` for the owner's rentals with status `done`.

## Setup

1. **Install Flutter** (3.22 or newer): https://docs.flutter.dev/get-started/install

2. **Create the platform folders.** Inside this folder, run:
   ```
   flutter create . --project-name goharvest --platforms=android,ios,web
   flutter pub get
   ```
   If `pub get` reports version conflicts, run `flutter pub upgrade --major-versions`.

3. **Firebase**
   - Create a project at https://console.firebase.google.com
   - Go to **Authentication > Sign-in method** and turn on **Email/Password**.
   - Go to **Firestore Database**, create a database, then open **Rules**. Paste the contents of `firestore.rules` and click **Publish**.
   - Connect the app:
     ```
     dart pub global activate flutterfire_cli
     flutterfire configure
     ```
     This replaces `lib/firebase_options.dart` with your real keys.

4. **Cloudinary** (for harvester photos)
   - Make a free account at https://cloudinary.com
   - Go to **Settings > Upload > Upload presets > Add upload preset** and set **Signing mode** to **Unsigned**.
   - Put your cloud name and preset name in `lib/config.dart`.

5. **Locations**: replace the sample municipalities and barangays in `lib/config.dart` with the ones for your province.

6. **Android settings**
   - In `android/app/build.gradle` (or `build.gradle.kts`), set `minSdk = 23` (Firebase Auth needs it).
   - The Call and Message buttons need these lines in `android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:
     ```xml
     <queries>
       <intent><action android:name="android.intent.action.DIAL" /><data android:scheme="tel" /></intent>
       <intent><action android:name="android.intent.action.SENDTO" /><data android:scheme="sms" /></intent>
     </queries>
     ```

7. **iOS settings**: add these keys to `ios/Runner/Info.plist`:
   ```xml
   <key>NSCameraUsageDescription</key><string>Take a photo of your harvester</string>
   <key>NSPhotoLibraryUsageDescription</key><string>Choose a photo of your harvester</string>
   <key>LSApplicationQueriesSchemes</key><array><string>tel</string><string>sms</string></array>
   ```

8. **Run the app**
   ```
   flutter run              # phone or emulator
   flutter run -d chrome    # web browser
   ```

## Quick test (matches the test cases in Chapter 1)

1. Register as an **owner**. Go to Harvesters, tap Upload new harvester, and post a harvester with a photo at ₱3,500 per hectare. Use Set dates to add a few days.
2. Log out. Register as a **farmer**. The harvester appears on Home. Search for its municipality to find it.
3. Open the harvester and tap Rent this harvester. Enter 2.5 ha. The estimated total should show **₱8,750**. Send the request.
4. Log in as the owner. On the Rent tab, approve the request. On the farmer's phone, My rentals changes to Approved without refreshing.
5. On Rent status, tap Mark as done. Total income goes up by ₱8,750. The farmer can now tap Rate owner.
