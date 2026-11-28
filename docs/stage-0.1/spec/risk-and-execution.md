# Risk, Sizing and Execution Specification

## 1. Configuration model

Risk mode is configurable independently per follower:

1. `PERCENT_RISK`: calculate volume so estimated loss from entry to stop equals configured percentage of selected follower equity/balance.
2. `PROPORTIONAL`: scale master volume by follower/master reference capital ratio, then adjust for contract/tick economics and volume step.
3. `MULTIPLIER`: master volume × configured multiplier, with symbol contract adjustment where explicitly enabled.
4. `FIXED_LOT`: use configured lot size, subject to all limits.

The dashboard displays the chosen mode, its inputs, estimated monetary risk, percentage risk, margin estimate and final rounded volume before arming. Fixed/multiplier modes do not bypass hard risk caps.

## 2. Percentage-risk calculation

For follower account `f` and mapped symbol `s`:

- `risk_budget = selected_equity_or_balance × risk_percent / 100`.
- Determine candidate volume using follower-side entry and stop prices and `OrderCalcProfit` for 1.0 lot (or broker minimum unit) in the follower's account currency.
- `loss_per_lot = abs(calculated_profit_at_stop)`; include configured commission/slippage buffer.
- `raw_volume = risk_budget / (loss_per_lot + cost_buffer_per_lot)`.
- Round volume **down** to the broker volume step; clamp only downward to max volume and configured maximum.
- If rounded volume is below minimum, reject; do not round up to minimum.
- Recalculate expected loss using final volume; reject if above budget or hard cap.
- Run `OrderCheck`/margin checks and verify free margin threshold before submission.

No valid stop means percentage-risk mode rejects. For gap/slippage, actual loss can exceed estimated risk; SL does not guarantee a maximum loss.

## 3. Proportional sizing

`raw_volume = master_volume × (follower_reference_capital / master_reference_capital) × contract_adjustment`.
`contract_adjustment` is based on verified contract/tick economics for mapped instruments, not symbol text. Recalculate estimated stop loss and enforce the follower hard monetary and percentage risk ceilings. If no usable stop exists, proportional sizing is rejected unless a separately named, explicitly armed no-SL mode is added in a later version.

## 4. Multiplier and fixed lot

Multiplier: `master_volume × multiplier`, adjusted only using validated instrument economics and then rounded down. Fixed lot: configured follower lot. Both undergo the same symbol, margin, max volume, aggregate exposure, daily loss and hard risk checks. A risk profile is versioned; every command stores the exact profile revision used.

## 5. Global and per-account limits

Configurable controls: maximum risk per trade, maximum aggregate open risk, maximum daily realised + floating loss, maximum entries/day, maximum concurrent managed positions, maximum lot per symbol, maximum margin utilisation, allowed symbols, allowed trading sessions and spread/slippage ceiling. Defaults must be conservative and remain disarmed until user sets/approves them. Hard limits are evaluated on the follower, not inferred from master.

Prior user-discussed values ($20 standard risk, $25 hard per-trade cap, $40 daily loss cap, max two entries/day) are not silently applied. They may be entered later as a user-approved profile after account currencies and equity basis are confirmed.

## 6. Validation before any order

Reject if any of the following: terminal disconnected; account identity mismatch; account trade disabled; algo trading disabled; copier not READY; heartbeat/snapshot stale; event sequence gap; duplicate/expired command; symbol mapping absent/ambiguous; market closed; symbol disabled; volume invalid; stop invalid or too close; spread/slippage above configured limit; risk calculation unavailable; risk cap breached; margin check fails; unsupported filling mode; account mode conflict; existing external exposure conflicts with netting policy.

## 7. Execution state machine

`NEW → VALIDATING → SUBMITTED → ACCEPTED → POSITION_CONFIRMED → MAPPED → SYNCHRONISED`

Alternative terminal/intermediate states:
- `REJECTED`: known not executed, reason recorded.
- `PARTIALLY_FILLED`: actual partial volume recorded and remaining policy applied.
- `TIMEOUT_UNKNOWN`: request may have reached broker; no retry until reconciliation.
- `RECONCILIATION_REQUIRED`: mismatch between journal and broker inventory.
- `MANUAL_INTERVENTION`: cannot safely infer ownership/state.

A successful `OrderSend` call alone is not proof that the intended position exists. The EA waits for trade transaction/history/position confirmation and records actual ticket, identifier, volume, price and broker retcode. `PLACED` is not reported to the UI as “copied” until position confirmation.

## 8. Partial close and modification

Partial close is computed from confirmed current follower allocation and confirmed master remaining volume, not the initial volume alone. Normalize down to volume step; if residual would be below minimum, close full allocation or reject according to explicit profile policy. After every operation, reconcile actual position volume. SL/TP updates apply only to copier-managed allocations and must respect stops/freeze levels. For netting, use the one-active-source-per-symbol v1.0 restriction.
