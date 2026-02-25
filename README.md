# mt5-ea-core-template

Production‑ready MQL5 EA template

## Goals

- **Risk % per trade** — position size calculated from balance/equity and SL distance
- **One trade per day** — at most one new trade per day (per symbol/magic)
- **ATR stop loss** — dynamic SL based on ATR
- **Break-even** — move SL to entry when price moves enough in profit
- **Trailing stop** — trail SL with price
- **Daily max loss** — stop opening new trades when daily loss exceeds a threshold
- **Max trades per day** — cap number of trades opened per day
- **Structured log file** — write structured CSV logs for debugging and audit

## Repository structure

```
mt5-ea-core-template/
├── README.md                 # This file + high-level usage
├── EACoreTemplate.mq5        # Main EA (OnInit / OnTick / OnDeinit)
├── Include/
│   ├── Logger.mqh            # Structured logging to file
│   ├── RiskManager.mqh       # Risk %, lot sizing, daily max loss
│   ├── TradeFilters.mqh      # One trade per day, max trades per day
│   ├── ATRStops.mqh          # ATR‑based SL/TP helpers
│   ├── Breakeven.mqh         # Break‑even logic (trigger + SL move)
│   └── TrailingStop.mqh      # Trailing stop logic
└── docs/
    └── TESTING_MT5.md        # Detailed testing guide for MT5
```

## EA execution flow

1. **OnInit**
   - Initialize `CTrade`, `CSymbolInfo`, ATR handle and MA handles (for the sample MA crossover strategy).
   - Initialize the logger (open CSV file).
   - Validate inputs (risk %, ATR period, magic, etc.).
   - Reset/load daily state if needed (trading date, daily PnL, counters).

2. **OnTick**
   - **Filters (`CTradeFilters`):**
     - If max trades per day reached → do not open new trades.
     - If “one trade per day” is enabled and one trade already opened today → do not open new trades.
     - If daily PnL exceeds daily max loss threshold → no new trades (only manage existing ones).
   - **Manage open positions (for each EA position):**
     - **Break-even:** when price has moved far enough in profit and SL is still behind, modify SL to entry (+ optional offset).
     - **Trailing:** when conditions are met, update SL using trailing rules without moving it against the position.
   - **Entry signal (strategy dependent):**
     - The included example uses a **MA crossover** signal.
     - **`CRiskManager`** computes lot size from risk % (and ATR SL distance if enabled).
     - **`CATRStops`** computes ATR‑based SL/TP.
     - EA opens Buy/Sell with those SL/TP values and logs all actions.

3. **OnDeinit**
   - Release indicator handles (ATR, MAs) and close the log file.

## Quick testing on MT5 (summary)

For a full, step‑by‑step guide see `docs/TESTING_MT5.md`. Short version:

1. **Strategy Tester (backtest)**
   - Open **View → Strategy Tester** (Ctrl+R).
   - Select **Expert:** `EACoreTemplate`.
   - Choose **Symbol** (e.g. EURUSD) and **Period** (M15 or H1).
   - Choose **Model:** “Every tick based on real ticks” or “1 minute OHLC”.
   - Set **Dates** (e.g. last 3–6 months) and **Deposit** (e.g. 10,000).
   - Adjust inputs: risk %, ATR period, break‑even, trailing, daily max loss, max trades/day, MA parameters.
   - Run, then inspect **Results / Graph / Backtest (Report) / Journal**.

2. **Demo account (forward test)**
   - Open a demo account.
   - Attach the EA to a chart (same symbol/timeframe you backtested).
   - Enable **Algo/Auto Trading** on the toolbar.
   - Watch the **Experts** and **Journal** tabs and compare to the CSV log.

3. **Structured log file**
   - `Logger.mqh` writes CSV to `MQL5/Files/EACore_<symbol>_<magic>.csv`.
   - Open it in Excel or any editor: each row is a single event (open/close/modify, BE, trail, errors, daily stats).
   - Columns include: time, symbol, event, ticket, price, SL, TP, lot, comment, extra.

## Quick checklist before delivering to a client

- [ ] Risk % → lot size matches balance/equity and SL distance.
- [ ] “One trade per day” and “max trades per day” behave correctly in the Strategy Tester.
- [ ] ATR SL (and TP if used) is correct for the symbol/digits, no invalid stops.
- [ ] Break‑even triggers once per trade and moves SL to the expected level.
- [ ] Trailing stop only moves SL in favor of the position and never against it.
- [ ] Daily max loss stops opening new trades but allows managing existing ones.
- [ ] Log file contains enough structured information for audit and debugging.

## License

Intended for learning and as a base template for simple EA jobs. Feel free to modify and extend. 
