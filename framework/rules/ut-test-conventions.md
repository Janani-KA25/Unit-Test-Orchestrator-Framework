# Java Unit-Test Conventions

**Applies to:** All test files created by the agent.

**Purpose:** Define framework-neutral Java unit-test quality and naming rules.
Project-specific conventions discovered from existing tests take precedence when
they do not conflict with the guardrails.

## Quality Standards

- Follow the repository's configured static-analysis and quality-gate rules.
- Every test must verify observable behavior with a meaningful assertion or
  interaction verification.
- Keep unit tests deterministic, isolated, readable, and independently
  executable.
- Do not lower coverage targets or weaken assertions to make a run pass.

## Active DaVita SonarQube Unit-Test Rules

Generated tests must satisfy all extracted active rules below. The SonarQube
scan is authoritative when local guidance and scanner results differ.

- `java:S5841` (MINOR): AssertJ `allMatch` and `doesNotContain` assertions should also test for emptiness.
- `java:S5853` (MINOR): Consecutive AssertJ `assertThat` statements should be chained.
- `java:S5831` (MAJOR): AssertJ configuration should be applied.
- `java:S5833` (MAJOR): AssertJ methods setting assertion context should come before an assertion.
- `java:S3415` (MAJOR): Assertion arguments should be passed in the correct order.
- `java:S3658` (MINOR): Unit tests should throw exceptions appropriately.
- `java:S5838` (MINOR): Simplify chained AssertJ assertions to dedicated assertions.
- `java:S5958` (MAJOR): Do not use `assertThatThrownBy()` alone.
- `java:S2698` (MINOR): Test assertions should include messages.
- `java:S2699` (BLOCKER): Tests should include assertions.
- `java:S5776` (MAJOR): Do not mix JUnit `ExpectedException` testing with other assertions.
- `java:S5777` (MINOR): Avoid exception testing through the JUnit `@Test` annotation.
- `java:S5778` (MAJOR): Use one method invocation when testing runtime exceptions.
- `java:S5779` (CRITICAL): Do not use assertions inside a try block catching an `Error`.
- `java:S5783` (CRITICAL): Use one method invocation when testing checked exceptions.
- `java:S5785` (MAJOR): Simplify JUnit `assertTrue`/`assertFalse` to dedicated assertions.
- `java:S5786` (INFO): JUnit 5 test classes and methods should have default package visibility.
- `java:S2970` (BLOCKER): Assertions should be complete.
- `java:S5810` (MAJOR): JUnit 5 test classes and methods must not be silently ignored.
- `java:S5826` (CRITICAL): Annotate JUnit `setUp()` and `tearDown()` methods correctly.
- `java:S2701` (MINOR): Do not use literal boolean values or nulls in assertions.
- `java:S2924` (MINOR): Use JUnit rules where required by the configured test stack.
- `java:S1607` (MAJOR): Disabled tests must use the correct annotation and provide a rationale.
- `java:S2188` (BLOCKER): JUnit test cases should call required super methods.
- `java:S2186` (CRITICAL): Do not use JUnit assertions in `run` methods.
- `java:S2187` (BLOCKER): TestCase classes should contain tests.
- `java:S5790` (CRITICAL): Annotate JUnit 5 inner test classes with `@Nested`.
- `java:S5793` (INFO): Migrate JUnit 4 tests to JUnit 5 annotations.

## Testing Libraries

- Prefer the test framework already configured by the repository.
- Use JUnit 5 when the repository is configured for JUnit 5.
- Use the repository's configured assertion library; prefer fluent assertions
  when available.
- Use Mockito or the repository's configured mocking library for replaceable
  external collaborators.
- Use parameterized tests when they improve coverage without hiding intent.

## Test Scope

- Unit tests must not require live databases, network services, cloud services,
  message brokers, containers, or external processes.
- Use mocks, fakes, stubs, local fixtures, or temporary directories for external
  boundaries.
- Use application-context, slice, container, or integration tests only when
  the approved plan explicitly requires that test type.
- Do not introduce a new framework or test dependency without user approval.
- Do not use timing-dependent assertions, sleeps, shared mutable state, or test
  ordering.
- Do not use private reflection to bypass the production API.

## Test Class Names

- Place tests in the same package as the production class unless the project
  convention requires otherwise.
- Name new test classes after the production class with a `Test` suffix.
- If a suitable test class already exists, add coverage there only when the
  approved plan allows it; otherwise use a descriptive additional test class.
- Keep one primary production subject per test class.

## Test Method Names

- Use descriptive names that identify the method, condition, and expected
  result.
- Follow the naming style already used by the repository when it is consistent.
- Do not use meaningless names, numeric suffixes, or names that hide the
  behavior under test.

## Test Case Traceability

- Every generated test must map to an approved test-plan case ID.
- Place the case ID immediately before the test declaration.
- Parameterized tests must identify every plan case they implement.
- Do not create tests that are absent from the approved plan.

## Assertions and Exceptions

- Every test must contain at least one meaningful assertion or interaction
  verification.
- Assert exact behavior, meaningful state, or required interactions; avoid
  assertions that only prove an object is non-null.
- Use AssertJ `assertThat()` or JUnit assertions rather than bare boolean
  checks.
- Use the repository's standard exception assertion mechanism.
- Do not use `assertThatThrownBy()` without assertions about the exception.
- Keep exception tests focused on one exception assertion per test.
- Do not use broad try-catch blocks to hide failures.
- Do not leave empty catch blocks.

## Mocking and Collaborators

- Mock external boundaries and unstable collaborators, not the behavior being
  tested.
- Prefer interfaces or stable seams for mocks.
- Avoid static mocking, constructor mocking, and partial mocks unless the
  approved plan explicitly justifies them and the repository already supports
  them.
- Verify interactions only when they are part of the behavior contract.

## Test Data and Security

- Use synthetic, deterministic test data only.
- Never include real credentials, tokens, keys, personal data, customer data,
  or production payloads.
- Do not place secrets in source files, fixtures, logs, or test reports.

## Formatting

- Follow the repository's formatter and import ordering.
- Preserve the existing indentation and line-length conventions when they are
  consistent.
- Keep setup, execution, and assertions easy to distinguish.
- Keep test methods focused; extract helpers only when they improve clarity.

## Disabled Tests

- Do not disable a failing test merely to make the build pass.
- Use `@Disabled` only for a documented suspected production defect or an
  explicitly approved environmental limitation.
- Every disabled test must include a specific reason and a follow-up action.

## Completion Checklist

- [ ] The test file is under the repository's test-source directory.
- [ ] The test class and methods follow repository naming conventions.
- [ ] Every generated test maps to an approved plan case.
- [ ] Every test has a meaningful assertion or verification.
- [ ] Tests are isolated and deterministic.
- [ ] No production code was modified.
- [ ] No real external systems or sensitive data are used.
- [ ] No test was disabled without an approved reason.
