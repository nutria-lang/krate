# Krate

<p align="center">
  <img src="assets/krate-mascot.svg" width="224" height="179" alt="A smiling banded snake curled around a crate with a terminal prompt">
</p>

Krate is a CLI parsing library written in Nutria. Give it a command spec and an
argument list. It returns parsed data, generated help, or a structured usage
error. It never reads configuration, writes output, exits, or invokes a handler.

[Krate documentation](https://nutria-lang.github.io/krate/)

## Try it

Requires [Nutria v0.49.0](https://github.com/nutria-lang/nutriac/releases/tag/v0.49.0)
or later for the canonical `record`, `return`, and `fun Type::Method` syntax.
CI checks and formatting use [Nutria v0.50.0](https://github.com/nutria-lang/nutriac/releases/tag/v0.50.0).
From this checkout:

~~~sh
nutria main.nutria --help
nutria main.nutria scan a.yml --format json b.yml -l 2
nutria main.nutria explain RULE-1
scripts/example.sh summarize --limit=2 notes.txt
scripts/check.sh
~~~

The examples only show dispatch and parsed values; they don't open files.
The `audit` example explicitly uses `cli.Fail` for bad input, so the Nutria CLI
prints a diagnostic and exits with status 1. Krate doesn't choose exit codes.

## Use it in an app

Copy the `krate/` package beside your entry script and `import krate`. Define a
`krate.Command` record with a name, summary, flags, and positional slots. Use
`krate.Single(command)` for a standalone tool, or
`krate.Group(name, summary, commands)` for one level of subcommands. Call
`krate.Parse(app, cli.Args())` in your entry point, or pass a list of strings in tests.
Pass only the caller's arguments, not the executable or script name.

`Parse` returns an `Outcome`:

- `OutcomeKind.Parsed`: read `invocation.command`, `values`, `supplied`, and
  `arguments`. Keys in `values` and `supplied` are long flag names without
  dashes. `supplied` contains only explicitly supplied flags; use
  `dict.Get(invocation.supplied, "limit", false)` to test presence.
- `OutcomeKind.Help`: print `help` if you want it on stdout.
- `OutcomeKind.UsageError`: `code`, `index`, and `message`. Use the code for
  program logic. The index is zero-based into the original list, or `-1`
  if no token is responsible.

### Parsing rules

- Long flags match exactly and accept `--name value` or `--name=value`.
  A declared short alias takes the form `-n value`. No bundling, attached short
  values, flag inheritance, or abbreviation; duplicate spellings of the
  same flag fail.
- Strings preserve empty values. Integers use Nutria's decimal grammar.
  A negative integer can follow its flag; attach dash-leading strings using
  the long `=` form. Boolean switches take no value and are false if absent,
  unless explicitly given a different default. `WithDefault(value)` takes a
  literal of the flag's type; `Required()` requires presence and can't be
  combined with a default. Absent value flags without defaults are null.
- Flags can appear before or after positionals, until `--`. After that, tokens
  are literal positionals. A lone `-` is positional even without `--`.
- Positional slots are named strings, with required slots before optional
  ones. The final slot can instead collect a list of remaining strings.
  If that slot is required, it needs at least one value.
- `-h` and `--help` skip missing required inputs, not malformed supplied
  inputs. Help does not run handlers or apply application-specific validation.
  A group has only these two root flags. Its command names and
  the selected command's schema are validated before dispatch; testing
  each command via `--help` also checks its declaration.
- The library assumes command records in the spec and Strings in argv.
  It does not bypass Nutria's native execution or input limits.

## Scope

This prototype has no runtime dependencies outside stock Nutria. Nested
commands, inherited flags, shell completion, config discovery, and automatic
dispatch are intentionally out of scope.


### Local benchmark

Apple M1, Nutria v0.34.3, median of seven alternating in-process benchmark
runs (one Go scheduler thread). The timing starts after the interpreter
loads the package and the app and argv are built. It includes command
validation and flag lookup construction, but not CLI startup or dispatch.

| Audit parse workload | Time | Billed steps | Allocations |
| --- | ---: | ---: | ---: |
| 2 files, separated flag values | 60 µs | 1,999 | 102 |
| 2 files, one inline `--format=json` | 69 µs | 2,025 | 206 |
| 128 files | 267 µs | 8,047 | 360 |
| 1,018 files (1,024 argv tokens) | 1.75 ms | 50,767 | 4,704 |

The last workload used 5,735 allocations and 60,927 steps in the first
prototype. The current prototype avoids making a temporary tuple for each
positional and reuses the collected list when it belongs entirely to
the rest slot. In separate process measurements the two-file CLI run
took 7.2 ms, versus 6.4 ms for a Hello World control (24 alternating
samples each, with the filesystem already warm).
