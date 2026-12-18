# Editorial / Newspaper Puzzle Products as Design Benchmarks for Kareli

Research date: 2026-12-18. About 20 tool calls. Several primary pages (NYT subscription page, Guardian blog, Aftermath, AP/WTOP) returned 403, 404 or a paywall, so some details rest on search snippets of reputable outlets. These are marked.

## 1. Subscription model and pricing: what is free vs paywalled

### Takeaway
NYT runs a "free funnel, paid depth" model. The viral daily games (Wordle, Connections, Strands, Sudoku and others) are free. The crossword, the Mini (since Aug 2025), the Midi, the archive, and the "bot" analysis tools need a Games subscription (about $6/mo or $50/yr; family plan $10/mo). The Guardian and Puzzmo use cheaper app or "Plus" tiers (about £3.49/mo, $3.99/mo, $39.99/yr). These tiers mainly sell convenience, archive access and social features, not the daily puzzle itself.

### Cited Findings
- NYT: Wordle, Connections, Connections Sports Edition, limited Spelling Bee, Crossplay, Pips, Strands and Sudoku are free without a subscription. A Times spokesperson said Wordle, Connections, Strands and Sudoku remain "free to play for all." (search snippet, 2025) — [AOL: Mini paywall](https://www.aol.com/york-times-put-mini-crossword-194602177.html); [NYT Help: Games Subscription](https://thenewyorktimeshelpcenter.helpjuice.com/360052272251-New-York-Times-Games-Subscription)
- NYT paywalled: an archive of more than 10,000 crosswords back to 1993, plus past Wordle, Connections and Spelling Bee puzzles. Wordle Bot also needs a subscription. — [Fast Company: Wordle archive](https://fastcompany.com/91116731/wordle-archive-new-york-times-1000-puzzles-subscribers); [NYT Help](https://thenewyorktimeshelpcenter.helpjuice.com/360052272251-New-York-Times-Games-Subscription)
- In August 2025 the Mini Crossword went behind the paywall. Before that it was the free crossword entry point. — [AOL](https://www.aol.com/york-times-put-mini-crossword-194602177.html); [AOL (2)](https://www.aol.com/york-times-mini-crossword-no-185429527.html)
- The Midi Crossword, sized between the Mini and the full puzzle, needs All Access, Home Delivery or a Games subscription. — [NYT Help: The Midi](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/the-midi-crossword)
- NYT Games pricing:
  - The App Store lists "Games - Monthly $5.99". — [App Store](https://apps.apple.com/us/app/id307569751)
  - An individual games subscription is about $50/yr. — [Nieman Lab, Sept 2025](https://www.niemanlab.org/2025/09/the-new-york-times-launches-a-family-subscription-with-separate-wordles-for-everyone/)
  - Older Digiday reporting gave $5/mo or $40/yr (older data, about 2022–23). — [Digiday](https://digiday.com/media/new-york-times-looks-to-gaming-vertical-to-grow-subscriptions)
- The NYT family plans launched Sept 8, 2025:
  - Games family plan: $10/mo ($120/yr). All Access Family: $30/mo. Up to 4 members.
  - Each member gets their own stats and streaks, and members can compete on shared leaderboards.
  - Each family plan counts as 2 subscribers.
  - Early tests showed higher retention, but no figures were given. — [Nieman Lab](https://www.niemanlab.org/2025/09/the-new-york-times-launches-a-family-subscription-with-separate-wordles-for-everyone/)
- NYT strategy is to push the bundle (All Access) over single-product subscriptions. — [Digiday](https://digiday.com/media/new-york-times-looks-to-gaming-vertical-to-grow-subscriptions)
- Crossplay (Jan 2026) is free to play. Subscribers get a personalised post-game analysis ("Cross Bot's game review"). (search snippet) — [WTOP/AP, Jan 2026](https://wtop.com/consumer-news/2026/01/this-just-in-from-the-new-york-times-its-first-2-player-game-and-an-evolving-business-model/); [Editor & Publisher](https://www.editorandpublisher.com/stories/new-york-times-games-introduces-first-2-player-word-game-crossplay,259792)
- Guardian Puzzles app:
  - Launch pricing was a 1-week free trial, then £3.49/mo or £32.99/yr. The app offers 15 new crosswords a week, daily sudoku and more than 15,000 archive puzzles (launch-era data, about 2020). — [InPublishing](https://inpublishing.co.uk/articles/the-guardian-launches-puzzles-app-15159); [Guardian launch via inkl](https://www.inkl.com/news/the-guardian-launches-puzzles-a-new-app-for-crosswords-and-puzzles)
  - The Guardian's crosswords are free on its website. The paid app adds saved half-finished puzzles and collaborative solving with friends. — [TapSmart](https://www.tapsmart.com/games/great-crossword-apps/)
- Puzzmo:
  - The core daily games are free. Puzzmo Plus costs $3.99/mo or $39.99/yr on the App Store.
  - The launch-era (2023) offer was $40/yr, which unlocked experimental games and leaderboards. Sources also mention a gift-a-second-subscription perk. — [App Store: Puzzmo](https://apps.apple.com/us/app/-/id6714482734); [Digital Trends, 2023](https://digitaltrends.com/gaming/puzzmo-announcement-zach-gage-interview)
- Washington Post: Keyword is a daily 6-word crossword-like game that publishes at midnight ET on desktop, mobile web and the app. A bonus game unlocks after 3 perfect scores in a week, and only for signed-in users with an account. — [WaPo Help: What is Keyword](https://helpcenter.washingtonpost.com/hc/en-us/articles/16190753288475-What-is-Keyword); [Editor & Publisher](https://www.editorandpublisher.com/stories/the-washington-post-expands-games-suite-with-keyword,244335)

### Inferences
- The pattern that converts best is free daily, paid "everything else": archive, extra puzzle sizes, analysis bots and stats depth. For Kareli, the daily puzzle and share should stay free. The archive, Sunday archive, detailed stats and possibly hint packs are natural paid features.
- WaPo's "account required for a bonus" is a cheap way to gate sign-ups rather than payments. It could fit Kareli's cloud-profile and leaderboard sign-up.
- Family/group plans that keep individual streaks are a retention lever NYT added late (2025). An indie app could offer a "family / friends pack" at low cost.

### Gaps
- Current (late 2026) NYT, Guardian and Puzzmo prices could not be checked on the official pricing pages, because those pages were not fetched.
- USA Today Games pricing and its free/paid split were not found.
- No source confirmed whether WaPo Keyword or its crossword is paywalled.

## 2. Daily habit features (drop time, streaks, stars, stats, notifications)

### Takeaway
NYT's habit system rests on a fixed evening drop time, a strict "gold star" streak that check or reveal breaks, and per-game stats pages (solve rate, current and max streak, bar graphs). No source confirmed an NYT streak freeze. NYT keeps streaks "pure", and app reviewers complain about how blunt the star system is.

### Cited Findings
- NYT Crossword and Midi drop times: Tue–Sat puzzles unlock at 10 p.m. ET the evening before. Sun and Mon puzzles unlock at 6 p.m. ET the evening before. — [NYT Help: The Midi](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/the-midi-crossword); [NYT Help: Crossword](https://thenewyorktimeshelpcenter.helpjuice.com/360052406391-The-New-York-Times-Crossword-Puzzle)
- Gold star: a puzzle solved within 48 hours of publication without using Check or Reveal. Streaks count consecutive gold stars.
- Blue star: a puzzle solved late or with assistance. Using Check or Reveal resets the streak. — [NYT Help: Crossword](https://thenewyorktimeshelpcenter.helpjuice.com/360052406391-The-New-York-Times-Crossword-Puzzle)
- NYT stats page (web): Puzzles Solved, Solve Rate, Current Streak and Longest Streak, with a bar graph. Solve times from puzzles that used Check or Reveal are left out of the stats. — [NYT Help: The Midi](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/the-midi-crossword)
- Strands stats: Completed, Solve %, Current Streak, Max Streak, Spangram First and Solved Without Hints, counted from July 8, 2025. Playing archive puzzles also updates the stats. — [NYT Help: Strands](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/28214352967700-Strands)
- Connections added a stats feature (date not confirmed in fetched text). — [Digital Trends](https://digitaltrends.com/gaming/nyt-connections-new-stats-feature)
- App Store reviewers call the star system frustrating and ask for finer grades. For example, a puzzle solved one day late is treated the same as one solved with reveals. — [App Store: NYT Games](https://apps.apple.com/us/app/id307569751)
- Streak-breaking is itself a news event. The 2025 Wordle "BONGO" day (May 14) broke 36,337 streaks. — [NBC New York](https://www.nbcnewyork.com/entertainment/entertainment-news/hardest-wordle-connections-games-2025/6436464/)
- Lost streaks cause strong user backlash. Wordle streaks reset during the 2022 NYT migration and had to be restored (older data). — [GamesRadar](https://gamesradar.com/well-damn-it-looks-like-wordle-streaks-did-reset-after-the-new-york-times-transfer)
- Puzzmo clubs can send daily notifications into the club's own Slack or Discord channel. — [Puzzmo Blog, Jul 2024](https://blog-puzzmo-com-staging.vercel.app/posts/2024/07/24/groups-to-clubs)
- WaPo uses a games newsletter, "Game Break", with daily links to drive habit. — [journalism.co.uk](https://www.journalism.co.uk/the-washington-post-discovers-an-engaged-gaming-audience/)

### Inferences
- An early "evening before" drop, as NYT does, lets evening solvers play tomorrow's puzzle and widens the streak window. Kareli's midnight-after-finish streak fix echoes NYT's 48-hour grace window, which supports a grace window over a hard midnight cutoff.
- A two-tier result (gold for unassisted, blue for assisted) keeps streaks meaningful without punishing hint users harshly. Kareli could use "clean solve" vs "assisted solve" badges. Losing a streak is the single most emotional event in these products, so data safety (cloud sync) matters more than a freeze feature.
- Stats in the share/result screen, as Strands does, put progress on display at the moment of highest satisfaction.

### Gaps
- No reliable source found on an NYT streak freeze. The search returned nothing, so NYT likely has none, but this is unconfirmed.
- No source on NYT push-notification design (timing, opt-in).
- No source found on NYT solve-time histograms in the app beyond the "bar graph".

## 3. Social features (leaderboards, share grids, Puzzmo clubs)

### Takeaway
Social play is the main 2024–2026 investment area. NYT broadened its Mini-only friends leaderboard into a multi-game leaderboard (April 2025), added family plans with shared leaderboards (Sept 2025) and launched its first 2-player game (Jan 2026). Puzzmo's clubs make leaderboards a free, customisable group object with Slack/Discord hooks. Spoiler-free emoji grids remain the viral engine.

### Cited Findings
- NYT Mini leaderboard: friends add each other and compare daily solve times. Up to 100 people plus yourself. It resets with each new puzzle. — [NYT Help: The Mini](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/360025912452-The-Mini-Crossword)
- NYT multi-game leaderboard rolled out April 22, 2025. It covers Wordle, Connections, Spelling Bee and the Mini, and is open to registered users and subscribers in the app. The launch included celebrity leaderboard entries until May 11, 2025. — [AOL/Variety](https://www.aol.com/nyt-games-feature-let-fans-130334090.html); [GamesBeat](https://gamesbeat.com/new-york-times-games-launches-leaderboard-to-celebrate-daily-wins); [Gear Diary](https://geardiary.com/2025/05/01/new-york-times-games-app/)
- Crossplay (Jan 2026) is NYT's first 2-player game, a Scrabble-like word game. It has in-game chat, friend play, skill-based matchmaking and AI practice at several levels. It passed 1 million mobile downloads by about Feb 6, 2026. — [Editor & Publisher](https://www.editorandpublisher.com/stories/new-york-times-games-introduces-first-2-player-word-game-crossplay,259792); [PocketGamer.biz](https://www.pocketgamer.biz/nyt-games-multiplayer-word-game-crossplay-surpasses-one-million-downloads)
- Connections share: a colour-coded emoji grid (yellow easiest, green, blue, purple hardest) that shows the solve path without revealing answers. — [TechRadar](https://www.techradar.com/gaming/nyt-connections-today-answers-hints-23-july-2026)
- Strands: the spangram is highlighted in yellow. Every 3 non-theme words found earn a hint. The results/share screen sits alongside stats. — [NYT Help: Strands](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/28214352967700-Strands)
- Puzzmo clubs (formerly Groups, renamed July 2024):
  - Creating your first club no longer needs Plus. A button after finishing a game creates a club with that game's leaderboard.
  - Clubs have invite URLs that onboard new users.
  - Scores of non-Plus members post to club leaderboards.
  - Custom leaderboards use small JavaScript-like expressions across all of a day's games.
  - Clubs compete with each other on the top daily member score.
  - Daily Slack/Discord notifications are available. — [Puzzmo Blog](https://blog-puzzmo-com-staging.vercel.app/posts/2024/07/24/groups-to-clubs)
- In the 2023 version, Groups (group chats with friends in-game) were subscriber-only. This was later changed. — [Expansive DLC](https://expansivedlc.com/puzzmo-is-an-unmissable-daily-collection-of-puzzles-with-a-very-exciting-future-ahead); [Puzzmo Blog](https://blog-puzzmo-com-staging.vercel.app/posts/2024/07/24/groups-to-clubs)
- Guardian Puzzles app supports collaborative solving with friends. — [TapSmart](https://www.tapsmart.com/games/great-crossword-apps/); [Guardian via inkl (title)](https://www.inkl.com/news/words-with-friends-how-our-puzzles-app-can-bring-crossword-fans-together)

### Inferences
- The highest-value, lowest-cost social feature for Kareli is a friends or private-group leaderboard for the daily puzzle, based on time plus clean solve, joined by an invite link. It mirrors the Mini leaderboard and Puzzmo clubs. Making club creation free (Puzzmo's 2024 reversal) suggests social features should not be paywalled, because they drive acquisition.
- Sharing to WhatsApp groups is the Turkish equivalent of Puzzmo's Slack/Discord hooks. A daily "group card" or share link fits local habits.
- The share format should encode effort or path (time, hints used, clean or assisted) without spoilers, as the Connections colour grid does.
- Collaborative solving (Guardian) is a differentiator few apps offer, but it is costly to build.

### Gaps
- No primary source for the exact Connections or Strands share text format (title line, puzzle number, emoji ordering).
- No public data on how much leaderboards lifted retention.

## 4. Crossword-specific UX (rebus, pencil, autocheck vs reveal, timers, clue lists, accessibility, dark mode)

### Takeaway
NYT's crossword offers pen and pencil modes, optional Autocheck, and Check and Reveal (both break streaks), plus rebus entry. The assistance tools are deliberately tied to the reward system: help is always available, but costs the gold star.

### Cited Findings
- Autocheck is an optional setting that checks each square as letters are entered. — [NYT Help: Crossword](https://thenewyorktimeshelpcenter.helpjuice.com/360052406391-The-New-York-Times-Crossword-Puzzle)
- Pen mode letters are black and pencil mode letters are grey. — [NYT Help: Crossword](https://thenewyorktimeshelpcenter.helpjuice.com/360052406391-The-New-York-Times-Crossword-Puzzle)
- Rebus: several letters (or a symbol) go in one square. It is entered via rebus mode (the Escape key on keyboard). — [NYT Help: Crossword](https://thenewyorktimeshelpcenter.helpjuice.com/360052406391-The-New-York-Times-Crossword-Puzzle)
- Check or Reveal resets the streak and drops the result to a blue star. Assisted solve times are excluded from stats. — [NYT Help: Crossword](https://thenewyorktimeshelpcenter.helpjuice.com/360052406391-The-New-York-Times-Crossword-Puzzle); [NYT Help: The Midi](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/the-midi-crossword)
- NYT ladders puzzle sizes: Mini, then Midi (newer), then daily, then a bigger Sunday puzzle. Difficulty rises through the week, so a Thursday solve differs from a Monday one. — [NYT Help: The Midi](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/the-midi-crossword); [App Store review via search](https://apps.apple.com/us/app/id307569751)
- Guardian app saves half-finished puzzles across sessions, which is a paid app feature over the free web. — [TapSmart](https://www.tapsmart.com/games/great-crossword-apps/)

### Inferences
- For Kareli:
  - Keep hints and reveals, but separate "clean" from "assisted" solves in streaks and leaderboards. Leaderboards should rank clean solves by time.
  - Add a pencil mode (grey letters) for uncertain guesses.
  - Make autocheck an opt-in setting that marks the solve as assisted.
  - Rebus is rarely needed in Turkish crosswords and can be deprioritised.
- A Mini → daily → Sunday size ladder works as a habit funnel. A Kareli "mini" (5x5) daily could serve as the low-friction entry, as the Mini did for NYT before it was paywalled.

### Gaps
- No primary-source details found on NYT accessibility (screen reader, VoiceOver), dark mode or clue-list layout options. The help pages fetched did not cover them.
- No source found on timer pause/hide behaviour.

## 5. Engagement and business data

### Takeaway
Games are central to the Times's subscription engine. NYT reached 13.76M total subscribers in Q3 2026 and targets 15M by end-2027. Games drew most app time by late 2023 (YipitData), and 11.2B puzzles were solved in 2025. NYT stopped disclosing games-only subscriber numbers.

### Cited Findings
- NYT Q3 2026: 13.76M total subscribers, of which 13.22M digital-only, with +420K net digital adds. Print fell to 540K. NYT is on track for 15M by end-2027. The article gives no Games breakdown. — [Nieman Lab, Nov 2026](https://www.niemanlab.org/2026/11/the-new-york-times-stays-on-track-to-reach-15-million-subscribers-by-the-end-of-2027/)
- 2025: more than 11.2B puzzles were solved on NYT Games, including 4.2B Wordle and 1.6B Connections solves. — [NBC New York](https://www.nbcnewyork.com/entertainment/entertainment-news/hardest-wordle-connections-games-2025/6436464/)
- YipitData estimated that by Dec 2023 most global time spent in official NYT apps was in NYT Games (older data). — [Kotaku](https://kotaku.com/new-york-times-nyt-games-wordle-connections-app-1851379895); [Axios, Jan 2024](https://www.axios.com/2024/01/29/wordle-nyt-games-news-media-layoffs)
- The Wordle acquisition (Jan 2022) brought "tens of millions" of new users. The quarter after it was the best ever for Games net subscriber adds, and many Wordle users stayed to play other games (older data, 2022). — [Axios, May 2022](https://www.axios.com/2022/05/04/new-york-times-earnings-wordle-acquisition-users); [Bloomberg](https://www.bloomberg.com/news/articles/2022-05-04/n-y-times-credits-wordle-for-record-growth-of-games-subscribers)
- Head of Games Jonathan Knight said subscribers who play multiple games retain better. — [Digiday](https://digiday.com/media/the-next-level-for-us-the-new-york-times-eyes-longer-play-sessions-for-games-in-subscription-drive)
- Connections became NYT's most-played game after Wordle within weeks of launch (2023, older data). — [TechCrunch](https://techcrunch.com/2023/08/28/connections-is-the-new-york-times-most-played-game-after-wordle)
- NYT Games adds roughly one new game a year. Digits, a number logic game, failed despite two attempts. (search snippet) — [WTOP/AP, Jan 2026](https://wtop.com/consumer-news/2026/01/this-just-in-from-the-new-york-times-its-first-2-player-game-and-an-evolving-business-model/)
- Puzzmo:
  - Hearst Newspapers acquired it in Dec 2023. Founders Zach Gage and Orta Therox kept leading development.
  - Its games are distributed across more than 50 Hearst titles and licensed to other publishers. — [PocketGamer.biz](https://www.pocketgamer.biz/zach-gage-and-orta-theroxs-puzzle-platform-puzzmo-acquired-by-hearst-newspapers); [Axios](https://www.axios.com/2023/10/20/puzzmo-hearst-zach-gage-new-york-times)
  - Aftermath reports a team of about 10 people, against roughly 100 on NYT Games (search snippet; the article itself is paywalled). — [Aftermath](https://aftermath.site/new-york-times-wordle-connections-puzzmo-games/)

### Inferences
- A small team (Puzzmo, about 10 people) can compete on design and community rather than catalogue size. That is the relevant model for an indie Kareli.
- Multi-game play improves retention. For a single-game app, the equivalent is several formats (mini, daily, Sunday, sprint) under one streak or profile.
- A free viral game feeding a paid core (Wordle feeding Games) is the proven funnel. For Kareli, the free daily plus the share card is the acquisition channel.

### Gaps
- NYT games-only subscriber counts for 2024–2026 are not disclosed. — [Digiday](https://digiday.com/media/new-york-times-looks-to-gaming-vertical-to-grow-subscriptions)
- No public Puzzmo user or revenue numbers, Guardian Puzzles app subscriber numbers, or WaPo/USA Today games metrics were found.

## 6. Recent launches (2024–2026) and lessons

### Takeaway
2024–2026 launches moved toward social play and family use, and moved formerly free crossword entry points behind the paywall: the Wordle archive for subscribers (2024), Puzzmo clubs going free (2024), the multi-game leaderboard (Apr 2025), the Mini paywall (Aug 2025), family plans (Sept 2025), Strands stats (Jul 2025), Crossplay 2-player (Jan 2026) and the Midi crossword.

### Cited Findings
- 2024: Wordle archive of about 1,000 past puzzles for subscribers. — [Fast Company](https://fastcompany.com/91116731/wordle-archive-new-york-times-1000-puzzles-subscribers)
- July 2024: Puzzmo renames Groups to Clubs and makes them free with leaderboards. — [Puzzmo Blog](https://blog-puzzmo-com-staging.vercel.app/posts/2024/07/24/groups-to-clubs)
- April 2025: NYT multi-game friends leaderboard. — [AOL/Variety](https://www.aol.com/nyt-games-feature-let-fans-130334090.html)
- July 2025: stats tracking for Strands. — [NYT Help: Strands](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/28214352967700-Strands)
- Aug 2025: the Mini Crossword moves behind the paywall. — [AOL](https://www.aol.com/york-times-put-mini-crossword-194602177.html)
- Sept 2025: Games family plan ($10/mo) with individual streaks and shared leaderboards. — [Nieman Lab](https://www.niemanlab.org/2025/09/the-new-york-times-launches-a-family-subscription-with-separate-wordles-for-everyone/)
- Jan 2026: Crossplay, a free 2-player game with paid analysis. 1M downloads by Feb 2026. — [PocketGamer.biz](https://www.pocketgamer.biz/nyt-games-multiplayer-word-game-crossplay-surpasses-one-million-downloads)
- The Midi crossword is a paid mid-size format. — [NYT Help: The Midi](https://thenewyorktimeshelpcenter.helpjuice.com/360011158491-New-York-Times-Games/the-midi-crossword)
- Pips is listed among NYT's free games. — [NYT Help: Games Subscription](https://thenewyorktimeshelpcenter.helpjuice.com/360052272251-New-York-Times-Games-Subscription)

### Inferences
- Lesson 1: social comparison among people you know, not global ranks, is where the incumbents are investing. Kareli's global leaderboard should gain a friends or group view.
- Lesson 2: paywall the depth (archive, analysis, extra sizes), not the shareable daily.
- Lesson 3: not every new game works (Digits failed twice). Test new modes cheaply before building them out.
- Lesson 4: a "bot" post-solve analysis (Wordle Bot, Cross Bot) is a popular paid feature. A Kareli analogue could be a solve review showing time per clue, hints used and comparison to the median.

### Gaps
- Launch dates for the Midi and Pips were not confirmed from primary sources.
- No 2026 Guardian, WaPo or USA Today feature launches were found.
