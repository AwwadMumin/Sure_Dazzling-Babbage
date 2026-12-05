# Zakat feature: handover for Codex

Repo: `E:\Hackathon\sure` (Sure personal-finance Rails app). Branch `zakat-new`, remote `awwad` = https://github.com/AwwadMumin/Sure_Dazzling-Babbage.git. Latest commit: `8e2c96c` (Zakat page redesign), on top of merge `5c7108b`.
Teammate: Mu'min Awwad (owns the gold/silver/jewellery other-asset work that was merged in).

## 0. Standing rules from the user (read first)

1. **Rule #1: follow the app's existing design system exactly.** Use `DS::*` components, functional tokens only (`bg-container`, `text-primary`, `text-secondary`, `border-primary`, ...), the `icon` helper (never `lucide_icon`), `t()` for every user string, no raw palette classes, no hex, no raw SVG. Do not edit `app/assets/tailwind/*.css` without explicit permission. See `AGENTS.md` and `docs/llm-guides/design-system.md`.
2. Never force-push. Ask before pushing if the remote is ahead (it was once; I fetched, reviewed and merged on the user's OK).
3. When done, close any unused terminals/PowerShells.
4. Commit/push only when asked. Leave `Gemfile.windows` and `Gemfile.windows.lock` untracked (local Windows workaround).
5. `AGENTS.md` says not to start `rails server`; on this machine the user explicitly asks for the web app to be run/restarted (see section 7). Do that only on request.
6. Use `Current.user` / `Current.family`; keep logic in models/POROs, controllers thin.

## 1. What the feature is

A Zakat management area for individuals, worked out per school of thought (madhhab), in Settings plus a `/zakat` page.

- **Settings > Preferences**: Zakat toggle, madhhab (Hanafi, Maliki, Shafi'i, Hanbali, or none).
- **Per-asset Zakat purpose** on accounts: stocks/investments (long-term vs trading), vehicles and property (for sale / rental / personal use), other assets (camels, sheep, cows, money owed, crops, gold, silver, jewellery), debts.
- **Nisab** from live gold/silver price (basis: lowest / gold / silver; per-school grams).
- **Hawl** (lunar year) timer, Hijri (tabular) or Gregorian calendar.
- **Zakat to pay** card with early payment (school-dependent) and "Mark as paid".
- **Logs tab** of past payments with the snapshot of what contributed.
- Dashboard row for Zakat due, and a help tour.

## 2. Domain rules implemented (from `ZAKAT_INDIVIDUAL_RULES_EN_v3.md`, all 14 rule changes applied)

- Nisab grams: Hanafi 87.48 g gold / 612.36 g silver; others 85 / 595 (user may pick 85 or 92 g gold). Basis `lowest` | `gold` | `silver`. Rate 2.5% (Hijri) / 2.577% (Gregorian, `MONEY_RATES`).
- Hawl: Hanafi = one cycle, money received joins it, a dip below nisab does not break it, only losing all wealth does. Maliki/Shafi'i/Hanbali = each receipt is its own "lot" with its own year (`ZakatCycle.lot_net`); a dip below nisab breaks running years; Maliki and Shafi'i judge trade goods at year end only (trade-dominant dip rule). Spending takes from the newest lot first (LIFO).
- Debts: per-school deduction (`debt_effect`, `deduct_debts?`), modes in `DEBT_MODES` (user pref `zakat_debt_mode`, default "due within the year"), offset against wealth.
- Receivables (money owed to the user): treatment depends on debtor status and origin (`receivable(status, origin, deferred:)`). Shafi'i counts money owed yearly.
- Interest in accounts: left out and given away by default (`zakat_include_interest`).
- Crypto: left out until a scholar rules (`zakat_crypto_status`).
- Jewellery/worn jewellery per school (`worn_jewelry_counts?`); gold/silver weight x karat x price, falling back to balance when no weight.
- Early payment limits per school (`early_payment_days`, `early_payment_allowed?(days_left)`).
- Amounts are rounded down to the currency's precision (`Zakat.round_down`, uses `Money::Currency#default_precision`).
- Livestock (camel/cow/sheep thresholds and what is due) and crops (650 kg threshold, irrigation rate 10% / 5% / 7.5%) handled in `Zakat::Rules` and `Calculator#herds` / `#harvests`.
- Demo family dry run: Hanafi due 8,533.14 on net 341,325.96; Maliki/Hanbali produce about 50 lots; Shafi'i counts 215,000 owed yearly.

## 3. Code map

Models and POROs (`app/models/`):
- `zakat.rb`: constants (`PURPOSES`, `LIVESTOCK_CATEGORIES`, `METAL_CATEGORIES`, `OTHER_ASSET_CATEGORIES`, `IRRIGATIONS`, `METAL_USES`, `KARATS`, `NISAB_BASES`, `NISAB_GRAMS`, `GOLD_NISAB_OPTIONS`, `CALENDARS`, `HAWL_DAYS`, `MONEY_RATES`, `DEBT_MODES`, `CRYPTO_STATUSES`, `DEBTOR_STATUSES`, `DEBT_ORIGINS`), `Zakat.round_down`.
- `zakat/hijri.rb`: tabular Hijri (`to_jd`, `from_date`, `month_length`, `one_year_after`).
- `zakat/rules.rb`: `PROFILES` per madhhab (hawl, receipts, debts, early_days, worn_jewelry) and all rule predicates.
- `zakat/calculator.rb`: nisab, `year_end`, `wealth_lines` (cash, trading_stocks, for_sale, rental_income, metals as `:gold_silver`, crypto, money_owed), debts and offsets, `unconverted_currencies`, interest, `exempt_items`, receivables, `component_amount/parts`, `money_due`, `herds`, `harvests`, `metal_value`. Accounts scope: `family.accounts.where(owner_id: user.id).visible`.
- `zakat/wealth_history.rb`: `raw_net(date)`, `cash(date)`, `trade(date)` series from Balance rows (live values for today).
- `zakat/tracker.rb`: `refresh!` (single cycle vs lots), `open_cycles`, `due_amount`, `payable?`, `payable_cycles`, `pay!` (groups lots into one logged payment; snapshot has `total_net`, `total_amount`, `lots`; non-first lots get `{"grouped"=>true}`), `RECEIPT_MINIMUM = 0.005`.
- `zakat/insights.rb` (new in the redesign): chart data: `nisab_percent`, `mix` (Segments with token colors/icons), `net_steps`, `trend` (13 points, net wealth vs nisab over the last hawl), `payments`, `total_paid`, `paid_trend`, `paid_mix`.
- `zakat_cycle.rb`: scope `logged` (excludes grouped payments), `lot_net` doc.
- `user.rb`: prefs `zakat_nisab_basis` (default "lowest"), `zakat_gold_nisab_grams`, `zakat_debt_mode`, `zakat_include_interest?`, `zakat_crypto_status`, `update_zakat_preferences`.
- `other_asset.rb`: validations for metal use/karat/debtor status/origin plus the teammate's `zakat_fields_make_sense`. `investment.rb` validates `zakat_purpose`.

Controllers/views:
- `app/controllers/zakat_controller.rb`: `show` sets `@calculator`, `@tracker`, `@insights`, `@cycles`, `@cycle`, `@due_amount`, `@can_pay`, `@payments`; `update` permits nisab basis, gold grams, calendar, debt mode, include interest, crypto status, price overrides (`valid_price?`).
- `other_assets_controller.rb`, `investments_controller.rb` plus `other_assets/_form.html.erb`, `investments/_form.html.erb`: Zakat fields and permits (including the Investment-account purpose dialog the user asked for).
- `app/views/zakat/`: `show.html.erb`, `_logs.html.erb`, `_heading.html.erb`, `_trend_chart.html.erb` (multi-series-chart), `_donut_breakdown.html.erb` (donut-chart), `_due_row.html.erb`.
- Locale: `config/locales/views/zakat/en.yml` (only English exists; i18n-tasks is enforced, so unused/missing keys fail the i18n test; animal keys are dynamic and tolerated).

Migrations (applied to the dev DB; schema.rb edited by hand because `db:schema:dump` is noisy): `20261204170000_add_zakat_purpose_to_investments.rb`, `20261204180000_add_zakat_rule_fields.rb` (schema version 2026_12_04_180000).

Tests: `test/models/zakat/{rules,tracker,hijri,calculator,boundaries,other_asset_fields}_test.rb`, `test/controllers/zakat_controller_test.rb`. Last run: 80 runs, 0 failures, 4 skips.

## 4. The redesign (latest work, commit `8e2c96c`)

Request: "Add charts and circles and analytics drawing to the zakat tab just like the overview has, remove unnecessary text, better grouping and icons."

Overview tab: hero row of three cards (Year `DS::ProgressRing` with days left; Nisab ring showing net wealth as share of nisab; Zakat-to-pay with rate pill, animal/crop pills, pay button); receipts disclosure; charts grid (wealth-over-the-year line chart with nisab line, "What counts" donut); a polling `zakat_figures` frame holding Zakatable-wealth bars, Payment-due icon rows, Metal prices, "Left out of the total" disclosure; Settings disclosure grouped Nisab / Year / Rules with auto-submitting selects. Tour steps: days, nisab, amount, trend, mix, wealth, due, settings.
Logs tab: empty state with icon; summary cards (paid so far with cumulative chart + payments pill; "paid on" donut); per-payment card with inline details disclosure.
Verified in the browser pane; the non-empty Logs view is only covered by controller tests, not seen on screen (demo data has no payments).

## 5. Open items / not done

- Whether to add a stock-purpose editor on the holdings page (offered earlier, user did not answer; the Investment-account purpose partly covers it).
- 5 `Settings::HostingsControllerTest` failures appeared in a broader test run; not investigated, believed unrelated.
- Full `bin/rails test`, Rubocop/erb_lint, Biome and Brakeman were not run for the whole repo (AGENTS.md requires them before a PR to `main`).
- Only English locale exists.
- No PR opened yet.

## 6. Windows environment gotchas

- Shells: PowerShell and Bash both exist; Ruby is only on the PowerShell path after dot-sourcing the env script.
- `E:\Hackathon\env.ps1` = dev/test env, `E:\Hackathon\env-prod.ps1` = production env. Never run test DB prep under env-prod (protected-environment check refuses).
- Run tests (nested PowerShell, test env, no parallelism):
  `powershell -ExecutionPolicy Bypass -Command ". E:\Hackathon\env.ps1; $env:RAILS_ENV='test'; $env:PARALLEL_WORKERS='1'; bundle exec rails test test/models/zakat test/controllers/zakat_controller_test.rb test/i18n_test.rb"`
- i18n check for zakat keys: `bundle exec i18n-tasks unused -l en -f keys` and `missing`.
- Noise to ignore in output: VIPS warnings, win32ole/sys-proctable warnings, "security:backfill_encryption has not completed" notice.
- `db/schema.rb`: edit by hand, do not commit a full dump.
- Git: CRLF/LF warnings are harmless. Multi-line commit messages in PowerShell 5.1 broke on embedded quotes; write the message to a file and use `git commit -F`.

## 7. Running the web app (production mode on 127.0.0.1:3000)

The server serves **precompiled** assets, so after changing views that add new Tailwind utility classes you must precompile, then restart, or the new classes are missing (this made the trend chart height 0 once):

```powershell
cd E:\Hackathon\sure; . E:\Hackathon\env-prod.ps1; bundle exec rails assets:precompile
```

Restart (kill every puma/bundle ruby process first, otherwise the old one lingers and the new one fails to bind):

```powershell
Get-CimInstance Win32_Process | ? { $_.Name -eq 'ruby.exe' -and $_.CommandLine -match 'puma|bundle' } | % { Stop-Process -Id $_.ProcessId -Force }
Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy','Bypass','-File','E:\Hackathon\start-sure-web.ps1'
```

`start-sure-web.ps1` dot-sources env-prod.ps1 and runs `bundle exec puma -C config/puma.rb -b tcp://127.0.0.1:3000`. Boot takes 25 to 60 seconds; poll `http://127.0.0.1:3000/up` for 200. Views are cached in production, so restart after any view/locale change. The demo family (Hanafi, "JB") is already seeded.

## 8. History (for context)

Earlier sessions built the whole feature from scratch (toggle, purposes, nisab, Hawl, logs, tour). This stretch: Investment-account Zakat purpose; applied all 14 v3 rule changes (new `Rules`, rewritten `Calculator`/`Tracker` with lots, `WealthHistory`, migrations, locale, tests); merged the teammate's two remote commits after a rejected push; then the page redesign. Fixes along the way: `Money::Currency#exponent` does not exist (use `default_precision`); tracker test fakes needed `#cash`; duplicated names in notice strings were shortened.

## 9. Review fixes and stock-share work (2026-12-05, uncommitted at time of writing)

Base: fast-forwarded to remote `3f6c1e3f4` first (the teammate added unpaid-year tracking, exclusions, metal combining, docs/zakat.md; read `docs/zakat.md`).

- **Account deletion:** `zakat_security_purposes` FKs now `on_delete: :cascade` (migration `20261205100000_add_zakat_stock_shares_and_kind_payments.rb`) and `Account has_many :zakat_security_purposes, dependent: :destroy`.
- **Due-date withdrawal:** `Tracker#advance_lots` takes the day's spending off the lots before maturing a year.
- **Hanafi later years:** already fixed upstream (a due year starts the next one); regression test added.
- **Rent/metals history:** `Calculator#standing_income(date)` counts rental and metal items only from `account.created_at`. The rental hint now says rent already in an account is counted there (double-count guard is wording, not logic).
- **Metals threshold:** `Calculator#threshold` (used by `nisab_reached?`, the tracker and the nisab ring) lowers the limit by the metals held where gold/silver combine by parts.
- **In-kind payments:** table/model `ZakatKindPayment`, `Calculator#pay_in_kind!`, `POST /zakat/pay_kind`, per-row "Mark as paid" in Payment due, "Paid in kind" card in Logs. Herd/Harvest carry `payment`, `paid?`, `owed?`. Cash payment snapshots no longer copy herds or harvests.
- **Stocks (revised by the user):** purpose is asked first. Short-term (trading) = full market value, 2.5%. Long-term asks "does the company pay Zakat for you?": Yes = stock ignored; No = asks for the dividends paid to the owner and owes 2.5% of that amount. Columns: `zakat_security_purposes.company_pays/dividends_amount`, `investments.zakat_company_pays/zakat_dividends` (migrations `20261205100000` and `20261205110000`). Entered in the buy-trade form, the investment account form, and the holding drawer's Zakat section (`PATCH /holdings/:id/update_zakat`). A long-term stock with no dividends entered is listed under "Left out". Dividends count from the day the stock was entered (`standing_items`). `zakat_fields_controller.js` now supports `key:value` conditions so one section can depend on two selects.
- Tests: 138 runs in test/models/zakat + zakat controller + i18n, plus 317 runs across holdings/trades/investments/account/pages, all green.
- Local services: Postgres (port 5439) and Redis (6380) had stopped; start with `start-sure.ps1`'s pg_ctl and redis commands, deleting a stale `pgdata\postmaster.pid` if needed.
