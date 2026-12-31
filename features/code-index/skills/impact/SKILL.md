---
name: impact
description: Find out who uses a Java class, across repositories. Use before changing or deleting a class that other modules or repositories may use.
---

# Who uses this class?

Run this before you change or delete shared code. A search in one repository isn't enough: other repositories use the class too, and some name it only in XML.

In the folder that holds the repositories, or any folder below it, run:

```
python "${CLAUDE_SKILL_DIR}/scripts/impact.py" com.acme.base.TextUtils
```

Give the full name of the class, with the package. On Linux, use `python3`. If the path above still shows a variable, put the folder of this file in its place. In a Droid plugin, that is `${DROID_PLUGIN_ROOT}/skills/impact`.

## Read the answer

- The second line counts the files that use the class, and the entries under "Can't tell". If your tool cut the answer off, write it to a file and read the rest, above all "Can't tell".
- Each line under "Used by" is a file that uses the class, or a test of one of its users. For such a test, the line can show the use of that user. Look at the files before you change the class. Run the tests that are listed.
- `through compiled code` means that the source never names the class, as in `a.getB().run()`. Look in that file for calls whose result has that type.
- A path that ends in `.class` has no Java source: it is generated code, code in another language such as Kotlin, or what is left of a deleted class until the next compile. Look at it, don't skip it.
- "Can't tell" is not "nobody". The answer may miss users. Name each entry and its reason to the user, and don't delete code because of such an answer.
- The line that starts with "Not looked for" names what the script doesn't search. Tell the user if it matters for your change, or search for it yourself.
- The last line says what to do next. If a listed class extends or implements the class, ask for that class too. A repository that was compiled against an older library is seen with that library.

Exit code 0 means that nothing is known to be missing. It does not mean that the answer is complete. Exit code 3 means that something is under "Can't tell".

## If the answer says to compile

The script reads the compiled classes in `target`. Run the command that the reason names, in that repository, and ask again:

- files that are not compiled since their last change: `mvn test-compile`
- class files that are damaged, or compiled with errors: `mvn clean test-compile`
- a contract, such as a WSDL, XSD, `.proto` or OpenAPI file, that is still named after `mvn test-compile`: `mvn package -DskipTests`

If you changed a shared library or module, install it first (`mvn install -DskipTests`), then run `mvn clean test-compile` in the repositories that use it, and in its own if other modules there use it. Otherwise they are still seen with the old version.

The script needs a `company.toml` in the folder that holds the repositories, with one `[[repo]]` and its `name` for each repository. If there is none, ask the user which repositories belong to it. Only the listed repositories are searched. List one that isn't on this PC too: the answer then names it under "Can't tell".
