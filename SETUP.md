# Consonnance — Setup Guide

## 1. Create Xcode Project

1. Open Xcode → New Project → iOS App
2. Product Name: `Consonnance`, Bundle ID: `com.yourname.consonnance`
3. Interface: SwiftUI, Language: Swift, minimum deployment: iOS 17
4. Save into this directory (merge/replace the generated files with these)

## 2. Add Dependencies (Supabase Swift SDK)

In Xcode: **File → Add Package Dependencies**
- URL: `https://github.com/supabase/supabase-swift`
- Version: `2.0.0` or later
- Add `Supabase` to your target

## 3. Supabase Project

1. Create a project at [supabase.com](https://supabase.com)
2. Run `supabase/schema.sql` in the SQL editor
3. Copy your **Project URL** and **anon key** into `Services/Supabase/SupabaseClient.swift`
4. In Supabase Dashboard → Auth → Providers → enable **Apple**

## 4. Spotify App

1. Register at [developer.spotify.com](https://developer.spotify.com)
2. Create an app, add redirect URI: `consonnance://spotify-callback`
3. Copy your **Client ID** into `Services/Spotify/SpotifyService.swift`
4. ⚠️ The token exchange (`/api/token`) requires a **client secret**. For production, proxy
   this through a Supabase Edge Function so the secret never lives in the app.

## 5. Apple Music / MusicKit

1. In Xcode → Signing & Capabilities → **+ Capability** → add `MusicKit`
2. This automatically provisions the right entitlement
3. Add `NSAppleMusicUsageDescription` to `Info.plist`

## 6. Info.plist entries

```xml
<key>NSAppleMusicUsageDescription</key>
<string>Consonnance needs access to share what you're listening to with friends.</string>
<key>BGTaskSchedulerPermittedIdentifiers</key>
<array>
    <string>com.consonnance.sync</string>
</array>
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>consonnance</string>
        </array>
    </dict>
</array>
```

## 7. Background refresh

In Xcode → Signing & Capabilities → add **Background Modes** → check **Background App Refresh**

## 8. How syncing works

- When the app opens, `SyncService.syncNowPlaying()` fires and pushes the user's current track to Supabase
- `SyncService.syncTopTracks()` runs once per session and updates the week's top tracks
- The Feed polls every 30 seconds for friends' updates
- Background fetch (BGAppRefreshTask) keeps data fresh when the app is closed
