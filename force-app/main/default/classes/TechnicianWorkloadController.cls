public with sharing class TechnicianWorkloadController {
    public class SelectOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
        public SelectOption(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    public class VisitSummary {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String caseNumber;
        @AuraEnabled public String subject;
        @AuraEnabled public String productCategory;
        @AuraEnabled public String status;
        @AuraEnabled public Datetime scheduledDateTime;
        @AuraEnabled public Id technicianId;
        @AuraEnabled public String technicianName;
        @AuraEnabled public Id serviceCenterId;
        @AuraEnabled public String serviceCenterName;
    }

    public class TechnicianSummary {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String employeeId;
        @AuraEnabled public String status;
        @AuraEnabled public Boolean isAvailable;
        @AuraEnabled public String skillsRaw;
        @AuraEnabled public List<String> skillList;
        @AuraEnabled public Id serviceCenterId;
        @AuraEnabled public String serviceCenterName;
        @AuraEnabled public Integer openVisitCount;
        @AuraEnabled public List<VisitSummary> openVisits;
    }

    public class BoardData {
        @AuraEnabled public List<TechnicianSummary> technicians;
        @AuraEnabled public List<VisitSummary> unassignedVisits;
        @AuraEnabled public List<SelectOption> serviceCenterOptions;
        @AuraEnabled public List<String> skillOptions;
        @AuraEnabled public Integer totalOpenVisits;
        @AuraEnabled public Integer availableTechnicians;
    }

    @AuraEnabled(cacheable=true)
    public static BoardData getWorkloadBoardData() {
        BoardData result = new BoardData();
        result.technicians = new List<TechnicianSummary>();
        result.unassignedVisits = new List<VisitSummary>();
        result.serviceCenterOptions = new List<SelectOption>();
        result.skillOptions = new List<String>();
        result.totalOpenVisits = 0;
        result.availableTechnicians = 0;

        Set<String> uniqueSkills = new Set<String>();

        for (Service_Center__c sc : [
            SELECT Id, Name
            FROM Service_Center__c
            WITH USER_MODE
            ORDER BY Name ASC
        ]) {
            result.serviceCenterOptions.add(new SelectOption(sc.Name, sc.Id));
        }

        List<Technician__c> techRecords = [
            SELECT Id, Name, Employee_ID__c, Status__c, Skills__c, Service_Center__c, Service_Center__r.Name, User__c
            FROM Technician__c
            WITH USER_MODE
            ORDER BY Employee_ID__c ASC NULLS LAST, Name ASC
        ];

        Map<Id, List<VisitSummary>> visitsByTech = new Map<Id, List<VisitSummary>>();
        for (Technician__c t : techRecords) {
            visitsByTech.put(t.Id, new List<VisitSummary>());
        }

        for (Service_Visit__c sv : [
            SELECT Id, Name, Status__c, Scheduled_Date_Time__c, Technician__c, Technician__r.Name,
                   Case__r.CaseNumber, Case__r.Subject, Case__r.Product_Category__c,
                   Case__r.Service_Center__c, Case__r.Service_Center__r.Name
            FROM Service_Visit__c
            WHERE Status__c != 'Completed'
            WITH USER_MODE
            ORDER BY Scheduled_Date_Time__c ASC NULLS LAST, CreatedDate ASC
        ]) {
            VisitSummary vs = new VisitSummary();
            vs.id = sv.Id;
            vs.name = sv.Name;
            vs.status = sv.Status__c;
            vs.scheduledDateTime = sv.Scheduled_Date_Time__c;
            vs.technicianId = sv.Technician__c;
            vs.technicianName = sv.Technician__r != null ? sv.Technician__r.Name : 'Unassigned';
            if (sv.Case__r != null) {
                vs.caseNumber = sv.Case__r.CaseNumber;
                vs.subject = sv.Case__r.Subject;
                vs.productCategory = sv.Case__r.Product_Category__c;
                vs.serviceCenterId = sv.Case__r.Service_Center__c;
                vs.serviceCenterName = sv.Case__r.Service_Center__r != null ? sv.Case__r.Service_Center__r.Name : '';
            }
            result.totalOpenVisits++;

            if (sv.Technician__c != null && visitsByTech.containsKey(sv.Technician__c)) {
                visitsByTech.get(sv.Technician__c).add(vs);
            } else {
                result.unassignedVisits.add(vs);
            }
        }

        for (Technician__c t : techRecords) {
            TechnicianSummary ts = new TechnicianSummary();
            ts.id = t.Id;
            ts.name = t.Name;
            ts.employeeId = String.isNotBlank(t.Employee_ID__c) ? t.Employee_ID__c : 'N/A';
            ts.status = String.isNotBlank(t.Status__c) ? t.Status__c : 'Unknown';
            ts.isAvailable = (t.Status__c == 'Available');
            if (ts.isAvailable) {
                result.availableTechnicians++;
            }
            ts.skillsRaw = String.isNotBlank(t.Skills__c) ? t.Skills__c : '';
            ts.skillList = new List<String>();
            if (String.isNotBlank(t.Skills__c)) {
                for (String s : t.Skills__c.split(';')) {
                    String trimmed = s.trim();
                    if (String.isNotBlank(trimmed)) {
                        ts.skillList.add(trimmed);
                        uniqueSkills.add(trimmed);
                    }
                }
            }
            ts.serviceCenterId = t.Service_Center__c;
            ts.serviceCenterName = t.Service_Center__r != null ? t.Service_Center__r.Name : 'Unassigned Center';
            ts.openVisits = visitsByTech.get(t.Id);
            ts.openVisitCount = ts.openVisits.size();
            result.technicians.add(ts);
        }

        List<String> sortedSkills = new List<String>(uniqueSkills);
        sortedSkills.sort();
        result.skillOptions = sortedSkills;

        return result;
    }

    @AuraEnabled
    public static void reassignVisit(Id visitId, Id newTechnicianId) {
        if (visitId == null || newTechnicianId == null) {
            throw new AuraHandledException('Both Service Visit and Target Technician are required.');
        }

        List<Technician__c> techs = [
            SELECT Id, Name, User__c, Status__c
            FROM Technician__c
            WHERE Id = :newTechnicianId
            WITH USER_MODE
            LIMIT 1
        ];
        if (techs.isEmpty()) {
            throw new AuraHandledException('Selected technician could not be found.');
        }

        List<Service_Visit__c> visits = [
            SELECT Id, Technician__c, OwnerId
            FROM Service_Visit__c
            WHERE Id = :visitId
            WITH USER_MODE
            LIMIT 1
        ];
        if (visits.isEmpty()) {
            throw new AuraHandledException('Service visit could not be found.');
        }

        Service_Visit__c visitToUpdate = visits[0];
        visitToUpdate.Technician__c = techs[0].Id;
        if (techs[0].User__c != null) {
            visitToUpdate.OwnerId = techs[0].User__c;
        }

        try {
            update as user visitToUpdate;
        } catch (DmlException e) {
            throw new AuraHandledException('Unable to reassign service visit: ' + e.getDmlMessage(0));
        }
    }
}