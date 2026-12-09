# VoltCare 360 - Salesforce Service, Technician Workload & Spare-Parts Management

GitHub Repository: [https://github.com/VinodBilla-01/Voltcare_360](https://github.com/VinodBilla-01/Voltcare_360)

Enterprise after-sales field service and spare-parts CRM built on Salesforce Service Cloud using Screen Flows, Record-Triggered Flows, Approval Processes, Validation Rules, Bulkified Apex Triggers, Lightning Web Components (LWC), and Analytics.

## Epics Delivered (100% Complete & Verified)
- Epic 1: Data Model & Service Cloud Configuration (Service_Center__c, Technician__c, Service_Visit__c, Spare_Part__c, Part_Usage__c, Customer_Feedback__c)
- Epic 2: Multi-Tier Security Model (Private OWD, Role Hierarchy, Sharing Rules, Permission Sets)
- Epic 3: Declarative Automation (Call Intake Screen Flow, Auto-Routing Flow, Goodwill Approval, Validation Rules)
- Epic 4: Apex & Platform Logic (Bulkified Workload & Inventory Triggers)
- Epic 5: Lightning Web Components & MVC (Technician Dispatch & Execution Console)
- Epic 6: Reporting & Analytics (Custom Report Types, 10 Operational Reports R1-R10, VoltCare Service Health Dynamic Dashboard, R2CaseAgeingWeeklyDigest Scheduler)
- Epic 7: Solution Design Document (docs/SOLUTION_DESIGN.md), UAT Script (docs/UAT_SCRIPT.md), and Demo Script (docs/DEMO_SCRIPT.md)

## Setup & Deployment (Salesforce CLI)
1. Clone repo: git clone [https://github.com/VinodBilla-01/Voltcare_360.git](https://github.com/VinodBilla-01/Voltcare_360.git)
2. Authenticate org: sf org login web --alias VoltCare360
3. Deploy metadata: sf project deploy start --source-dir force-app/main/default --target-org VoltCare360
4. Run Apex tests (11/11 Passing | 86% Coverage): sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 10 --target-org VoltCare360

## Project Documentation
- Full Project Documentation (Epics 1–7): https://docs.google.com/document/d/1eq1nl6KtiU-iM36y2Uu2AVn56uTag7_t/edit
