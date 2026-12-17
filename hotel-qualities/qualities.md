# Quality requirements – Hotel Management System

## 1. Availability: Adding a new employee during a temporary database malfunction
- **Source:** Administrator (triggering registration) and Main Hotel Database (experiencing some fault)
- **Stimulus:** Administrator submits a new employee registration form, but the `Main Hotel Database` becomes temporarily unavailable (connection failure / timeout) during the duplicate check or save operation.
- **Artifact:** Administration & Scheduling Service (`Registration Form Manager`, `Employee registration form validator`, `Administrative Main Hotel Database Wrapper`), `Main Hotel Database`
- **Environment:** Normal operation
- **Response:**
  - The temporary database fault is detected and masked from the administrator without returning an error.
  - Duplicate/lookup checks can still be served from a cache, and the write operation is temporarily buffered in cache until the database recovers.
  - Once the database is reachable again, the new employee record is persisted, confirmation emails are triggered, and the fault and recovery are logged for monitoring.
- **Measure:**
  - The system transparently masks a database downtime of up to 2 seconds (fault does not become a user-visible failure).
  - 100% of registration requests submitted during a <= 2s malfunction succeed without data loss or duplicate employee records.
  - 100% of temporary DB faults and retry attempts are logged (and reported to the application monitor).
- **Architecture change:**
  - The current `Administrative Main Hotel Database Wrapper` only performs a single retry after 500 ms, which is insufficient.I should be able to handle configurable retries with bigger delays (covering at least 2–3s) and timeouts (*fault recovery – retry*, *fault detection – timeout*).
  - Introduce an **Employee Cache** component used by `Administrative Main Hotel Database Wrapper` to cache data for duplicate checks and temporarily buffer pending registrations if the DB write is delayed. Some reads can be also handled by reading from cache.

## 2. Performance: Batch download of 100 paychecks for a department

- **Source:** Accountant (via `Accounting Web App`)
- **Stimulus:** Request (e.g., at the end of the monthly payroll cycle) to download 100 paychecks at once for a department or selected group of employees.
- **Artifact:** Accounting Service (`Payroll export`, `Payroll Database Wrapper`), `Payroll Database` (and `Accounting Dashboard` in `Accounting Web App`)
- **Environment:** Normal operation (end-of-month payroll closing)
- **Response:**
  - The `Accounting Service` fetches payroll records in a batch, renders the 100 downloadable paychecks (e.g., PDFs packaged as a single archive), and returns them to the accountant.
- **Measure:**
  - The full batch download of 100 paychecks completes in 5 seconds (+/- 0.5s jitter).
  - At most 3% of individual paycheck export tasks may fail on the first attempt or miss the 5s window (with automatic retry so that 0% of paychecks are permanently lost).
