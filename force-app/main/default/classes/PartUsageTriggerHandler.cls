public class PartUsageTriggerHandler {
    @TestVisible
    private static Boolean hasExecuted = false;

    public static Boolean isTriggerEnabled() {
        Automation_Control__c ctrl = Automation_Control__c.getInstance();
        return ctrl == null || ctrl.Disable_Triggers__c != true;
    }

    public static void handleBeforeInsert(List<Part_Usage__c> newList) {
        if (!isTriggerEnabled()) {
            return;
        }
        Map<Id, Decimal> requestedByPart = new Map<Id, Decimal>();
        for (Part_Usage__c usage : newList) {
            if (usage.Spare_Part__c != null && usage.Quantity__c != null && usage.Quantity__c > 0) {
                Decimal currentReq = requestedByPart.containsKey(usage.Spare_Part__c) ? requestedByPart.get(usage.Spare_Part__c) : 0;
                requestedByPart.put(usage.Spare_Part__c, currentReq + usage.Quantity__c);
            }
        }
        if (requestedByPart.isEmpty()) {
            return;
        }
        Map<Id, Spare_Part__c> partMap = new Map<Id, Spare_Part__c>([
            SELECT Id, Stock_Quantity__c
            FROM Spare_Part__c
            WHERE Id IN :requestedByPart.keySet()
        ]);
        for (Part_Usage__c usage : newList) {
            if (usage.Spare_Part__c != null && partMap.containsKey(usage.Spare_Part__c)) {
                Decimal available = partMap.get(usage.Spare_Part__c).Stock_Quantity__c != null
                    ? partMap.get(usage.Spare_Part__c).Stock_Quantity__c
                    : 0;
                Decimal totalBatchReq = requestedByPart.get(usage.Spare_Part__c);
                if (totalBatchReq > available) {
                    usage.addError('Only ' + Integer.valueOf(available) + ' units of in stock.');
                }
            }
        }
    }

    public static void handleAfterInsert(List<Part_Usage__c> newList) {
        if (!isTriggerEnabled() || hasExecuted) {
            return;
        }
        hasExecuted = true;
        try {
            Map<Id, Decimal> deltaByPart = new Map<Id, Decimal>();
            for (Part_Usage__c usage : newList) {
                if (usage.Spare_Part__c != null && usage.Quantity__c != null) {
                    accumulateDelta(deltaByPart, usage.Spare_Part__c, -usage.Quantity__c);
                }
            }
            applyStockDeltas(deltaByPart);
        } finally {
            hasExecuted = false;
        }
    }

    public static void handleAfterUpdate(List<Part_Usage__c> newList, Map<Id, Part_Usage__c> oldMap) {
        if (!isTriggerEnabled() || hasExecuted) {
            return;
        }
        hasExecuted = true;
        try {
            Map<Id, Decimal> deltaByPart = new Map<Id, Decimal>();
            for (Part_Usage__c usage : newList) {
                Part_Usage__c oldUsage = oldMap.get(usage.Id);
                Decimal newQty = usage.Quantity__c != null ? usage.Quantity__c : 0;
                Decimal oldQty = oldUsage.Quantity__c != null ? oldUsage.Quantity__c : 0;
                if (usage.Spare_Part__c == oldUsage.Spare_Part__c) {
                    if (usage.Spare_Part__c != null && newQty != oldQty) {
                        accumulateDelta(deltaByPart, usage.Spare_Part__c, oldQty - newQty);
                    }
                } else {
                    if (oldUsage.Spare_Part__c != null) {
                        accumulateDelta(deltaByPart, oldUsage.Spare_Part__c, oldQty);
                    }
                    if (usage.Spare_Part__c != null) {
                        accumulateDelta(deltaByPart, usage.Spare_Part__c, -newQty);
                    }
                }
            }
            applyStockDeltas(deltaByPart);
        } finally {
            hasExecuted = false;
        }
    }

    public static void handleAfterDelete(List<Part_Usage__c> oldList) {
        if (!isTriggerEnabled() || hasExecuted) {
            return;
        }
        hasExecuted = true;
        try {
            Map<Id, Decimal> deltaByPart = new Map<Id, Decimal>();
            for (Part_Usage__c usage : oldList) {
                if (usage.Spare_Part__c != null && usage.Quantity__c != null) {
                    accumulateDelta(deltaByPart, usage.Spare_Part__c, usage.Quantity__c);
                }
            }
            applyStockDeltas(deltaByPart);
        } finally {
            hasExecuted = false;
        }
    }

    public static void handleAfterUndelete(List<Part_Usage__c> newList) {
        if (!isTriggerEnabled() || hasExecuted) {
            return;
        }
        hasExecuted = true;
        try {
            Map<Id, Decimal> deltaByPart = new Map<Id, Decimal>();
            for (Part_Usage__c usage : newList) {
                if (usage.Spare_Part__c != null && usage.Quantity__c != null) {
                    accumulateDelta(deltaByPart, usage.Spare_Part__c, -usage.Quantity__c);
                }
            }
            applyStockDeltas(deltaByPart);
        } finally {
            hasExecuted = false;
        }
    }

    private static void accumulateDelta(Map<Id, Decimal> deltaMap, Id partId, Decimal delta) {
        Decimal existing = deltaMap.containsKey(partId) ? deltaMap.get(partId) : 0;
        deltaMap.put(partId, existing + delta);
    }

    private static void applyStockDeltas(Map<Id, Decimal> deltaByPart) {
        if (deltaByPart.isEmpty()) {
            return;
        }
        Map<Id, Spare_Part__c> partsToUpdate = new Map<Id, Spare_Part__c>([
            SELECT Id, Stock_Quantity__c
            FROM Spare_Part__c
            WHERE Id IN :deltaByPart.keySet()
        ]);
        for (Id partId : deltaByPart.keySet()) {
            if (partsToUpdate.containsKey(partId)) {
                Spare_Part__c sp = partsToUpdate.get(partId);
                Decimal currentStock = sp.Stock_Quantity__c != null ? sp.Stock_Quantity__c : 0;
                sp.Stock_Quantity__c = currentStock + deltaByPart.get(partId);
            }
        }
        if (!partsToUpdate.isEmpty()) {
            update partsToUpdate.values();
        }
    }
}