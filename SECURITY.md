# Security & privacy

## Privacy model

Passport Photo processes everything on the device:

- Face detection, background replacement and compliance checks use Apple's Vision framework locally.
- The app makes no network requests and includes no analytics or third-party SDKs.
- Photos leave the device only when the user explicitly shares, saves or prints them.
- Export files are written to the app's temporary folder and cleared by iOS.

Contributions must keep this model. Pull requests that add network access, tracking or remote processing of photos won't be accepted.

## Reporting a vulnerability

Please don't open a public issue for security problems. Use GitHub's private vulnerability reporting ("Security" → "Report a vulnerability") on the repository, with steps to reproduce. We aim to respond within 7 days.
