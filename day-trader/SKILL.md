---
name: day-trader
description: Runs the 11 trader-* day-trading skills as one pipeline (scanner, news, entry, exit, timemachine, budget, risk, broker, alerts), checking each step's output file before the next. Use for "run my trading day", "start the day trader" or "walk me through a trade".
---

# day-trader: the coordinator

This skill runs no trading logic itself. It calls the eleven `trader-*` skills
in order, checks that each one wrote what the next one needs, and stops at the
first step that fails. Each skill keeps its own rules; read its SKILL.md
before running it.

All state lives in a `trader/` folder in the working directory. Each step
reads the file the step before it wrote, so the files are how the steps talk
to each other.

## Before the first run

1. Find Python: `python3 --version`. On Windows, use `py -3` (or `python`) instead
   of `python3` in every command the trader skills show. Python 3.8 or newer.
   Nothing needs to be installed with pip.
2. If `trader/config.json` is missing, copy `config.example.json` from the
   trader-budget skill folder to `trader/config.json`. Then ask the user for
   each limit in plain words: budget, max loss per trade, max daily loss,
   max trades per day, entry window and flat-by time. Also ask for their SEC
   name and email (`sec_user_agent`).
3. `"paper"` stays `true`. Never change it yourself. Going live is the user's
   own edit in their own file.
4. Run `trader-risk/check.py` once with no orders to confirm the config loads.
   A message saying the config has invalid limits means fix the config before
   anything else.

## The pipeline

| step | skill | run | must exist before moving on |
| --- | --- | --- | --- |
| 1 | trader-scanner | `scan.py daily` before the open, `scan.py orb` after 9:50 ET | `trader/watchlist.json` with at least 1 hit |
| 2 | trader-news | `news.py --tickers SYMBOL --hours 12` | the user has seen the headlines for the chosen symbol |
| 3 | trader-entry | `entry.py check SYMBOL --write` (or `watch`) | `trader/entry.json` with `"status": "triggered"` |
| 4 | trader-exit | `exit.py plan --write` | `trader/plan.json` with entry, stop and target, stop below entry |
| 5 | trader-timemachine | `timemachine.py run --write --until <flat_by>` | `trader/timemachine.json`, and the verdict told to the user word for word |
| 6 | trader-budget | `size.py --write` | `trader/orders.json` with a bracket order (stop-loss and take-profit) |
| 7 | trader-risk | `check.py` | exit code 0, PASS for the order |
| 8 | trader-broker | `ticket.py show`, one ticket, then `approve` with the user's exact reply | "Recorded your yes" from ticket.py |
| 9 | trader-alerts | `alerts.py add --from-plan`, then `check` every few minutes | stop, target and flat-by alerts listed |

trader-analyst (`facts.py SYMBOL`) and trader-pelosi (`ptr.py new --read`) are
research. Offer them, but nothing in the pipeline waits on them.

## Handing off between steps

- After each step, open the file it wrote and check the fields in the table
  above. Show the user the step's printed summary before moving on.
- The user picks the symbol at step 1. Never pick it for them.
- If a step refuses (no trigger, a stop too tight, budget says the plan is
  stale, risk BLOCK), stop. Tell the user the reason and the fix the skill
  gave, and do not continue to the next step.
- If anything changes after step 7 (quantity, stop, target, price), go back
  to step 7. trader-broker only accepts an order whose fingerprint passed
  trader-risk today.
- Repeat the Time Machine verdict as printed. Never turn "close to a coin
  flip" into a reason to trade.

## Hard stops

- No order goes to a broker tool unless all three hold: trader-risk passed
  this exact order today, the user typed an explicit yes for this one order
  and ticket.py recorded it, and the user clicked Allow once on Claude's own
  approval card. One order per yes.
- Never run step 8 from a scheduled task, a /loop or a background watch,
  because nobody is there to say yes. Scheduled runs stop at step 7 and report.
- Never ask for, read, store or repeat broker API keys. They live in the
  Claude Desktop config file or environment variables only.
- Say whether data is delayed. Yahoo bars and quotes are free, unofficial and
  can lag. They are never real time. The broker's price is the one that fills.
- No predictions or profit claims. Most people who day trade lose money.
  This is education and tooling, not financial advice.
- US stocks only, long side only. These skills don't cover Indian markets or
  other brokers (such as Dhan). Say so if asked.
