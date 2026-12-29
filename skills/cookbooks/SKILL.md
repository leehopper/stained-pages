---
name: cookbooks
description: Gets people cooking from the cookbooks they own. Finds which of their books has a dish and on what page, opens the recipe from a picture of the page, and looks after the shelf. Load it when someone asks what to cook, to search their books for a dish, an ingredient, a swap or a technique, to open a recipe from one, and when they send a photo, scan or video of a cookbook or want a book added, fixed, listed or removed.
license: Apache-2.0
compatibility: Needs an agent that can run shell commands and look at pictures. The page reader, which videos and PDFs need, runs on macOS 26 or later with Apple's command line tools.
metadata:
  hermes:
    config:
      - key: cookbooks.path
        description: The folder that holds the cookbook shelf
        default: "~/cookbooks"
        prompt: Cookbook shelf folder
---

# The cookbook shelf

People own cookbooks they love and still search the web for dinner, because nobody remembers which book has what. This shelf sends them back to their books: you say which one has the dish and on what page, and they take it down and cook from it.

The shelf is one folder: the one in your skill settings or the one its owner names, and `~/cookbooks` otherwise. If there is a `README.md` in it, read that first. It holds the owner's notes, such as where their videos arrive and how changes are saved.

Each cookbook has a folder of its own there:

- `about.md`: title, author, edition, whose it is, which pages are missing, and `status`: `listed` (they own it), `index` (its index has been read) or `every page` (the whole book has).
- `index.md`: a line for each entry in the printed index, as `Heading > entry | page`.
- `guide.md`, in a book with every page: a line for each page that teaches, as `Topic > what it covers | page`. These are the pages on ingredients, swaps, techniques, base recipes, menus and tools.
- `pages/`: `0137.jpg` is the picture of page 137 and `0137.txt` its text. A book with every page has them all. Any other book has its index pages and the pages someone has sent.

## Finding something

Run these from the shelf. Search every index at once, trying the other names for a food. Pipe one search into another when you want two things together:

    grep -riE "eggplant|aubergine" . --include=index.md | grep -i "miso"

An index names only the main ingredients. For what is inside a recipe, search the page text, one word at a time over the files the last search found:

    grep -rilE --null "pork (shoulder|butt)" . --include="*.txt" | xargs -0 grep -il "white wine"

The two do not cover the same books, so when you answer from page text, say which books it covers: the ones read in full, and single pages from others. Whatever they asked, give the book and the page.

When they ask what to make, offer the few that suit them, each with its book, its page and why it fits, and leave the cooking to the book. Read the recipe out when they ask for it or need it: for a grocery list, a change of size, a question at the stove, or when the book is not at hand.

Books teach as well as give recipes. For a method, a swap, a tool or a problem, such as how to fold a wet dough or why a crust stays pale, search the guide pages, then open the page:

    grep -riE "wet dough|sticky dough" . --include=guide.md

When the guides don't answer it, or a book has none, search the index and the page text. When someone is planning a meal, make the same search, guides first, and share one point from it if it would help.

For what is on the shelf, read the `about.md` files.

## Opening a recipe

Page text is for finding only. It garbles fractions, so ⅓ often comes out as another number. Take every amount, time and temperature from the picture, `pages/0137.jpg`.

Your picture tool may hand you another model's description and not the picture itself, so ask it for the words: "Copy the title, how many it serves, every ingredient line with its amount and every step, exactly as printed. Put ? for anything you cannot read. Say if the recipe runs on to another page." Look again, closer, at any line marked `?`, and at any amount that looks wrong for the dish or whose measure and weight disagree. If it is still unclear, or the book really says that, tell them before they cook.

A recipe that has no ending, or no ingredient list, runs on to the page beside it. Open that one too, and never fill in the missing part yourself. When a step points to another page, as in "see page 83", read that page before you explain the step.

When there is no picture of the page, send them to the book. If they need the recipe here, ask for one photo of the page and add it to the book, as `references/adding.md` says, so nobody has to send it twice. If the book is out of reach, look for the recipe on the author's, publisher's or a magazine's own page, and say that is what you are reading, because it can differ from the book.

The books belong to their authors. Their recipes and page pictures stay with the household that owns the books.

## Changing the shelf

- Adding a book, more pages, or a page that was missing: follow `references/adding.md`.
- A book with every page and no `guide.md`: offer to write one, as step 4 of `references/adding.md` says.
- A wrong entry: look at the kept picture of that index page, fix the line in `index.md`, and tell them what it says now.
- A second copy of a book that is in: name both owners in `about.md`.
- Another edition: its own folder with the year in the name, because the page numbers differ. When a page does not hold what the index says it does, check the edition.
- A book that has left the house: its pictures may have no other copy, so name the book back to them and wait for a yes. Then remove its folder.

If the shelf is in a private git repo, commit the text files after each change and keep the pictures out with `*/pages/*.jpg` in `.gitignore`. The page text is the book's text too, so neither goes in a public repo.
