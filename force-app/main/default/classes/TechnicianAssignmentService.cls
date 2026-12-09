public class TechnicianAssignmentService {
    @InvocableMethod(label='Assign Technician to Service Visit' description='Assigns the available technician with matching skill and lowest open workload.')
    public static void assign(List<Id> visitIds) {
        if (visitIds == null || visitIds.isEmpty()) {
            return;
        }
        System.debug('SOQL Queries BEFORE TechnicianAssignmentService.assign: ' + Limits.getQueries() + ' / ' + Limits.getLimitQueries());

        List<Service_Visit__c> visits = [
            SELECT Id, Name, Case__c, Technician__c, OwnerId,
                   Case__r.Service_Center__c, Case__r.Service_Center__r.Manager__c,
                   Case__r.Product_Category__c
            FROM Service_Visit__c
            WHERE Id IN :visitIds
        ];

        Set<Id> centerIds = new Set<Id>();
        Set<String> requiredSkills = new Set<String>();
        for (Service_Visit__c v : visits) {
            if (v.Case__r != null && v.Case__r.Service_Center__c != null) {
                centerIds.add(v.Case__r.Service_Center__c);
            }
            if (v.Case__r != null && String.isNotBlank(v.Case__r.Product_Category__c)) {
                requiredSkills.add(v.Case__r.Product_Category__c);
            }
        }

        List<Technician__c> candidates = new List<Technician__c>();
        if (!centerIds.isEmpty() && !requiredSkills.isEmpty()) {
            candidates = [
                SELECT Id, Name, Service_Center__c, Skills__c, Status__c, Employee_ID__c, User__c
                FROM Technician__c
                WHERE Service_Center__c IN :centerIds
                  AND Status__c = 'Available'
                  AND Skills__c != null
                ORDER BY Employee_ID__c ASC NULLS LAST
            ];
        }

        Set<Id> candidateIds = new Set<Id>();
        for (Technician__c t : candidates) {
            candidateIds.add(t.Id);
        }

        Map<Id, Integer> openVisitCounts = new Map<Id, Integer>();
        if (!candidateIds.isEmpty()) {
            for (AggregateResult ar : [
                SELECT Technician__c techId, COUNT(Id) openCount
                FROM Service_Visit__c
                WHERE Technician__c IN :candidateIds
                  AND Status__c != 'Completed'
                GROUP BY Technician__c
            ]) {
                openVisitCounts.put((Id)ar.get('techId'), (Integer)ar.get('openCount'));
            }
        }

        List<Service_Visit__c> visitsToUpdate = new List<Service_Visit__c>();
        List<Task> managerTasks = new List<Task>();

        for (Service_Visit__c v : visits) {
            Id centerId = v.Case__r != null ? v.Case__r.Service_Center__c : null;
            String neededSkill = v.Case__r != null ? v.Case__r.Product_Category__c : null;

            Technician__c bestTech = null;
            Integer lowestWorkload = null;

            for (Technician__c tech : candidates) {
                if (tech.Service_Center__c != centerId || String.isBlank(tech.Skills__c) || String.isBlank(neededSkill)) {
                    continue;
                }
                Set<String> techSkillSet = new Set<String>(tech.Skills__c.split(';'));
                if (!techSkillSet.contains(neededSkill)) {
                    continue;
                }
                Integer workload = openVisitCounts.containsKey(tech.Id) ? openVisitCounts.get(tech.Id) : 0;
                if (bestTech == null || workload < lowestWorkload ||
                    (workload == lowestWorkload && compareEmpId(tech.Employee_ID__c, bestTech.Employee_ID__c) < 0)) {
                    bestTech = tech;
                    lowestWorkload = workload;
                }
            }

            if (bestTech != null) {
                v.Technician__c = bestTech.Id;
                if (bestTech.User__c != null) {
                    v.OwnerId = bestTech.User__c;
                }
                visitsToUpdate.add(v);
                openVisitCounts.put(bestTech.Id, (lowestWorkload != null ? lowestWorkload : 0) + 1);
            } else {
                Id managerId = (v.Case__r != null && v.Case__r.Service_Center__r != null && v.Case__r.Service_Center__r.Manager__c != null)
                    ? v.Case__r.Service_Center__r.Manager__c
                    : UserInfo.getUserId();
                managerTasks.add(new Task(
                    WhatId = v.Case__c,
                    OwnerId = managerId,
                    Subject = 'Unassigned Service Visit (' + v.Name + ') - Manual Technician Allocation Needed',
                    Priority = 'High',
                    Status = 'Not Started',
                    ActivityDate = Date.today()
                ));
            }
        }

        if (!visitsToUpdate.isEmpty()) {
            update visitsToUpdate;
        }
        if (!managerTasks.isEmpty()) {
            insert managerTasks;
        }

        System.debug('SOQL Queries AFTER TechnicianAssignmentService.assign: ' + Limits.getQueries() + ' / ' + Limits.getLimitQueries());
    }

    private static Integer compareEmpId(String a, String b) {
        if (a == b) return 0;
        if (a == null) return 1;
        if (b == null) return -1;
        return a.compareTo(b);
    }
}