# Sure Zakat: Zakat built into the money you already track

Zakat for individuals, worked out from the accounts already in [Sure](https://github.com/we-promise/sure), the open-source personal finance app, by the four Sunni schools of law. Built for the Foothill Sidequest hackathon.

> [!IMPORTANT]
> **This is not a fatwa. No scholar has reviewed these rules.** The figures help the user, who should confirm them with a qualified scholar.

**Rules version: v5 (2026-12-05).** Every figure and ruling in the app comes from [ZAKAT_INDIVIDUAL_RULES_EN_v5.md](docs/zakat/ZAKAT_INDIVIDUAL_RULES_EN_v5.md), the team's research file. The assistant's knowledge base, [db/data/zakat_rules_kb.json](db/data/zakat_rules_kb.json), is the same v5 file cut into 106 excerpts.

## What it does

- **Reads your real accounts.** Cash, savings, investments, gold and silver, property for sale or rent, money owed to you and debts, converted to the family currency. Only accounts you own count.
- **Follows your school.** You choose Hanafi, Maliki, Shafi'i or Hanbali, and only that school's rules apply. Schools are never mixed.
- **Tracks the year (Hawl).** The year starts the day your wealth reaches the nisab, by the Hijri calendar by default, from stored daily balances and gold and silver prices. Unpaid years add up.
- **Explains every line.** Each figure opens the rule behind it, the wording of your school and its sources.
- **Says when it cannot decide.** Rules are tagged by how well they are sourced. What needs a scholar is listed, not counted.
- **More, each behind its own switch:** livestock (camels, cows, sheep and goats), crops, family members and Zakat al-Fitr, planning (instalments, paying early, "what if"), reminders by email and calendar file, and the AI assistant.
- **Pay and record.** A payment is recorded as a transaction in a Zakat category, with the intention (niyyah). The app records payments; it does not transfer money.
- **Ask a scholar.** Prepares a question on what the app left for a scholar and keeps the answer as a note. An answer never changes a figure.

Zakat is **off by default**, so nothing changes for anyone who does not turn it on, including non-Muslim users. Turn it on in **Settings > Preferences** and choose a school.

## Where the schools differ

| | Hanafi | Maliki | Shafi'i | Hanbali |
| --- | --- | --- | --- | --- |
| Nisab, gold / silver (g) | 87.48 / 612.36 | 85 / 595 | 85 / 595 | 85 / 595 |
| A dip below the nisab | Only losing everything breaks the year | Breaks the year | Breaks the year | Breaks the year |
| Debts | Reduce all wealth | Reduce cash only | Not deducted | Reduce all wealth |
| Worn jewellery | Counted | Exempt | Exempt | Exempt |
| Paying early | Any time | Last 30 days | Up to 365 days | Up to 730 days |

Money: 2.5% on a Hijri year (2.577% on a Gregorian year). Crops: 10% rain-fed, 7.5% mixed, 5% irrigated at a cost. Livestock: by the head-count tables. The full rules are in [docs/zakat.md](docs/zakat.md).

## The assistant

Off unless "Zakat assistant" is switched on. It answers from three tools, never from memory:

- `get_zakat_summary`: your own figures.
- `search_zakat_rules`: the v5 knowledge base, for your school only.
- `search_zakat_web`: only when the rules have no answer, with Google Search through Gemini. Its answers are labelled "web" and the user is told to verify them.

Every answer that used a Zakat tool ends with "Not a fatwa. Ask a qualified scholar." The app adds this, not the model.

## Getting started

Requirements: the Ruby version in `.ruby-version`, PostgreSQL (with pgvector for the assistant's rules search), and Redis.

```sh
cp .env.local.example .env.local
bin/setup
bin/dev
```

Visit http://localhost:3000, then turn Zakat on in **Settings > Preferences**.

For the assistant, set these in `.env.local`. No key is stored in the repository:

```sh
OPENAI_ACCESS_TOKEN=...
OPENAI_URI_BASE=https://generativelanguage.googleapis.com/v1beta/openai/
OPENAI_MODEL=...
EMBEDDING_URI_BASE=https://generativelanguage.googleapis.com/v1beta/openai/
EMBEDDING_MODEL=gemini-embedding-001
EMBEDDING_DIMENSIONS=3072
EMBEDDING_ACCESS_TOKEN=...
GEMINI_API_KEY=...
```

Then embed the knowledge base once:

```sh
bin/rails zakat:index_kb
```

Until it is indexed, the rules are searched by keywords.

## Running the tests

```sh
RAILS_ENV=test bin/rails db:setup
bin/rails tailwindcss:build
bin/rails test test/models/zakat test/models/assistant test/controllers/zakat_controller_test.rb test/controllers/zakat_planning_controller_test.rb test/controllers/zakat_flags_test.rb test/controllers/zakat_scholar_questions_controller_test.rb test/controllers/pages_controller_test.rb
```

`test/models/zakat/rules_vectors_test.rb` holds the worked examples of the v5 rules file. `.github/workflows/zakat.yml` runs the tests, rubocop and Brakeman on push.

## Documentation

- [docs/zakat.md](docs/zakat.md): what is counted, every school's rules, the year, livestock, crops, family, payments, sources, assumptions and known limitations.
- [docs/zakat/ZAKAT_INDIVIDUAL_RULES_EN_v5.md](docs/zakat/ZAKAT_INDIVIDUAL_RULES_EN_v5.md): the v5 rules file, with its sources and open questions.

## About Sure

This project is built on [Sure](https://github.com/we-promise/sure), a community fork of the archived [Maybe Finance](https://github.com/maybe-finance/maybe) app. It is **not affiliated with or endorsed by** Maybe Finance Inc. "Maybe" is a trademark of Maybe Finance Inc.; "Sure" refers to the community fork. For hosting and developing Sure itself, see its [Docker guide](docs/hosting/docker.md) and the [Sure repository](https://github.com/we-promise/sure).

## License

Distributed under the [AGPLv3 license](LICENSE), like Maybe and Sure.
