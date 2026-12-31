![ScammingVice](docs/gallery/01-scammingvice.jpg)

**A new criminal hustle comes to Vice City.** A standalone mod by [imjaelato · Trap Life](https://github.com/imjaelato) for offline GTA VI Story Mode.

Start with a mailbox search, buy a used laptop and put together a mobile workstation. When you're ready to expand, recruit runners and choose where to meet them. Your phone keeps track of the crew, your gear and the fictional BuckCoin market.

**[Download v2.5.0 Final for Windows](https://github.com/imjaelato/ScammingVice/releases/download/v2.5.0/ScammingVice-v2.5.0.zip)** · [Release notes and checksum](update.md)

Use **ScammingVice-v2.5.0.zip** for the matching script and ASI plugin. The loose script in this repository is an earlier build, and GitHub’s automatic source archives lack the plugin.

[Gallery](#gallery) · [Install or update](#install-or-update) · [Controls](#controls) · [Release history](update.md) · [Report a bug](https://github.com/imjaelato/ScammingVice/issues/new/choose)

## Gallery

![Welcome to Leonida and the ScammingVice story mode experience](docs/gallery/02-welcome.jpg)

![Three ways to earn in game with ready-made items, a workstation or a crew](docs/gallery/03-ways-to-earn.jpg)

![The Equipment Plug, electronics repairs and equipment inventory](docs/gallery/04-equipment.jpg)

![BuckCoin, the fictional currency traded in the phone app](docs/gallery/05-buckcoin.jpg)

![In-game banks, payday stores and ATMs across Leonida](docs/gallery/06-banking.jpg)

![Standard and Bluetooth skimmers shown on in-game fixtures](docs/gallery/07-skimmers.jpg)

![The phone app showing inventory, crew, street news and career stats](docs/gallery/08-phone.jpg)

![Getting started with guides, waypoints and crew progression](docs/gallery/09-guides.jpg)

[Back to top](#readme) · [Installation instructions](#install-or-update)

## Before you install

| Component | Required setup |
| --- | --- |
| Game | GTA VI 1.0.2.1 in offline Story Mode |
| Runtime | VODKA RDNA with the ViceHook bridge |
| Scripting | VISE 1.2.2 with Luau, HUD and the standard `scripts/lib` helpers |
| Mod | The script and native transaction plugin from the same install ZIP |

The runtime is separate. Vice Hustling and Homestead are optional. All profiles, money and market activity are fictional and stay in the game.

## Install or update

1. Finish pending transactions, save and close the game. Back up **scripts including .data**, **plugins** and the matching story saves together outside the runtime.
2. Find the active VODKA folder containing `vise.ini`. Move any old standalone `BuckCoin.luau` or duplicate ScammingVice scripts outside watched folders. Leave `scripts/.data/ScammingVice.json` in place.
3. Open the install ZIP. Copy these two files into the matching folders beside `vise.ini`. Keep all other files in place.

   ```text
   plugins/ScammingVice.asi
   scripts/ScammingVice.luau
   ```

4. Start offline Story Mode and open ScammingVice on the phone. Check `vise.log` for build `d85982f414f6` and `PASS ticks=60`. If the check fails, close the game and verify the folder, versions and file pair before spending.

> **Keep your progress.** The ledger follows the installation across characters and saves. Preserve `market2` and `wallet2`. If a payment is uncertain, stop and check BuckMe before trying again.

## Your first session

- **Start small.** Search mailboxes or visit the Scammer Plug for ready-made items. Watch for witnesses and teller reactions.
- **Build a workstation.** Compare used equipment at electronics stores with new stock from the Equipment Plug. Place your printer within 1.5 m of the laptop. Printing uses a profile, ink and blank stock.
- **Manage your gear.** Use Inventory to place or retrieve equipment. Check condition before a job and visit an electronics store for repairs. Skimmers only fit supported fixtures.
- **Follow the market.** Use BuckCoin to check the chart and review trades. All prices and balances are simulated in-game.


## Controls

| Action | Keyboard and mouse | PlayStation layout |
| --- | --- | --- |
| Interact | F | Triangle |
| Select | Enter | Cross |
| Back | Backspace | Circle |
| Switch tabs | Left / Right or 1–4 | — |
| Rotate equipment | Mouse wheel or U / O | L2 |
| Place / cancel | Left click / right click | Cross / Circle |

**Placing equipment** — Open Inventory → Equipment, select an item and release Select before aiming. A standalone printer has its own pickup prompt.

**Recruiting runners** — Aim at a nearby pedestrian with the right mouse button and hold **E** to save a candidate. Hire through Crew. Press **G** outdoors to add meetup locations. Give assignments at a meetup, then end it so the runners can get to work.

## Troubleshooting and rollback

**Phone missing?** Check that Luau, HUD and the standard helpers are enabled in the active runtime. Check for duplicate scripts and confirm the build marker above.

**Need to roll back?** Close the game. Restore the previous script and plugin as a pair. For a first install, remove only the two files listed above. Keep the latest ledger. Reconcile BuckMe and the matching story save before restoring any older financial data.

**Found a bug?** [Open an issue](https://github.com/imjaelato/ScammingVice/issues/new/choose) with the build marker, input device, steps and expected result. Leave out saves, ledgers, full logs and personal paths.

## Credits

Created by **imjaelato (Trap Life)**. Thanks to **Vice Hustling** for the gameplay inspiration, **VISE** for the scripting framework and **VODKA** for the runtime.
