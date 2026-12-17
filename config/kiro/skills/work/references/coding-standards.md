Standards for code written in a worktree. Each rule names the pattern agents tend to produce and the shape to write instead. During self-review, check the diff against every rule.

## Frontend (TypeScript / React)

- **Discriminated union for state.** Model mutually exclusive states as one union, never as parallel booleans.
  ```ts
  type RequestState<T> =
    | { status: RequestStatus.Loading }
    | { status: RequestStatus.Error; error: Error }
    | { status: RequestStatus.Success; data: T };
  ```
- **Fail fast at the boundary.** Validate once where data enters (API client, route loader, adapter). Past that point the value exists and the code reads `user.profile.settings.theme` directly, so a data bug surfaces where it happens. Optional chaining with a `??` fallback belongs only where the type is genuinely optional.
- **Required in the domain, optional at the edges.** Make an attribute required unless the domain says it can be absent. Edge types (form input, API payload) may be optional, and the conversion into the domain type makes it required near instantiation.
- **`enum` for closed sets of values.** Write `enum`, not an `as const` object or string-literal union. A boolean flag that picks between modes becomes an `enum` too (`enum SortOrder { Ascending, Descending }`, not `isAscending`).
- **Declarative transforms, loops when clearer.** `.filter().map()` and `Object.fromEntries()` for simple transforms. A `for...of` when the alternative is several chained `.reduce()` calls or a nested callback.
- **Options object over positional parameters** once a function takes more than two parameters or any boolean/optional one.
- **Small components, logic in hooks.** A component renders. Data fetching, form validation and modal state live in hooks or sibling components. Split a file when it mixes those with long JSX.
- **Private fields:** `private readonly _field`.

## Paradigm: object-oriented where it fits

Put logic on the object that owns the data: a method, or a new object or pattern that makes sense. A top-level function that takes a model as its first argument is a method waiting for its class.

Prefer composition over inheritance.
### Cryptic idioms
Skip a compact idiom when a plain form does the same thing and reads at once.
- **Conditional spread** (`...(condition ? [value] : [])`, `...(condition ? { key: value } : {})`). Build the array or object first, then add the optional part with an `if`: `items.push(value)`, `if (value) options.key = value`.
### Smelly names and what to write instead

| Smell | Write instead |
| --- | --- |
| `validateX()`, `assertX()` | A Value Object whose constructor or factory rejects invalid input, so an instance is valid by construction. |
| `parseX()` | A static factory (`X.fromRaw(...)`) on the type it produces, or an Anti-Corruption Layer adapter at the boundary. |
| `normalizeX()` | A Value Object that normalizes in its constructor. |
| `processX()` | A Command with an `execute` method, or a domain method named after the business action. |
| `mapX()` | A `Mapper` class per model pair (`UserMapper`) at a layer boundary. Inside one layer, a method on the model (`user.toSummary()`). |
| `XLookup`, `XFinder`, `XReader` wrapping a repository (`RegionLookup`) | Put the query as a method on the repository itself (`regionRepository.findByCode(...)`). Do not add a class on top of a repository to read from it. |
| `XHelper`, `XUtils` | Move each function onto the object it serves, or a named object with one reason to exist. |
| `XManager`, `XOrchestrator` | Name the actual responsibility: a Mediator, Facade, Unit of Work, Command handler or Domain Service. |
| `XHandler` for several cases | One Strategy per case (`KillSwitchStrategy`) behind one interface. "Handler" implies a single use case. |
| `XConfig` | Treat as a gray zone: keep a config small, typed, read in one place, and injected. Reconsider when it grows flags that switch behaviour, since a Strategy or State fits that need. |

## Domain modeling

- **Value Object:** immutable, compared by value, valid on creation.
- **Aggregate and Aggregate Root:** one consistency boundary. Outside code reaches inner entities through the root, and a repository loads and saves a whole aggregate.
- **Domain events:** the aggregate records what happened (`OrderPlaced`), and subscribers react. Use them in place of one aggregate calling another.
- **Anti-Corruption Layer:** translate external or legacy models into domain models at the boundary. External shapes stay out of the domain.
- **Strangler Fig:** replace legacy behaviour behind a facade, route by route, instead of rewriting in one PR.

## Persistence
- **Repository owns its queries.** Reads and writes for an aggregate live on its repository. Never wrap a repository in a `SomethingLookup` or similar class that only forwards to it.
- **DAO when the project already uses it.** If the codebase has DAOs, move query building, key construction and persistence-model mapping into a DAO, and keep the repository as the domain-facing port that delegates to it. Do not introduce DAOs in a project that has none.
## Pattern vocabulary

Reach for these names when they fit, and pick one only when the problem calls for it:

- Creation: Factory, Builder, Prototype.
- Structure: Adapter, Facade, Wrapper, Proxy, Bridge, Composite.
- Behaviour: Strategy, State, Command, Visitor, Iterator, Memento, Mediator, Middleware (chain of responsibility).
- Architecture: Repository, Gateway (DDD / Hexagonal / Clean), Mapper, Unit of Work, CQRS, Dependency Injection, Provider/Context (React).
