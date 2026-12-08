# Changes in this fork

This is a fork of [Jakeschincariol/day-trader-skill](https://github.com/Jakeschincariol/day-trader-skill)
at commit `3d0f4ef` (20 Oct 2026), MIT licensed. Everything below is added on top of that commit;
the original skills are otherwise unchanged.

## Fixed: a bad limit in the config no longer switches the limit off

`trader-risk/check.py` read every limit with a "number or nothing" helper. A limit typed as text,
for example `"max_loss_per_trade_usd": "fifty"`, came back as nothing, and the check for it was
skipped without a word. A yes/no flag written in quotes, such as `"allow_short": "false"`, was read
as on.

Now the risk check validates the config first:

- A limit that is text, or negative, stops the check with a plain message, and nothing is checked.
- A yes/no flag that is not `true` or `false` stops the check the same way.
- A budget that is not a positive number stops the check.
- A limit set to `0` or `null` is still allowed (it means that check is off), but every risk report
  now prints a warning naming it.

Six tests cover this in `tests/test_risk.py` (class `ConfigValidation`).

## Added

- `day-trader/SKILL.md`: a coordinator skill. It runs scanner, news, entry, exit, timemachine,
  budget, risk, broker and alerts in order, checks the file each step writes before the next one
  starts, and stops at the first refusal. It never runs the broker step from a scheduled task.
- `install-day-trader.ps1`: a Windows installer for Claude Code. It finds Python 3.8+, unpacks the
  `.skill` files into `%USERPROFILE%\.claude\skills` (or `.claude\skills` of the current folder with
  `-Project`), compiles every script to check it, and writes a starter `trader\config.json` with
  paper trading on.
- `tests/test_repo.py` now expects the coordinator and these two files at the root.

## Tests

```
python3 -m unittest discover -s tests
```

321 tests, all passing: the 315 from the original commit plus the 6 above.

## Limits that still apply

- US stocks only, long only. Indian markets and brokers such as Dhan or Upstox are not supported.
- Market data is free and delayed (Yahoo Finance's unofficial endpoints), never real time.
- Paper trading is the default. Nothing here places an order without three checks: a risk PASS for
  that exact order, an explicit yes in the chat, and the Allow once card in Claude.
- Not financial advice. Most people who day trade lose money.
