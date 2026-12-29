# stained-pages

Your agent finds the recipe in a cookbook you own, and you go cook from the book.

![An open cookbook with a coffee ring on the page](examples/spread.jpg)

The best cookbook pages are the ones with stains on them. But most of us own shelves of cookbooks and search the web for dinner anyway, because nobody remembers which book has what. This gets you off the internet and back into those books. You ask, and the answer is a book on your shelf, open to a page.

> **You:** I have a can of chickpeas and an hour. What should I make tonight?
>
> **Agent:** Make Tomato Rice with Crisp Chickpeas, on page 13 of *Supper at Number Nine*. It uses one 15-ounce can: half the chickpeas are cooked in the rice and half go crisp on top. It serves 4, and the timed steps add up to about 45 minutes.

(That exchange is shortened from a real run on the made-up cookbook in [`examples`](examples).)

When you are at the store or your hands are covered in flour, it can read you the recipe too, from its picture of the page.

It is one [agent skill](https://agentskills.io): a few pages of instructions and one script. There is no app, account or database. Your shelf is a folder of pictures and text files on your own computer.

## What you need

- An agent that can run commands and look at pictures, such as Claude Code, Codex or Hermes Agent.
- Your own cookbooks and a phone.
- For filming a whole book, or adding PDFs: a Mac on macOS 26 or later with Apple's command line tools (`xcode-select --install`). Photos work from any computer.

## Install

Claude Code:

```
/plugin marketplace add leehopper/stained-pages
/plugin install stained-pages@stained-pages
```

Hermes Agent:

```
hermes skills install leehopper/stained-pages/skills/cookbooks
```

Codex and other agents, with the [GitHub CLI](https://cli.github.com):

```
gh skill install leehopper/stained-pages cookbooks --scope user
```

Your shelf goes in `~/cookbooks`. To keep it somewhere else, tell your agent where. In Hermes that is a setting: `hermes config set skills.config.cookbooks.path ~/somewhere/else`.

To try it before you add a book, copy the folder `examples/supper-at-number-nine` into `~/cookbooks` and ask what to do with a can of chickpeas.

## Your first book

Take a photo of the cover, then one of each two-page spread of the index. Send them to your agent and say "add this book to my shelf". From then on it can tell you what is in the book and where.

There are three depths, and each builds on the last:

| | You send | It can then |
| --- | --- | --- |
| Listed | one photo of the whole shelf, spines showing | say which books you own |
| Index | photos of the index | find a dish or an ingredient, and give you the page |
| Every page | a video of you turning the pages | search inside recipes, and read any of them to you |

Do the index for every book. Save the video for the few you cook from most.

## Filming a whole book

Film in 4K from straight above, with a lamp or a window off to one side. Let the book nearly fill the frame, but keep its four corners and both page numbers in the picture. Turn a page about every two seconds. Hold the page by its blank margin, clear of the page number, or let your hand lift off the print for a moment. The phone can be in your other hand.

The script finds the moment each page is clearest, cuts the spreads at the fold and files every page under its printed number. My 430-page bread book took about 16 minutes to film, holding the phone. A Mac mini turned the film into pages in a little over 4 minutes, and none were missing. A few had some words hidden by glare or a hand. For a page like that, the agent looks for a clearer moment in the film, and asks for a photo when there is none.

Three real books have been filmed so far. Yours may need a few more photos than mine did.

## How it works

```
~/cookbooks/
  supper-at-number-nine/
    about.md        title, author, whose it is, what is missing
    index.md        the printed index, one entry a line
    guide.md        the pages that teach, in a book with every page
    pages/
      0013.jpg      the picture of page 13
      0013.txt      its text, for searching
```

The agent searches the text and reads the picture. That split matters, because text recognition is bad at small fractions. On a test film, Apple's reader got 4 of 84 lines with a ⅓ in them right. So the text is only for finding a page, and every amount, time and temperature comes from the picture.

The instructions are in [`SKILL.md`](skills/cookbooks/SKILL.md), how a book goes in is in [`adding.md`](skills/cookbooks/references/adding.md), and the page reader is [`pages.swift`](skills/cookbooks/scripts/pages.swift).

## What it does not do

- Turn a video into pages on Windows or Linux. The page reader uses Apple's own video and text tools.
- Keep everything on your computer. The shelf stays there, but your agent sends the pages it looks at to whichever model it runs on.
- Come with any books.

## Your books only

This is for a household and the cookbooks it owns. The pictures and text of the pages are the authors' work, so keep your shelf private, and out of any public repo. And buy more cookbooks.

## Who made this

I'm [Lee Hopper](https://github.com/leehopper). I built it for my own kitchen. Issues and pull requests are welcome.

[Apache-2.0](LICENSE), for the skill, the script and the example book.
