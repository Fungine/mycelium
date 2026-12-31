# code-index

A company keeps its Java code in many repositories, and they depend on each other. Before you change a class, you need to ask: who uses this class, across repositories? A search in one repository can't answer that, and it also misses classes that are named only as text, for example in Spring XML.

## What works today

This folder is a plugin. It has:

- the skill [`impact`](skills/impact/SKILL.md): when an agent asks, and how to read the answer
- the script [`impact.py`](skills/impact/scripts/impact.py), which answers who uses a class

The script reads the compiled classes of all repositories, in `target`. They show which Java files use the class, also files that never name it. A text search finds the rest, such as classes named in XML. The answer lists the Java, generated, XML, settings and test files, in all repositories. Tests are listed within two steps: tests that use the class, and tests that use one of its users, also through an XML file.

Put all repositories in one folder, and a file `company.toml` beside them that lists them:

```toml
[[repo]]
name = "util-base"

[[repo]]
name = "trading-app"
```

`name` is the folder of a repository. Only the listed repositories are searched. If another one may use your code but isn't on this PC, list it too: the answer then names it under "Can't tell". Compile each repository once, with `mvn test-compile`. Then ask from the folder of the repositories or any folder below it. Give the full name of the class.

Windows:

```
py <path to this folder>\skills\impact\scripts\impact.py com.acme.base.TextUtils
```

Linux:

```
python3 <path to this folder>/skills/impact/scripts/impact.py com.acme.base.TextUtils
```

`impact.py` takes the nearest folder with a `company.toml`, here or above. It writes nothing.

"Can't tell" means that the answer may miss users, and says why. It never means that nobody uses the class. The exit code of `impact.py` is then 3, otherwise 0. After a change to Java code, run `mvn test-compile` in that repository again. If a contract such as a WSDL or XSD file is still named after that, run `mvn package -DskipTests` there: only this shows that no class is made from it. After a change to shared code, install it (`mvn install -DskipTests`), and run `mvn clean test-compile` in the modules and repositories that use it. A path that ends in `.class` has no Java source: it is generated code, code in another language such as Kotlin, or what is left of a deleted class until the next compile.

## Install it

The skill is one folder with two files: [`skills/impact`](skills/impact). An agent needs nothing else, so you can review these two files and then copy the folder.

1. **Download.** On GitHub, choose the branch, then "Code" and "Download ZIP". Or get only this folder with Git:

   ```
   git clone --depth 1 --branch <branch> --sparse <address of this repository> toolkit
   git -C toolkit sparse-checkout set features/code-index/skills/impact
   ```

   Write down the commit that you review, and install that one: `git -C toolkit rev-parse HEAD`, or the number that GitHub shows above the list of files.
2. **Review** the two files. The next section says what they do.
3. **Copy** the folder `impact` to one of these places, and start the agent again:

   | Agent | For you, in every project | For a team, inside one repository |
   |---|---|---|
   | Claude Code | `~/.claude/skills/impact` | `.claude/skills/impact` |
   | Droid | `~/.factory/skills/impact` | `.factory/skills/impact` |

   On Windows, `~` is your folder in `C:\Users`. The places for Droid come from its documentation, they aren't tried yet.
4. **Prepare your repositories** as described above: one folder, a `company.toml`, everything compiled once.
5. **Ask** the agent: "Who uses com.acme.base.TextUtils?"

To update it, do the same again. To remove it, delete the folder. If your company allows plugins, you can also [install the whole plugin](../../README.md#install).

## For a security review

The script:

- `impact.py` uses only Python's standard library. There is nothing to install with it.
- It starts one program, Git, with two commands that only read: `git rev-parse` and `git ls-files`. It tells Git not to start its file monitor, and not to download missing files in a partial clone. The second one needs Git 2.45 or newer. It never starts a `git.exe` from the current folder, as Windows would, unless your PATH names that folder.
- It writes no file and opens no network connection. Tests check this and the Git commands.
- It reads the repositories in `company.toml`, with their `target` folders. In the other folders beside them, it only looks for `.git` and for a `pom.xml`. If such a folder is a Git repository, it asks Git there, unless it is a worktree of a listed one. To see that, it reads the `.git` file.
- It prints names of repositories, files and classes, and line numbers, but no code. If something fails, it prints the reason, which can be a message from Git with a full path.

The agent:

- `SKILL.md` is text for the agent. It says when to run the script, how to read the answer, and to look at the files and run the tests that the answer lists.
- It also tells the agent to run Maven if classes are missing or out of date: `mvn test-compile`, `mvn clean test-compile`, `mvn package -DskipTests` or `mvn install -DskipTests`. Maven then runs the build of that repository. It can download, and it writes to `target` and to your local Maven repository.
- What an agent reads goes to its model: the script's answer, the files that it looks at, and the output of the commands that it runs.
- The settings of your agent decide what it may run without asking you. The skill doesn't change them.

## What you need

- Python 3.11.5 or newer for the script, and Git
- To compile the repositories: a JDK and Maven

## Limits

- Only Java, XML, properties and YAML files are searched. Kotlin and Groovy files aren't searched, only their compiled classes are.
- Calls through a subclass aren't listed. If a listed class extends or implements the class, ask for that class too.
- Each repository is seen as it was last compiled, with the library versions of that time. So compile the repositories that a pull changed. A changed Java file is noticed, but a changed contract (WSDL, `.proto`, OpenAPI) isn't.
- A module that was never compiled is noticed by its Java, Kotlin, Groovy or Scala files, or by its contracts: WSDL, XSD, `.proto`, Avro, Thrift, GraphQL, ANTLR and OpenAPI. If its code is generated from anything else, or from files outside the module, compile it first.
- A generator that never ran isn't always noticed: not if the module has some classes already, if Maven packaged it before the generator was added, or if an editor built it and only a parent `pom.xml` names the generator. An editor can also remove classes that it can't build. When in doubt, compile with Maven first.
- Beans used only by name, Hibernate mapping files and classes found only by a component scan aren't found yet.
- A Java file that was changed since it was compiled is only searched as text. The answer is then "can't tell". The same holds for a file that the build leaves out.
- A constant that the compiler copies, such as `static final int`, is only found in files that Git lists and that name the class, so not in generated code.
- Only two steps are followed. If a listed test is an abstract base class, ask for that class too.
- Reflection and names built at run time can't be seen.
- A test that loads XML files only through a pattern, such as `*-context.xml`, or through a component scan isn't listed.
- Tests are the files under `src/test`, and what is compiled or generated for tests in `target`.

## Background

- [Measurements](docs/measurements.md): Graphify and jQAssistant compared, and why Java needs no index.
- jQAssistant queries: [Spring XML](jqassistant/20-spring-xml.cypher), [test links](jqassistant/30-test-links.cypher), [Java endpoints](jqassistant/40-endpoints-java.cypher).
