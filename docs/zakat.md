# Zakat for individuals

**This is not a fatwa. No scholar has reviewed these rules.** The figures are an aid for the user, who should confirm them with a scholar.

Rules source: the team's research file "Zakat rules for individuals, by the four madhhabs" (v3, 2026-12-04). It tags each rule by how well it is sourced and says itself that it was not reviewed by a scholar. It does not cover crops or livestock.

## Using it

Zakat is off by default. Turn it on in **Settings > Preferences** and choose a madhhab. One school's rules are applied as a whole. The Zakat page shows the nisab, the year (Hawl), what is due, what is expected, and past payments.

Only accounts the user **owns** are counted, not accounts shared with them. Amounts are converted to the family currency. A currency with no exchange rate is left out and the page says so. Amounts due round down to the currency unit.

## What is counted

| Account or asset | Treatment |
| --- | --- |
| Depository | Full balance, minus excluded interest |
| Investment | Cash part in full. Holdings marked short-term (trading) in full: 2.5% of their market value. Long-term holdings: the owner says whether the company pays Zakat for them; if it does they are left out, if not Zakat is owed on the **dividends paid to the owner** (amount entered), at 2.5%. A long-term holding with no dividends entered is listed under "Left out" and not counted. An account with no holdings is judged by its own purpose and answers |
| Vehicle, property: for sale | Full value |
| Vehicle, property: rental | The rental income entered: rent held outside the listed accounts (rent already paid into an account counts there). Counted from the day it was entered |
| Vehicle, property: personal | Not counted |
| Gold, silver | Weight × live price (gold × karat / 24) when a weight is given, otherwise the balance. Counted from the day it was entered |
| Worn jewellery | Counted at its balance in the Hanafi school only; otherwise listed as exempt |
| Money owed to you | By debtor status, origin and school (below) |
| Crypto | Listed but not counted, unless the user chooses to include it at market value |
| Interest earned in the last year | Left out unless the user includes it. Found by the whole words "interest", فائدة, فوائد or ربا (with or without ال) in a transaction name or category, or the "Interest" trade label. The page lists what was matched |
| Camels, sheep, cows | Counted by head, all accounts of one kind together, owed in animals. Marked as paid per herd; a different head count is owed again |
| Crops | Owed in kind per harvest entry: 612 kg threshold (the page warns below 744 kg, where the readings differ); 10% rain-fed, 7.5% mixed, 5% irrigated at a cost. Marked as paid per harvest, once only; a different weight is taken to be a new harvest |
| Liabilities | Deducted by school and debt setting (below) |

## Madhhab rules

| | Hanafi | Maliki | Shafi'i | Hanbali | None chosen |
| --- | --- | --- | --- | --- | --- |
| Nisab, gold / silver (g) | 87.48 / 612.36 | 85 / 595 | 85 / 595 | 85 / 595 | 85 / 595 |
| A dip below the nisab | Ignored; only losing everything breaks the year | Breaks the year; trade goods judged at year end | Breaks the year; trade goods judged at year end | Breaks the year | Breaks the year |
| Money received | Joins the running year | Its own year | Its own year | Its own year | Joins |
| Debts | Reduce all wealth | Reduce cash only | Not deducted | Reduce all wealth | Reduce all wealth |
| Early payment | Any time | Last 30 days | Up to 365 days early | Up to 730 days early | Any time |
| Worn jewellery | Counted | Exempt | Exempt | Exempt | Exempt |
| Gold with silver | By value | By parts | Not combined | By parts | By value |

## Nisab and Hawl

- The nisab is the value of the gold or silver grams at the live price, or at a price the user types. Basis: the lower of the two (default), gold, or silver. Outside the Hanafi school, 92 g of gold can be chosen.
- A year starts on the first day net wealth reaches the nisab. The first evaluation looks one year back.
- Hijri year (default): the same Hijri date one year on, by the tabular calendar; real sightings can differ by a day. Gregorian year: 365 days, offered as a labelled option.
- A completed year with the nisab still held is **due** and stays due until paid. The next year starts the day it ended, so unpaid years add up and are listed by year. A running year is shown only as **expected**.
- Where debts reduce Zakat (Hanafi, Maliki, Hanbali, none chosen), Zakat still owed for earlier years of the same money comes off the later year. Shafi'i does not deduct it.
- While a year is unpaid, the year that follows it is not offered for early payment.
- Years are counted from the first day tracked, which is at most one year before the feature was first opened.
- A year keeps the calendar it began on.
- When past daily balances or the settings change, every unpaid year is worked out again. Paid years are kept. Changing the calendar or typing a metal price does not trigger this.
- The year of a lot ends with that day's spending already taken off: a withdrawal on the day a year ends lowers what that year is paid on.
- Marking as paid records what contributed. Money paid on **early** is left out until the paid year's end date, and only while it is still held: the amount left out is the smaller of what was paid on and the lowest wealth since the payment. Paying a completed year leaves nothing out. A year opened by today's payment cannot be paid the same day.