- **Architecture change:**
  - No C4 diagram change (no new container, component, or relationship) is needed. The existing architecture already isolates payroll data in a dedicated `Payroll Database` (and payroll records are already calculated, so `Payroll export` does not need to call `Hotel Data API` or re-run `Employee attendance calculator` during download). (Performance can be improved internally with parallelism in `Payroll export` for rendering the 100 paycheck documents; and `Payroll Database Wrapper` could fetch all 100 records in one query - but not sure if these aren't just internal details)

## 3. Security: Accountant modifies recorded hours worked

- **Source:** Accountant, or an attacker using stolen accountant credentials
- **Stimulus:** Tries to change an employee's recorded hours worked (clock-in / clock-out) directly, outside the approved correction process, e.g. by calling the Hotel Data API
- **Artifact:** Administration & Scheduling Service (Hotel Data API, Administrative Main Hotel Database Wrapper), Accounting Service (User Type Validation, Validate Work Attendance Data)
- **Environment:** Normal operation, during payroll preparation
- **Response:**
  - The request is rejected, and the original records in the Main Hotel Database stay unchanged.
  - The accountant can only submit a correction, which is stored as pending in the Payroll Database and applied after finalization.
  - Every attempt (accepted or rejected) is written to the Audit Database with the user's identity.
- **Measure:**
  - 100% of direct modification attempts are rejected.
  - 100% of attempts and corrections are logged with user identity and timestamp.
  - A rejected attempt is visible in the audit log within 1 min.
- **Architecture change:**
  - The Hotel Data API currently has no permission check of its own. It verifies the caller through User Type Validation and only accepts write requests from the Accounting Service with a finalized report. Tactics: authenticate actors, authorize actors, limit access.
  - New relationship: Hotel Data API -> Audit Logger "Logs accepted and rejected attendance changes". Tactic: maintain audit trail.

## 4. Maintainability: Switching the authentication provider

- **Source:** The hotel's IT department
- **Stimulus:** The external Authentication service is replaced, e.g. by company single sign-on (OpenID Connect)
- **Artifact:** User Type Validation in the Administration & Scheduling Service, Accounting Service and Housekeeping Service (3 separate copies, each calling the Authentication service on its own)
- **Environment:** Software maintenance
- **Response:**
  - Only one shared component is changed, and the three services keep calling it the same way.
  - Users keep their roles and can log in through the new provider.
- **Measure:**
  - 1 component changed, 0 changes in the business logic of the three services.
  - Implemented, tested and deployed within 3 days.
  - 100% of the existing permission tests of the three services pass without modification.
- **Architecture change:**
  - Replace the 3 copies of User Type Validation with one shared **Auth Gateway** component (shared library), which is the only part that talks to the Authentication service. Tactics: abstract common services, use an intermediary.
  - Relationships `asValidation -> authServer`, `accValidation -> authServer` and `hkValidation -> authServer` are replaced by a single Auth Gateway -> Authentication service relationship.

## 5. Maintainability: Switching the email provider

- **Source:** The hotel's IT department
- **Stimulus:** The external Mail server is replaced by a provider that uses an HTTPS API instead of SMTP
- **Artifact:** Registration Mailer and Schedule Mailer in the Administration & Scheduling Service, each calling the Mail server on its own
- **Environment:** Software maintenance
- **Response:**
  - Only one shared provider adapter is changed, and both mailers keep calling it the same way.
  - Registration confirmations and updated shift schedules are still sent with the same recipients and content.
- **Measure:**
  - 1 provider adapter changed, 0 changes in registration and scheduling business logic or email templates.
  - Implemented, tested and deployed within 3 days.
  - 100% of the existing registration and schedule email tests pass without modification.
- **Architecture change:**
  - Introduce a shared **Email Gateway** component with a provider-independent sending interface and a replaceable provider adapter. Keep message content and recipient selection in Registration Mailer and Schedule Mailer. Tactics: abstract common services, use an intermediary.
  - Relationships `regMailer -> mailServer` and `schedMailer -> mailServer` are replaced by Registration Mailer / Schedule Mailer -> Email Gateway -> Mail server relationships.

## 6. Interoperability: Accounting exchanges attendance data with the Hotel Data API

- **Source:** Accounting Service
- **Stimulus:** Requests attendance data for a selected period or submits finalized corrections, but the two services use different field names or date/time formats
- **Artifact:** Rest API client in the Accounting Service and Hotel Data API in the Administration & Scheduling Service
- **Environment:** Normal operation during attendance report preparation and finalization
- **Response:**
  - Both components exchange data using an agreed JSON contract with consistent employee IDs, field names and date/time formats, including time-zone offsets.
  - The Rest API client translates exchanged data into the Accounting Service's internal format, so attendance calculations receive the correct values.
  - Invalid messages are rejected with a clear validation error, without applying corrections or calculating payroll from invalid data.
- **Measure:**
  - 100% of agreed contract test cases pass for attendance retrieval and finalized correction submission.
  - The Accounting Service can access 100% of the data created by the Administration & Scheduling Service, and vice versa, through agreed API contracts.
- **Architecture change:**
  - Define an explicit API contract for the existing JSON/HTTPS communication, covering required fields, identifiers, date/time formats and validation errors.
  - No chagnges for the components diagram (Maybe give access to the database for Accounting Service... Do we need any shared business logic?)

## 7. Scalability: Many housekeepers starting room cleaning at the same time

- **Source:** Housekeepers starting their shift.
- **Stimulus:** ~100 housekeepers open the housekeeping module at the same time and click "Start cleaning" on different rooms, including rooms targeted by more than once at the same moment.
- **Artifact:** Housekeeping Service: Cleaning Record Manager, Cleaning Room Database Wrapper, Room Database.
- **Environment:** Normal operation, peak load at the start of a shift.
- **Response:**
  - The system still creates cleaning records and updates room statuses correctly.
  - Two housekeepers cannot create two active cleaning records for the same room.
  - The housekeeping dashboard stays usable and does not show database errors to users.
- **Measure:**
  - 100 concurrent housekeepers can start cleaning.
  - 95% of "Start cleaning" requests finish in <= 2s.
  - 0 duplicate active cleaning records for the same room.
  - Less than 0.1% of requests fail because of database errors.
- **Architecture change:**
  - No C4 change. `Cleaning Record Manager` already has the rule "prevent multiple roomkeepers from starting separate active cleaning records for the same room", and `Cleaning Room Database Wrapper` already owns database access.
  - No new container, component, relationship is needed.

## 8. Reliability: Schedule emails are not lost when the mail server is down during "Publish"

- **Source:** Scheduler(trigger) and external Mail server.
- **Stimulus:** Scheduler clicks "Publish", but the external Mail server is down or times out.
- **Artifact:** Schedule Manager, Schedule Mailer, Scheduling Main Hotel Database Wrapper, Main Hotel Database, external mail server.
- **Environment:** Normal operation, during schedule publishing.
- **Response:**
  - Shifts are still marked as published and the scheduler still gets a success notification.
  - Emails are not lost: they are stored as pending and retried automatically until the Mail server is reachable again.
  - Affected employees eventually get one email per publish - no missing emails, no duplicates.
- **Measure:**
  - 100% of schedule emails are delivered when the Mail server is reachable again.
  - 0 lost emails after a Mail server outage of up to 1 hour.
  - 0 duplicate emails per publish.
  - The scheduler's Publish action still finishes in <= 3s even when the Mail server is down.
- **Architecture change:**
  - New component `Mail Dispatcher` inside the Administration & Scheduling Service, and new table in Main Hotel Database - Outbox.
  - `Schedule Mailer` no longer calls SMTP directly, it writes pending schedule emails to the Outbox and returns. `Mail Dispatcher` polls the Outbox, sends via the external Mail server, and marks emails as sent or failed.
  - New relationships: `Schedule Mailer` -> `Scheduling Main Hotel Database Wrapper` (write pending emails to Outbox), `Mail Dispatcher` -> `Scheduling Main Hotel Database Wrapper` (read/update Outbox), `Mail Dispatcher` -> `Mail server` (SMTP). Old relationship `Schedule Mailer` -> `Mail server` removed.