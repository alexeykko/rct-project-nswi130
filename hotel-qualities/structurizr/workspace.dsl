workspace "Hotel Management System" {

    model {
        admin = person "Administrator" "Manager who registers new employees."
        scheduler = person "Scheduler" "Plans work shifts for employees."
        accountant = person "Accountant" "Checks attendance and prepares payroll."
        housekeeper = person "Housekeeper" "Cleans rooms and records cleaning progress."

        mailServer = softwareSystem "Mail server" "Delivers confirmation and notification emails." "External"
		authServer = softwareSystem "Authentication service" "Verifies user identity and returns the user's role." "External"

        hotel = softwareSystem "Hotel Management System" "Manages employees, schedules, attendance, payroll and room cleaning." {
            !docs docs

            mainDb = container "Main Hotel Database" "Employees, schedules, attendance, illness and vacation records." "" "Database"
            payrollDb = container "Payroll Database" "Stores attendance reports, payroll and accountant's manual corrections (pending / synced)." "" "Database"
            roomDb = container "Room Database" "Cleaning records, room checklists and cleaning progress." "" "Database"
            auditDb = container "Audit Database" "Audit logs of registrations, schedule changes, accountant corrections and room cleaning." "" "Database"

            adminSchedApp = container "Administration & Scheduling Web App" "UI for administrators and schedulers: employee registration and work scheduling." "Web SPA" "Web App" {
                adminDash = component "Administrative Dashboard" "Entry point for administrators. Opens the registration form and shows success or failure notifications." "UI" "P"
                schedDash = component "Scheduler Dashboard" "Entry point for schedulers. Displays calendar grid with shifts and form to create, edit, assign and publish shift schedules." "UI" "P"
            }

            adminSched = container "Administration & Scheduling Service" "Registers employees, manages schedules and gives other containers access to Main Hotel Database data." "Backend service / REST API" {
                asValidation = component "User Type Validation" "Checks the user has the required administrative or scheduling permissions."
                asAudit = component "Audit Logger" "Logs registration and scheduling events."

                empRegValidator = component "Employee registration form validator" "Checks required fields, date formats and that the employee is not already registered." "" "B"
                regFormManager = component "Registration Form Manager" "Coordinates registration: validation, unique employee ID, saving, confirmation email and logging." "" "B"
                regMailer = component "Registration Mailer" "Sends the confirmation email to the administrator and the new employee." "" "B"
                adminDbWrapper = component "Administrative Main Hotel Database Wrapper" "Data access for employee records, with one retry after 500 ms on a failed save."

                schedValidator = component "Schedule validator" "Checks the assigned employees position, availability, overlapping shifts and labour law compliance." "" "B"
                schedManager = component "Schedule Manager" "Coordinates creating, assigning, updating and publishing schedules." "" "B"
                schedMailer = component "Schedule Mailer" "Sends email to employees with their updated shift schedules." "" "B"
                schedDbWrapper = component "Scheduling Main Hotel Database Wrapper" "Data access for shift schedules, assignments. Read access to employee details,position and availability."

                hotelDataApi = component "Hotel Data API" "Reads shifts, active employees, attendance, illness and vacation records. Accepts finalized attendance corrections (rejects conflicts)." "REST API" "B"
            }

            accountingApp = container "Accounting Web App" "UI for the accountant: attendance reports, flagged inconsistencies, paycheck download." "Web SPA" "Web App" {
                accDash = component "Accounting Dashboard" "Displays attendance reports and flags inconsistencies." "UI" "P"
            }

            accountingService = container "Accounting Service" "Validates attendance data, calculates attendance and payroll, exports paychecks." "Backend service / REST API" {
                accValidation = component "User Type Validation" "Authenticates the accountant." "" "B"
                attendanceValidator = component "Validate Work Attendance Data" "Detects overlapping shifts, missing clock-in/out, unapproved overtime, missing tax/billing details; validates the requested period." "" "B"
                restApi = component "Rest API" "Client that fetches shifts and employee records from the Hotel Data API." "REST client" "B"
                attendanceCalc = component "Employee attendance calculator" "Aggregates worked, overtime and regular hours, night/weekend bonuses and remaining paid time off." "" "B"
                payrollExport = component "Payroll export" "Reads payroll data and renders the downloadable paycheck (výplatná páska)." "" "B"
                payrollDbWrapper = component "Payroll Database Wrapper" "Data access for the Payroll Database." "" "D"
                accAudit = component "Audit Logger" "Stores the accountant audit log (calculations, manual corrections)." "" "D"
            }

            housekeepingApp = container "Housekeeping Web App" "UI for housekeepers: room list, room checklist, QR scan and cleaning records." "Web SPA" "Web App" {
                hkDash = component "Housekeeping Dashboard" "Displays the room list and checklist, scans room QR codes and submits cleaning records." "UI" "P"
            }

            housekeepingService = container "Housekeeping Service" "Manages cleaning records, checklists and problem reports." "Backend service / REST API" {
                hkValidation = component "User Type Validation" "Authenticates the housekeeper." "" "B"
                cleaningManager = component "Cleaning Record Manager" "Creates cleaning records, checks task completion and creates problem reports." "" "B"
                roomDbWrapper = component "Cleaning Room Database Wrapper" "Data access for the Room Database." "" "D"
                hkAudit = component "Audit Logger" "Stores the housekeeper audit log." "" "D"
            }
        }

        // L1 - system context
        admin -> hotel "Registers new employees"
        scheduler -> hotel "Schedules work for employees"
        accountant -> hotel "Reviews attendance, downloads paychecks"
        housekeeper -> hotel "Records room cleaning"
        hotel -> mailServer "Sends confirmation and notification emails" "SMTP"
		hotel -> authServer "Authenticates users and provides their roles" "HTTPS"

        // L2 - administration
        adminSchedApp -> adminSched "Validates users, registers employees, manages schedules" "JSON/HTTPS"

        // Administration
        admin -> adminDash "Opens dashboard, registers new employees"
        adminDash -> asValidation "Checks administrative permissions" "JSON/HTTPS"
        adminDash -> regFormManager "Submits employee registration form" "JSON/HTTPS"
        regFormManager -> empRegValidator "Validates fields, date formats and duplicates"
        regFormManager -> regMailer "Requests confirmation emails"
        regFormManager -> adminDbWrapper "Saves employee record"
        regFormManager -> asAudit "Logs registration event"
        regMailer -> mailServer "Sends confirmation emails" "SMTP"
        adminDbWrapper -> mainDb "Reads/writes employee data" "SQL"
		asValidation -> authServer "Verifies identity and administrative/scheduling role" "HTTPS"
		

        // Scheduling
        scheduler -> schedDash "Opens dashboard, schedules work for employees, publishes schedules"
        schedDash -> asValidation "Checks scheduling permissions" "JSON/HTTPS"
        schedDash -> schedManager "Loads schedules and employees" "JSON/HTTPS"
        schedDash -> schedManager "Submits schedule updates" "JSON/HTTPS"
        schedDash -> schedManager "Publishes schedules" "JSON/HTTPS"
        schedManager -> schedValidator "Validates shift assignment"
        schedManager -> schedMailer "Requests sending schedule emails"
        schedManager -> schedDbWrapper "Reads/writes shifts, reads employee details"
        schedManager -> asAudit "Logs schedule updates"
        schedValidator -> schedDbWrapper "Reads shifts and employee availability"
        schedMailer -> mailServer "Sends schedule emails" "SMTP"
        schedDbWrapper -> mainDb "Reads/writes schedule data" "SQL"
        asAudit -> auditDb "Writes audit records" "SQL"

        // Accounting
        accountant -> accDash "Views attendance reports, downloads paycheck"
        accDash -> accValidation "Validates user type" "JSON/HTTPS"
        accDash -> attendanceValidator "Requests attendance report for a period" "JSON/HTTPS"
        accDash -> attendanceValidator "Submits manual corrections" "JSON/HTTPS"
        accDash -> attendanceValidator "Finalizes attendance report" "JSON/HTTPS"
        accDash -> payrollExport "Downloads paycheck" "JSON/HTTPS"
		accValidation -> authServer "Verifies identity and accountant role" "HTTPS"

        // Accounting reads Main Hotel Database data only through the Hotel Data API
        attendanceValidator -> restApi "Requests shifts and employee records for the period"
        restApi -> hotelDataApi "Reads shifts, active employees, attendance, illness and vacation records" "JSON/HTTPS"
        hotelDataApi -> schedDbWrapper "Reads shifts"
        hotelDataApi -> adminDbWrapper "Reads employees, attendance, illness and vacation records"
        attendanceValidator -> payrollDbWrapper "Reads pending corrections and applies them on top"
        attendanceValidator -> accAudit "Logs manual corrections"
        attendanceValidator -> payrollDbWrapper "Stores manual correction (pending)"
        attendanceValidator -> attendanceCalc "Passes validated data"
        attendanceCalc -> payrollDbWrapper "Stores attendance report and payroll"
        attendanceCalc -> accAudit "Logs calculation"
        // finalized corrections go to the data owner, which checks conflicts and writes them
        attendanceCalc -> restApi "Sends finalized corrections"
        restApi -> hotelDataApi "Submits finalized attendance corrections" "JSON/HTTPS"
        hotelDataApi -> adminDbWrapper "Writes attendance corrections (after conflict check)"
        attendanceCalc -> payrollDbWrapper "Marks corrections as synced"
        payrollExport -> payrollDbWrapper "Reads payroll"
        payrollDbWrapper -> payrollDb "Reads/writes" "SQL"
        accAudit -> auditDb "Writes audit records" "SQL"

        // Housekeeping
        housekeeper -> hkDash "Opens housekeeping module, selects rooms and records cleaning"
        hkDash -> hkValidation "Validates user type" "JSON/HTTPS"
        hkDash -> cleaningManager "Records cleaning" "JSON/HTTPS"
        cleaningManager -> roomDbWrapper "Reads/writes cleaning data"
        cleaningManager -> hkAudit "Logs cleaning actions"
        roomDbWrapper -> roomDb "Reads/writes cleaning data" "SQL"
        hkAudit -> auditDb "Writes audit records" "SQL"
		hkValidation -> authServer "Verifies identity and housekeeper role" "HTTPS"

        deploymentEnvironment "Production" {
            deploymentNode "User's browser" "Employee's device" "Web browser" {
                containerInstance adminSchedApp
                containerInstance accountingApp
                containerInstance housekeepingApp
            }

            deploymentNode "Application server" "Hosts the backend services" "Linux" {
                containerInstance adminSched
                containerInstance accountingService
                containerInstance housekeepingService
            }

            deploymentNode "Database server" "Hosts all databases" "Linux" {
                containerInstance mainDb
                containerInstance payrollDb
                containerInstance roomDb
                containerInstance auditDb
            }

            deploymentNode "Mail provider" "External service" {
                softwareSystemInstance mailServer
            }
			
			deploymentNode "Identity provider" "External service" {
				softwareSystemInstance authServer
			}
        }

        deploymentEnvironment "Development" {
            deploymentNode "Developer machine" "Local development" "Windows / Linux / macOS" {
                deploymentNode "Web browser" "" "Chrome / Firefox" {
                    containerInstance adminSchedApp
                    containerInstance accountingApp
                    containerInstance housekeepingApp
                }

                deploymentNode "Local backend" "" "Local process" {
                    containerInstance adminSched
                    containerInstance accountingService
                    containerInstance housekeepingService
                }

                deploymentNode "Local database" "Test data only" {
                    containerInstance mainDb
                    containerInstance payrollDb
                    containerInstance roomDb
                    containerInstance auditDb
                }
            }

            deploymentNode "Mail sandbox" "Catches emails instead of sending them" {
                softwareSystemInstance mailServer
            }
			
			deploymentNode "Auth sandbox" "Test accounts only" {
				softwareSystemInstance authServer
			}
        }
    }

    views {
        deployment hotel "Development" "DevelopmentDeployment" "Development deployment of the Hotel Management System" {
            include *
            autoLayout lr
        }

        deployment hotel "Production" "Deployment" "Production deployment of the Hotel Management System" {
            include *
            autoLayout lr
        }

        systemContext hotel "Context" "L1 - System Context" {
            include *
            autoLayout lr
        }

        container hotel "Containers" {
            include *
            autoLayout lr
        }

        // Administration & Scheduling
		container hotel "AdminSchedulingContainers" "L2 - Administration & Scheduling containers and their relationships" {
			include admin scheduler adminSchedApp adminSched mainDb auditDb mailServer authServer
			autoLayout lr
		}
		
        component adminSchedApp "AdminSchedulingAppComponents" "L3 - Administration & Scheduling Web App" {
            include *
            autoLayout lr
        }

        component adminSched "AdminSchedulingComponents" "L3 - Administration & Scheduling Service" {
            include *
            autoLayout
        }

        dynamic adminSched "RegistrationFlow" "Employee registration" {
            admin -> adminSchedApp "Opens the Administrative dashboard and the registration form"
            adminSchedApp -> asValidation "Checks the user has administrative permissions"
			asValidation -> authServer "Verifies identity and role"
            adminSchedApp -> regFormManager "Submits the filled registration form"
            regFormManager -> empRegValidator "Validates the form"
            regFormManager -> adminDbWrapper "Stores the employee with a newly generated employee ID"
            adminDbWrapper -> mainDb "Writes the record (on error retries once after 500 ms)"
            regFormManager -> regMailer "Requests confirmation emails"
            regMailer -> mailServer "Sends confirmation to the administrator and the employee"
            regFormManager -> asAudit "Logs the registration event"
            asAudit -> auditDb "Writes audit record"
            adminSchedApp -> admin "Shows success with the employee ID, or a failure notice"
            autoLayout lr
        }

        dynamic adminSched "CreateScheduleFlow" "Creating shift and assigning an employee" {
            scheduler -> adminSchedApp "Opens the Scheduler dashboard and the shift form"
            adminSchedApp -> asValidation "Checks the user has scheduling permissions"
            asValidation -> authServer "Verifies identity and role"
            adminSchedApp -> schedManager "Loads shifts and employee details for the selected period"
            schedManager -> schedDbWrapper "Reads shifts and employee details"
            schedDbWrapper -> mainDb "Reads shifts and employee details"
            scheduler -> adminSchedApp "Creates a shift and assigns an employee"
            adminSchedApp -> schedManager "Submits the shift assignment"
            schedManager -> schedValidator "Validates position, availability, overlapping and labour law"
            schedValidator -> schedDbWrapper "Reads employee availability and existing shifts"
            schedManager -> schedDbWrapper "Stores the shift and assignment as unpublished"
            schedDbWrapper -> mainDb "Writes the shift record"
            schedManager -> asAudit "Logs the shift change"
            asAudit -> auditDb "Writes audit record"
            adminSchedApp -> scheduler "Refreshes the calendar, shows success or which rule failed"
            autoLayout lr
        }

        dynamic adminSched "PublishScheduleFlow" "Publishing the schedule to employees" {
            scheduler -> adminSchedApp "Opens the Scheduler dashboard and the shift form"
            adminSchedApp -> asValidation "Checks the user has scheduling permissions"
            asValidation -> authServer "Verifies identity and role"
            adminSchedApp -> schedManager "Loads shifts and employee details for the selected period"
            schedManager -> schedDbWrapper "Reads shifts and employee details"
            schedDbWrapper -> mainDb "Reads shifts and employee details"
            scheduler -> adminSchedApp "Clicks Publish"
            adminSchedApp -> schedManager "Publishes the schedule"
            schedManager -> schedDbWrapper "Reads unpublished shifts"
            schedDbWrapper -> mainDb "Reads unpublished shifts"
            schedManager -> schedMailer "Requests emails for affected employees"
            schedMailer -> mailServer "Sends updated shift schedules"
            schedManager -> schedDbWrapper "Marks the shifts as published"
            schedDbWrapper -> mainDb "Updates the shifts as published"
            schedManager -> asAudit "Logs the publish action"
            asAudit -> auditDb "Writes audit record"
            adminSchedApp -> scheduler "Shows publish success or failure"
            autoLayout lr
        }

        // Accounting
        container hotel "AccountingContainers" "L2 - Accounting containers and their relationships" {
            include accountant accountingApp accountingService payrollDb mainDb adminSched auditDb authServer
            autoLayout lr
        }

        component accountingApp "AccountingAppComponents" "L3 - Accounting Web App" {
            include *
            autoLayout lr
        }

        component accountingService "AccountingServiceComponents" "L3 - Accounting Service" {
            include *
            autoLayout lr
        }

        dynamic accountingService "AttendancePayrollFlow" "Attendance calculation and payroll" {
            accountingApp -> accValidation "Validates accountant's user type"
			accValidation -> authServer "Verifies identity and role"
            accountingApp -> attendanceValidator "Requests attendance report for a period"
            attendanceValidator -> restApi "Requests shifts and employee records for the period"
            restApi -> adminSched "Reads shifts, employees, attendance, illness and vacation records (JSON/HTTPS)"
            attendanceValidator -> payrollDbWrapper "Reads pending corrections and applies them on top"
            payrollDbWrapper -> payrollDb "Reads"
            attendanceValidator -> attendanceCalc "Passes validated data"
            attendanceCalc -> payrollDbWrapper "Stores attendance report and payroll"
            payrollDbWrapper -> payrollDb "Writes"
            attendanceCalc -> accAudit "Logs calculation"
            accAudit -> auditDb "Writes audit record"
            autoLayout lr
        }

        dynamic accountingService "FinalizeReportFlow" "Accountant finalizes the report; corrections are copied to the Main Hotel Database" {
            accountingApp -> accValidation "Validates accountant's user type"
			accValidation -> authServer "Verifies identity and role"
            accountingApp -> attendanceValidator "Finalizes attendance report"
            attendanceValidator -> restApi "Requests shifts and employee records for the period"
            restApi -> adminSched "Reads original records (JSON/HTTPS)"
            attendanceValidator -> payrollDbWrapper "Reads pending corrections and applies them on top"
            attendanceValidator -> attendanceCalc "Final check: no conflicts left, passes validated data"
            attendanceCalc -> payrollDbWrapper "Stores finalized attendance report and payroll"
            attendanceCalc -> restApi "Sends finalized corrections"
            restApi -> adminSched "Submits corrections - owner checks conflicts and writes them to Main Hotel DB (JSON/HTTPS)"
            attendanceCalc -> payrollDbWrapper "Marks corrections as synced"
            payrollDbWrapper -> payrollDb "Writes"
            attendanceCalc -> accAudit "Logs finalization and synced corrections"
            accAudit -> auditDb "Writes audit record"
            autoLayout lr
        }

        // Housekeeping
        container hotel "HousekeepingContainers" "L2 - Housekeeping containers and their relationships" {
            include housekeeper housekeepingApp housekeepingService roomDb auditDb authServer
            autoLayout lr
        }

        component housekeepingApp "HousekeepingAppComponents" "L3 - Housekeeping Web App" {
            include *
            autoLayout lr
        }

        component housekeepingService "HousekeepingServiceComponents" "L3 - Housekeeping Service" {
            include *
            autoLayout lr
        }

        dynamic housekeepingService "CleaningRecordFlow" "Cleaning record management" {
            housekeeper -> housekeepingApp "Opens housekeeping module and selects a room (list or QR scan)"
            housekeepingApp -> hkValidation "Validates user type"
			hkValidation -> authServer "Verifies identity and role"
            housekeepingApp -> cleaningManager "Requests room list, checklist and saved progress"
            cleaningManager -> roomDbWrapper "Reads room cleaning data"
            roomDbWrapper -> roomDb "Reads"
            housekeeper -> housekeepingApp "Clicks Start cleaning"
            housekeepingApp -> cleaningManager "Starts cleaning"
            cleaningManager -> roomDbWrapper "Stores start time and cleaning record"
            roomDbWrapper -> roomDb "Writes"
            housekeeper -> housekeepingApp "Completes checklist, reports problem, clicks Complete cleaning"
            housekeepingApp -> cleaningManager "Completes cleaning"
            cleaningManager -> roomDbWrapper "Checks task completion, stores end time, cleaning record and problem report"
            roomDbWrapper -> roomDb "Writes"
            cleaningManager -> hkAudit "Logs cleaning actions"
            hkAudit -> auditDb "Writes audit record"
            autoLayout lr
        }

        styles {
            element "Person" {
                shape Person
            }
            element "Database" {
                shape Cylinder
            }
            element "Web App" {
                shape WebBrowser
            }
            element "External" {
                background #999999
                color #ffffff
            }
        }
    }

    configuration {
        scope softwaresystem
    }
}