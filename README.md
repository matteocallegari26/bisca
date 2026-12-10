# Bisca: a pixel art roguelike card game

[![Bisca, the Italian tavern card game as a pixel art roguelike](docs/img/anteprima.jpg)](https://github.com/matteocallegari26/bisca/releases/latest)

**Bids, tricks and sips.** Bisca is an Italian tavern **trick-taking game**, a cousin of *Oh Hell*: call how many tricks you'll take, miss and drink, hit and score. Here it becomes a **roguelike**, with jokers to buy, bosses that bend the rules, an endless run and a high score to beat. Play alone against the bots, or with **2 to 8 friends** on your local network or over the internet.

### [⬇ Download for Windows (free)](https://github.com/matteocallegari26/bisca/releases/latest/download/BiscaSetup.exe)

[Portable version, no install](https://github.com/matteocallegari26/bisca/releases/latest) · [All releases](https://github.com/matteocallegari26/bisca/releases) · [Changelog (in Italian)](CHANGELOG.md) · [Report a bug or suggest an idea](https://github.com/matteocallegari26/bisca/issues)

- 🃏 **Easy to learn:** 40 Italian cards, one number to bid, and the rules are inside the game.
- 🎭 **22 jokers and 8 bosses** that make every run different.
- 🍷 **Solo or multiplayer:** bots at the table, or public and private rooms for up to 8 people.
- 🎨 **Original pixel art** with animated cards and an optional old-screen effect.
- 🌍 **Five languages:** English, Italiano, Français, Español, Deutsch.

<p align="center">
  <img src="docs/img/tavolo.jpg" width="49%" alt="Bidding at a full table of bots in Bisca">
  <img src="docs/img/punteggio.jpg" width="49%" alt="Scoring a hand: chips times mult">
  <img src="docs/img/negozio.jpg" width="49%" alt="The shop where you buy jokers">
  <img src="docs/img/multigiocatore.jpg" width="49%" alt="The multiplayer table">
</p>

**Contents:** [The game](#the-game) · [Score, jokers and bosses](#score-jokers-and-bosses) · [Multiplayer](#multiplayer) · [Installation](#installation) · [For developers](#for-developers)

---

## The game

You sit at the table with the bots and a 40-card Italian deck.

- **Bid your tricks.** Each hand, everyone gets the same number of cards and bids how many tricks they will take, from 0 to the number of cards in hand.
- **The last bidder is bound.** The dealer bids last and can't say the number that makes the bids add up to the cards in hand. With 5 cards, if the others said 4, the dealer can't say 1. If the others are already over, anything goes.
- **Play your cards.** The strongest card wins the trick, and you don't have to follow suit. Suit matters more than value: Batons < Swords < Cups < Coins, and within a suit 1 … 7, Knight, Jack, King, so an ace is weaker than the 2 of its suit. The suit ranking is always shown in a corner of the table.
- **The Ace of Coins is yours to decide.** When you play it, two buttons ask whether it is the **highest** card of all, above the King of Coins, or the **lowest**, below the Ace of Batons. You either take the trick for sure or you don't. An arrow on the card shows everyone what you chose.
- **Missed? Sips!** You lose a life for each trick of difference. You start with 5 lives (9 at most). When you reach 0 the game is over, unless you are the first at the table to fall: then you come back with 1, the **Fool's life**, only one per game.
- **The bots have 5 lives too** and lose them just like you. Whoever reaches 0 leaves the table and someone else sits down next round. Knock them all out and new challengers arrive at once.
- **The one-card hand.** The last hand of a round is played with the card "on your forehead": you can't see your own, but you see everyone else's. You only say whether you take the trick or not. If nobody takes it, the last to speak can't either; if at least one does, they must too.

![The Ace of Coins](docs/img/asso-di-denari.jpg)

### Score, jokers and bosses

- **Score = chips × mult.** Chips = 10 + the value of the cards you captured; mult = 1 + tricks bid. You only score when you hit your bid.
- **22 jokers** to buy in the shop with your coins: they add chips, mult, multipliers, lives and little tricks. They trigger from left to right, so order matters, and you can drag them around in the shop. You can hold up to 5.
- **Coins at the end of a round:** 3 to start with, +1 for each bid you hit, interest (+1 every 5 coins, up to +5) and +3 after a boss.
- **8 bosses**, one every 3 rounds, each changing one rule: reversed suits, bidding blind, your leftmost joker stolen, 8 seconds to decide… Beat the boss and one more bot joins the table (up to 7).

### Multiplayer

2 to 8 people, classic Bisca rules: 5 lives each, a missed bid costs one life for each trick of difference, the first to reach 0 comes back with 1 (the Fool's life), and the last one standing wins. No jokers, no shop.

- **Host a room or join one.** *Public* rooms are in the list and can also be joined with a code; *private* rooms only open with their 5-letter code.
- **Switch between public and private whenever you like**: before creating the room, while waiting, even during a game.
- **Arrive mid-game and you watch**, then play the next one. If you run out of lives you stay and watch.
- **Local network:** same Wi-Fi or same cable, and rooms find each other. Nothing else needed.
- **Internet:** one computer has to act as the server. It's the game itself, started with `server.bat`. How to set it up: [docs/server.md](docs/server.md) (in Italian).
- **You need the latest version.** Opening multiplayer, the game asks GitHub which release is the latest: if yours is older, it stops you and takes you to the download. Everyone in a room, server included, must have the same version. If GitHub can't be reached, for example on a local network with no internet, you can still play together as long as your versions match.

The first time you open a room, Windows may ask for network permission: allow it, or the others won't find you.

![The room](docs/img/stanza.jpg)

![The Fool's life](docs/img/vita-del-matto.jpg)

### Graphics

Pixel art drawn at 1920×1080, up to 3840×2160 on larger screens. Cards are 136×208 pixels, jokers 120×168, portraits 96×96. The old-screen effect is flat, with no curved edges, and you can turn it down or off in the Options.

### Five languages

Italiano, English, Français, Español and Deutsch. You pick one the first time you start the game and can change it whenever you like, with the flag button at the bottom right of the title screen or from the Options.

## Installation

1. Download [`BiscaSetup.exe`](https://github.com/matteocallegari26/bisca/releases/latest/download/BiscaSetup.exe) from the latest release.
2. Run it and choose whether to install the game **just for you** (no administrator rights needed) or **for all users**.
3. You'll find Bisca in the Start menu and, if you ask for it, on the desktop. Uninstall it from *Settings → Apps*.

Requires 64-bit Windows 10 or 11.

**Without installing:** download the `Bisca-…-portatile.zip` from the [latest release](https://github.com/matteocallegari26/bisca/releases/latest), extract the folder wherever you like and run `Bisca.exe`.

> The installer isn't digitally signed: the first time you run it, Windows SmartScreen may say "Windows protected your PC". Click **More info → Run anyway**.

### Updating without losing anything

- **With the installer:** run the new `BiscaSetup.exe`. It recognises the installed version, offers **Update** and replaces only the game files, in the same folder.
- **With the portable version:** close the game, extract the new zip over the old folder and overwrite.

Your saves (current run, high score and options) are in `%APPDATA%\Bisca`, outside the game folder: they survive every update, and uninstalling too.

## For developers

The game is written in Lua with [LÖVE 11.5](https://love2d.org). Graphics, fonts, animations and sounds are generated by code: pixel art drawn from data, bitmap fonts with accented letters, synthesised sounds. The suit icons are the author's own images, in `assets/semi`. Code comments are in Italian.

With LÖVE installed in `C:\Program Files\LOVE`, from the project folder:

```powershell
# play
& "C:\Program Files\LOVE\love.exe" .

# tests
& "C:\Program Files\LOVE\lovec.exe" . --test

# screenshot tour into shots\ (in another language: --lang en|fr|es|de)
& "C:\Program Files\LOVE\lovec.exe" . --screenshot shots

# test match between several copies of the game (also with -Internet)
powershell -ExecutionPolicy Bypass -File tests\prova-rete.ps1 -Giocatori 4

# internet server, no window
& "C:\Program Files\LOVE\lovec.exe" . --server

# executable in dist\Bisca and installer dist\BiscaSetup.exe (needs Inno Setup 6)
powershell -ExecutionPolicy Bypass -File build.ps1 -Installer
```

| Folder | Contents |
|---|---|
| `src/core` | rules, bots, jokers, bosses, scoring, runs |
| `src/flow` | order of events between rules and screens |
| `src/ui` | scenes: title, table, shop, end of round, options, rules, language, multiplayer |
| `src/net` | multiplayer: network rules, rooms, server, local network search, latest version check |
| `src/gfx` | screen with CRT effect, fonts, sprites, animations, particles |
| `src/audio` | synthesised sound effects |
| `src/lang` | texts in the five languages |
| `tests` | automated tests |
| `tools` | puts the game's icon and name into the executable |
| `installer` | Inno Setup script |

## Feedback

Found a bug, or have an idea for a joker or a boss? [Open an issue](https://github.com/matteocallegari26/bisca/issues), in English or Italian. If you enjoy the game, a ⭐ on this page helps other people find it.

## License

Bisca is open source under the [MIT License](LICENSE): code and images can be used, changed and shared, as long as the copyright notice stays. The downloads also include [LÖVE](https://love2d.org), which has its own license in `license.txt`.
