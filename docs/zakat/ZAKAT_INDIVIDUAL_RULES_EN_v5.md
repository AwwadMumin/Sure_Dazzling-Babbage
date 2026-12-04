# Zakat rules for individuals, by the four madhhabs (build-ready version)

> This file replaces `ZAKAT_MADHHAB_RULES.md` for everything about individuals. The old file stays only as a source index (S1-S40).
> Written for the Claude instance that will build the feature. Research date: 2026-12-04.
> **v3** (2026-12-04, evening): adds section 12 (paying: recipients and mechanics), section 13 (zakat al-fitr), 4.1 (acquired money details), 5.18 (foreign currency, e-wallets), 5.19 (joint property), and vectors 22-26. Everything below marked v2 is unchanged unless section 14 says otherwise.
> **v5** (2026-12-05): the livestock tables, crop nisab, mixed watering, honey (Maliki/Shafi'i) and `rikaz` nisab are now sourced (5.20 to 5.22: ZATCA manual 258 and guide, Dar al-Ifta Egypt 4772, Dorar). Default crop nisab is now 612 kg. Vectors 35-39 added.
> **v4** (2026-12-05): adds 5.20 (livestock, poultry, horses, honey), 5.21 (crops and fruit), 5.22 (buried treasure, minerals, sea products), section 15 (voluntary charity), settings, test vectors 27-34, open questions. The new items rest on IslamWeb fatwas only, so the best tag is `[B]`. Two conflicts with v3 are flagged (5.21 debt on crops). Everything else is unchanged.
> **v2**: merges Addendum 1, Addendum 2 and a third research round (2026-12-04). Corrections to v1 are listed in section 11. Where v2 and the old addendum files disagree, v2 wins.
> This is NOT a fatwa and was NOT reviewed by a scholar. Open questions: see `ZAKAT_SCHOLAR_QUESTIONS.md`.

## 0. Reading rules (mandatory)

Confidence tags on every rule:

- `[A]` An official text read directly (ZATCA individuals guide, Dar al-Ifta Egypt fatwas with their quotations, IIFA resolutions), or two or more independent sources that agree.
- `[B]` One reliable source, or a quotation from the classical books that reached me through a website (Dorar al-Saniyya, IslamWeb, IslamQA). Usually right, but I did not open the original book.
- `[C]` Sources conflict, nothing found, or a scholar is needed.

What each tag means for the code:

1. `[A]` may be implemented as a default.
2. `[B]` implement behind a setting and show a "verify with a scholar" warning.
3. `[C]` do NOT implement. Mark the case `needs_scholar`, show it separately, exclude it from the total.

Warnings:

- Do not mix madhhabs inside one calculation (talfiq). The user picks ONE profile (a madhhab or an authority) and it is applied as a whole. Any per-issue override shows a warning.
- Important: Dar al-Ifta Egypt itself mixes schools. It chose the Hanafi rule for debts you owe and the Maliki rule for debts owed to you. The Saudi ZATCA guide does not deduct debts, which is not the main Hanbali position. So section 8 adds separate "authority profiles" next to the four madhhab profiles.
- I did not research a Palestinian authority. Ask Dia which authority the team follows.
- I did not open the original books (al-Mughni, al-Majmu', Bada'i' al-Sana'i', Mawahib al-Jalil, al-Hidaya). Everything attributed to a book is a quotation relayed by a website.
- The fetch tool summarizes pages. Direct quotations from fetched pages should be checked before you attribute them to a book.
- Direct fetching of dorar.net failed. Dorar items marked "Dorar excerpt" come from search-result excerpts that print the book citations. Nothing else was taken from Dorar.
- A summariser already misread the Kuwaiti Encyclopedia once (see section 11, item 10). Treat any `[B]` row that rests on a summary as a pointer, not a proof.

## 1. Inputs and outputs

Calculation inputs (all as of the Hijri `zakat_date`):

| Input | Note |
|---|---|
| `profile` | `hanafi`, `maliki`, `shafii`, `hanbali`, `authority_zatca`, `authority_egypt` |
| prices | price per gram of 24k gold and of silver on the valuation date |
| `nisab_basis` | `silver`, `gold`, `lowest` (default `lowest`, see section 3) |
| cash balances | bank, cash on hand, foreign currencies (converted to base currency at the due-date rate) |
| gold and silver | weight and karat per item, and use: `savings`, `worn_jewelry`, `trade`, `rented` |
| trade goods | market value on the due date, acquisition date, trade intention |
| debts owed to you | amount, debtor status (`solvent_acknowledged`, `insolvent_acknowledged`, `delaying`, `denied_with_proof`, `denied_no_proof`), origin (`loan`, `trade_sale`, `non_trade_sale`, `dowry_khul_diya`, `gift_or_inheritance`), due or deferred, loan date, years elapsed |
| debts you owe | amount, type (human claim, purely God's right), due or deferred, next-12-month installments |
| sellable non-zakatable assets | for Maliki only (section 5.7) |
| `owner_type` | `adult`, `minor_or_insane` |
| date nisab was reached | plus daily balances from `Balance::ChartSeriesBuilder` for the hawl check |

Output per line item: `{rule_id, label, amount, currency, treatment, source_ids, confidence, madhhab_notes, warnings[]}`, a `zakat_due` total, and a separate `needs_scholar[]`.

## 2. Conditions of obligation (the gate)

| Condition | Hanafi | Maliki | Shafi'i | Hanbali | Tag |
|---|---|---|---|---|---|
| Islam | yes | yes | yes | yes | `[A]` ZATCA |
| Puberty and sanity | **required**: no zakat on a child's or insane person's wealth (crop zakat and zakat al-fitr remain) | not required | not required | not required | `[A]` Dorar 2106 + IslamQA 75307 + ZATCA |
| Paying zakat on a ward's wealth | not obligatory | guardian pays with his own intention | guardian pays with his own intention | guardian pays with his own intention | `[A]` Dorar 2417 |
| Complete ownership | required | required | required | required | `[A]` ZATCA 2.2.3 |
| Nisab | required | required | required | required | `[A]` |
| Hawl | required (section 4) | required | required | required | `[A]` |
| Growth (wealth must be growing or capable of growth) | counted as a condition | counted | counted | counted | `[B]` Kuwaiti Fiqh Encyclopedia via IslamOnline, and al-Kasani's Bada'i' via the same page |
| "Surplus over basic needs" | stated explicitly | not found in my sources | not found | not found | `[B]` Dar al-Ifta Egypt 15928 and 23878 mention it; its boundary is not defined `[C]` |

No zakat (incomplete ownership or no specific owner): general waqf, funds of charitable institutions, money collected for general charity, an undivided estate that is delayed for an excuse unless it consists of shares in commercial businesses. `[A]` ZATCA 2.2.3 (an official Saudi ruling; scholars differ on undivided estates `[C]`, see Dorar 2111).

Restricted funds (pension fund, end-of-service award not yet received): no zakat until received, and the hawl starts at receipt. `[A]` Fifth Contemporary Zakat Issues Symposium recommendation (via IslamQA 233088 and 252545) + Dar al-Ifta Egypt 24319.

Money saved for a purpose (dowry, building a house): zakat is due once nisab and hawl are met. `[B]` Ibn Baz (fatwa 5780), consistent with the general ZATCA rule.

Hanafi basic-needs exemption (`al-hajah al-asliyyah`) `[C]`:

- Dar al-Ifta Egypt fatwa 17733 (14 March 2012): money earmarked for a family flat while the housing need persists is dedicated to it; it quotes al-Hidaya 1/96 and Ibn Abidin 2/262 `[B]`.
- The same quotation records that al-Bahr objects: al-Mi'raj and al-Bada'i say zakat is due on cash however it is held, for growth or for spending. So the point is disputed inside the Hanafi school.
- Definition quoted from Egypt fatwa 20662: what repels destruction actually or by estimate (food, clothing against heat and cold, household utensils not of gold or silver, gems not held for trade) `[B]`.
- Code: setting `exempt_earmarked_basic_needs`, default **false**. If turned on, show a warning that this is a disputed Hanafi position.

## 3. Nisab

| | Gold | Silver |
|---|---|---|
| Hanafi | 20 mithqal = **87.48 g** | 200 dirham = **612.36 g** |
| Maliki, Shafi'i, Hanbali | **85 g** | **595 g** |

- Hanafi basis: dinar 4.374 g, dirham 3.0618 g (shar'i dirham = 70 barley grains; from Shami / Radd al-Muhtar and al-Bahr al-Ra'iq via islamqa.org). `[B]` NZF + islamqa.org (Hanafi fatwas) + Islamic Relief.
- 85 / 595 `[A]` ZATCA ("pure" gold and "pure" silver) + NZF.
- Warning: Dar al-Ifta Egypt fatwa 23878 states 85 g **of 21k gold**, which is 85 x 21/24 = 74.375 g of pure gold. ZATCA says 85 g pure. `[C]` Do not merge the two. In `authority_egypt` use what the fatwa says; elsewhere 85 g pure.
- Nisab for paper money and trade goods: ZATCA says "the equivalent of the lower of the two nisabs, usually silver" `[A]`. Dar al-Ifta Egypt measures with 21k gold `[B]`. The old file mapped "Hanafi = silver, others = gold" `[B]`. I could not support that mapping with an official source, so I downgraded it to `[C]`. The setting is therefore independent of the madhhab.

Rule:

```
gold_nisab_value   = gold_nisab_grams   * price_per_gram_gold_24k
silver_nisab_value = silver_nisab_grams * price_per_gram_silver
nisab_value = silver_nisab_value                         if nisab_basis == silver
            = gold_nisab_value                           if nisab_basis == gold
            = min(gold_nisab_value, silver_nisab_value)  if nisab_basis == lowest
```

Paper money: each currency is its own genus; convert everything to the base currency and add it to complete the nisab `[A]` ZATCA 3.2.1. Paper money counts as a "thaman" with the rulings of gold and silver for zakat `[A]` IIFA Resolution 21 (9/3) and the Rabita Fiqh Council (5th session, resolution 6), as relayed by Dorar and Shamela.

Gold nisab in grams, conflict `[C]`: Ibn Baz gives 20 mithqal = **92 g** (fatwas 10347 and 18047) while ZATCA and the main file use 85 g. Keep a setting `gold_nisab_g` (default 85; alternative 92). Silver: 140 mithqal = 595 g in the same Saudi sources.

Paper money nisab, who says what:

- Rabita Fiqh Council (resolution 6, p. 101), Saudi Senior Scholars Council (1/88), the Permanent Committee and Ibn Baz: paper money is zakatable when its value reaches the **lower of the two nisabs** (gold or silver) or completes a nisab with other values `[A]` (all Saudi-lineage or contemporary councils).
- IslamQA 370380: measure by silver, 595 g, because it is better for the poor; same method as the early scholars used for trade goods (Rawd al-Murbi' p. 211) `[B]`.
- Dar al-Ifta Egypt (fatwa collection on archive.org): values banknotes by their gold or silver equivalent; it did not choose between them in the part found `[C]`.
- So `nisab_basis = lowest` is the supported default for the Saudi-lineage profile `[A]`; for the four madhhab profiles it stays a user setting `[C]`.

## 4. Hawl

Length: one complete lunar Hijri year, 12 months `[A]` ZATCA 2.2.5. Do not use 365 days. Same rule for cash, gold, silver and trade goods.

| Issue | Hanafi | Maliki | Shafi'i | Hanbali |
|---|---|---|---|---|
| Nisab during the year | nisab only needs to exist at the **start and end**; a dip in between does not matter. If all the wealth is destroyed the hawl breaks | hawl required; **cash**: nisab needed all year, a dip breaks the hawl; **trade goods**: only the year end counts `[B]`; profit follows the principal | nisab needed **all year** for cash; one moment short and the hawl falls. For trade goods it is enough to reach nisab at **year end** `[B]` | nisab needed all year with about half a day of tolerance; a dip breaks the hawl unless it was done to evade `[B]` |
| Trade profit | joins the principal, zakated at the principal's hawl | follows the principal | follows the principal even if the principal is below nisab | follows the principal if the principal is a **nisab**, otherwise the hawl of everything starts when nisab is complete |
| Acquired money (salary, gift, inheritance, sale proceeds) | **joins the existing nisab**, all zakated at year end (provided nisab was there at the start and did not drop at the end) | **its own hawl** from the day of ownership (cash) | **its own hawl** from the day of ownership | **its own hawl** from the day of ownership |

Sources:

- Acquired money `[A]`: Kuwaiti Fiqh Encyclopedia (via IslamOnline) + Shamela (al-Fiqh ala al-Madhahib al-Arba'a 9849/552) + Alukah. Hanafi joins; the others (for cash) use a separate hawl. Profits follow the principal by agreement `[A]`.
- Dip and evasion: Hanafi, Hanbali and Shafi'i from the old file `[B]`, plus the commentary on Zad al-Mustaqni (IslamWeb 347087): "if nisab drops during part of the year there is no zakat, provided there is no evasion" `[B]` (Hanbali).
- Shafi'i trade goods: nisab at year end, the sixth of the conditions for trade goods `[B]` (usul.ai; I only saw conditions 5 and 6 in the extract, not 1-4).
- Maliki on a nisab dip `[B]`: fiqh.islamonline summary of the Kuwaiti Encyclopedia: for non-trade money Maliki, Shafi'i, Hanbali and Zufar (a Hanafi) require the nisab all year; if it falls the hawl breaks. For trade goods the hawl breaks for Hanbalis; it does not break for Maliki, the most-correct Shafi'i view, or Zufar; only the year end counts.
- Shafi'i trade goods when the nisab dips and recovers: another source (al-Fiqh ala al-Madhahib al-Arba'a) reads differently. `[C]`.
- Hanafi dip rule confirmed: nisab needed at both ends; only total loss breaks the hawl (al-Jaziri, Shamela 9849/537) `[B]`.
- Hanbali hawl is counted approximately: zakat is due even if the hawl is short by half a day (al-Jaziri) `[B]`.
- Practical effect: a gold-price rise that pushes a holding under nisab breaks the hawl in every school except Hanafi (and Maliki/Shafi'i for trade goods) `[B]`.

Acquired money, extra details (v3):

- Growth from the principal (trade profit, offspring) follows the principal's hawl, agreed `[A]` (IslamQA 128613).
- Non-derived money (salary, gift, inheritance): Nawawi says it is not combined into the hawl "without dispute" in the Shafi'i school (al-Majmu' 5/332, relayed by IslamQA 128613) `[A]`. Hanbali: its own hawl from the day of ownership (al-Jaziri, Shamela 9849/552) `[B]`.
- If the new amount alone is below nisab, it still helps complete the nisab with the old money, but keeps its own hawl unless the owner chooses to pay both together (Ibn Uthaymeen, via IslamQA 128613) `[B]` (Hanbali lineage).
- The hawl of a salary or rent starts the day it is RECEIVED, not the day it was due (Maliki-lineage author via Okaz, 2102068) `[B]`, single source. Code: use the received date.
- Spending it so that the total drops under nisab breaks the hawl, same source `[B]`.

Practical Saudi method (ZATCA 3.3) `[A]`: the payer may choose one day a year to zakat all the cash he holds. Whatever completed its hawl is due; whatever has not is treated as early payment. For salary and new money: either pay early together with the first money, or give it a separate hawl (ZATCA 2.2.5.1).

Programming note: `Balance::ChartSeriesBuilder` gives a daily balance. Hanafi uses only the first and last day. Shafi'i and Hanbali use the minimum balance over the whole hawl (Hanbali with a half-day tolerance). Do not rely on `balances` rows after the last transaction.

## 5. Categories: how each one is calculated

### 5.1 Cash, paper money, bank accounts

- Rate 2.5% `[A]`.
- Formula: `zakat = base * 0.025` or `base / 40` `[A]` ZATCA 3.1.
- Included: cash on hand, current accounts, savings, deposits, foreign currency after conversion.
- Interest on an interest-bearing account `[B]` (IslamQA 45691, 251794, 102457; Ibn Baz fatwa 1908; Muslim World League Fiqh Council 1986 as quoted by IslamQA): interest is forbidden money, not used to pay zakat and not zakatable as income; zakat is paid on the PRINCIPAL; the interest is disposed of for public benefit.
- Dar al-Ifta Egypt, on air (relayed by a news site, original not seen): for money invested in trade or deposits, 2.5% of principal plus profit. This differs on whether interest enters the base `[C]`.
- Code: category `interest_income`, excluded from the base by default and shown as "to dispose of". Setting `include_interest_in_base`, default **false**.
- Savings for a dowry or a house: see section 2.

### 5.2 Gold and silver that are not jewelry (bars, coins, savings)

- 2.5% of value on the due date `[A]` ZATCA 3.1.
- Impure or lower-karat gold, official formula: `(weight x karat x price_per_gram_24k x 2.5%) / 24` `[A]` ZATCA 3.1.1.
- Gold mixed with other materials: subtract the other materials first `[A]`.
- Investment gold (savings) is zakatable in all schools `[A]`.

### 5.3 Jewelry

| | Hanafi | Maliki | Shafi'i | Hanbali |
|---|---|---|---|---|
| Women's permissible jewelry worn for use | **zakat due** | no zakat | no zakat (a view in the school says due) | no zakat (one narration from Ahmad says due) |

`[A]` Alukah + Dorar 2134 + IslamQA 221758 + Arabi Post (four sources agree).

- Gold or silver jewelry used in a forbidden way (for example a man's gold jewelry): zakat is due by agreement (Kuwaiti Fiqh Encyclopedia 18/113 via IslamQA) `[B]`.
- Jewelry prepared for trade, rent or spending: zakat is due `[A]` ZATCA 3.1.2 + Alukah.
- Jewelry bought to escape zakat: due `[B]` Alukah.
- Jewelry that is not gold or silver (pearls, gems, diamonds): no zakat unless prepared for trade `[A]` ZATCA 3.1.3 + Alukah (general agreement).
- Conditions when adopting "no zakat": the use must be permissible, and within the customary amount. From the Sixth Contemporary Zakat Issues Symposium fatwas (p. 378), via Dorar 2134 `[B]`. The definition of "excessive" is customary and I did not find a number `[C]`.

Hanafi: weight x karat/24 x 24k price, added to the base together with the other gold, silver and cash.

Added in v2:

- Citations printed with the no-zakat view: Mughni al-Muhtaj 2/95 (Shafi'i), Hashiyat al-Dasuqi 1/490 (Maliki), Kashshaf al-Qina' 2/234 (Hanbali) `[B]`.
- All four schools agree: no zakat on gems and pearls unless held for trade `[B]`. Forbidden jewelry: zakat due by agreement (Qaradawi) `[B]`.
- Contemporary Hanbali-lineage scholars Ibn Baz (fatwa 7088) and Ibn Jibrin hold zakat IS due once nisab and hawl are met; Ibn Jibrin says paying is the safer course. So the Hanbali school text says none while a Saudi-lineage authority says due. Keep as a profile choice: `[A]` for each side, `[C]` for which one to default to.
- A fatwa page adds "what exceeds the customary is zakatable". Source and definition unclear `[C]`: do NOT implement a cut-off.
- A Maliki text (Shamela 437/7119) starts the rule for gold or silver pieces kept as savings rather than worn, but the ruling is cut off in the excerpt. Do not rely on it.

### 5.4 Combining gold, silver, cash and trade goods to complete the nisab

| | Hanafi | Maliki | Shafi'i | Hanbali |
|---|---|---|---|---|
| Combine gold with silver | combine. Abu Hanifa: **by value**. Abu Yusuf and Muhammad: **by parts**. The profile follows Abu Hanifa | combine **by parts** (count against each nisab, not market value) | **do not combine** | combine, **by parts** (school position). One narration says by value |
| Tag | `[B]` | `[B]` | `[A]` | `[B]`, with a minority view `[C]` |

Sources:

- Hanafi: Radd al-Muhtar via Shamela 21613/959: gold is added to silver and the reverse "by value"; the two companions say by parts. Example printed there: 100 dirham plus 10 dinars worth 140 dirham gives 6 due by Abu Hanifa and 5 by the two companions.
- Maliki: al-Mudawwana (Malik via Ibn al-Qasim), Shamela 587/190: 10 dinars plus 100 dirhams, zakat due. 100 dirhams plus 9 dinars whose market value is 100 dirhams, no zakat. Malik says one looks at the count, each dinar being ten dirhams. That is the by-parts test (10 dinars = half the gold nisab, 100 dirhams = half the silver nisab). The excerpt is cut after this, so the zakat amount per genus is `[C]`.
- Shafi'i: al-Hawi 3/268 and al-Majmu' 6/8, via Dorar excerpt 2155. `[A]`
- Hanbali: Ibn Qudamah prefers combining by parts (al-Mughni 4/211-212, via usul.ai); Kashshaf al-Qina' 2/233 supports combining (Dorar excerpt 2155); the Zad al-Mustaqni commentary (Shamela 139/200) says combine by parts, with the example 15 mithqal gold plus 50 dirham silver = 3/4 + 1/4 = a nisab, and 10 mithqal plus 90 dirham = no.
- Hanbali minority `[C]`: IslamQA 144734 quotes al-Kafi and a sharh by Ibn Uthaymeen saying gold is NOT added to silver except for money-changers, which conflicts with the passages above. Keep the default "combine by parts" and show the warning.
- Adding trade goods to gold or silver to complete the nisab: agreed `[A]` (IslamQA 537539, ZATCA 3.5.1).
- Adding paper money to gold or silver: Rabita Fiqh Council, Saudi Council of Senior Scholars, Permanent Committee `[A]` (contemporary, not tied to one madhhab).
- Combining is for completing the nisab only, not for the hawl; once combined, zakat may be paid from either kind by value (Ibn Uthaymeen, al-Sharh al-Mumti' 6/103) `[B]`.

Combining by parts (Hanbali, Maliki):

```
ratio = gold_grams / gold_nisab_grams + silver_grams / silver_nisab_grams
due   = ratio >= 1
```

Combining by value (Hanafi, Abu Hanifa): total value of gold, silver, cash and goods >= value of the Hanafi silver nisab (612.36 g).

### 5.5 Trade goods

Core conditions:

- Trade intention at the moment of acquisition: agreed in all four schools, with consensus reported `[A]` Dorar 2174 + Alukah (Ibn Rushd).
- Nisab and hawl `[A]`.
- Acquired by a contract of exchange (bought with cash, goods or on credit, or bartered). Goods acquired by inheritance or gift are not zakated as trade goods and fall under acquired money `[B]` the symposium paper (Jordan Awqaf) + al-Shafi'i's al-Umm (someone who bought goods without trade intention and later intended trade has no zakat until he sells and the price completes a year) `[B]`.

Valuation:

| | Hanafi and Hanbali | Shafi'i | Maliki mudir | Maliki muhtakir |
|---|---|---|---|---|
| Valuation at year end | in whichever of gold or silver is **better for the poor**, not at purchase price | in the currency used to buy (or the local currency if bought with goods) | revalued every year even in a slack market | no zakat until he sells for a nisab, then one year only |

Source: Alukah (Ibn Rushd, Bidayat al-Mujtahid) + Shamela 9849/550-551 + old file `[B]`. The Shafi'i phrase "the price he bought it with" most likely means the **type of currency**, not the purchase amount, but the wording is not explicit `[C]`. With a single currency, value everything at market price.

- Hanbali: the intention must continue all year; cutting it restarts the hawl (old file) `[B]`.
- Converting goods to cash or the reverse does not cut the hawl `[A]` ZATCA 3.5.1. Shafi'i: if ALL the trade money becomes cash of the genus used for valuation, the ruling changes (condition 5 in usul.ai) `[B]`.
- Hanafi: goods that stayed unsold for years are zakated for all the years once sold (an unattributed passage in al-Jaziri, probably Hanafi) `[C]`.
- Working tools (shelves, machines, a work car) have no zakat `[A]`.
- Goods are valued at the market price on the due date, cash and customer debts are added, then 2.5% `[A]` ZATCA 3.5.2.
- Expenses and profit already spent before the year ends, and debts repaid before it ends, are not counted `[A]` ZATCA 3.5.2.
- Deferred price: zakated if the customer is able and not delaying; otherwise on collection after a year `[A]` ZATCA 3.5.2.
- Paying from cash is preferred; paying from the goods is allowed if it is better for the poor `[A]` ZATCA. (Hanafis allow paying the value; Shafi'is do not for in-kind zakat. Outside the scope of calculation.)

### 5.6 Debts owed to you

Everything that depends on the debtor's status is below. If the status is unknown, ask the user; do not guess.

**A. Solvent debtor who acknowledges the debt**

- Hanafi `[B]` (Radd al-Muhtar 2/305 via IslamWeb and Muftionline; al-Jaziri, Shamela 9849/545; al-Mabsut 2/195 as quoted by islamqa.org). Zakat accrues each year but need not be paid before collection. Abu Hanifa has three grades:
  - strong (a loan, or the price of trade goods): when collected, 1 dirham per full block of **40 dirhams** (= 122.472 g silver), and again for each further block of 40;
  - medium (the price of non-trade goods such as a dwelling, clothes, service slaves): pay when **200 dirhams** are collected. The time that passed before collection counts (the "zahir al-riwaya", "al-asahh" per Radd al-Muhtar), but al-Bada'i prefers the Ibn Sama'a narration that treats medium like weak. Al-Mabsut gives 100 dirhams (5 due) for medium. All three differ `[C]`;
  - weak (dowry, khul' compensation, blood money, kitabah): no zakat until 200 dirhams are collected AND a full hawl passes after collection.
  - Abu Yusuf and Muhammad: all debts are the same; zakat is paid on whatever is collected, except kitabah, sa'ayah and blood money (as reported in al-Bahr).
- Maliki `[A]` (Egypt 23878; Kuwaiti Encyclopedia via IslamOnline): the debt of a trader-`mudir` from goods sold is zakated every year; a loan, or goods sold by a `muhtakir`, is zakated for **one** year at collection even if it stayed years with the debtor; a debt never received (gift, dowry, injury compensation) has no zakat. Bidayat al-Mujtahid ties the one year to a debt whose origin was an exchange `[C]` (loan wording differs).
- Shafi'i `[A]` (Egypt 23878; Kuwaiti Encyclopedia): on the relied-on view the debt is zakated at each hawl like cash in hand if it is due now; if deferred, after collection.
- Hanbali `[A]` (Egypt 23878, al-Mardawi): zakated after collection for the past years. Ibn Baz (fatwa 8183): a solvent, willing debtor is zakated every year like a deposit.
- Authorities `[A]`: ZATCA 3.4: solvent and not delaying, zakated every year like cash in hand. Dar al-Ifta Egypt: chose the Maliki one-year rule for insolvent or delaying debtors. Palestinian Higher Council of Iftaa, decision 147/2 (via the Al-Quds 2025 thesis, appendix pp. 64 and 70, OCR-degraded, no date) `[B]`: a debt expected to be repaid within the year is added to its owner's wealth and zakated; a debt not expected to be repaid is zakated at collection for one year; deferred cheques follow the ruling of debt.

**B. Insolvent but acknowledging, or delaying**

- Hanafi `[B]`: al-Jaziri defines the strong debt as a loan or trade debt owed by someone who acknowledges it, "even if insolvent", so the strong/medium/weak rules in A apply at collection.
- Maliki: one year at collection; Egypt adds that if the creditor delayed collecting in order to evade, all years are due (Ibn al-Qasim) `[A]`.
- Shafi'i `[B]`: two views: at collection for the past years (the stronger), or no zakat for lack of complete ownership.
- Hanbali `[C]`: one narration, at collection for the past years (Egypt 23878); another narration like Qatadah, none. Ibn Baz (fatwa 8183): none until received, then a **new** hawl. Code default: past years at collection, with a warning.

**C. Debtor denies and there is no proof (`mal damar` in the Hanafi sense)**

- Hanafi `[B]`: no zakat for the past or the current year; it is treated like acquired money and a new hawl starts at collection. (Kuwaiti Encyclopedia via IslamOnline: "no zakat for lack of complete ownership"; Qaradawi quoting Abu Ubayd, al-Amwal pp. 434-435, for Abu Hanifa and his two companions.) This reconciles with B: the Hanafi books give the strong-debt rule for an acknowledging debtor, and the "no zakat" rule for denial without proof. That reconciliation is mine, from two sources `[B]`.
- Maliki `[B]`: one year at collection. Shafi'i `[B]`: as in B. Hanbali `[C]`.
- A debt denied but provable in court: treat as B (insolvent_acknowledged) in Hanafi `[C]`; ask a scholar.

**D. Deferred debt (a future due date)**

- Hanbali and the stronger Shafi'i view: treated like a debt on an insolvent person, so zakat at collection for all past years. The weaker Shafi'i view: pay at each hawl even if not collected. Hanafi and Maliki: the page found no difference between deferred and due `[B]` (Kuwaiti Encyclopedia via IslamOnline).

**E. Other**

- Shafi'i and Hanbali exclude a debt that is livestock (grazing is a condition for livestock zakat) `[B]`.
- Abu Ubayd's own preference: hopeful debt zakated every year; delaying payment to collection is allowed with caution `[B]` (via Qaradawi).
- IIFA session 2 resolution on debts: only a partly legible copy was found; it says no text of the Quran or Sunna details zakat on debts. Do not rely on it `[C]`.

Code defaults:

```
debtor in {solvent_acknowledged}:          per profile in A
debtor == insolvent_acknowledged:          per profile in B
debtor in {denied_no_proof}:               per profile in C (Hanafi: 0 until collected, then new hawl)
Hanafi grade by origin:                    loan/trade_sale -> strong; non_trade_sale -> medium; dowry_khul_diya -> weak
```

Arithmetic note: for several past years, apply the rate to the full amount each year (simple model). Whether the amount reduces after each year's zakat is paid is not stated in any source found `[C]`.

### 5.7 Debts you owe (are they deducted)

| | Hanafi | Maliki | Shafi'i | Hanbali |
|---|---|---|---|---|
| Does debt block zakat? | **blocks** if it is a human claim, or God's right that has a human claimant (for example unpaid zakat of past years). A purely-God debt (vow, kaffarah) does **not** block. Blocks every type of wealth except crops and fruit | blocks **gold and silver (cash)** only, **provided** he has no goods with which to settle the debt. Does not block livestock, crops, or minerals | **does not block**, even if it covers the whole nisab (the more apparent view) | **blocks** if it exhausts or reduces the nisab, even if the debt is of a different kind, for hidden wealth (cash, trade goods, minerals) AND apparent wealth (livestock, grain, fruit). He pays the debt first, then zakats the rest if it reaches nisab |
| Tag | `[A]` | `[A]` | `[A]` | `[A]` |

`[A]` Dar al-Ifta Egypt 15928 (fatwa no. 5341, 8 Sept 1955, citing al-Hidaya 1/95, Hashiyat Tuhfat al-Muhtaj 3/337, Minah al-Jalil 2/45) + Shamela 9849/538 (al-Jaziri) agree. Al-Hidaya: wealth tied up in a basic need is "as if non-existent".

- Hanafi remainder after debt: "if his wealth exceeds his debt he zakats the surplus if it reaches nisab" (fatwa 15928). Dar al-Ifta Egypt chose the Hanafi rule in that fatwa.
- **Surplus-first step** `[B]` (Kuwaiti Encyclopedia 23/247, quoted by IslamQA 120371): most of those who say debt blocks zakat require that he has no OTHER surplus money, beyond basic needs, from which to pay the debt. If he has, that surplus is set against the debt and the zakatable money stays whole. Apply this in Hanafi and Hanbali before deducting from the zakatable base.
- **Maliki offset algorithm** `[B]` (a Maliki text, Shamela 437/7119; al-Jaziri; resolves the old `[C]` on partial coverage). (1) Take his non-zakatable goods (personal-use goods, animals, real estate other than the home he lives in) that he has owned for a hawl and that are of a kind sold to pay debts. (2) Subtract their value from the debt. (3) If part of the debt remains, subtract it from the cash. (4) If what is left reaches nisab, zakat is due on it. The home he lives in does not count as an asset to pay the debt. Single source.
- ZATCA guide 3.4 `[A]`: the payer's debts are **not deducted**; all his money is zakated. That matches the Shafi'i view and not the main Hanbali one, so use it only in `authority_zatca`.
- Contemporary Hanafi bodies (AMJA and others): deduct what falls due within the next lunar month `[B]` from the old file.
- Instalments (mortgage, car, personal loan) `[C]`: a fatwa on fiqh.islamonline says current practice there is to deduct only the instalment due within the same year the zakat is paid, and zakat applies if what is left reaches nisab `[B]`. IslamQA states a Hanbali narration exempts DEFERRED debt from blocking. An academic paper lists "debt blocks even when deferred" as a Maliki, Shafi'i and Hanbali view, but its text was garbled. The Palestinian Higher Council has a ruling on the effect of deferred debt on the debtor but its text was not found.
- Crops and fruit (v4): IslamWeb 135828 says Hanafi deducts debt from crops, which conflicts with the Hanafi row above. See 5.21 `[C]`.
- Setting `debt_deduction_mode` in {`none`, `due_within_hawl_only`, `all`}, default `due_within_hawl_only`; mark deferred handling `needs_scholar` in the UI. Older setting `debt_scope = due_now | due_within_12_months | all` is replaced by this.

### 5.8 Shares, funds and sukuk for an individual investor

- IIFA resolutions 28 (3/4) and 121 (3/13): the algorithm is in `ZAKAT_COMPANY_MADHHAB_RULES.md` section 5 `[A]`.
- IIFA 28 for an individual, in full `[A]`: zakat is due on shares; the company pays if its statutes, general assembly, state law or the owner's delegation say so. If the shareholder can find the company's zakat base, he pays as a natural person on his share. If he cannot, and he holds the shares for annual dividends rather than trade, they are treated like income-producing assets (`mustaghallat`): no zakat on the principal of the share; 2.5% on the dividends after a hawl from the day of receipt. If he holds them for trade: trade goods, valued at the end of the hawl.
- ZATCA 3.6 `[A]`: investment shares: look at the company's zakatable assets; ZATCA collects it from Saudi listed companies so the shareholder is covered. Speculation shares: trade goods, full value on the due date x 2.5%.
- ZATCA 3.7 (sukuk and bonds) `[A]`: investment: by their zakatable assets. Speculation: in full with profits at the market price on the due date x 2.5% (example: 100 instruments x 20 = 2000, so 50).
- ZATCA 3.9 (funds) `[A]`: investment: by the fund's zakatable assets. Speculation: full unit price x 2.5%. If the fund announces its base: `fund_zakat_base x your_ownership_pct x 2.5%`.
- ZATCA 3.8.1 (real estate participations) `[A]`: for housing no zakat; for renting, zakat on its income; for profit, value the land and works at each year end x 2.5%.
- Cryptocurrency `[C]`: no consensus. Dar al-Ifta Egypt fatwa 4205 (28 Dec 2017) forbids trading it; Saudi scholars Al-Mani' and Al-Mutlaq called it gambling; a UAE religious body permitted trading (2021); a third group has not ruled (Dr Salem al-Shaykhi, European Council) `[B]`. A calculator blog claims an IIFA "resolution 237 (session 23)" makes crypto zakatable; NOT verified, low-quality source, do not use. Model it as a state, not a number: `crypto.zakat_status = needs_scholar`; show the market value, add 0 to the total, and say "unsettled, ask your mufti".
- Crypto, the other view (v3): IslamQA 452920 and 577073 say a coin that gains general acceptance as a medium of exchange is treated like paper money; zakat is due once its value reaches nisab (alone or with other money/gold/silver), after valuing it in cash. This is a single-site view, and it sits against the Egyptian ban on trading. Code: setting `crypto_zakat_status` in {`needs_scholar` (default), `include_at_market_value`}. `[C]`
- Derivatives: no reliable source found. `unsupported` `[C]`.

### 5.9 Real estate

- Personal use (home, offices): no zakat `[A]` ZATCA 3.8.
- Rented: no zakat on the property, zakat on the **income** at 2.5% after a hawl from the day of receipt `[A]` IIFA Resolution 2 (2/2) (I got its text garbled from a PDF but the meaning is consistent) + ZATCA 3.8.
- For trade: value on the due date x 2.5% `[A]`.
- Land and buildings under development: Twenty-Second Contemporary Zakat Issues Symposium (Kuwait Zakat House). I did not read the detail `[C]`.

### 5.10 Pension, end-of-service award, provident funds

- Not yet received: no zakat (incomplete ownership) `[A]`.
- After receipt: zakated as acquired money under the user's madhhab. Hanafi and Dar al-Ifta Egypt join it to the nisab he already holds; if he has no other money, a hawl starts at receipt (fatwa 24319, published 27 July 2026).
- Periodic pension salary: what is received is zakated as acquired money (Fifth Symposium) `[B]`.
- End-of-service provisions held by an employer company: zakated at the company (IslamQA 641886) `[B]`. This concerns companies.

### 5.11 A ward's wealth

Hanafi: zero. The others: calculated like any wealth and paid by the guardian from the child's money with the guardian's intention `[A]`. Hanafi does require crop zakat on a child's wealth `[B]`.

### 5.12 Lost, usurped or confiscated money (`mal damar`, `al-mal al-thawi`)

- Dorar excerpt 2111 (citing al-Mughni 2/464, al-Inaya 2/164, Bada'i al-Sana'i 2/9) lists money whose ownership is incomplete: lost; fallen into the sea; usurped; confiscated by the ruler; buried in the desert with the location forgotten. On receipt the scholars differ on several views, "the strongest two". `[B]`
- Ibn Hazm: no zakat; on return a new hawl starts; no zakat for the past `[B]`.
- Shafi'i `[B]`: Nawawi in al-Minhaj: zakat is due on usurped, lost and denied money on the relied-on view, but need not be paid until it returns (Kanz al-Raghibin 1/436-437, via islamqa.org).
- Maliki `[B]`: one year at recovery (Umar ibn Abd al-Aziz's reported ruling quoted in Shamela 650/390; Bidayat al-Mujtahid for debts from an exchange).
- A modern text (Shamela 650/390) says there is no zakat on lost, usurped, buried or state-confiscated money, citing the hadith "no zakat in mal al-dimar"; it does not name a school `[C]`.
- Hanbali and Hanafi rows for lost or usurped money: no clean source `[C]`.
- A journal paper on "zakat of hopeless money after collection" (jfslt.journals.ekb.eg, article 448252) confirms the topic is disputed; only the abstract was read.
- Code default: `lost_money.zakat = needs_scholar`; show the amount, add 0. For a denied debt with no proof, see 5.6 C.

### 5.13 Items with no source in my research (unsupported)

Pledged gold, joint property between spouses (shares), joint bank accounts, deferred dowry (a debt owed by the husband to the wife), housing loans (classification of deferred part), student loans, investments abroad.

### 5.14 Zakat unpaid at death `[A]`

- Maliki (Minah al-Jalil 2/22; Hashiyat al-Sawi 4/617), Shafi'i (Rawdat al-Talibin 6/131; Mughni al-Muhtaj 3/67), Hanbali (al-Mubdi' 6/26-27; al-Insaf 7/164-165) and the Zahiris: zakat does not lapse by death. It is paid from the estate before the will and before the estate is divided, whether or not he made a will. Dorar excerpts 2438 and 6550; Al-Azhar Global Fatwa Center prefers this view; Palestinian Higher Council decision 207/2 agrees.
- Hanafi: zakat lapses by death (it needs intention); if the heirs pay, it is voluntary charity. Exception: zakat on crops and fruit does not lapse. Source: the Al-Azhar Global Fatwa Center answer, reported by several outlets.

### 5.15 Money that perished after zakat became due `[A]`

Source: Dar al-Ifta Egypt fatwa 8773; Dorar excerpt 2434.

- If he destroyed it himself, all schools: he still owes the zakat.
- Hanafi: perishing after the hawl waives the zakat, in full or in proportion to what perished, whether or not he could have paid.
- Shafi'i and Hanbali: he still owes the zakat, even without fault.
- Maliki: he owes it only if he was negligent. Negligence examples: paying early or late by more than a short time, or moving it to another place.

### 5.16 Several years left unpaid `[B]`

All four schools: pay for every past year (Dorar excerpt 2436, citing al-Mabsut 2/193 and al-Majmu' 5/337). ZATCA adds: value each year at its own due date.

### 5.17 Place of payment `[B]`

Hanafi (al-Fatawa al-Hindiyya 1/180), Shafi'i (Mughni al-Muhtaj 3/118) and Hanbali (al-Insaf 3/144) look at where the MONEY is, not where the owner is (Dorar excerpt 2196). Maliki not in the excerpt.

### 5.18 Foreign currency, bank balances in another currency, e-wallets (v3)

- Zakat is due on the currency amount; a rise or fall in its rate does not change whether it reaches nisab by itself in that currency (IslamQA 225587) `[B]`. The nisab test is done on the local-currency value at the due date.
- Payment: either in the same currency, or the equivalent in another currency at the rate on the day the hawl completes (IslamQA 225587; 504080) `[B]`. Rate before that day is not used. For a rate that differs between bank and parallel market, IslamQA 504080 says a person hesitant about the parallel rate may pay in the original currency `[B]`.
- Code: setting `fx_rate_date = due_date`; setting `fx_rate_source` (user-entered). Show the original-currency amount next to the converted one.
- Current accounts and savings: zakatable, except interest (see 5.1) `[B]` (IslamQA 577073).
- E-wallets (PayPal, mobile wallets, prepaid cards): no source found. Treated as cash by analogy only; that is my inference, not a ruling `[C]`.

### 5.19 Joint property and partnerships (v3)

- Mixing owners' money (`khulta`) has no effect on zakat for money, trade goods, gold and silver in the Hanafi, Maliki, Hanbali (sound view) and old Shafi'i positions: each partner pays on his own share if his share reaches nisab and a hawl passes. Dar al-Ifta Egypt 17278 `[A]`, Dorar 2198 and 2317 `[A]`, IslamQA 147855 (quoting Ibn Uthaymeen, al-Sharh al-Mumti' 6/62-66).
- Shafi'i (the "asah" view) and one Hanbali narration: mixing DOES count; the partners' money is treated as one person's and the total is zakated if it reaches nisab. IIFA took this view for company shares (IslamQA 147855) `[A]`.
- A Maliki variant reported by a fiqh site: zakat on the total only if each share reaches nisab; if any share is below nisab no zakat on the total (Atiyya Saqr via fiqh.islamonline). This does not conflict with the row above `[B]`.
- Code: a joint account needs `ownership_shares` per person; never assume 50/50. Setting `partner_pool_mode` in {`own_share_only` (Hanafi, Maliki, Hanbali), `pooled` (Shafi'i asah)}. How spouses should split an undefined joint account is not in any source found `[C]`; ask the user.

### 5.20 Livestock, poultry, horses and honey (v4)

Source note for 5.20 to 5.22 and section 15: most items come from IslamWeb fatwa pages read on 2026-12-04, which quote classical books; numbers are IslamWeb fatwa numbers. Added in v5 (2026-12-05): the livestock tables and conditions from ZATCA eServices Manual 258, the crop nisab from the ZATCA individuals guide, mixed watering, honey for Maliki/Shafi'i (Dar al-Ifta Egypt 4772) and `rikaz` nisab/hawl (Dorar encyclopedia). The ZATCA text was read through a summarizing fetch tool, not as raw PDF text: check every table figure against the PDF before shipping. Tag `[A]` is used only where an official body states it.

Grazing condition (`saimah`):

- Zakat on camels, cattle and sheep/goats needs the animals to graze on open pasture and not depend on the owner's fodder. Majority: grazing is a condition. Maliki and al-Layth ibn Sa'd: not a condition, so fodder-fed animals are zakatable too. `[B]` IslamWeb 18856 (hadith: no zakat on working camels or cows, via Abu Dawud and al-Daraqutni).
- How much grazing: Hanafi and Hanbali (and one Shafi'i view): grazing for most of the year. Another Shafi'i view: grazing long enough that another animal could live without fodder. `[B]` IslamWeb 18856. Code: `livestock_grazing_rule` in {`most_of_year` (default for Hanafi, Hanbali, Shafi'i, with a warning for Shafi'i), `any` (Maliki)}.
- Costs are not deducted from the zakat (shepherd's wages, fodder, medical care) `[B]` IslamWeb 18856.
- Fodder-fed animals (majority): no livestock zakat. If they are held for trade they are trade goods (5.5) `[B]` IslamWeb 18856, 350716.

Livestock held for trade, poultry, horses:

- Animals bought and sold for profit (a fattening project) are trade goods: at year end add the market value of the animals to the cash, and if the total reaches nisab pay 2.5%. The hawl follows the capital, as in 4 and 5.5 `[B]` IslamWeb 49543.
- Free-grazing animals bought for trade, the views: (a) trade goods (Abu Hanifa, al-Thawri; Ibn Qudamah prefers it because it benefits the poor more, al-Mughni as quoted); (b) livestock zakat (Maliki and the later Shafi'i school). IslamWeb applies (a) in 49543 and 335362 `[B]`. Code: `trade_livestock_mode` in {`trade_goods` (default), `livestock_zakat`}. The second uses the tables above.
- Farm accounting, IslamWeb 335362 `[B]`: at the hawl add the value of the old and young animals, income from sales and milk, and receivables from solvent debtors who do not deny. Leave out equipment kept for use (watering equipment, transport car, office furniture). IslamWeb then deducts payables (workers, feed, water, medicine). That deduction follows the Hanafi/Hanbali debt view and not the Shafi'i or `authority_zatca` one, so apply 5.7 by profile and do not copy this fatwa's deduction. Debts owed to the farm by an insolvent debtor: zakat on receipt, and IslamWeb says for all past years; that is one of the views in 5.6, so apply 5.6 by profile.
- Poultry is not livestock; it is trade goods. At year end add the value of the poultry to the cash, 2.5% on capital and profit if nisab is reached `[B]` IslamWeb 98683 (single fatwa).
- Horses kept and not for trade: no zakat (hadith of the slave and the horse, Bukhari and Muslim), and the majority say so even for grazing or breeding horses `[B]` IslamWeb 117215.
- Working animals and tools: no zakat. See 5.5 `[A]`.

Camels above 120 `[A]` (ZATCA) and `[B]` IslamWeb 350716 (hadith, Bukhari):

- From 121 on: one `bint labun` (a two-year-old she-camel in her third year) per 40, or one `hiqqah` (three-year-old in her fourth year) per 50.
- Example: 200 camels = 5 `bint labun` or 4 `hiqqah`. The zakat collector decides; if no collector is appointed, the owner decides (Maliki, Irshad al-Salik, as quoted). This applies only to grazing camels.

Honey `[B]` IslamWeb 37184:

- Abu Hanifa and Ahmad: zakat is due on honey. The rate is one tenth of the honey in both schools.
- Hanbali nisab: 10 `faraq`; a `faraq` is 16 Iraqi pounds of 470 g each, so 10 x 16 x 470 g = 75.2 kg.
- Hanafi: due on any amount.
- Maliki and Shafi'i: no zakat on honey itself, because the reports that require it are weak; Bukhari and Ibn al-Mundhir are quoted as saying nothing sound is reported. Zakat is due on the money from selling it (or on honey kept for trade) when it reaches nisab and a lunar year passes `[A]` Dar al-Ifta Egypt fatwa 4772 and `[B]` IslamQA 46315 (Permanent Committee 9/226: 2.5% of the value if held for sale for a year). Most scholars today follow this view.
- Hanafi rule applies only in land that pays `ushr` (not `kharaj`) `[B]` IslamOnline fiqh, quoting al-Mughni; Hanbali applies it everywhere.
- Code: `honey_zakat` is `none_on_item_cash_rules_apply` for `maliki`, `shafii`, `authority_egypt` and `authority_zatca` (the Saudi permanent committee view); one tenth for `hanafi` (any amount) and `hanbali` (nisab 75.2 kg).

Livestock nisab tables `[A]` (ZATCA eServices Manual 258, the hadith of Anas in Bukhari; figures to be checked against the PDF). Pay the amount in the right column of the band that contains the count of grazing animals. In-between counts add nothing.

Camels:

| Count | Due |
|---|---|
| 5-9 | 1 sheep |
| 10-14 | 2 sheep |
| 15-19 | 3 sheep |
| 20-24 | 4 sheep |
| 25-35 | 1 `bint makhad` (female camel in her 2nd year) |
| 36-45 | 1 `bint labun` (in her 3rd year) |
| 46-60 | 1 `hiqqah` (in her 4th year) |
| 61-75 | 1 `jadha'ah` (in her 5th year) |
| 76-90 | 2 `bint labun` |
| 91-120 | 2 `hiqqah` |
| 121 and above | per 40: 1 `bint labun`; per 50: 1 `hiqqah` (see below) |

Cattle (and buffalo):

| Count | Due |
|---|---|
| 30-39 | 1 `tabi'` (calf, 1 year old) |
| 40-59 | 1 `musinna` (2 years old) |
| 60-69 | 2 `tabi'` |
| 70-79 | 1 `musinna` + 1 `tabi'` |
| 80-89 | 2 `musinna` |
| above | per 30: 1 `tabi'`; per 40: 1 `musinna`; pick the combination that leaves no remainder (e.g. 100 = 2 `tabi'` + 1 `musinna`, 120 = 3 `musinna` or 4 `tabi'`) |

Sheep and goats:

| Count | Due |
|---|---|
| 40-120 | 1 sheep |
| 121-200 | 2 sheep |
| 201-399 | 3 sheep |
| 400 and above | 1 sheep per full 100 (400 = 4, 500 = 5) |

Rules for the animal paid `[A]` ZATCA, `[B]` the rest:

- A sheep paid is a `jadha'` (about 1 year, or 6 months in some books) of sheep or a `thani` (2 years) of goats; do not take the best animals, the sick or defective ones, or a pregnant or nursing one unless the owner agrees. The collector takes the average. A flock owned by several partners is treated as one flock only in the schools that say so `[C]`: `needs_scholar` when the animals are jointly owned.
- Conditions: grazing for all or most of the year, a complete lunar year, the count reached at the hawl end. Working animals are exempt, fodder-fed animals are not livestock-zakatable, animals bought for trade are trade goods (above).
- Value instead of the animal: Hanafi allows the value; the majority require the animal itself. Setting `livestock_pay_by_value`, default false.
- Code: the tables apply when `trade_livestock_mode = livestock_zakat` or the herd is grazing and not for trade. Input must give species, count, grazing status and months of grazing; if grazing status is unknown, `needs_scholar`.

Remaining `[C]` in livestock: a herd that is grazing and also bought for trade (which mode), the combined count when species mix (they are never combined: camels, cattle and sheep are separate nisabs, each pays on its own count), and the joint-ownership point above.

### 5.21 Crops and fruit (`ushr`) (v4)

Rate `[B]` (IslamWeb 13152, 165375, 336532, 392635; hadith of Ibn Umar, Bukhari):

- 10% of the harvest if it is watered by rain, a river or springs at no cost; 5% if irrigating costs money (machine, waterwheel).
- A field watered half the time by each: three quarters of a tenth = 7.5%; if one way clearly dominates, the majority apply the rate of the dominant one (Hanbali) `[B]` IslamQA 172973 (Ibn Uthaymeen, al-Sharh al-Mumti'); Maliki text on Shamela: equal or near-equal periods give 7.5%, about a third on one side is disputed (take the larger, or split the harvest by time); if the shares are unknown, 10% to be safe. Bin Baz: modern fuel, machines and fertiliser costs do not turn a rain-fed crop into a 5% crop `[B]` binbaz 13995, 5740.

What is zakatable:

- Abu Hanifa: everything that grows from the earth (grains, fruit, vegetables, legumes, flowers), any amount, no nisab `[B]` IslamWeb 29066, 89186.
- The other three schools: edible crops that are measured by capacity and can be stored (wheat, rice, dates, raisins). IslamWeb gives as the predominant view that fresh fruit and vegetables are not zakatable, so bananas are not `[B]` IslamWeb 29066.
- Legumes are listed with the non-zakatable group in 29066, but 165375 names peanuts as zakatable. Conflict inside IslamWeb `[C]`.
- Olives: zakatable on the preponderant view, despite a known disagreement `[B]` IslamWeb 116610. Rice, maize, wheat and peanuts are named as zakatable `[B]` IslamWeb 327868, 392635, 165375.
- Proceeds of a harvest that was not zakatable (below nisab, or a non-zakatable crop) join the cash: if they reach nisab alone or with other money, gold, silver or trade goods and a lunar year passes, 2.5% is due `[B]` IslamWeb 29066, 327868.

Nisab:

- Majority: 5 `awsuq` (a `wasq` is 60 `saa'`), so 300 `saa'`; this is the official nisab at ZATCA `[A]`. Abu Hanifa: none `[B]` IslamWeb 29066, 89186. The nisab is by volume of the grain, not by weight.
- The weight is in conflict `[C]`, now five values for wheat: about 612 kg (ZATCA individuals guide `[A]`; Bin Baz via IslamQA 149115, 480 mithqal per `saa'`); about 645 kg (IslamOnline fiqh, 50 Egyptian `kayla`, the figure used in Egypt); 653 kg (Dorar, Emirates Zakat Fund, IslamWeb 165375, 336532); about 672 kg (IslamWeb 392635); and 744 kg if the `saa'` is 2,480 g as in 89186 (300 x 2.48). For other grains the weight differs because the measure is by volume.
- Code: setting `crop_nisab_kg`, default **612** (the lowest and the ZATCA value; below it nothing is due under any view, and a harvest between 612 and 744 kg returns a warning that the result depends on the view). Alternatives 645, 653, 672, 744. Dia can override per profile.

Time and hawl `[B]`:

- No hawl. Zakat falls due at harvest (Quran 6:141) and once only, even if the grain is stored for ten years, unless it was bought for trade, in which case it is a trade good IslamWeb 89186.
- Fruit becomes due when visibly ripe, grain when hard (Shafi'i and Hanbali, al-Nawawi in Sharh al-Muhadhdhab as quoted) IslamWeb 116610.
- The owner may eat or sell before paying once the whole crop has been estimated (Maliki, al-Muwatta' as quoted) IslamWeb 33111.

Costs and debt:

- Farming costs (labour, seed, fertiliser, irrigation, harvest) are NOT deducted: the four schools, al-Majmu' and al-Mughni as quoted `[B]` IslamWeb 336532, 165375, 327868. IslamWeb 13152 (2012) presents a view that loan-financed farm expenses may be deducted, and 336532 (2016) says the view adopted at IslamWeb is no deduction. Setting `crop_expense_deduction` in {`none` (default), `loan_financed_only`}; the second is `[C]`.
- Debt of the owner: Shafi'i: does not block crops, fruit or cattle (al-Suyuti, Ashbah, as quoted). Maliki: does not waive harvests, minerals or cattle (al-Hattab) `[B]` IslamWeb 100153. Both agree with 5.7.
- Hanafi: IslamWeb 135828 says Hanafi (and one Hanbali narration) deduct the debt from in-kind wealth and then test nisab. This contradicts the Hanafi row of 5.7 (debt blocks every type of wealth except crops and fruit, Dar al-Ifta Egypt 15928 `[A]`). Conflict `[C]`. IslamWeb itself prefers no deduction. Code: `crop_debt_deduction` is `none` for `maliki` and `shafii`; `needs_scholar` for `hanafi` and `hanbali`.

Paying:

- Pay from the crop itself, not its price (the majority); Hanafi allows value; Ibn Taymiyyah allows value when better for the poor `[B]` IslamWeb 336532, 327868. IslamWeb 33111 allows money when it benefits the poor. Setting `crop_pay_by_value`, default false.
- If the crop was sold before zakat was paid, the majority say the price is not paid; the owner buys the same kind of crop in the due quantity and gives it `[B]` IslamWeb 133556.
- The zakat is computed on the harvested quantity, so a sale at harvest does not change it.

Land, partners and inheritance:

- Land bought for use and not for sale: no zakat on its value; zakat is on the produce `[B]` IslamWeb 165375. Rented land cultivated for trade: zakat on the crop as above `[B]` IslamWeb 336532.
- Partners (capital and work): each pays on his own share. A share below nisab owes nothing. A non-Muslim partner is not asked to pay `[B]` IslamWeb 133556, 366511.
- A crop inherited: if the fruit was visibly ripe before the death, zakat is due from the estate before the division; if ripeness came after, each heir pays on his own share if it reaches nisab `[B]` IslamWeb 116610.

### 5.22 Buried treasure, minerals and sea products (v4)

Buried treasure `[B]` (IslamWeb 7604, 89091, 109365):

- Terms: `kanz` is anything buried by Muslims or by earlier peoples; `rikaz` is what was buried by pre-Islamic peoples (including Jews and Christians before the Prophet's mission). Signs of pre-Islamic burial: graves, names of kings, personal images, crosses or statues. Signs of Islamic burial: the Prophet's name, a caliph's name, a Quran verse (IslamWeb 7604).
- Rate on `rikaz`: one fifth, with no hawl (hadith of Abu Hurayrah, agreed upon). The reason for the high rate is its large benefit and easy access (IslamWeb 109365). The fifth is spent like war booty (Quran 8:41, IslamWeb 7604).
- Nisab: Hanafi, Maliki, Hanbali and the old Shafi'i view (most scholars): no nisab, the fifth is due on any amount; the new Shafi'i view (al-Nawawi's Minhaj): nisab of 85 g of gold and found in deserted land or the finder's own property `[B]` Dorar encyclopedia 2382 (majority list), IslamWeb 89091. No hawl by consensus (Dorar 2384: al-Mawardi, al-Nawawi, Ibn Hajar and others). Any metal or stone counts for the majority (gold, silver, lead, copper, iron, jewels); the Shafi'i school limits it to gold and silver (Dorar 2380). Code: `rikaz_nisab` = `none` for hanafi, maliki, hanbali; `85g_gold` for shafii; the fifth does not depend on it.
- Who keeps the other four fifths: the finder if found in deserted land (Shafi'i and the majority; the fifth is paid and four fifths stay with the finder, Ibn Uthaymeen as quoted `[B]`); if found in someone's property it goes to that owner if he claims it (IslamWeb 89091, Abu Hanifa's tradition via Shamela: the owner of the land); if found on the owner's own land, to the owner `[B]`. Hanafi: Shamela says a find in a non-owned desert goes to the finder, with the fifth paid, and in owned land the owner gets the remainder after the fifth. The ownership dispute where the finder is a tenant or a worker stays `[C]` and returns `needs_scholar`. The fifth is not disputed. Where the fifth is spent: like war booty (Quran 8:41); a minority of Hanbali scholars (Ibn Uthaymeen) say the treasury.
- Treasure with Islamic signs, or of unknown date: lost property (`luqata`). Announce it for a year; if no one claims it the finder may use it, as a trust, and must return it if the owner appears later. No zakat and no fifth `[B]` IslamWeb 7604, 89091.

Minerals, oil and gas `[C]` (IslamWeb 5364):

- Publicly owned: no zakat. Privately owned: the majority say nothing is due at extraction. Others say 2.5% at extraction, like gold and silver; IslamWeb calls this "the closest and most correct".
- Agreed: once the output is invested in trade and yields revenue and profit above its costs, it is trade goods and joins the zakat base `[B]`.
- Code: `minerals_zakat_at_extraction` = `needs_scholar` (default, excluded from the total); revenue held for a hawl is counted like cash.

Sea products (pearls, coral, ambergris) `[B]` (IslamWeb 338749):

- Hanafi, Maliki, Shafi'i and one Hanbali narration: no zakat and no fifth on the item itself. Zakat applies to the proceeds if they reach nisab and a lunar year passes on the money.
- Minority (one Hanbali narration, Abu Yusuf; Umar ibn Abd al-Aziz took a fifth on ambergris): one fifth `[C]`. Setting `sea_products_fifth`, default false.
- Gems and pearls held as ordinary assets: no zakat unless for trade, as in 5.3 `[B]`.

## 6. The algorithm, step by step

```
1. resolve profile -> flags (section 8)
2. gate:
   if owner_type == minor_or_insane and profile == hanafi: return 0 (reason: minor)
   exclude restricted funds (pension not received), waqf, charity pools
3. build components at zakat_date:
   cash, gold_silver_bullion, jewelry (per profile), trade_goods, receivables (per 5.6)
4. subtract debts per profile (5.7): surplus-first step, then Maliki offset against goods, then `debt_deduction_mode`
5. nisab test with combining rules (5.4) and nisab_basis (3)
6. hawl test per profile using balance history (4)
7. zakat_due = 0.025 * base_after_debts   (if nisab and hawl pass)
8. build output with warnings:
   - any [C] input -> status needs_scholar, excluded from total
   - talfiq warning if user overrides one setting
```

Explicit formulas:

```
base_cash         = sum(cash_converted_to_base_currency)
base_gold_value   = sum(weight_g * (karat/24) * price_gold_24k)
base_silver_value = sum(weight_g * price_silver)
base_trade        = market_value_of_trade_goods
base_receivables  = per 5.6 (solvent: include; hopeless: at collection only)
gross_zakatable   = base_cash + base_gold_value + base_silver_value + base_trade + base_receivables
                    (+ jewelry value only if profile == hanafi or jewelry is for trade/rent/forbidden)
net_base          = gross_zakatable - debt_deduction(profile)
zakat_due         = round_down_to_currency_unit(net_base * 0.025) if gates pass else 0
```

## 7. Early payment, delay, make-up

| | Hanafi | Maliki | Shafi'i | Hanbali |
|---|---|---|---|---|
| Paying before the hawl | allowed once nisab is owned | **not allowed** except a short time (relied-on view: about a month; disliked within the month) | allowed once nisab is owned | allowed once nisab is owned |
| How far ahead | for years | | one year on the sounder view | **two years only** |

`[A]` Dar al-Ifta Egypt 13922 + Dorar 2432 + Kuwaiti Fiqh Encyclopedia (12/226) via IslamQA 527619.

- Early payment before owning nisab is not allowed by agreement (Ibn Qudamah, al-Nawawi, al-Baghawi and al-Qarafi reported consensus) `[A]` Dorar 2432.
- ZATCA section 5: allowed on condition of owning nisab, and for two years or less `[A]`.
- If he paid early and then the money grew through profit before the hawl: the profit is zakated at the hawl `[B]` (IslamQA 527619).
- Delay: it must be paid at once and delay is not allowed without an excuse (ZATCA 4.2) `[A]`. Someone who left zakat for years pays for each year by its value on the day it fell due. Someone who forgot the count pays what is certain, and extra is good practice `[A]` ZATCA.
- If the person died without paying: Maliki, Shafi'i and Hanbali pay it from his estate; Hanafi lapses it (section 5.14). ZATCA follows the first group `[A]`.
- Zakat that perished before payment: section 5.15. Several years left unpaid: section 5.16.
- Hanafi: immediate payment is not strictly required according to some contemporary fatwas `[B]` old file.

## 8. Configuration profiles

```yaml
profiles:
  hanafi:
    min_age_rule: exclude_minors
    nisab: {gold_g: 87.48, silver_g: 612.36}
    hawl_check: both_ends
    mustafad: join_existing_nisab
    debt_effect: blocks_human_claim_all_types_except_crops
    jewelry: zakatable
    gold_silver_combine: by_value
    receivables: strong_medium_weak_grades_at_collection   # 5.6 A; denied_no_proof -> none, new hawl at collection
    early_payment: allowed_multi_year
  maliki:
    min_age_rule: include_guardian_pays
    nisab: {gold_g: 85, silver_g: 595}
    hawl_check: whole_year_cash_end_only_trade
    mustafad: separate_hawl_cash
    debt_effect: blocks_cash_only_if_no_offsetting_goods
    jewelry: exempt
    gold_silver_combine: by_parts
    receivables: one_year_on_receipt
    early_payment: about_one_month_max
  shafii:
    min_age_rule: include_guardian_pays
    nisab: {gold_g: 85, silver_g: 595}
    hawl_check: whole_year_cash_end_only_trade
    mustafad: separate_hawl
    debt_effect: none
    jewelry: exempt
    gold_silver_combine: no_combine
    receivables: due_now_if_hal_else_on_receipt
    early_payment: one_year
  hanbali:
    min_age_rule: include_guardian_pays
    nisab: {gold_g: 85, silver_g: 595}
    hawl_check: whole_year_half_day_tolerance
    mustafad: separate_hawl
    debt_effect: blocks_all_types
    jewelry: exempt
    gold_silver_combine: by_parts
    receivables: on_receipt
    early_payment: two_years
settings_added_in_v2:
  gold_nisab_g: 85                         # alt 92 (Ibn Baz) [C]
  debt_deduction_mode: due_within_hawl_only   # none | due_within_hawl_only | all
  exempt_earmarked_basic_needs: false      # disputed Hanafi position [C]
  include_interest_in_base: false          # interest is disposed of, not zakated [B]
  crypto_zakat_status: needs_scholar
  lost_money_zakat: needs_scholar
  death_unpaid_zakat:                      # 5.14
    hanafi: lapses_except_crops
    maliki: paid_from_estate
    shafii: paid_from_estate
    hanbali: paid_from_estate
  perished_after_due:                      # 5.15
    hanafi: waived
    maliki: owed_only_if_negligent
    shafii: owed
    hanbali: owed
  gold_silver_combine_hanafi_variant: by_value   # companions: by_parts
settings_added_in_v4:
  crop_nisab_kg: 612                    # alt 645, 653, 672, 744 [C]
  crop_expense_deduction: none          # none | loan_financed_only [C]
  crop_pay_by_value: false              # majority: in kind; Hanafi allows value
  crop_debt_deduction:
    maliki: none
    shafii: none
    hanafi: needs_scholar               # conflict, see 5.21
    hanbali: needs_scholar
  livestock_grazing_rule: most_of_year  # maliki: any
  trade_livestock_mode: trade_goods     # livestock_zakat -> tables in 5.20
  livestock_pay_by_value: false         # hanafi allows value
  minerals_zakat_at_extraction: needs_scholar
  sea_products_fifth: false             # minority view [C]
  honey_zakat:
    hanafi: any_amount_one_tenth
    hanbali: nisab_75_2_kg_one_tenth
    maliki: none_cash_rules_apply
    shafii: none_cash_rules_apply
  rikaz_nisab: {hanafi: none, maliki: none, hanbali: none, shafii: 85g_gold}
authority_profiles:
  authority_zatca:                  # official individuals guide, March 2023
    min_age_rule: include_guardian_pays
    nisab: {gold_g: 85, silver_g: 595}
    nisab_basis: lowest
    debt_effect: none
    jewelry: exempt_unless_trade_rent_saved_for_sale
    receivables: solvent_yearly_else_one_year_on_receipt
    mustafad: user_choice_early_or_separate_hawl
    early_payment: two_years
    note: "not necessarily Hanbali on debts"
  authority_egypt:                  # mixture: Hanafi on debts, Maliki on money owed to you
    debt_effect: hanafi
    receivables: maliki_one_year
    nisab: {gold_g_of_21k: 85}
    flag: talfiq_by_authority
```

## 9. Test vectors (arithmetic verified)

Default test nisab: `N = 20,000` unless stated otherwise.

1. **Debt as large as the cash.** Cash 60,000, due debt 50,000, no other assets.
   - Hanafi: net 10,000 < N, so 0. Hanbali: 0. Shafi'i: 60,000 x 2.5% = **1,500**. Maliki: no non-zakatable goods, so 0 (if he has non-zakatable goods that cover the debt: 1,500). ZATCA: 1,500. Egypt: 0.
2. **Smaller debt.** Cash 60,000, debt 30,000.
   - Hanafi and Hanbali: net 30,000 >= N, so 30,000 x 2.5% = **750**. Shafi'i: 1,500.
3. **Dip during the hawl.** Cash 30,000 at the start, 5,000 mid-year, 30,000 at the end.
   - Hanafi: 30,000 x 2.5% = **750**. Shafi'i and Hanbali: 0 (a nisab dip breaks the hawl). Maliki: 0 (a cash dip breaks the hawl) `[B]`; for trade goods the dip would not matter.
4. **Salary during the hawl.** 30,000 at the start and 10,000 in month 6.
   - Hanafi: 40,000 x 2.5% = **1,000** at year end.
   - Shafi'i, Hanbali, Maliki (cash): 30,000 x 2.5% = **750** at year end, and 10,000 x 2.5% = **250** when its own hawl completes (provided nisab remains).
   - ZATCA: either 1,000 in one payment (early payment with the first money), or 750 + 250 with a separate hawl.
5. **21k gold savings.** 100 g of 21k, 24k price per gram = 100. Pure gold = 100 x 21/24 = 87.5 g >= 85. Zakat = 100 x 21 x 100 x 2.5% / 24 = **218.75** (ZATCA formula). For Hanafi: 87.5 >= 87.48 passes by a hair, so test it.
6. **Worn jewelry.** 120 g pure gold worn, price 100.
   - Hanafi: 120 x 100 x 2.5% = **300**. All other madhhabs: **0**.
7. **A ward's money.** 30,000 >= N. Hanafi: 0. The others: **750**, paid by the guardian.
8. **Combining gold and silver** (illustrative prices gold 100/g, silver 2/g): 50 g gold and 300 g silver, neither reaching its own nisab.
   - Hanafi (by value): 5,000 + 600 = 5,600 >= Hanafi silver nisab 612.36 x 2 = 1,224.72, so 5,600 x 2.5% = **140**.
   - Hanbali (by parts): 50/85 + 300/595 = 0.588 + 0.504 = 1.092 >= 1, so zakat is 1.25 g gold + 7.5 g silver = 125 + 15 = **140**.
   - Shafi'i: no combining, so **0**. Maliki: by parts like Hanbali, ratio 1.092 so due `[B]`; the amount per genus (125 + 15 = 140) is `[C]` for Maliki.
9. **Debt owed to you (loan to your brother) 10,000, solvent and acknowledged, 3 years elapsed.** Nisab is met each year from his other wealth.
   - Shafi'i (due now): pay immediately, 250 per year. Maliki: **250** once at collection. ZATCA: 250 each year (solvent debtor not delaying).
   - Hanafi (strong debt, a loan) and Hanbali: paid at collection for the past years, default simple model 3 x 250 = **750** (the reducing-balance variant is `[C]`). Hanafi grade matters if the origin is not a loan (see vector 15).
10. **Debtor insolvent but acknowledging, 10,000, a loan, 3 years, collected.** Hanafi (strong debt), Shafi'i (stronger view), Hanbali (default, with a warning): 3 x 250 = **750**. Maliki, Dar al-Ifta Egypt and ZATCA: **250**. If the debtor DENIED it and there is no proof: Hanafi **0** and a new hawl starts at collection; Maliki 250.
11. **Trade goods plus cash completing the nisab (test nisab 200).** Goods 150 + cash 70 = 220 >= 200, so **5.5** (ZATCA).
12. **Speculation investment fund.** 100 units x 20 = 2,000, so **50** (ZATCA 3.9).
13. **Pension fund.** 80,000 that cannot be withdrawn: **0**. Received as a lump sum and held a year: 80,000 x 2.5% = **2,000** (hawl starts at receipt).
14. **Early payment.** Owns nisab and prepays two years: Hanbali and ZATCA allow it. Shafi'i: one year. Maliki: no. Without nisab: not allowed in any school.
15. **Hanafi strong debt collected in parts.** Silver price 2 per gram; threshold = 612.36 / 5 = 122.472 g x 2 = 244.944. Collected 500: floor(500 / 244.944) = 2 full blocks = 489.888, zakat 489.888 x 2.5% = 12.2472, so **12.24** (round down); the remaining 10.112 waits for the next block `[B]`. Collected 200 only: below one block, so **0** for now.
16. **Maliki combining by parts.** Gold 42.5 g (0.5 of 85) and silver 297.5 g (0.5 of 595): ratio 1.0, due, even if the market value of the gold is far above the silver. Gold 38.25 g (0.45) plus silver 297.5 g: ratio 0.95, **0**, even if the market value would otherwise reach a nisab `[B]`.
17. **Maliki offset against goods.** Cash 60,000, debt 50,000, owns a plot of land (not zakatable, held a year) worth 30,000. Remaining debt 20,000 is subtracted from cash: 40,000 >= N, so 40,000 x 2.5% = **1,000**. If the plot is worth 50,000 or more: the debt is fully covered, cash stays 60,000, zakat **1,500** `[B]`.
18. **Died without paying.** Zakat due 1,500 left unpaid. Maliki, Shafi'i, Hanbali: **1,500** from the estate before it is divided. Hanafi: **0** from the estate (heirs may give it as voluntary charity).
19. **Money lost after the hawl.** Cash 60,000 stolen after the hawl without negligence, zakat 1,500. Hanafi: **0**. Maliki: **0** (no negligence). Shafi'i and Hanbali: **1,500** still owed `[A]`.
20. **Interest.** Account principal 100,000 plus 5,000 interest. Default: 100,000 x 2.5% = **2,500**; the 5,000 is shown as "to dispose of". With `include_interest_in_base = true`: 105,000 x 2.5% = 2,625 `[B]`.
21. **Mortgage instalments.** Cash 60,000; the instalments due inside the hawl 15,000; the long-term remainder 400,000. Hanafi, Hanbali, `due_within_hawl_only`: 60,000 - 15,000 = 45,000 >= N, so **1,125**. Shafi'i and `authority_zatca`: **1,500**. The 400,000 is never deducted by default `[C]`.
22. **Acquired money (nisab N = 20,000).** Cash 100,000 from the start of the hawl, then a salary of 30,000 received 6 months in. Hanafi: both joined at year end, total 130,000 x 2.5% = **3,250**. Shafi'i, Hanbali, Maliki: 100,000 x 2.5% = **2,500** at the first hawl; the 30,000 has its own hawl and is zakated six months later, 30,000 x 2.5% = **750** `[A]`/`[B]`.
23. **Foreign currency.** 500 EUR held a full year; rate on due date 4.0 local per EUR. Nisab test: 500 x 4.0 = 2,000 local, compare with the local nisab. If nisab is met, zakat 12.5 EUR, or 50 local at the due-date rate `[B]`.
24. **Joint account.** 80,000 shared by two owners, shares 50/50, N = 20,000. Own-share mode: 40,000 each, each pays 1,000. Pooled mode (Shafi'i asah): 80,000 x 2.5% = 2,000 total, split by share. Same total here; the difference shows only if a share is below nisab `[A]`.
25. **Fitr, family of 4, Saudi-lineage setting.** 4 x 3.0 kg = **12 kg** of the local staple. If paying value (Hanafi only): 12 x user price per kg. Hanafi wheat: 4 x 1.625 kg = **6.5 kg**; Hanafi dates or barley: 4 x 3.25 kg = **13 kg** `[A]`/`[B]`.
26. **Recipient check.** Paying a poor brother: allowed. Paying one's own mother, father, adult son or daughter: not allowed, all four schools `[A]`. Paying a poor non-Muslim: not allowed `[B]`. Paying one's own wife: not allowed in the Saudi sources `[B]`.

27. **Livestock for trade.** A cattle-fattening project: cash 30,000 and cattle worth 100,000 at the hawl end, N = 20,000. Default `trade_goods`: (30,000 + 100,000) x 2.5% = **3,250** `[B]` (IslamWeb 49543). With `trade_livestock_mode = livestock_zakat`: the tables in 5.20 apply to the count of animals instead (needs species, count and grazing months).
28. **Wheat.** 1,000 kg harvested, rain-fed: 1,000 x 10% = **100 kg**. Same harvest watered by machine: 1,000 x 5% = **50 kg**. 600 kg: below the default nisab 612 kg, so **0** on the crop (the price then joins cash rules). 700 kg with `crop_nisab_kg` 612, 645, 653 or 672: due, 700 x 10% = **70 kg**; with 744: **0** `[C]`. 630 kg: **63 kg** with 612, but **0** with 645, 653, 672 or 744, so the app must show the warning `[C]`.
29. **Debt on a crop.** 1,000 kg rain-fed, the owner owes 400 kg. `maliki` and `shafii`: no deduction, **100 kg**. `hanafi` and `hanbali`: `needs_scholar`. If a scholar confirms the deduction: 600 kg < 612 kg, so **0** `[C]`.
30. **Honey.** 100 kg collected. `hanbali`: 100 >= 75.2 kg, so 100 x 10% = **10 kg**. 60 kg: **0**. `hanafi`: 60 x 10% = **6 kg** (any amount). `maliki` and `shafii`: **0** on the honey itself; if it is sold for 5,000 and the cash reaches nisab, 2.5% after a lunar year `[A]`.
31. **Buried treasure.** Pre-Islamic treasure worth 200,000: one fifth = **40,000** is paid and spent like booty; the other 160,000 stays with the finder if the find was in deserted land or his own property, and goes to the landowner if it was in someone else's land and he claims it; tenant or worker finders: `needs_scholar` `[B]`/`[C]`. A find with Islamic signs: **0**, announce it for a year.
32. **Ambergris.** Found and sold for 100,000, N = 20,000. Majority: no zakat or fifth on the item; the cash is zakated when a lunar year passes: 100,000 x 2.5% = **2,500** (if it stays and nothing else changes). With `sea_products_fifth = true`: 100,000 x 20% = **20,000** `[C]`.
33. **Pledge.** Promised 10,000 to a mosque fund and has not paid: not a debt, so the zakat base is unchanged `[C]` (inference, 15.1).
34. **Charity without zakat intention.** 5,000 given as charity with no zakat intention, zakat due 1,500: the 5,000 does not count as zakat; **1,500** is still due `[B]` (IslamWeb 85964).
35. **Camels.** 25 camels grazing all year: **1 `bint makhad`** `[A]`. 24: **4 sheep**. 130: 1 `hiqqah` + 2 `bint labun` (50 + 40 + 40). 200: 4 `hiqqah` or 5 `bint labun`.
36. **Cattle.** 35 cattle: **1 `tabi'`**. 29: **0**. 100 cattle: **2 `tabi'` + 1 `musinna`** `[A]`.
37. **Sheep.** 39: **0**. 40: **1**. 121: **2**. 400: **4**. 450: **4** `[A]`.
38. **Mixed watering.** 1,000 kg, half the season rain and half machine: 1,000 x 7.5% = **75 kg** `[B]`.
39. **Rikaz.** 20 g of ancient gold found in the desert: `hanafi`, `maliki`, `hanbali`: a fifth = **4 g**; `shafii`: **0** (below 85 g) `[B]`.

Any case whose input is `[C]` returns `status = needs_scholar` and no number.

## 10. Unsupported or needs a scholar (details: `ZAKAT_SCHOLAR_QUESTIONS.md`)

Still open after the third research round:

- Nisab basis for paper money for the four madhhab profiles (the Saudi-lineage councils support `lowest`); the gold nisab in grams, 85 vs 92.
- Definition of "basic needs" for Hanafi and its effect on savings (disputed inside the school).
- Deferred debt (mortgage, instalments): whether any part beyond the next 12 months is deducted. The Palestinian council's ruling on it was not found.
- Hanafi medium debt: threshold (100 vs 200 dirhams) and whether pre-collection time counts.
- Hanafi denied-with-proof debt: treated as acknowledged or not.
- Hanbali insolvent debtor: past years at collection, or none and a new hawl.
- Hanbali combining gold with silver (minority no-combine view) and the zakat amount per genus for Maliki.
- Shafi'i trade goods when the nisab dips and recovers (two sources disagree).
- Lost, usurped, buried and confiscated money: no clean Hanafi or Hanbali row.
- The boundary of "excessive" jewelry. Hanbali profile default: school text (exempt) or Saudi-lineage (due).
- Whether interest enters the base (Egypt on-air view).
- Cryptocurrency: no consensus.
- Shares in joint accounts and deferred dowry.
- Whether the reducing balance applies when several past years of a debt are zakated at once.
- How to convert Hijri dates (Umm al-Qura or moon sighting) and its effect on the due day.
- Zakat on a solar year: the matching rate 2.5% x 365.25 / 354.37 is about 2.577%. My arithmetic, not a fatwa.
- No Palestinian authority profile: only decisions 147/2 and 207/2 are known, both through a thesis. Chapter 4 of the Al-Quds thesis (dspace.alquds.edu/handle/20.500.12213/10566) has the deferred-debt topic and needs a human to read it.
- AAOIFI Standard 35 text: paywalled, not read.
- Recipients (v3): who a wife may pay (husband), the Banu al-Muttalib ruling, whether the dead person's debt may be paid from zakat (Hanafi no, Maliki yes), and whether zakat may be paid by waiving a debt owed to the zakat payer: `[B]`/`[C]` as listed in section 12.
- Fitr (v3): the price per sa' for Palestine (no official announcement found); the gram value of a sa' for Maliki, Shafi'i and Hanbali (only the Saudi ~3 kg and the Hanafi Egypt figures were found).
- E-wallets, and how to split an undefined joint account between spouses.
- Livestock (v5): tables are sourced from ZATCA through a summarizing tool and must be checked against the PDF; joint ownership of a herd; a grazing herd that is also held for trade.
- Crops (v5): the kg value of 5 `wasq` (612, 645, 653, 672 or 744); the debt rule for Hanafi and Hanbali (IslamWeb 135828 against Dar al-Ifta Egypt 15928); legumes; whether loan-financed farm costs are deductible.
- Treasure and minerals (v4): who keeps the four fifths of a `rikaz`; the ownership split when the finder is a tenant or worker; zakat on privately owned oil and gas at extraction; the fifth on sea products.
- Charity (v4): whether the poor have a right in wealth beyond zakat (15.1).

## 11. What changed from the old file

1. Hanafi nisab as numbers: 87.48 / 612.36, not 85 / 595 `[B]`.
2. Tying the cash nisab to the madhhab (Hanafi silver, others gold) is now `[C]`. The official ZATCA source says the lower one.
3. Acquired money: Maliki has a separate hawl for cash (was "not found").
4. Shafi'i trade goods: nisab at year end, valued in the purchase currency.
5. Combining gold and silver: Hanbali by parts (one narration by value), Maliki combines, the method is `[C]`.
6. Added authority profiles (Saudi, Egypt) because they mix schools.
7. Source S1 (al-islam.org) is no longer relied on for any item.
8. Early payment, pensions and funds were added; they were out of scope before.
9. v2 (this version): gold nisab 92 g conflict added; paper money nisab sources listed; basic-needs dispute inside Hanafi; interest excluded from the base by default.
10. Hanafi denied debt: Addendum 1 wrongly said "all past years" because a page summariser misread the Kuwaiti Encyclopedia. Corrected: denied without proof is no zakat and a new hawl; the strong/medium/weak grades apply to acknowledged debts (5.6).
11. Shafi'i hopeful debt: annual, not accumulated (5.6 A).
12. Maliki: nisab dip, combining by parts, and the offset against goods are no longer `[C]` (4, 5.4, 5.7), each from one source `[B]`.
13. Added: zakat at death (5.14), money perished after due (5.15), years left unpaid (5.16), place of payment (5.17), crypto as a state, interest handling, mortgage instalments setting, test vectors 15 to 21.
14. Hanafi debt grades, Hanbali combining with its minority view, and the three-way Hanafi medium-debt threshold conflict were added.
15. v3: new sections 12 and 13 (recipients, fitr), 4.1 notes, 5.18, 5.19, crypto second view, vectors 22-26, no changes to any v2 figure.
16. v4: new 5.20 to 5.22 and section 15, vectors 27 to 34, 12.5 intention upgraded from `[C]` to `[B]`, and a flagged conflict on debt and crops (5.21 against 5.7). No v3 figure changed.
17. v5: livestock tables (ZATCA), honey for Maliki and Shafi'i (Dar al-Ifta Egypt), `rikaz` nisab and hawl (Dorar), mixed watering, crop nisab default 612 kg with five alternatives, vectors 35-39. Only vectors 28 and 29 text changed.

## 12. Paying the zakat: recipients and mechanics (v3)

All items come from search-result excerpts and fetched pages. No classical book was opened directly.

### 12.1 The eight categories `[A]`

Quran 9:60: the poor (`fuqara'`), the needy (`masakin`), collectors, those whose hearts are reconciled, freeing slaves, debtors, in the way of God, the traveller. Zakat may be paid only to these `[A]` (Ibn Jibrin; Ibn Uthaymeen; al-Qahtani).

- Poor vs needy, definitions differ `[B]` (Alukah): Shafi'i and Hanbali: the poor is worse off. Maliki and the well-known Hanafi view: the needy is worse off. Hanafi: the poor owns something below nisab; the needy owns nothing. Majority: the needy has part but not the whole of his sufficiency.
- Poor and needy get their sufficiency and that of their dependants `[B]` (Ibn Uthaymeen lectures on IslamWeb).
- Debtor (`gharim`) `[B]`: two kinds, debt for reconciling others, or debt for himself in a permitted matter (Ibn Qudamah, al-Mughni 2/699, via IslamOnline). Conditions: not borrowed for a forbidden purpose or foolishness (unless he repented); cannot pay; Dar al-Ifta Egypt adds: the debt is already due, it is the kind one could be jailed for, and he did not borrow in order to take zakat. Rule of amount: his need = the debt. Zakat may be given to him or paid to the creditor directly (IslamQA 32468).
- Ibn Uthaymeen: a debtor does not need to be handed ownership first (the same grammatical group as freeing slaves); a debt owed to the zakat payer himself cannot simply be waived and counted as zakat, "without dispute" as relayed from Ibn Taymiyyah `[B]` (Shamela 7679/448).
- Paying a dead person's debts from zakat: Hanafi no; Maliki and others yes (al-Qurtubi, via IslamOnline). Ibn Uthaymeen: no (Shamela 7679/448). `[C]` which to follow.
- Not eligible: the rich; the strong earner able to work (Ibn Uthaymeen lecture); a non-Muslim (IslamWeb lecture `[B]`); the Banu Hashim and their freed slaves. On the Banu al-Muttalib: the lecturer rules that they MAY take zakat, by the hadith "Banu Hashim and Banu al-Muttalib are one" `[C]` (single source; other scholars differ).

### 12.2 Relatives `[A]` for parents and children, `[B]` for the rest

- Parents and children: not allowed. The consensus is reported by Ibn al-Mundhir; Ibn Baz (fatwas 16544, 1022) and IslamOnline both repeat it. Grandparents and grandchildren are included in the same group (Ibn Baz 1022).
- Reason: it would relieve the payer of an obligation to maintain them `[B]` (IslamOnline). Nawawi (al-Majmu' 6/229): if a parent or child is poor and in some situation maintenance is NOT due, the payer may give them as a stranger.
- Wife: Ibn Baz and Ibn Jibrin: a man may not pay his wife; maintenance comes from his money `[B]`. Whether a wife may pay her husband: the excerpt I found is garbled `[C]`.
- Siblings, uncles, aunts, maternal relatives and their children, if poor: allowed, and rewarded twice (charity and kinship) (Ibn Baz 16544, 1022) `[A]` for the ruling in the Saudi lineage. Other opinions restrict this where maintenance is obligatory or where the relative lives in the household (IslamOnline `[B]`). Maliki: allowed for everyone except parents and children (Fath al-Ali al-Malik, via IslamOnline) `[B]`.
- Code: relationship type -> `allowed` | `not_allowed` | `depends_on_maintenance_duty` with a warning.

### 12.3 Spreading across categories `[A]`

- Hanafi, Maliki, Hanbali: it is valid to give everything to one category, even to one person (Dorar 2558, Dar al-Ifta Egypt 16880); an agreement of the Companions is reported there.
- Shafi'i, original school position: all eight categories (or the seven if there is no collector) must receive, equally between categories. Later Shafi'i scholars follow the majority; Ibn Ajil already gave this as a fatwa against the school (Egypt 16880).
- Code: `distribution_mode` in {`single_category_ok`, `all_categories_required`}; default single category. No per-person quota is needed `[A]`.
- Better but not required: spread across the categories that exist and favour need and relatives (IslamOnline).

### 12.4 Moving zakat to another town `[B]`

- Hanbali school text (Kashshaf al-Qina' 2/263): not permitted beyond the shortening-of-prayer distance, even for kin, but the payment still counts. Hanafi, Shafi'i (via al-Majmu' and Nihayat al-Muhtaj as relayed) and Hanbali: it is valid even where the move was not justified. Shafi'i: two views, and the sounder view in al-Majmu' 6/212 is that it is not valid. A justification (a poor relative, greater need) is acceptable (IslamQA 145096, IslamOnline).
- Code: warning field `transfer_to_other_town`, no hard block.

### 12.5 Mechanics

- Delegation: the payer may pay himself (better) or appoint an agent (IslamWeb lecture; ZATCA 4.1 lists delegation) `[B]`.
- Zakat is paid at once; delay only with a valid excuse (summary in a Shamela commentary; ZATCA 4.3 lists excuses) `[B]`. Early payment up to two years is in section 7.
- Intention (`niyyah`) at payment: required for zakat (Ibn Muflih, Hanbali); charity given without zakat intention cannot later be counted as zakat `[B]` (IslamWeb 90679, 85964; see 15.2). Keep it as a required UI field.
- Gold and silver paid as the other metal, or cash for gold: permitted (IslamQA 504080 states this) `[B]`.

## 13. Zakat al-Fitr (v3)

- Ruling: obligatory in all four schools (Maliki: the well-known view; Ashhab said emphasised sunna), the Zahiris, and by reported consensus `[A]` (Dorar 2566, Saudi Haramain guide).
- On whom: every Muslim, young or old, male or female, free or slave; the guardian pays from the child's money `[A]`. Condition: ability to pay, NOT ownership of nisab, in the majority view; the Hanafis require owning the zakat nisab surplus to basic needs `[A]` (IslamOnline).
- The payer gives for those he must maintain `[B]` (low-quality source, almaal.org; confirm).
- Time of obligation `[B]`: Hanafi: from dawn of the day of Eid, extended until the end of life as a broad obligation. Shafi'i: new view, sunset of the last day of Ramadan; old view, dawn of Eid (al-Majmu' 6/125). Maliki: two narrations. Paying before the Eid prayer is the sunna per the hadith.
- Amount: one sa' of dates, barley, or the main local staple `[A]`.
  - Hanafi (Dar al-Ifta Egypt 394): half a sa' of wheat, flour, groats or raisins = 1.625 kg; one sa' of dates or barley = 3.25 kg `[A]`.
  - Saudi Permanent Committee: about 3 kg of rice or other staple; Ibn Baz: about 3 kg `[A]` (Dorar 2595).
  - Maliki, Shafi'i, Hanbali exact gram figure per grain: not found `[C]`.
  - Code: `fitr_profile` {hanafi, saudi}; setting `fitr_sa_kg` default 3.0.
- Value instead of food: Maliki, Shafi'i, Hanbali: must give food. Hanafi: value is permitted `[B]` (Affana via IslamOnline, who prefers value). Code: `fitr_pay_by_value` allowed only in the Hanafi profile, with the price per kg entered by the user. An official yearly price for Palestine: not found `[C]`.
- Recipients: the same as for zakat on money (al-Majmu' as relayed on Al Jazeera) `[B]`.
- A poor person at the time of obligation who gets rich later is not required (Shafi'i, via the same page) `[B]`.

## 15. Voluntary charity (`sadaqah`) (v4)

This section is information and guard rails, not a calculation. Voluntary charity has no rate and no base. Section number 15 is kept so that the numbers 12, 13 and 14 used elsewhere do not change. All items are `[B]` single-site (IslamWeb).

### 15.1 What it is, size and timing

- `Sadaqah` without context means voluntary giving with the intention of pleasing God; zakat is the obligatory kind. The word is also used for zakat itself (Quran 9:60, 9:103), for `waqf`, and for any good deed `[B]` IslamWeb 84354.
- It is not obligatory, and there is no minimum amount `[B]` IslamWeb 86659. It is not a substitute for zakat: the only fixed minimum is the zakat (IslamWeb 78881).
- No maximum while the giver is alive: he may give all his wealth, but only with strong patience and contentment. The Prophet told Ka'b to keep part of it. A will (`wasiyyah`) is limited to one third unless the heirs agree `[B]` IslamWeb 78881.
- Best times: Ramadan, the first ten days of Dhu al-Hijjah, and times of need `[B]` IslamWeb 100610.
- Secret giving is better than public giving, unless a larger benefit comes from giving publicly. The majority read Quran 2:271 as being about voluntary charity `[B]` IslamWeb 281323.
- A fact that follows from other sections and is not stated in these fatwas: a pledge or intention to give is not a debt (see 15.2) and so does not reduce the zakat base in 5.7 `[C]`.
- Whether the poor have a right in the wealth of the rich beyond zakat is disputed. The majority say no (the verse 70:24-25 means zakat); others say yes, and treat feeding the hungry as a collective duty `[C]` IslamWeb 161979. Do not show this as an obligation in the app.

### 15.2 Pledges, intention and mixing with zakat

- Intending or promising to give charity does not make it obligatory. The recipient owns it only on taking possession, so the giver may give less, give it to someone else, or not give it. It remains recommended to carry it out (Ibn Qudamah, al-Mughni: agreed that a person who starts giving a stated amount need not finish it; Kashshaf al-Qina' and Sharh al-Muntaha, Hanbali books, as quoted) `[B]` IslamWeb 251359, 333799.
- Charity is not complete without possession: money collected for a recipient who did not accept it stays the contributors' property `[B]` IslamWeb 47767.
- An agent who gives out only part of the charity: the giver gets the reward for the part actually received `[B]` IslamWeb 330439.
- Zakat and voluntary charity may be paid together, but the intention for the zakat part must be set when paying. Intention is a condition for zakat (Ibn Muflih, Hanbali) `[B]` IslamWeb 90679. Charity already given without zakat intention cannot later be counted as zakat `[B]` IslamWeb 85964. This also supports the required intention field in 12.5.

### 15.3 Who may give and receive

- Voluntary charity may go to the rich as well as the poor; only zakat is restricted to the eight categories (Fiqh Encyclopedia as quoted) `[B]` IslamWeb 51694.
- It may go to non-Muslims on the preponderant view (Quran 76:8), and to sinners. This is different from zakat, which may not go to a non-Muslim (12.1) `[B]` IslamWeb 90749, 254824.
- A wife may give from her own wealth without her husband's permission (she has her own financial personality) `[B]` IslamWeb 364171. From the husband's provisions she may give a small amount without his leave (Ibn Qudamah); some scholars say it is never allowed `[B]` IslamWeb 21063.
- Money paid to a government as tax on forbidden trade (for example alcohol companies) that cannot be returned to the payer is to be spent on the poor and needy Muslims (Ibn al-Qayyim as quoted) `[B]` IslamWeb 41720. This is consistent with the treatment of interest in 5.1: it is disposed of, not counted as zakat.

## 14. Sources

Page fetched in full, but the fetch tool summarizes text (I did not see the original verbatim, so check direct quotations before attributing them to a book):

- P1 Zakat, Tax and Customs Authority (ZATCA), Guide to the Fiqh Rulings of Zakat for Individuals (March 2023): https://www.zatca.gov.sa/ar/HelpCenter/guidelines/Documents/Zakat_Individual.pdf
- P2 Dar al-Ifta Egypt 15928, deducting debt from the zakat base in the four schools: https://www.dar-alifta.org/ar/fatwa/details/15928
- P3 Dar al-Ifta Egypt 23878, zakat on a debt owed to the payer: https://www.dar-alifta.org/ar/fatwa/details/23878

Search-result extracts only (not the full page):

- P4 Dar al-Ifta Egypt 13922 (early payment): https://www.dar-alifta.org/ar/fatwa/details/13922
- P5 Dar al-Ifta Egypt 24319 (end-of-service award): https://dar-alifta.org/ar/fatwa/details/24319
- P6 Dorar al-Saniyya Fiqh Encyclopedia: 2106 (minors), 2111 (complete ownership and lost money), 2134 (jewelry), 2155 (combining the two currencies), 2174 (trade intention), 2417 (the guardian's intention), 2432 (early payment): https://dorar.net/feqhia/2155 and the other numbers in the same pattern.
- P7 Shamela, al-Fiqh ala al-Madhahib al-Arba'a: 9849/538 (debt), 9849/550 (trade, Maliki), 9849/552 (acquired money).
- P8 IslamOnline, Kuwaiti Fiqh Encyclopedia on acquired money.
- P9 IslamQA: 75307 (minors), 221758 (jewelry), 537539 and 220039 (combining money), 527619 (early payment), 252545 and 233088 (pension), 641886 (company provisions).
- P10 NZF, nisab in grams: https://nzf.org.uk/?p=7530 ; islamqa.org/?p=45676 (Shami: dirham 3.0618 g).
- P11 usul.ai (al-Mughni 4/211-212 and al-Sharh al-Mumti' 6/109): https://usul.ai/t/zakat-al-athman/21
- P12 Alukah: https://www.alukah.net/sharia/0/77711 (goods), https://www.alukah.net/sharia/0/58117 (acquired money), https://www.alukah.net/hosnihamama/8/96417 (jewelry).
- P13 Ibn Rushd, Bidayat al-Mujtahid (Wikisource): Book of Zakat.
- P14 al-Shafi'i, Kitab al-Umm, chapter on zakat of trade (Wikisource).
- P15 Fiqh Academy resolutions: 21 (9/3) paper currency, 2 (2/2) rented real estate, 28 and 121 for shares (links in the company file).
- P16 Ibn Baz, ruling on zakat on money saved for needs: https://binbaz.org.sa/fatwas/5780

Added in v3: P26 IslamQA 128613, 225587, 504080, 452920, 577073, 147855, 32468, 145096; P27 Dorar 2198, 2315, 2317, 2558, 2566, 2593, 2595; P28 Dar al-Ifta Egypt 394 (Hanafi fitr), 16880 (one category), 17278 (joint trade); P29 binbaz.org.sa fatwas 16544, 1022, 6562; P30 IslamWeb lectures 317142, 346524, 346527; P31 fiqh.islamonline pages on relatives, debtors and the eight categories; P32 Okaz 2102068 (hawl of a salary); P33 Shamela 7679/448, 832/430.

Added in v2 (search-result excerpts and fetched pages, none of them a classical book opened directly):

- P17 fiqh.islamonline.net: zakat in debts (Qaradawi quoting Abu Ubayd's al-Amwal); Kuwaiti Encyclopedia summary on debts; the page on a nisab dip during the hawl; how to deduct long-term debts; IIFA 28 on shares.
- P18 Dar al-Ifta Egypt: fatwa 5341 (page 15928, debts), 17733 (savings for a home), 20662 (basic needs), 8773 (money perished after due), 4205 (page 14139, Bitcoin).
- P19 Dorar excerpts: 2111, 2155, 2162, 2196, 2208, 2434, 2436, 2438, 6550.
- P20 islamweb.net library 27/1460 (Radd al-Muhtar 2/305, the three grades of debt); islamqa.org Hanafi 175573 and 46427 and 127663 (same text).
- P21 Shamela: 9849 (al-Fiqh ala al-Madhahib al-Arba'a: pages 537, 538, 545, 552), 139/200 (Hanbali manual), 437/7119 (Maliki text), 587/190 (al-Mudawwana), 21613/959 (Radd al-Muhtar), 650/390 (modern text on lost money).
- P22 Al-Quds University 2025 master's thesis, "Decisions of the Palestinian Higher Council of Iftaa on zakat and hajj" (decisions 147/2 and 207/2, appendix).
- P23 binbaz.org.sa fatwas 1908, 5774, 5780, 7088, 8183, 10347, 18047; islamqa.info 45691, 102457, 120371, 144734, 201807, 251794, 370380, 442349, 537539.
- P24 Al-Azhar Global Fatwa Center, zakat unpaid at death (reported by akhbarelyom, masrawy and elbalad).
- P25 Wikisource, Bidayat al-Mujtahid (debts); usul.ai Zakat al-Athman (combining, Mughni 4/211-212).

Added in v4 (IslamWeb fatwa pages read 2026-12-04; each is a relay of classical books): P39 official, read 2026-12-05 through a summarizing tool: ZATCA eServices Manual 258 (zatca.gov.sa/ar/eServices/Documents/eServices_Manual_258.pdf) and the ZATCA individuals guide (Zakat_Individual.pdf); Dar al-Ifta Egypt 4772 (honey); Dorar encyclopedia 2373-2384 (rikaz); IslamQA 172973, 46315, 149115; Bin Baz 13995, 5740, 8129; IslamOnline fiqh (nisab weights). P35 livestock 18856, 37184, 49543, 98683, 117215, 335362, 350716; P36 crops 13152, 29066, 33111, 89186, 100153, 116610, 133556, 135828, 165375, 327868, 336532, 366511, 392635; P37 treasure, minerals, sea 5364, 7604, 89091, 109365, 338749; P38 charity 21063, 41720, 47767, 51694, 78881, 84354, 85964, 86659, 90679, 90749, 100610, 161979, 251359, 254824, 281323, 330439, 333799, 364171. URL pattern: https://islamweb.net/en/fatwa/<number>.
