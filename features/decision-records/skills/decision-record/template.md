---
status: proposed
date: 2026-12-27
decision-makers:
revisit-when: totals need more than one currency
review-by: 2027-06-30
---
# Keep SQL out of the shop domain

## Context
What forces this decision? Two to four sentences.

## Options
- Repositories only: clear boundary, more classes.
- SQL in the domain: less code, hard to test.

## Decision
We will reach the database only through repositories.

## Consequences
What becomes easier, what becomes harder.
How sure we are: high, medium or low.

## Confirmation
How we check it: DesignRulesTest.noSql
