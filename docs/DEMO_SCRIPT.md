# VoltCare 360 - Business & Technical Demo Script (P1_VoltCare_Demo.mp4)
Duration: 16-18 Minutes | Resolution: 720p/1080p | Browser Zoom: 100%+

## 1. Introduction (00:00 - 02:00)
- Show Architecture & ERD slide from docs/SOLUTION_DESIGN.md.
- Introduce yourself (Billa Vinod), the VoltCare field-service business problem, and how VoltCare 360 solves it across Service Cloud, Flows, Apex, LWC, Security, and Analytics.

## 2. End-to-End Customer Journey (02:00 - 12:00)
- 02:00: Support Agent runs Call Intake Screen Flow -> creates Case.
- 03:30: Show Case auto-routed to Service Center and Technician auto-assigned on Service_Visit__c.
- 04:45: Use Login As -> Field Technician to prove Private OWD record visibility.
- 06:00: Add Part_Usage__c -> open Spare_Part__c to show Stock_Quantity__c drop live.
- 07:30: Complete Service_Visit__c -> show total visit charge calculated.
- 08:30: Submit Goodwill Discount -> Login As Center Manager -> Approve.
- 09:50: Trigger VR_01_Resolution_Notes_Required, fill Resolution_Notes__c, and close Case.
- 11:00: Log 5.0 CSAT feedback -> Refresh VoltCare Service Health dynamic dashboard and test filters.

## 3. Technical Walkthrough - 5 Set Questions (12:00 - 16:00)
- Q1 Multi-tenancy & Governor Limits: Shared multi-tenant cloud infrastructure requires governor limits (100 SOQL, 150 DML, 50k rows) so no single tenant monopolizes shared compute/database resources.
- Q2 Why Service_Visit__c -> Case is Lookup (not Master-Detail): Keeps independent Private OWD on Service_Visit__c so Field Technicians can edit assigned visits without inheriting full Case ownership/edit rights.
- Q3 Where Flow was chosen over Apex: Used Flow for guided Call Intake UI, linear auto-routing, and approvals so admins can update rules declaratively; used Apex for bulkified stock deduction with FOR UPDATE locking.
- Q4 Security Layers (Org, Object, Record, Field): Org login policies -> Object CRUD via Profiles/Permission Sets -> Record Private OWD + Role Hierarchy + Sharing Rules -> Field-Level Security on Goodwill_Discount__c and Resolution_Notes__c.
- Q5 Bug found & fixed in US-20: Case closure failed with VR_01_Resolution_Notes_Required and missing FLS on Case.Resolution_Notes__c; fixed by granting PermissionsEdit FLS and populating Resolution_Notes__c before setting Status = Closed.

## 4. Close (16:00 - 16:30)
- Finish on VoltCare Service Health Dynamic Dashboard with a concise rollout readiness summary.
