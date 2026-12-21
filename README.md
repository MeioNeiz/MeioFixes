# Meio Fixes

Getting Lua errors at the auction house with no addons to blame? Meio Fixes stops the ones
in Blizzard's own auction and profession windows.

For WoW Forever.

![The same Linen Cloth post side by side: before, Create Auction gives a Lua error and
nothing is posted; with MeioFixes, "Auction created."](docs/before-after.png)

## What it does

Fixes bugs in Blizzard's UI that you meet in normal play. Each fix changes nothing unless the
bug would happen.

- **The recipe list jumped to the top while you searched**: with text in the profession
  window's search box, every list update sent you back to the top. Now it stays where you
  scrolled
- **Create Auction on trade goods posted nothing**: now the auction is created. The error
  was `Blizzard_AuctionHouseSellFrame.lua:477: attempt to compare nil with number`
- **Clicking an auction house result too early gave an error**: now that click does
  nothing; click again once the name shows. The error was
  `Blizzard_AuctionHouseFrame.lua:686: attempt to index local 'itemKeyInfo'`
- **Changing talents after a recipe search gave ten errors at once**: now nothing happens.
  The error was `Blizzard_ProfessionsRecipeList.lua:359: attempt to call a nil value`

![Auction house results, the mouse on a result still loading: before, a Lua error; with Meio
Fixes, nothing happens](docs/browse.png)

No settings. `/meiofixes` shows what each fix stopped, this session and in all.

## Install

Use your addon manager (CurseForge, Wago), or unzip a GitHub release into
`World of Warcraft\_forever_\Interface\AddOns` and restart WoW fully.

## Feedback

Bugs, ideas or just a thumbs up: leave a comment on the CurseForge or Wago page you got it from. [GitHub issues](https://github.com/MeioNeiz/MeioFixes/issues) are welcome too.

## More Meio addons

[Meio Trainer Compare](https://www.curseforge.com/wow/addons/trainercompare) | [Meio Next Stop](https://www.curseforge.com/wow/addons/leavebutton) | [Meio Auto Rank](https://www.curseforge.com/wow/addons/meio-autorank) | [Meio Meter Hover](https://www.curseforge.com/wow/addons/meterhover) | [Meio Map](https://addons.wago.io/addons/meiomap) | [Meio Alts](https://addons.wago.io/addons/meioalts) | [Meio DPS](https://addons.wago.io/addons/meiodps) | [Meio Nameplates](https://addons.wago.io/addons/meioplates) | [Meio Hub](https://addons.wago.io/addons/meiohub) | [Meio Pets](https://addons.wago.io/addons/meiopets) | [Meio Stats](https://addons.wago.io/addons/meiostats) | [Meio Bags](https://addons.wago.io/addons/meiobags) | [Meio Flight Times](https://addons.wago.io/addons/meioflighttimes) | [Meio Tooltips](https://addons.wago.io/addons/meiotooltipfold) | [Meio Autorun](https://addons.wago.io/addons/meioautorunturn) | [Meio Mail](https://addons.wago.io/addons/meiomail) | [Meio QoL](https://addons.wago.io/addons/meioqol) | [Meio TSM Browse](https://addons.wago.io/addons/tsmbrowse) | [Meio Shards](https://addons.wago.io/addons/meioshards) | [Meionomics](https://www.curseforge.com/wow/addons/meionomics) | [Meio Spike Check](https://addons.wago.io/addons/meiospikecheck) | [Meio BiS Extras](https://addons.wago.io/addons/meiobisextras) | [Meio Buff Thanks](https://addons.wago.io/addons/meiobuffthanks) | [Meio Flare Fixes](https://addons.wago.io/addons/meioflarefixes) | [Meio Flare Questie](https://addons.wago.io/addons/meioflarequestie) | [Meio Deaths](https://addons.wago.io/addons/meiodeaths) | [Meio Ding](https://addons.wago.io/addons/meioding) | [Meio Dungeons](https://addons.wago.io/addons/meiodungeons) | [Meio Errors](https://addons.wago.io/addons/meioerrors) | [Meio Escort](https://addons.wago.io/addons/meioescort) | [Meio Guild Race](https://addons.wago.io/addons/meioguildrace) | [Meio Notes](https://addons.wago.io/addons/meionotes) | [Meio Quests](https://addons.wago.io/addons/meioquests) | [Meio Rares](https://addons.wago.io/addons/meiorares) | [Meio Rolls](https://addons.wago.io/addons/meiorolls)

## Licence

[MIT](LICENSE)
