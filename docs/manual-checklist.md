# Latch hand checklist

Run against the installed `/Applications/Latch.app`. Protect Mail, Messages and one
third-party app. Touch ID needs a person at the Mac. Record the screen for 2, 3, 9, 12 and 13 and
count frames that show app content: none on launch, at most one on activation. Result column: pass, or what was seen.

| # | Do this | Expect | Result |
|---|---|---|---|
| 1 | Open Latch for the first time | Settings open with the two notes above the list | |
| 2 | With Mail closed, click it in the Dock; pass Touch ID | No Mail window before the prompt; Mail opens after | Pass, 23 Dec 2026: no app content in any recorded frame before Touch ID passed, and no app window reported on screen |
| 3 | The same from Spotlight | As 2 | Pass, 23 Dec 2026: no app content in any recorded frame before Touch ID passed, and no app window reported on screen |
| 4 | Double-click a document of the third-party app in Finder | The document opens after Touch ID | |
| 5 | Click a mail address in Safari, with Mail closed | A new message to that address after Touch ID | |
| 6 | Open Mail; cancel the prompt | Mail is not running | |
| 7 | Fail Touch ID three times; type the login password | The app opens | |
| 8 | Unlock Mail, lock the screen, unlock it | Mail is hidden and still running | |
| 9 | Click Mail in the Dock | Blank cover, then the prompt, readable above the cover; no Mail content | Yes, 26 Dec 2026, after a fix. 23 Dec 2026, from a window log rather than a recording: the cover was up 144 ms before Mail's window (106 ms for Messages, activated by script) and came down after the window had gone. The log's longest gap was 201 ms. The prompt is readable (26 Dec 2026). Fault seen then: Lock All Now with both apps open brought up a Mail prompt nobody asked for. Fixed, checked 26 Dec 2026: Lock All Now with Messages in front made macOS activate Mail for 6 ms and nothing prompted; with Latch paused so that it heard 3.5 s late, it hid Mail again and nothing prompted. Second fault, 26 Dec 2026: Messages stayed readable behind its prompt, because macOS had marked it hidden with its window still up and ignored further requests to hide. Fixed: opened locked nine times by script, Messages was left on screen 2 times in 9 before and never after, and was never on screen without the cover |
| 10 | Cancel that prompt | Mail still running and hidden; no second prompt by itself | |
| 11 | Click Mail again; pass | The same windows and drafts as before | |
| 12 | Cmd-Tab to a locked app | As 9 | Yes, 27 Dec 2026, checked by eye rather than recorded: covered, then the prompt, with no content showing |
| 13 | Click a notification from locked Messages or Mail | As 9 | Yes, with Mail, 27 Dec 2026, checked by eye rather than recorded: covered, then the prompt, with no content showing |
| 14 | Put Mail in full screen, choose Lock All Now | Mail leaves the screen; opening it prompts | |
| 15 | Lock Mail; send yourself a message | It is there after unlocking | |
| 16 | Set idle to 1 minute; touch nothing for 80 s | Unlocked apps hide | |
| 17 | Open two locked apps quickly | One prompt, then the other | |
| 18 | Let the display sleep while a prompt is up | The prompt goes; the app is still guarded | |
| 19 | Open Mail; with its prompt up, run `pkill -9 -x Latch` | Latch is back within 10 s and prompts again; Mail works after passing | |
| 20 | Untick an app while it is locked and hidden | It opens with no prompt | |
| 21 | Choose Settings… and Quit; cancel each | Nothing opens; Latch keeps running | |
| 22 | Leave Settings open and lock the screen | Settings are closed after unlocking | |
| 23 | Quit Latch, passing Touch ID | It stays gone | Pass, 23 Dec 2026: stayed closed for 1 min 42 s, until opened by hand |
| 24 | Open Latch again, log out and in, with a protected login item | Latch is running and the login item prompts | Partly, 23 Dec 2026: Latch started by itself, 48 s after macOS registered it; macOS holds login agents until login finishes. Mail, reopened by macOS, was visible until then |
| 25 | Turn off Start at login, log out and in | Latch is not running | |
| 26 | Unlock two protected apps, choose Lock All Now | Both hide; no prompt appears by itself | |
| 27 | Unlock Mail, close the lid for a moment, open it | Mail is hidden | Pass, 23 Dec 2026 |
| 28 | Repeat 5, waiting a minute before Touch ID | The message to that address still opens, in front | |
