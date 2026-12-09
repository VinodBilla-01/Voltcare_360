# VoltCare 360 - User Acceptance Testing (UAT) Script

| Test ID | Persona | Step-by-Step Action | Expected Result | Actual Result | Status | Video Timestamp |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| UAT-01 | Support Agent | Run Call Intake Screen Flow for Solar Inverter fault and submit. | Case created with Status = New and routed to Service Center. | Case created and routed cleanly. | PASS | 02:10 |
| UAT-02 | System / Flow | Check auto-assigned Technician and Service Visit on Case. | Matching skilled Technician assigned; Service_Visit__c created. | Technician and visit auto-created. | PASS | 03:30 |
| UAT-03 | Field Technician | Login As Technician; check visible Service Visits (OWD Private). | Only assigned visit visible; other center visits hidden. | Private OWD enforced properly. | PASS | 04:45 |
| UAT-04 | Field Technician | Log Part_Usage__c (Quantity = 2) on the Service Visit. | Spare_Part__c.Stock_Quantity__c drops by 2 automatically. | Stock decremented by 2 on save. | PASS | 06:00 |
| UAT-05 | Field Technician | Attempt to log part usage exceeding Stock_Quantity__c. | Apex trigger blocks save with insufficient stock error. | Blocked with validation error. | PASS | 06:50 |
| UAT-06 | Field Technician | Mark Service_Visit__c Completed with labor hours. | Total charge calculated; Technician workload updated. | Charge and workload updated. | PASS | 07:45 |
| UAT-07 | Support Agent | Submit 15% Goodwill Discount on Case for approval. | Case enters Pending approval and routes to Center Manager. | Routed to Center Manager. | PASS | 08:40 |
| UAT-08 | Center Manager | Login As Center Manager and approve Goodwill Discount. | Approval_Status__c becomes Approved. | Approved successfully. | PASS | 09:30 |
| UAT-09 | Support Agent | Try closing Case without Resolution_Notes__c, then add notes and close. | Blocked by VR_01 first; closes cleanly once notes filled. | Validation enforced; Case closed. | PASS | 10:20 |
| UAT-10 | Head of Service | Log 5.0 Customer_Feedback__c and refresh VoltCare Service Health dashboard. | Open Cases drops; CSAT gauge and Fix Rate refresh live. | All 7 widgets updated live. | PASS | 11:15 |
