## Hotel Management System

An internal system for running a hotel's operations. Administrators register employees, schedulers plan and publish shifts, the accountant checks attendance and exports payroll, and housekeepers record room cleaning.

### Core features

| Feature | Actor | Dynamic diagram |
|---|---|---|
| Employee registration | Administrator | `RegistrationFlow` |
| Employee shift scheduler | Scheduler | `CreateScheduleFlow`, `PublishScheduleFlow` |
| Work attendance system | Accountant | `AttendancePayrollFlow`, `FinalizeReportFlow` |
| Roomkeepers room cleanliness log | Housekeeper | `CleaningRecordFlow` |

### L1: System context

![](embed:Context)

### L2: Containers

![](embed:Containers)