## Formulas

- Net wealth = counted wealth − deductible debts − money paid on early and still held.
- Money Zakat = net wealth × 2.5% (Hijri year) or × 2.577% (Gregorian year), when due.
- Gold value = weight × karat / 24 × price of one gram of 24k gold.
- By parts: gold value / gold nisab value + silver value / silver nisab value + other money / nisab ≥ 1. When it holds, the net wealth is judged against the metals held plus what is still missing of one nisab, so the Zakat is due even if the total is under the nisab in use (for example the gold nisab).
- Short-term stock: Zakat = market value × 2.5%. Long-term stock: Zakat = dividends paid to the owner × 2.5%, or nothing if the company pays Zakat. Dividends of 1,000 on a stock worth 100,000 owe 25 (once the wealth reaches the nisab).
- Debts, default setting: a loan counts its next 12 instalments; cards and other debts count in full. Other settings: all debts, or none. Sellable assets that carry no Zakat are set against debts first (Maliki: only if owned a year; personal property counts only when marked as land, agricultural land, commercial, investment property or second home).

## Money owed to you

| School | Treatment |
| --- | --- |
| Hanafi | Loans and trade sales: on collection, for the years owed. Dowry and similar: none. Denied without proof: none. Denied with proof, or sale of non-trade goods: left to a scholar |
| Maliki | On collection, one year. Dowry and similar: none |
| Shafi'i | Solvent debtor and due now: counted every year. Otherwise on collection |
| Hanbali | On collection, for the years owed. Denied without proof: left to a scholar |
| None chosen | Counted every year |

Money from a gift or inheritance not yet received carries no Zakat in any school.

## Assumptions we made

These are our own readings and need a scholar or the team to confirm them.

1. When gold and silver combine by parts, other money and goods enter the ratio as a share of the nisab.
2. Jewellery with no metal stated is taken as gold.
3. With no metal price available, metal items are counted.
4. The dividends of a long-term stock are one amount entered by the owner. They count from the day the stock was entered, and the lunar year from receipt of each dividend is not tracked.
5. A shared account counts wholly for its owner; ownership shares are not supported.
6. Expected livestock amounts follow commonly published tables; the rules file does not cover them.

## Out of scope

Businesses, a minor's or ward's money, joint ownership shares, collecting a Hanafi debt in blocks, Zakat on the estate of someone who died, wealth lost after the Hawl, Zakat al-Fitr, checking recipients, and the authority profiles (ZATCA, Dar al-Ifta Egypt).

## Known limitations

| Limitation | Planned fix |
| --- | --- |
| Opening the Zakat page (a GET) writes to the database, replays years and calls the price service | A background job after account sync and settings changes; the page only reads |
| Today's metal price is used to judge all past days | Store a daily price from now on; nearest stored price for older days |
| A replay deletes and recreates unpaid years: ids change, and a payment can be matched to the wrong receipt if its start date moved | Compare and update years instead; link payments by id |
| A replay is triggered by daily balances and settings only, not by gold items, rental income, exchange rates or stock purposes | Include them, or add a version stamp |
| Edits made before the first visit after an update are not detected | Covered by the background job |
| Zakat owed for years before tracking began is not counted | Let the user enter earlier unpaid years |
| Money paid on early that is spent and replaced on the same day is still treated as held | Follow transactions rather than daily balances |
| Maliki: a property with no type is taken to be the home | Ask for the type |
| Interest is recognised by a fixed word list; other wordings are missed, and a match cannot be overruled one by one | Let the user mark transactions |
| Livestock and crops are incomplete: no grazing or one-year condition, one crop threshold for all schools; their payment record covers one year and does not follow the herd through the year | A separate module with its own years |
| A recalculation that lowers a due amount without removing the year is not announced | Show what changed |
| The dashboard shows the years as last evaluated | Show the date, or refresh |
| Rules not reviewed by a scholar | Scholar review of the rules and the assumptions above |

## Running the tests

On a fresh clone the test database and the stylesheet must exist first (page tests fail without it):

```bash
RAILS_ENV=test bin/rails db:setup
bin/rails tailwindcss:build
bin/rails test test/models/zakat test/controllers/zakat_controller_test.rb test/controllers/pages_controller_test.rb
```

`test/models/zakat/rules_vectors_test.rb` holds one test per worked example in the rules file. Skipped examples are the out-of-scope ones.
