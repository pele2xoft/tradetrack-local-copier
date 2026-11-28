# Compatibility and Broker Assumptions

## Supported baseline
- Windows 10/11 desktop; multiple locally installed MT5 terminals.
- MT5 terminals and MetaEditor from broker/MetaQuotes; MQL5 EAs compiled for current terminal build.
- One master and up to four follower accounts, including different brokers/servers and different account sizes.
- Hedging and netting margin modes, with stricter netting restrictions described in architecture.
- Market positions only in v1.0; no pending-order copying.

## Required account checks
At EA startup and reconnect, capture login, server, currency, margin mode, leverage, balance/equity, trade permissions, terminal connection and symbol capabilities. A changed login/server or account mode is a hard mismatch requiring operator rebind and reconciliation.

## Instrument support
Symbol names may differ; each mapping is explicit. Validate contract size, calculation mode, tick size/value, digits, volume min/max/step, stops/freeze levels, trade mode, allowed order/filling types, execution mode and sessions. CFD/metal/forex contract calculations vary by broker. Do not assume XAUUSD has identical contract size or tick value across accounts.

## Account-mode constraints
- Hedging: one logical allocation per source position.
- Netting: one aggregate position per symbol; v1.0 limits to one active copier source per symbol per follower and rejects external same-symbol exposure.

## Platform limitations
MT5 EAs execute only while the terminal and EA are running and the broker connection is available. Local file transport is same-machine IPC, not a reliable cross-device channel. The Android app is a later dashboard client, not a substitute for an always-running MT5 terminal. Mobile-origin manual trades on the master are detectable after they reach the connected master terminal; if the master terminal is offline, copier cannot react until it reconnects, and v1.0 does not backfill stale entries.

## Not guaranteed
Exact price, fill timing, slippage, spread, commissions, swap, execution availability, identical stop distance or identical profit/loss across brokers are not guaranteed. The copier can reject a trade where the follower broker cannot reproduce the requested risk/protection safely.
