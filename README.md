# Latch

A small Mac menu-bar app that asks for Touch ID before chosen apps can be used. It is for
the times your Mac is unlocked and somebody else might sit down at it.

**This is an early version.** It has been used on one Mac. Some hand checks have not been
done yet; the [checklist](docs/manual-checklist.md) says which.

## What it does

- You tick the apps to protect.
- Opening a protected app freezes it before its first window appears, and asks for Touch ID
  or your login password. If you cancel, the app is closed.
- A protected app that is already running is hidden while locked, and keeps running. Your
  windows and drafts stay as they were.
- Apps lock again when the screen locks, the display or the Mac sleeps, or after 5 minutes
  without input. You can change that time or turn it off.
- One unlock opens one app, not all of them.

## What it does not do

Latch stops a casual person, not a determined one.

- Someone who can use Terminal or Activity Monitor can kill it, and Login Items in System
  Settings can switch it off. Protect those three apps too.
- It cannot start until macOS finishes logging you in, which took about 50 seconds in one test.
  Apps that macOS reopens at login are on screen until then. To avoid that, untick "Reopen
  windows when logging back in" when you log out.
- It does not encrypt anything. Files, and mail in a browser, are still reachable.
- It does not hide notifications. Turn previews off in System Settings > Notifications.
- The Dock menu of a locked app still lists its window titles.
- Anyone who knows your login password can unlock an app.

Cancelling the prompt for an app that is just opening force-quits that app.

## Install

Latch needs macOS 27.

1. Download [Latch.zip](https://github.com/jcc2010/latch/releases/latest/download/Latch.zip)
   and open it.
2. Move Latch to your Applications folder.
3. Open it and tick the apps to protect.

The download is signed, and notarized by Apple. macOS will say it added a background item:
that starts Latch at login and brings it back if it stops.

To remove it, choose Quit Latch from the lock icon, then delete the app.

Latch does not check for updates. New versions are on the
[releases page](https://github.com/jcc2010/latch/releases).

## Build from source

The build script signs with a Developer ID Application certificate, and stops if you do not
have one.

```bash
bin/build-app --install
```

## Tests

```bash
swift test
```

The lock rules have unit tests. Everything that touches other apps is checked by hand with
[docs/manual-checklist.md](docs/manual-checklist.md).

## License

MIT. See [LICENSE](LICENSE).
