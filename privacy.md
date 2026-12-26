---
layout: page
permalink: /privacy
title: Privacy policy
description: Sonus collects no personal data. What stays on your device and what Apple may share.
---

# Privacy policy

**Version 2.1 · Last updated 26 December 2026**

This policy covers the official Sonus app for iPhone and iPod touch. Sonus is free: it has no
accounts, no ads, no in-app purchases, no analytics and no tracking.

## Who is responsible

The developer is **Novora Labs**, Dublin, Ireland.

For any privacy question, email
**[novoralabs+support@protonmail.com](mailto:novoralabs+support@protonmail.com)**.

## What we collect

**Nothing.** Sonus has no accounts and sends no data to Novora Labs. We don't collect your name,
email address, phone number, location, contacts, advertising identifiers, usage analytics or
crash reports, and we don't run any servers for the app. Your music files are never uploaded to us.

### Earlier versions with accounts

Test versions released before 10 December 2026 had an optional account (email, Google, Apple or
phone sign-in) and copied your song list and playlists, never the audio, to Google Firebase. That
account data is being deleted from Firebase and is no longer used by the app. If you had an account
and want confirmation that it's gone, email us at the address above.

## What stays on your device

Everything the app keeps stays on your iPhone or iPod touch, except what goes to the music sources
you add:

- Your library, playlists, downloaded songs and settings.
- Passwords, tokens and access keys for your music sources, stored **only in the iOS Keychain**.
  They're never logged or written to files.

### Your servers and credentials

- A token is sent **only to the server it belongs to**, never to Novora Labs or any analytics
  service:
  - a **GitHub token** goes only to `api.github.com`, `raw.githubusercontent.com` and
    `media.githubusercontent.com`;
  - any other token goes only to the host of the source it was added for;
  - if a server redirects a request to another host, Sonus drops the token from it.
- Your music goes straight from your server to your device. It never passes through our
  infrastructure.
- Remote servers must use `https://`. Plain `http://` is only allowed for addresses on your local
  network, such as a NAS at home, and tokens are only sent over `https://` or to your local
  network.

## Apple

Apple distributes the app through the App Store and TestFlight. If you've allowed it in iOS
settings (**Privacy & Security → Analytics & Improvements → Share with App Developers**), Apple may
share anonymous crash reports and app analytics with us under Apple's own privacy policy. We can't
identify you from them.

## How long we keep it

We hold no personal data about you, so there is nothing to keep or delete. To remove everything
Sonus stores on your device, delete the app.

## Your rights

Because we hold no data about you, there is nothing for us to give you a copy of, correct or
delete. If you think we do hold something, email us at the address above and we'll reply within
one month. You have the right to complain to a data protection authority. In Ireland that's the
[Data Protection Commission](https://www.dataprotection.ie).

## Children

Sonus isn't directed at children under 16, and it doesn't collect data from anyone.

## Changes to this policy

If we change this policy in a way that matters, we'll update the version and date above.

## Reporting a security vulnerability

Please don't open a public issue. Use GitHub's
[private vulnerability reporting](https://github.com/Moantage/sonus/security/advisories/new).
