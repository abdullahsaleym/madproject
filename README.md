# FindBack

AI-powered campus lost & found app built with Flutter and Firebase.

- **Auth** – Firebase Authentication (email + password).
- **Data** – Cloud Firestore: `users`, `reports`, `matches`, `chats`, `stories`, notifications.
- **Photos** – compressed on the device and stored in Firestore: a small `thumbnail` on each
  report plus full photos in `reports/{id}/photos` (works on the free Spark plan).
- **AI** – Gemini through Firebase AI Logic extracts category, colour, brand and features from
  photos; if the AI call fails, a text-based fallback is used.
- **Matching** – weighted, explainable score in `lib/services/matching.dart`
  (Category, Colour, Brand, Features, Description; weights depend on the category).
- **Verification** – the finder's answer is stored in a private sub-document; the Firestore
  security rules check the claimant's answer, so it never reaches the claimant's device.

## First-time setup

1. Create a project at <https://console.firebase.google.com>.
2. In the console enable:
   - **Authentication → Sign-in method → Email/Password**
   - **Firestore Database** (production mode)
   - **AI Logic** (choose the *Gemini Developer API*)
3. In this folder, sign in and connect the app (this overwrites `lib/firebase_options.dart`):

   ```bash
   firebase login
   flutterfire configure
   ```

4. Deploy the security rules:

   ```bash
   firebase deploy --only firestore:rules
   ```

5. Run the app:

   ```bash
   flutter run
   ```

## Tests

```bash
flutter test
```
