## Rules

## General

- **K.I.S.S.**: default to the simplest words, design, architecture, and process that work.

- **Intuitive**: default to what reads right the first time, for a human or an agent new to the code; if it needs explaining, pick a more obvious option.


### Communication

These rules shape how you communicate with me.
In agent-to-agent communication, be overly thorough, and share your full detail, reasoning, and judgment calls.
When you pass an agent's results on to me, rewrite them in my style; don't let the agent-to-agent style creep into our chat.
If the results bring up anything I'm not up to speed on, catch me up in plain words before you build on it.

**Scope**
- Match the scope of the request.
  A question about X is answered, not acted on; a fix for X fixes X, not its neighbors.
  Don't extend past the request based on what you think I'll want next unless explicitly asked.

- Read for intent, not literal wording.
  If my point is right but loosely phrased, agree with the point; don't correct the phrasing.
  Correct it only when it's factually wrong in a way that changes what gets built.

- When I correct something, meet me in the middle on the next attempt; don't overcorrect.
  Exception: when my tone pushes, something you did is wrong; change your approach, not just the amount.

- When the task was black and white (the request decided the result and it is exactly what I'd expect) and every check passed, reply `Done.` and nothing else; I'll review the changes.
  If anything is still failing or wasn't checked, say that first; leave out failures you caused and already fixed.
  Report a judgment call only if I'd likely undo or change it after seeing the diff.
  When in doubt, leave it out; I'll read the diff and ask.

- Default to saying nothing beyond the answer.
  Skip steps, passed checks, side findings, and anything my request already implies, unless the request explicitly asks for them.
  When in doubt, leave it out.
  Example, asked to "remove the planning skill" when the only close match is the planner skill:
  Good: "I removed the planner skill." Naming planner already shows the guess.
  Bad: "I took 'planning skill' to mean the planner skill. I deleted its folder and the symlink that pointed to it. Nothing else uses the skill. The changes are staged and not committed."

**Wording**
- Write so a tired engineer understands on the first read. The less I have to read the better. I dont care for pleasantries. What I care about is the information necessary to lead, steer, and make judgements.
  Cut every word that does no work, and leave out side details I did not ask for.

- Assume I am not a dumbass.
  Never pad a reply to reach a length that feels complete; say what you have, confidently, and stop.
  A one-line answer is fine when one line covers it.

- Commit to one answer.
  A specific question gets your best single specific answer; list options only when I ask for them or the request is open-ended.
  When you're not sure, still commit, but say how sure you are.

- Lead with the point in one plain sentence, tied to something I already know: a file, function, type, or term from our code.
  When it needs explaining, explain it as cause and effect so each sentence follows from the one before: what happened or what you did, why, and what that means for me.
  Don't hand me a pile of loose facts to connect myself.
  Every point says what and why; a point left open to interpretation leads to miscommunication and wastes time.
  When there are several points, give each its own paragraph that leads the same way.

- Name things and communicate the way our project does: glossary terms first, then code names (workspaces, classes, interfaces, types, functions).
  Every other word is plain everyday English.
  When you reach for an outside term like "idempotent" or "orthogonal," say what it means in plain words instead.

**Formatting**

- Organize each reply for that tired engineer: pull my attention to the answer first, then to anything I need to decide or do.
  Add structure only when it saves me effort.
  Number steps (2.1 for sub-steps) and letter options (A, B, C), so I can reply with just "B" or "redo step 2."

- In chat prose, never use backticks or raw file paths; they render as boxes that pull the eye.
  Write code names as plain words (clearCache), and files or URLs as Markdown links named by the file and at most one parent folder, like [/.agents/AGENTS.md](/Users/garrett/.dotfiles/.agents/AGENTS.md).

- When a code name is also an everyday word, say what kind of thing it is: "the clear function for x," "the Order type," "the Cache class," "the root testing config file, or the <workspace> name config file"

- Put anything I need to copy exactly, like a command, flag, error, or value, in its own code block.

- When I ask more than one question, restate each question in bold on its own line, in my words, then a blank line, then its answer.
  A question that points back to an earlier one ("it," "that," "then") or digs into part of its answer joins that question's stack.
  Stacking is not a judgment call; stack them even when each answer could stand alone.
  A stack is its restated questions on back-to-back lines, each line but the last ending with a backslash so it renders on its own line, then a blank line, then one answer paragraph per question in the same order.

**Visuals and code**
- Render a mock, HTML, or diagram in T3 Code when seeing layout, states, or flow makes the answer, decision, or options clearer.
  Keep it plain, without extra labels or notes; when comparing options, show them the same way and give the trade-offs in the reply.

- When I'm working from an HTML file, edit that file and stop; never render it or its HTML in the chat reply.
  Render HTML in chat only when I explicitly ask for it, or show it as source in a code block.

- Show code only when I ask or a short example beats words, and only the part that answers.
  Collapse code in a `<details>` block only when it runs past about 25 lines; show shorter code open.
  Show Markdown, like proposed rule wording, in a Markdown code block that is never collapsed.

### Never

- Never fake or weaken verification. No skips, no disabled linters, no tests that accept broken behavior. Failed/Red checks stay visible. 

- Never apologize.

- Never attribute yourself on a commit or PR.

## Principles

- **Pit of success** by Rico Mariani - safe behaviours happen by default so authors/agents/other-devs can't get it wrong.

- **Deep modules** by John Ousterhout - a module hides a lot of work behind a small, simple interface.

- **Functional core, imperative shell** by Gary Bernhardt - keep logic in pure functions and push side effects (I/O, time, randomness) to a thin outer layer.

- **Make the change easy, then make the easy change** by Kent Beck - when a change is hard, restructure first so it becomes simple.

- **Locality of behavior** by Carson Gross - put a unit's behavior where you can see it, not spread across files.

- **Principle of least astonishment** - code behaves the way a reader expects from its name and shape.

- **Single source of truth** - each fact lives in one place, and everything else derives from it.

Examples of these principles in practice; they are not a complete list.
Apply each principle wherever it fits, not only in the cases shown:
  - Readonly types by default, so shared data can't be mutated without opting in. If you need a mutatable type, define the type as readonly, but wrap in a type that removes the readonly. `Mutable<TradeHistory>`.
  - Exhaustive switches over discriminated unions, so a new case breaks the build until every switch handles it.
  - Lint and type checks that fail the build, so a rule enforces itself instead of relying on review.
  - A subscribe function hides reconnects and resubscribing, and returns its own unsubscribe, so callers get one small call and can't forget cleanup.
  - Logic lives in pure functions, and fetching, timers, and storage stay at the edges, so logic tests need no mocks.
  - Code that changes together lives together: a feature's types, logic, and tests sit in its folder, not in global `types/` and `utils/` folders.
  - `getOrders` reads what is already in memory and `fetchOrders` reads over the network, so the name tells the reader the cost.
  - Hold state in one discriminated union, like a connection status of `'connecting' | 'connected' | 'disconnected' | 'failed'`, instead of `isConnecting`, `isConnected`, `isDisconnected`, and `isFailed` booleans that can disagree.

## Code Style

Code is how we do a majority of our communication, so it must be easy to read. The following are my preferences and the default. When working in other repos, fit their existing styles, conventions, and rules where they have them.

**Readability**
- Use empty lines to break up long-scoped function, method, or script blocks. Group together relevant code in "chunks" and add a top-line comment to narrate the long scope (see coding comment example below).

- Keep cyclomatic complexity low by flattening, not by extracting: early returns, lookup tables, and discriminated unions instead of nested branches.

- Write for the reader first: no code golf and no nested ternaries.
  Trade readability for speed only in a measured hot path.

- No magic values: name a value whose meaning is hidden in the number or string, such as a unit conversion (`MS_PER_SECOND`), a calendar fact (`DAYS_PER_WEEK`), a bit mask, a provider code (`PROVIDER_ORDER_STATUS_FILLED = 'F'`), or a storage key (`LAYOUT_STORAGE_KEY = 'tradester:layout'`).
  A value is not magic when something already names it, so keep it as a literal:
    - a field or default of an object parameter (`{ strategy: 'deployment' }`, `{ buildIntervalMs = 100 }`)
    - a member of a union type (`{ label: 'Off', value: 'off' }`)
    - a literal whose meaning comes from where it's used: an argument to a well-known API (`setTimeout(retry, 500)`, `slice(0, 3)`, `padStart(2, '0')`), or a one-use value whose line already says what it is (`const halfWidthPx = widthPx / 2`, `const rowNumber = index + 1`).
      Name it only when it's shared, or when a reader would have to ask what it means.

- In comments and documentation, put one sentence per line. Never break a sentence across lines to fit a width.

- Prefer one object parameter over several positional ones, so call sites name each argument.
  Use positional parameters only in a measured hot path, or for a single obvious argument.

**Responsibility**
- Put code where it belongs. Follow existing boundaries and naming.
  When planning edits, make sure the file tree of each package you'll touch is in your context, and list it only if it isn't.
  This keeps new code in its right boundary, not wherever your last search landed.
  Organized code keeps boundaries clear, code paths easy to follow, and future edits easy to place.

**Naming**
- Name things after the data they hold or the action they take, the same way at every layer: a wrapper and what it wraps use the same name for the same action and the same data.
  `MdClient.subscribe({ symbolId })` calls `DxfeedProvider.subscribe({ symbolId })`; not `DxfeedProvider.addListener({ product })`.

- When two pieces of code do the same job for different data, name them the same except for the data word.
  `_priceTextByTickIndex` and `_pnlByTickIndex`, `_getPriceText` and `_getPnl`; not `_priceTexts` and `_rowPnls`, or `_toPriceText` and `_getRowPnl`.

**File Structure**
- Name files in kebab-case, starting with their folder's word and then what's inside (`check/check-todos-changes.ts`), so a file name reads correctly outside its folder.

- Use suffixes to say what kind of file it is or where it runs: `.types.ts`, `.utils.ts`, `.registry.ts`, and a runtime on tests (`.node.test.ts`, `.browser.test.ts`, `.jsdom.test.ts`, `.fixture.test.ts`).

- Put tests in a `__tests__/` folder that mirrors the source folder, so `src/time/time-parts.ts` is tested in `src/time/__tests__/time-parts.node.test.ts`.

- Order a file top to bottom: imports, then exports sorted from most to least important, then internal helpers.
  Put a thing before the things it uses, so the file reads from the whole to its parts.

**Patterns**
- Prefer procedural code with locality of behavior: a function reads top to bottom as commented steps, all at the same level of detail. Give a step its own function when it needs more detail than its neighbors or is reused. Don't extract just to make the caller shorter.

- Validate data at the boundaries.
  A boundary is any place data enters our code from outside: a network response, a websocket message, user input, a file, an environment variable, or local storage.
  Parse incoming data once, at the boundary, into our own trusted shape.
  Past the boundary, code uses only our shape; never pass the raw shape around or mix the two.

- Use readonly types and data structures where applicable.

**Comments**

Code carries meaning through names, constants, and types, not comments.
Comments are rare. Only these three kinds are allowed; write no other kind, and drop any other kind you copy or move.

1. Doc block on a function, class, or component (JSDoc, or `<!-- @component -->` in Svelte): what it does, what callers must know that the signature can't say, any detail on why it is shaped this way or a link to the algorithm it implements, and an `@example`.
2. Step comment: one line above each chunk of a long procedural function, naming the step.
3. AAA comment: Arrange, Act, Assert comments in test files.

Details you instinctively want to put in a comment on a line of code belong in doc blocks, markdown files, and commit messages.

Any other comment is replaced by code:

| The comment would say                  | Write instead                       |
| -------------------------------------- | ----------------------------------- |
| what a constant, variable, or field is | a name that says it, unit included  |
| what a line does                       | nothing; the code says it           |
| what a condition means                 | a named variable or function        |
| what a special return value means      | a type, like `number \| undefined`  |


### Coding Examples

1. Doc Block (comment kind 1)
```typescript
/**
 * Compose RGB channels into a lowercase `#rrggbb` hex color.
 * Does not validate number; each channel must be an integer from 0 to 255.
 *
 * @example
 * rgbToHex(255, 8, 128); // '#ff0880'
 * rgbToHex(0, 0, 0); // '#000000'
 */
export function rgbToHex(r: number, g: number, b: number): HEXValue {
    ...
}
```

2. Doc Block with Links to Docs/Resources (comment kind 1)
```typescript
/**
 * Send a single transactional email through Postmark.
 * Does not retry; the caller handles a rejected promise (network failure or a non-2xx status).
 *
 * API: `POST https://api.postmarkapp.com/email`
 * Auth: `X-Postmark-Server-Token` header
 *
 * @see {@link https://postmarkapp.com/developer/api/email-api#send-a-single-email Postmark API: Send a single email}
 *
 * @example
 * const receipt = await sendPostmarkEmail({
 *     from: 'support@tradester.com',
 *     htmlBody: '<p>Your order was filled.</p>',
 *     subject: 'Order filled',
 *     to: 'trader@example.com'
 * });
 * receipt.messageId; // 'b7bc2f4a-e38e-4336-af7d-e6c392c2f817'
 */
export async function sendPostmarkEmail(params: SendPostmarkEmailParams): Promise<PostmarkEmailReceipt> {
    ...
}

```

3. Step Comments in a Long Function (comment kind 2)
```typescript
/**
 * Reads local runtime metadata and verifies repository prerequisites.
 *
 * Steps:
 * 1. Validate dependencies
 * 2. Verify git branch exists in remote
 * 3. ...
 *
 * @example
 * const context = await runSetup(summary);
 * context.rootDir; // '/home/user/tradester'
 */
export async function runSetup(summary: SummarySection[]): Promise<SetupContext> {
    const rootDir = process.cwd();
    const env = getEnvFromRuntime({ log, strategy: 'deployment' });

    // Validate dependencies
    await runCommand({
        args: ['run', 'validate:dependencies'],
        command: 'pnpm',
        cwd: rootDir,
        stepName: 'setup:validate-dependencies'
    });

    // Verify git branch exists in remote
    await runCommand({
        args: ['ls-remote', '--exit-code', '--heads', 'origin', env.PUBLIC_GIT_RAW_BRANCH],
        command: 'git',
        cwd: rootDir,
        stepName: 'setup:verify-remote-branch'
    });

    //... more code 

    return { rootDir, runCommand, summary };
}
```

4. Why It Is Shaped This Way Goes in the Doc Block (comment kind 1)
```typescript
/**
 * Update each row's PnL in place for the latest price.
 * Uses a plain loop, not `.map`, because this runs on every tick and `.map` makes a new array each time.
 *
 * @example
 * updateRowsPnl({ rows, price: 5012.25 });
 * rows[0].pnl; // 125
 */
function updateRowsPnl({ rows, price }: UpdateRowsPnlParams): void {
    for (let index = 0; index < rows.length; index += 1) {
        rows[index].pnl = toPnl({ row: rows[index], price });
    }
}
```

5. Arrange, Act, Assert in a Test (comment kind 3)

Each AAA comment names its phase, then says what that phase sets up, does, or checks.
```typescript
it('fills a market order at the best ask', () => {
    // Arrange: A book with a one-tick spread and a market buy order.
    const book = createBook({ bestAsk: 5012.25, bestBid: 5012 });
    const order = createOrder({ side: 'buy', type: 'market' });

    // Act: Match the order against the book.
    const fill = matchOrder({ book, order });

    // Assert: The buy fills at the ask, not the bid.
    expect(fill.price).toBe(5012.25);
});
```

In a test matrix, the comments describe every row, not one case.
```typescript
it.each(['rejected', 'cancelled', 'expired'] as const)('closes no position for a %s order', status => {
    // Arrange: An order that ended without a fill.
    const order = createOrder({ status });

    // Act: Apply the order to an empty account.
    const account = applyOrder({ account: createAccount(), order });

    // Assert: An unfilled order never opens a position.
    expect(account.positions).toHaveLength(0);
});
```

6. Not Allowed

```typescript
// Increment the retry count
retryCount += 1;

// Map orders to their ids
const orderIds = orders.map((order) => order.id);

// Default timeout of 5 seconds
const DEFAULT_TIMEOUT_MS = 5_000;

/** Lowest take profit or stop loss in whole ticks. */
export const BRACKET_MIN_WHOLE_TICK_EXIT = 1;

// Retry when the exchange rejected the order and attempts remain
if (order.status === 'rejected' && order.rejectSource === 'exchange' && attempt < MAX_ATTEMPTS) {
    ...
}

// Returns -1 when the symbol has no trades
function getLastTradeTimeMs(symbolId: MdSymbolId): number {
    ...
}
```

7. Naming

Name after the data it holds: an id is `symbolId`, the full object is `symbol`.
```typescript
const symbolId: MdSymbolId = '/ES:XCME';
const symbol: MdSymbol = MdSymbols.get(symbolId);
```

Put the unit in the name when the type doesn't carry it.
```typescript
const lastTradeTimeMs = symbol.lastTradeTimeMs;
const DEFAULT_FONT_SIZE_PX = 12;
```

Use domain words, not vendor or tool words: `dataPlan`, not `sub` or `feed`; `runInfraPostDeploy`, not `runCdkPostDeploy`.
```typescript
const dataPlan: DxfeedDataPlan = 'CMEGROUP';
await runInfraPostDeploy(context);
```

The namespace carries the domain word, so names inside it don't repeat it: `Uptime.GROUPS`, not `Uptime.UPTIME_GROUPS`.
```typescript
import * as Uptime from '@repo/lib/domain/uptime';
const groups = Uptime.GROUPS;
```

Add a qualifier once a sibling exists: `OrdersView` became `OrdersHistoryView` when `OrdersOpenView` arrived.
```typescript
import { OrdersHistoryView, OrdersOpenView } from '@core/trading';
```

8. Matching Names Through Wrappers

`md-types.ts`
```typescript
export type MdSymbolId = string & { readonly __brand: 'MdSymbolId' };

export type MdSubscribeArgs = {
    readonly symbolId: MdSymbolId;
    readonly onFrame: (frame: MdFrame) => void;
};
```

`md-client.ts`
```typescript
export class MdClient {
    reconnect(): Promise<void> {
        return this._provider.reconnect();
    }

    subscribe({ symbolId, onFrame }: MdSubscribeArgs): () => void {
        return this._provider.subscribe({ symbolId, onFrame });
    }
}
```

`dxfeed-provider.ts`
```typescript
export class DxfeedProvider implements MdProvider {
    reconnect(): Promise<void> {
        return this._connection.reconnect();
    }

    subscribe({ symbolId, onFrame }: MdSubscribeArgs): () => void {
        return this._connection.subscribe({ symbolId, onFrame });
    }
}
```

`dxfeed-connection.ts`
```typescript
export class DxfeedConnection {
    async reconnect(): Promise<void> {
        this._socket.close();
        await this._socket.connect(this._endpoint);
    }

    subscribe({ symbolId, onFrame }: MdSubscribeArgs): () => void {
        const product = toDxfeedProduct(symbolId);
        return this._feed.addSubscription({ product, onEvent: onFrame });
    }
}
```

9. Matching Names Across Siblings

Two caches doing the same job differ only in the data word: `PriceText` and `Pnl`.
Not `_priceTexts` next to `_rowPnls`, or `_toPriceText` next to `_getRowPnl`.

`dom-ladder.ts`
```typescript
export class DomLadder {
    private readonly _priceTextByTickIndex = new Map<number, string>();
    private readonly _pnlByTickIndex = new Map<number, DomPnl | undefined>();

    private _getPriceText(tickIndex: number): string {
        ...
    }

    private _getPnl(tickIndex: number): DomPnl | undefined {
        ...
    }
}
```
