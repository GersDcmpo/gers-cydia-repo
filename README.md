# Gers iPad Apps

A Cydia source for a jailbroken iPad mini 1 (iOS 8.4.1).

| App | What it does |
|---|---|
| iPad Remote | See and control the iPad from a Windows or Mac computer |
| Portable Mini Monitor | Desk display with a stream deck and notifications, and a second screen |
| Semester | Subjects, syllabus progress, events and lists. Works offline |

iPad Remote and Portable Mini Monitor also need their app on the computer.

## Publish

1. Push this folder to a public GitHub repository.
2. On GitHub: Settings > Pages > Source "Deploy from a branch", branch `main`,
   folder `/ (root)`, Save. It is online after a minute or two.

## Add it on the iPad

1. Only if the iPad does not have ISRG Root X1 yet: in Safari open
   `https://cdn.jsdelivr.net/gh/USER/REPO/x1.pem` and tap Install.
2. In Cydia: Sources > Edit > Add > `https://USER.github.io/REPO/`

If Portable Mini Monitor is already installed from its .ipa, delete that copy
first. Its package refuses to install next to it, because both use the same app ID.

## Update an app

Build the app in its own project with a higher version, then run this and push:

    wsl -d Ubuntu -u builder -- bash ./tools/build.sh

The version of Portable Mini Monitor is in `tools/portable-mini-monitor/control`.
The script stops if an app changed but its version did not.

This repository is public. Portable Mini Monitor's .ipa contains a personal
schedule, so the script replaces it with `tools/portable-mini-monitor/schedule.js`.
