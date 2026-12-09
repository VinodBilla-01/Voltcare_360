trigger ServiceVisitTrigger on Service_Visit__c (before update) {
    if (Trigger.isBefore && Trigger.isUpdate) {
        ServiceVisitTriggerHandler.handleBeforeUpdate(Trigger.new, Trigger.oldMap);
    }
}