# Immutable state, state-driven Controllers, and connected views

The books screens run on a hand-rolled store (an `@MainActor @Observable` class, no dependencies) whose `AppState` is immutable: every property is a `let`, all the way down, and on each action the root reducer rebuilds the whole `AppState` from one `reducer(state:action:)` per sub-state, overloaded by state type and living next to it, with any other sub-state it reads passed in from the *previous* state so reducer order never matters. Side effects live in Controllers, modelled on the VerizonVideoPartnerSDK's VRM Controllers: the store knows only observers, the app's composition root registers one observer that calls each Controller's `process(with: state)`, and a Controller never sees actions; it reacts to pending requests recorded in state (each with an id from a counter in `AppState`, so reducers stay pure), fires each id once, injects its side effects as closures, and cancels its work when its request id stops being current, so cancelling is just an action that changes state. Views never touch the store: each screen takes a `Props` struct of display-ready data plus callbacks, built by a Connector view whose pure `props(state:dispatch:)` maps state and dispatch to Props.

## Considered Options

- **Post-reducer middleware** (our previous approach): feature middleware received each action with the state before and after the reducer, and called the application service. Dropped because effects were triggered by actions while their guards were inferred by diffing states, in-flight tasks and cancellation were hidden inside the middleware, and mutable `inout` reducers let any code change any sub-state.
- **Controllers that also receive the action**: dropped as middleware under another name; reacting only to requests in state makes every pending effect visible and testable as plain state.
- **Reducers returning effects** (`(inout State, Action) -> [Effect]`): rejected, as before, to keep effect code grouped per feature next to the service it calls.
- **The Composable Architecture**: rejected, as before, for its dependency weight and lock-in relative to the app's size.

## Consequences

- `dispatch` is synchronous and returns nothing; anything that must wait (pull to refresh, store tests) waits for the state to change.
- Actions dispatched while observers are being notified are queued, so every observer sees every state in order.
- Saves and deletes are never cancelled, so a late result still reaches the **Book list**.
