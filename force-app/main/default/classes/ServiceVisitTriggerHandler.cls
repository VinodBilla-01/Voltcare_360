public class ServiceVisitTriggerHandler {
    public static void handleBeforeUpdate(List<Service_Visit__c> newList, Map<Id, Service_Visit__c> oldMap) {
        Automation_Control__c ctrl = Automation_Control__c.getInstance();
        if (ctrl != null && ctrl.Disable_Triggers__c == true) {
            return;
        }
        Set<Id> caseIds = new Set<Id>();
        List<Service_Visit__c> completedVisits = new List<Service_Visit__c>();
        for (Service_Visit__c visit : newList) {
            Service_Visit__c oldVisit = oldMap.get(visit.Id);
            if (visit.Status__c == 'Completed' && oldVisit.Status__c != 'Completed') {
                completedVisits.add(visit);
                if (visit.Case__c != null) {
                    caseIds.add(visit.Case__c);
                }
            }
        }
        if (completedVisits.isEmpty()) {
            return;
        }
        Map<Id, Case> caseMap = caseIds.isEmpty()
            ? new Map<Id, Case>()
            : new Map<Id, Case>([
                SELECT Id, Billable__c, Goodwill_Approved__c, Goodwill_Amount__c, AccountId,
                       Account.AMC_Active__c
                FROM Case
                WHERE Id IN :caseIds
            ]);

        for (Service_Visit__c visit : completedVisits) {
            Case parentCase = caseMap.get(visit.Case__c);
            Account parentAcc = parentCase != null ? parentCase.Account : null;
            IServiceChargeCalculator calc = ServiceChargeCalculatorFactory.getCalculator(parentCase, parentAcc);
            visit.Service_Charge__c = calc.calculate(visit, parentCase);
        }
    }
}