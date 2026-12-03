# Mole's license, and what it means for selling SafeSweep

Short version: **yes, you can sell SafeSweep on Gumroad.** SafeSweep was written from scratch and contains no Mole code. Mole's license only covers Mole's own code. What does apply to you is Mole's **name rule**: don't use the word "Mole" or its logo to sell or advertise your app.

This is a plain-English reading of the license files, not legal advice. If you start earning real money from this, a short talk with a lawyer is worth it.

---

## 1. What license Mole uses

| When | License | What that meant |
|---|---|---|
| Sep 2025 to 10 June 2026 | MIT | Very relaxed: do anything, even sell it closed, as long as you keep the copyright notice. |
| 11 June 2026 (a few hours) | AGPL-3.0 | Strict "share-alike" license. |
| **11 June 2026 to now** | **GPL-3.0** | Strict "share-alike" license (what applies today). |

Source: Mole's `LICENSE` file, its README ("License" section), its `TRADEMARK.md`, and the commit history on GitHub (github.com/tw93/Mole). Checked on 2 December 2026.

There is also **Mole for Mac** (mole.fit, $19). That is a separate, paid, closed app by the same author. It is not open source, and none of it can be reused.

## 2. What GPL-3.0 lets anyone do with Mole's code

If you took Mole's code (today's version) and changed it, GPL-3.0 says:

- **You can** make your own version, change it, and **sell it** (Gumroad is fine). The GPL allows charging money.
- **But** your whole app must also be GPL-3.0. Every buyer must get the full source code, and they are free to change it, share it, or even give it away for free. You cannot stop them.
- You must keep Mole's copyright notices and the license text, and say that you changed it.
- You cannot add extra rules on top (for example "no sharing" or "one Mac only").

In plain words: you can sell a GPL app, but you can't stop people from passing it on.

## 3. Why this doesn't bind SafeSweep

- SafeSweep's code was written new for this project. No lines of Mole's code were copied.
- Mole was **read** to make the feature list (see FEATURES.md) and to learn **where** Mac apps keep their cache files (folder locations like `~/Library/Caches/...`). Folder locations are facts about macOS and the apps, not Mole's creative work, and SafeSweep's list was checked, changed and extended (for example, extra "skip while the app is open" checks).
- So the license of SafeSweep is **your choice**. Two good options:

| Option | Good | Less good |
|---|---|---|
| **A. Your own license** ("you may use this on your own Macs, don't resell it") | You control sharing. | You rely on "no Mole code was copied" being true, which it is today. Keep it that way. |
| **B. GPL-3.0, same as Mole** | Zero doubt about Mole at all. You can still sell it. | Buyers may legally share it. (SafeSweep is a readable script anyway, so they can already see the code.) |

My suggestion: **Option A is fine** as long as nobody pastes Mole code into SafeSweep later. If you or a helper ever copy code from Mole, switch to Option B (or only copy from a Mole version from before 11 June 2026, which is MIT: then you just keep Mole's MIT copyright notice in a credits file).

## 4. The name rule (this one applies to you)

Mole's `TRADEMARK.md` says, in short:

- Use your own name and icon, not "Mole" or the Mole logo.
- Don't suggest your app is made by, approved by, or connected to Mole.
- Don't use the Mole name to market a paid or competing product.

So, for Gumroad (adithyaxapps.gumroad.com):

- **Don't** put "Mole" in the product name, title, tags, cover image, or ads. No "Mole alternative", "better than Mole", "Mole GUI".
- **Do** keep a short thank-you in the README / credits (below). A plain factual credit is not marketing.
- Don't use Apple logos either. "for Mac" / "for macOS" in words is fine.

## 5. Credit text you can use

Put this at the bottom of your README or Gumroad page "credits" section (not in the title):

> SafeSweep is an independent app. It is not made by, approved by, or connected to the Mole project.
> Thanks to Mole by tw93 (github.com/tw93/Mole, GPL-3.0), whose open-source code we studied to learn where macOS apps keep their caches. SafeSweep contains no Mole code.

Mole's README asks forks to "credit Mole as the upstream source". SafeSweep isn't a fork, so this is a courtesy, not a requirement. It's still the right thing to do.

## 6. Before you sell: a short checklist

1. **Check the name "SafeSweep" is free.** Search the Mac App Store, Gumroad, Google, and the trademark search for your country (in India: the IP India public search). If someone already sells a "SafeSweep", pick another name. The name only appears in the script, the installer and the docs, so it's easy to change.
2. **Pick Option A or B above** and add a `LICENSE` file that says which. (Not added yet, because it's your choice.)
3. **Test on your own Mac first** (see README.md, "How to test it safely"). Nothing on the Mac side has been tested yet.
4. Say clearly on the product page: "Moves files to the Trash. Shows you everything first." Only list the macOS versions you have actually tested it on (for example "Tested on macOS 15, Apple Silicon").
5. Keep a "no warranty" line, e.g. "Provided as is. Always keep a backup (Time Machine) before cleaning."
