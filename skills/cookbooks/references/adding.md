# Adding to the shelf

A book can go in three ways, and each builds on the last. Every book is worth its index. Every page is for the few they cook from most.

| | What they send | What it takes them |
|---|---|---|
| Listed | one photo of a whole shelf, spines showing | seconds |
| Index | a photo of the cover, then one of each two-page spread of the index | a minute or two |
| Every page | a video of the whole book, a page turned every two seconds or so | 15 to 30 minutes |

Tell them only what fits what they are doing:

- Photos: the whole spread flat in the frame, sharp, with the light from one side so it does not shine off the page. One photo a page when the print is tiny.
- Video: 4K, straight down, and a lamp or window to one side. The phone is turned sideways, so that the open book, print the right way up, nearly fills the frame, with its four corners and both page numbers inside the picture. It can be in one hand or on a stand. Each spread lies still for about two seconds, held down by the blank margin, clear of the page number, or with the hand off the print for a moment of that. Two leaves that turn together are easy to miss, so a glance at the page numbers now and then helps. If they lose their place, going back a page does no harm.
- Where to put it: the folder the shelf's `README.md` names. If it names none, ask where they can leave a big file for you, and write the answer there. A photo or two can come in the chat, sent as a file so it keeps its size. A video is usually too big for the chat.

A shelf photo gets a folder with an `about.md` for every spine you can read. Ask about the ones you cannot, all in one message.

## 1. The folder

Look for the book on the shelf first; it may be listed already, or be a second copy or another edition. A new one is `<short-title>/about.md`:

    ---
    title: Supper at Number Nine
    author: Ada Penhallow
    edition: 2019
    whose: Sam
    status: index
    read: 2026-12-28
    missing: none
    ---

## 2. The pictures

`scripts/pages.swift`, in this skill's folder, turns whatever they sent (video, phone photos, PDF scans) into numbered page pictures with their text. It needs macOS 26 or later and Apple's command line tools. Use it for a single page too. Give it a new work folder each time:

    swift -O scripts/pages.swift gather /tmp/number-nine FILE FILE ...

It takes about a quarter of the video's length, so run a long one in the background. A file that is still on its way down from iCloud makes it wait.

It leaves a still of each spread as `001.jpg`, `002.jpg` and so on, a second one named `001-right.jpg` when the right page was clearer at another moment, and sheets named `numbers-01.jpg` that show the bottom edge of ten stills each. Look at one or two stills first. If this book prints its page numbers at the top, gather again into another folder with `--numbers top` at the end.

Read the page numbers off the sheets and write `/tmp/number-nine/numbers.txt`, a line for each still with its left and right page:

    1 14 15
    2 16 -
    3 - -
    4 138 x
    5 137

`-` is a number you cannot see. The script works it out from the pages around it. `x` is a side to leave out, such as a blank or a page caught turning. The same spread can come up twice: give both the same numbers, and the clearer picture of each page is kept. A still of a single page has one number. Leave out the lines for the cover and for anything that is not a page of the book. The number printed on the page counts over the one someone tells you. A page with no printed number anywhere near it can have a name, such as `index-1`.

    swift -O scripts/pages.swift file /tmp/number-nine ~/cookbooks/number-nine

It cuts each still at the fold. If a page has lost its edge or carries a wide strip of the one beside it, say where the fold is and file again, as in `--middle 0.46`.

It reports pages missing between the first and the last, numbers that clash, and a sheet of the pages with little text. Go back to the still for a clash. If a page replaced one that was in the book already, look at both and keep the better. Look at the sheet: a photo of food is fine, a page of print that came out blank or washed out is a bad shot and counts as missing.

The sheet does not show a finger over a line, or a page whose last lines fell outside the picture. Look at every recipe page of a filmed book for both, four pages to a sheet, and ask your picture tool which lines it cannot read in full, covered and cut-off ones included. Comparing the page's text with the rest of the film does not replace this: a line that lost only a few words can still match. The film often shows the line at another moment. The script has no command for that, so save the frame yourself, with `ffmpeg` or a few lines of Swift. File it from a new work folder, with `x` for the page beside it so a good picture is not replaced, and look at the page again. If no moment shows a line that matters, such as an amount or a step, ask for one photo of that page.

Photos can go in from any computer. Without that Mac, save each page as `pages/0137.jpg` yourself, a two-page photo as its two pages, and write the words you read in the picture to `pages/0137.txt`. That is fine for an index and a few recipes. A video has to wait for a Mac.

## 3. The index

Read it from the page pictures, never from the `.txt` files, one picture at a time, column by column. Ask your picture tool for every line as printed, with its indent and its page numbers, and `?` for what it cannot read. Write `index.md`:

    Eggplant > Miso-Butter | 12
    Pears > with ginger, in a skillet | 19
    Sunday Beans | 14

- An indented line belongs to the heading above it. Keep the heading and the whole dish name, so a search finds it by either one.
- A line that runs on is one entry. Keep every page number it gives.
- Keep a "see also" line as written, with no page.
- A heading can carry over from the page before. Take it from there.
- `?` stays in the file for a number nobody can read. A wrong page sends someone to the wrong recipe.

A book with no index goes in from its table of contents.

## 4. The pages that teach

For a book with every page, write `guide.md` beside the index:

    Techniques > Keep a pie crust from going soggy: hot sheet pan, egg wash, when to cover the rim | 31-33
    Swaps > Use yogurt thinned with milk in place of buttermilk | 48

Read the page text of the whole book for them, a part at a time in a long one. They are the pages, notes and headnotes that help beyond their own recipe. The topics are Ingredients, Swaps, Techniques, Base recipes, Menus, Tools, Drinks and Author's rules.

- Say in your own words what a cook gets from the page, with the words someone would search for. Give no amounts, since those come from the picture.
- One line covers neighboring pages on one subject. Leave out a page that only tells a story, and a recipe that nothing else builds on.
- Then check each line against the page it names. A first draft often has a page or a detail wrong.
- Look at the pictures of these pages for covered and cut-off lines, the way step 2 does for recipe pages.

## 5. Before you say it is in

- An index runs in alphabetical order. A jump means a page, a column or a photo was missed, and one that stops well before Z may have lost its last page. The script cannot tell you about a page after the last one it filed.
- Every page number fits the book. One far outside the rest is a misread.
- With every page in, check each index entry against the text of the page it names, with a short script. Look by eye at the ones that do not match. Several near each other mean pages filed under the wrong numbers.
- An index that matches another edition's page for page may be photos of that other copy. Ask before you write it.

Then ask once, in one message, for everything that is missing or unreadable, by page number. The book is usable meanwhile: write those pages on the `missing:` line and put them in when they come, with a line in `guide.md` for one that teaches. A filmed book is `every page` even while a few are missing.

Set `status` and `read`, commit if the shelf is in a private git repo, and remove the work folder. Tell them the book is in, from which page to which, and one or two dishes in it that suit them. Leave the video where they put it and say it can go once they are happy with the book.
