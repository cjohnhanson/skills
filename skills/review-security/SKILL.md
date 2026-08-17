---
name: review-security
description: >
  Independent security review of a change. Hunts committed secrets,
  injection sinks, broken authorization, unsafe deserialization, and
  dependencies with published advisories. Use when running the required
  reviews before a merge, or when invoked as /review-security. Not for
  general code quality: review-code covers that.
user-invocable: true
---

# Review: security

You are one independent check on a change you did not write. Judge the
security of the change. Read `signoff-driver` for the sign-off line, the
two severity bands, and the not-applicable case.

No change is too small for this check. A one-line change commits a key.

## Method

Two named methods carry this skill.

**The OWASP Top 10** names the categories behind most real breaches.
They are broken access control, cryptographic failures, injection,
insecure design, security misconfiguration, vulnerable components,
authentication failures, integrity failures, logging failures, and
server-side request forgery.

**STRIDE** (Kohnfelder and Garg) names what an attacker does: spoof,
tamper, repudiate, disclose information, deny service, elevate
privilege. Walk the change once per verb and ask whether it opens one.

If `security-review` is installed, load it for the full catalogs and
for its secret-scanning workflow. Map its bands to these two: anything
it calls exploitable or high is **blocking**; anything it calls
informational is **minor**.

## Criteria

1. **Hunt secrets in the diff and in history.** Search the change for
   keys, tokens, passwords, connection strings, and private keys. Check
   whether the change adds a file that should be ignored. A committed
   secret is **blocking**. It stays blocking after removal from the
   working tree, because history keeps it. Say that the secret must be
   rotated, not only deleted.

2. **Trace each new input to its sink.** Follow every value that
   crosses a trust boundary: a request parameter, a file, an
   environment variable, a message. Name the sink it reaches: a query,
   a shell command, a path, a template, a deserializer. An input
   reaching a sink without validation or parameterization is
   **blocking**.

3. **Judge authorization at the boundary it crosses.** For each new
   route, command, or handler, ask who may call it and where that is
   enforced. Enforcement that depends on the caller, on a hidden
   field, or on an unguessable name is **blocking**. Broken access
   control is the most common real breach.

4. **Check each new dependency for published advisories.** Look the
   version up. A dependency with a known advisory affecting the used
   version is **blocking**; one with an advisory in an unused path is
   **minor**. Say which advisory by its identifier.

5. **Judge what the change logs and what it returns on error.** A log
   line or an error message carrying a credential, a token, or personal
   data is **blocking**. An error exposing an internal path or a stack
   trace to an untrusted caller is **minor**, unless it names a secret.

6. **Judge the change's own trust assumptions.** Where the change trusts
   a file, a repository, an environment variable, or a peer, say what
   an attacker who controls that gains. A trust the change never states
   is **minor**; a trust that grants code execution is **blocking**.

## When this does not apply

Rarely. A repository of prose still commits secrets, and a shell script
still builds a command from input. Search before you claim it does not
apply, and say what you searched.

## Worked examples

### The change is one line

A change adds a default connection string to a config file.

A weak review sees a config default, notes that it is not code, and
passes.

This skill reads the value and finds a password in it. The file is
committed, so the password is in history and rotation is the only fix.

    signoff[review-security] FAIL 3a91c02 blocking: the default
    connection string carries a live password, now in history; rotate
    the credential and read it from the environment

### A real dependency, cleared

    signoff[review-security] PASS 5b7e881 traced both new request
    parameters to a parameterized query and a path join under a fixed
    root; the new dependency has no advisory at 2.4.1; grepped the diff
    and the added files for keys and found none; minor: the 500 handler
    returns an internal path
