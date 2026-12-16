# Quality requirements – Hotel Management System

1. availability - adding new employee - db mulfunction - 2s downtime (add cache + retry)
2. performance - manager downloads 100 paychecks for `n` department/employees and it finishes in +/-5s - max loss 3%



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
