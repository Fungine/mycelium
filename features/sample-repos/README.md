# Sample repositories

Tools for a large legacy estate (many Java, Maven and Spring repositories) need code to be tested on, and the real code can't be shared. So here are nine small, made-up Maven repositories with known, planted problems. Don't repair them: the tests of the tools expect them.

## What you need

- JDK 21, Maven 3.9 and Git on the `PATH`
- Python 3.11.5 or newer

The first build downloads a lot and takes a few minutes.

## Create and build them

Run this from the root of this repository.

Windows:

```powershell
py features/sample-repos/scripts/samples.py C:\Dev\samples
```

Linux:

```bash
python3 features/sample-repos/scripts/samples.py ~/samples
```

The script copies [the sources](repos) to the folder, turns each into a Git repository of its own and builds it. Exit code 0 means that each one built, or failed, as expected. Without a folder, it uses `sample repos` in the temp folder.

The samples are built into a local Maven repository of their own, `.m2` inside that folder, and never touch `~/.m2`. The setting for this is in the folder's `.mvn` and holds for every build in there. A clone somewhere else doesn't have it.

Running the script again replaces the sample repositories, so changes you made in them are lost. A folder that isn't empty and wasn't made by the script is refused.

| Option | What it does |
|---|---|
| `--only NAME ...` | Creates and builds only these repositories. They use what the others built before, so do a full run first |
| `--no-build` | Creates the repositories without building them |

## Use them in tests

Tests import `scripts/samples.py` as a module:

| Call | What it does |
|---|---|
| `samples.ensure()` | Returns the default folder. Builds it first if something is missing or out of date. Never change anything in there: it stops if somebody changed or added a file after a full run, puts deleted files back, and replaces every change after a partial or broken run |
| `samples.copy(folder)` | Makes a copy that you may change. What you install there stays there. Downloads are shared with the default folder |
| `samples.answer_key()` | Returns the answer key |

## The repositories

In build order:

| Repository | What it stands for |
|---|---|
| `bom-legacy` | An old version list, used as a parent, that also passes on plugin settings |
| `bom-platform` | A second, imported version list that disagrees with the old one |
| `util-base` | One big utils module |
| `util-spring` | A separate Spring helper library |
| `util-notify` | A library with its own XML contexts |
| `trading-api` | An API repository with generated code and a contract for outsiders |
| `trading-app` | An older web application on Tomcat, with XML and annotations |
| `orders-app` | A Spring Boot application that still loads an old XML file |
| `broken-lib` | A repository that doesn't build, so a check that has to compile it must say "can't tell" |

## The answer key

[answer-key.toml](answer-key.toml) says what is planted and what a correct tool must answer. Files are written as `repository/FileName`.

| Part | What it lists |
|---|---|
| `repo` | The repositories, and whether each one builds |
| `problem` | Each planted problem: its `id`, the file `at` under [repos](repos), and a `text` found in exactly one line of that file |
| `uses` | For some classes: who uses them and which tests a change touches. The comments there define each list |
| `spring` | Replaced beans, circular beans, and properties that are set in several places, read without Spring or never read |

## Limits

- Made-up code is tidier than real code. A tool that works here can still fail on the real thing.
- The first build must not run twice at the same time. Before you run several test suites side by side, run the command once without a folder, because the tests use that default folder.
