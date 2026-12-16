## Assignment of responsibilities

This section maps each responsibility from the feature breakdowns to the container and component that owns it. The source is `Modules.md` in the repository root.

### Shared components

*User Type Validation* and *Audit Logger* are needed by every vertical. Each backend service (Administration & Scheduling Service, Accounting Service, Housekeeping Service) has its own instance, so the services don't depend on each other at runtime.

#### User Type Validation
- Authenticate accountant
- Authenticate roomkeeper
- Authenticate scheduler
- Authenticate administrator
- Identity and role come from the external *Authentication service*

#### Audit Logger
- Store accountant audit log
- Store roomkeeper audit log
- Record shift edit and publish action
- Record registration event
- All records are written to the *Audit Database*

---

### Administration & Scheduling Web App

![](embed:AdminSchedulingAppComponents)

#### Administrative Dashboard
- Display registration form
- Highlight invalid fields

#### Scheduler Dashboard
- Display calendar
- Display shift form
- Display publish button

### Administration & Scheduling Service

![](embed:AdminSchedulingComponents)

#### Registration Form Manager
- Send registration audit to log
- Send email of confirmed registration
- Send new employee record to database

#### Employee registration form validator
- Validate mandatory fields
- Validate formatting
- Check duplicate employees

#### Registration Mailer
- Send registration email to employee
- Retrieve data from Main Database

#### Administrative Main Hotel Database Wrapper
- Retrieve employee positions and availability
- Store and retrieve employee information from registration form

#### Schedule validator
- Validate shift data (new shift and collision)
- Check employee required position
- Check employee availability
- Check law restrictions

#### Schedule Manager
- Manage the shift scheduling process
- Determine employees affected by unpublished schedules

#### Schedule Mailer
- Email the updated employee schedule (every time Publish is clicked)

#### Scheduling Main Hotel Database Wrapper
- Store shift data
- Retrieve employee positions and availability
- Store employee assignments
- Store shift publication status

#### Hotel Data API
- Retrieve active employees
- Retrieve employee work data (shifts, attendance, illness, vacation) for the Accounting Service
- Accept finalized attendance corrections

---

### Accounting Web App

![](embed:AccountingAppComponents)

#### Accounting Dashboard
- Display attendance reports
- Flag inconsistencies

### Accounting Service

![](embed:AccountingServiceComponents)

#### Validate Work Attendance Data
- Detect overlapping shifts
- Detect missing clock-in / clock-out times
- Detect unapproved overtime
- Detect missing tax or billing details
- Validate requested work period

#### Employee attendance calculator
- Aggregate work data for each employee: total worked hours, overtime hours, regular hours
- Calculate night/weekend shift bonuses
- Calculate remaining paid time off according to yearly allowances

#### Payroll export
- Retrieve payroll data from the database
- Render it into a downloadable template (výplatná páska)

#### Rest API
- Fetch shifts and employee records from the Hotel Data API
- Send finalized corrections back to it

#### Payroll Database Wrapper
- Store attendance report
- Store final payroll, with and without insurance and taxes, for each employee

---

### Housekeeping Web App

![](embed:HousekeepingAppComponents)

#### Housekeeping Dashboard
- Display room list
- Display room checklist
- Room QR scan

### Housekeeping Service

![](embed:HousekeepingServiceComponents)

#### Cleaning Record Manager
- Create cleaning record
- Check task completion
- Create problem report

#### Cleaning Room Database Wrapper
- Retrieve room cleaning data
- Retrieve room checklist
- Retrieve saved cleaning progress
- Retrieve unresolved notes
- Store start and end cleaning time
- Store cleaning record

---

### Databases

#### Main Hotel Database
- Stores employees, schedules, attendance, illness and vacation records

#### Payroll Database
- Stores attendance reports, payroll and the accountant's manual corrections (pending / synced)

#### Room Database
- Stores cleaning records, room checklists and cleaning progress

#### Audit Database
- Stores audit logs of registrations, schedule changes, accountant corrections and room cleaning

### External systems

#### Authentication service
- Verify user identity

#### Mail server
- Deliver emails
