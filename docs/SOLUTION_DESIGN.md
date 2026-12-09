# VoltCare 360 - Solution Design Document (SDD)

## 1. Business Context
VoltCare manages after-sales field service for Solar Inverters, Home Batteries, and EV Chargers. VoltCare 360 replaces disconnected spreadsheets with unified Salesforce Service Cloud call intake, automated technician routing, real-time spare-part stock deduction, goodwill discount governance, and executive service health analytics.

## 2. Developer Edition Licence Plan (Persona Mapping)
- System Administrator (Salesforce License): Primary Org Admin (vinodbilla684.f6c44b812817@agentforce.com)
- Head of Service / Executive (Salesforce License): Standard User + VoltCare_Executive
- Service Center Manager (Platform License): Standard Platform User + VoltCare_Center_Manager (tested via Login As)
- Customer Support Agent (Platform License): Standard Platform User + VoltCare_Agent (tested via Login As)
- Field Service Technician (Platform License): Standard Platform User + VoltCare_Technician (tested via Login As)

## 3. Entity Relationship Diagram (ERD) & Schema Modelling
- Account 1--* Case (Customer support ticket)
- Service_Center__c 1--* Case & 1--* Technician__c
- Case 1--* Service_Visit__c (Lookup relationship for independent Private OWD sharing)
- Technician__c 1--* Service_Visit__c (Assigned engineer)
- Service_Visit__c 1--* Part_Usage__c (Master-Detail for roll-up parts cost)
- Spare_Part__c 1--* Part_Usage__c (Master-Detail for inventory integrity)
- Case 1--* Customer_Feedback__c (CSAT rating)

## 4. Object & Field Dictionary
- Service_Center__c: City__c, Country__c, Region__c, Is_Active__c
- Technician__c: User__c, Service_Center__c, Skill_Category__c, Active_Visits__c, Is_Available__c
- Case: Product_Category__c, Warranty_Status__c, Service_Center__c, Resolution_Notes__c, Goodwill_Discount__c, Approval_Status__c
- Service_Visit__c: Case__c, Technician__c, Visit_Date__c, Status__c, Visit_Type__c, Labor_Charge__c, Total_Parts_Cost__c
- Spare_Part__c: SKU__c, Product_Category__c, Unit_Price__c, Stock_Quantity__c, Reorder_Level__c
- Part_Usage__c: Service_Visit__c, Spare_Part__c, Quantity__c, Unit_Price_At_Use__c
- Customer_Feedback__c: Case__c, Rating__c, Comments__c

## 5. Multi-Tier Security Matrix
- OWD: Case = Private, Service_Visit__c = Private, Service_Center__c = Public Read Only, Spare_Part__c = Public Read Only.
- Role Hierarchy: VP of Service -> Center Manager -> Support Agent / Field Technician.
- Sharing Rules: Center Managers receive Read/Write access to Cases and Service Visits in their Service Center.
- FLS: Sensitive fields (Goodwill_Discount__c, Resolution_Notes__c) enforced via Permission Sets.

## 6. Automation Inventory
- VoltCare_Call_Intake_Flow (Screen Flow): Guided customer & Case creation.
- Case_Auto_Route_Technician (Record-Triggered Flow): Assigns matching Center & Technician on Case creation.
- Goodwill_Discount_Approval (Approval Process): Routes Goodwill_Discount__c > 0 to Center Manager.
- VR_01_Resolution_Notes_Required (Validation Rule): Blocks Case closure if Resolution_Notes__c is blank.
- ServiceVisitTrigger & Handler (Apex): Balances Technician Active_Visits__c and computes visit charges.
- PartUsageTrigger & Handler (Apex): Deducts Spare_Part__c.Stock_Quantity__c with FOR UPDATE locking.
- R2CaseAgeingWeeklyDigest (Scheduled Apex): Runs R2 Matrix every Monday at 9:00 AM (0 0 9 ? * MON).

## 7. Flow vs Apex Decision Matrix
- Flow chosen over Apex: Guided Call Intake UI, linear Case auto-routing, email alerts, and approval routing for declarative admin maintenance.
- Apex chosen over Flow: Bulkified cross-object stock deduction with negative-stock validation and row locking (FOR UPDATE) to guarantee governor-limit safety.

## 8. Apex Class Diagram
- ServiceVisitTrigger -> ServiceVisitTriggerHandler -> updates Technician__c
- PartUsageTrigger -> PartUsageTriggerHandler -> deducts Spare_Part__c
- R2CaseAgeingWeeklyDigest (Schedulable) -> executes Reports.ReportManager.runReport
- VoltCareSecurityTest -> validates FLS and Role Hierarchy visibility

## 9. LWC MVC Architecture
- Model: @AuraEnabled Apex controllers with WITH SECURITY_ENFORCED querying Service_Visit__c and Spare_Part__c.
- View: lightning-card, lightning-datatable, and lightning-record-edit-form templates.
- Controller: ES6 JS controller using @wire, ShowToastEvent, and refreshApex.

## 10. Reports & Dashboard Catalogue
- Folder VoltCare_Ops (shared View-Only with Center_Managers): R1_Open_Cases_by_Centre_and_Priority, R2_Case_Ageing_Matrix, R3_Parts_Consumption_by_Month_Category, R4_Idle_Technicians_This_Week, R5_First_Visit_Fix_Rate, R6_Average_CSAT_Score, R7_Billable_vs_Warranty, R8_Cases_by_Centre_and_Status, R9_Cases_Created_Weekly_12W, R10_Top_Parts_by_Cost.
- Dynamic Dashboard: VoltCare_Dashboards/VoltCare_Service_Health (Type = LoggedInUser, filters: Country, Product Category).

## 11. Test Results & Known Limitations
- **Verified Apex Test Run (`707gK00001C9yam`):** 11/11 Tests Passed (**100% Pass Rate**, **0% Fail Rate**, **86% Org-Wide Code Coverage**):
  - `VoltCareSecurityTest.testRoleHierarchyCaseVisibility` & `testTechnicianFLSAndAccess` — **Pass**
  - `PartUsageTriggerTest.testBulk200PartUsages` & `testPositiveUpdateDeleteUndeleteAndNegativeStock` — **Pass** (`PartUsageTrigger`: 100%, `PartUsageTriggerHandler`: 87%)
  - `TechnicianAssignmentServiceTest.testSkillWorkloadTieBreakAndNoMatch` — **Pass** (`TechnicianAssignmentService`: 97%)
  - `TechnicianWorkloadControllerTest.testGetBoardDataAndReassign` — **Pass** (`TechnicianWorkloadController`: 100%)
  - `ServiceChargeCalculatorTest.testAllCalculatorVariants` — **Pass** (`WarrantyChargeCalculator`, `StandardChargeCalculator`, `AmcChargeCalculator`, `ServiceChargeCalculatorFactory`: 100%)
- **Known Limitations:**
  1. Developer Edition provides 2 full Salesforce licenses and 3 Platform licenses, requiring persona switching via **Login As** during UAT.
  2. Native Salesforce Report Subscriptions lack Metadata API support; replaced with `R2CaseAgeingWeeklyDigest` (`Schedulable` Apex + Analytics API) for automated Monday 9:00 AM email delivery.
