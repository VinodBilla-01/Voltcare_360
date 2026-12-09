public abstract class ServiceChargeCalculator implements IServiceChargeCalculator {
    @TestVisible
    protected Service_Rate__mdt rateConfig;

    public ServiceChargeCalculator() {
        List<Service_Rate__mdt> rates = [
            SELECT Visit_Fee__c, GST_Percent__c, AMC_Discount_Percent__c
            FROM Service_Rate__mdt
            WHERE DeveloperName = 'Default'
            LIMIT 1
        ];
        if (!rates.isEmpty()) {
            this.rateConfig = rates[0];
        } else {
            this.rateConfig = new Service_Rate__mdt(
                Visit_Fee__c = 499,
                GST_Percent__c = 18,
                AMC_Discount_Percent__c = 20
            );
        }
    }

    public Decimal calculate(Service_Visit__c visit, Case parentCase) {
        Decimal baseAmount = calculateBase(visit, parentCase);
        if (baseAmount == null || baseAmount <= 0) {
            return 0;
        }
        Decimal withGst = applyGst(baseAmount);
        Decimal finalAmount = deductGoodwill(withGst, parentCase);
        return finalAmount.setScale(2);
    }

    protected abstract Decimal calculateBase(Service_Visit__c visit, Case parentCase);

    protected Decimal getPartsCost(Service_Visit__c visit) {
        if (visit == null || visit.Id == null) {
            return 0;
        }
        Decimal totalParts = 0;
        for (Part_Usage__c usage : [
            SELECT Quantity__c, Unit_Price_at_Use__c
            FROM Part_Usage__c
            WHERE Service_Visit__c = :visit.Id
        ]) {
            Decimal qty = usage.Quantity__c != null ? usage.Quantity__c : 0;
            Decimal price = usage.Unit_Price_at_Use__c != null ? usage.Unit_Price_at_Use__c : 0;
            totalParts += (qty * price);
        }
        return totalParts;
    }

    protected Decimal applyGst(Decimal subtotal) {
        Decimal gstPct = (rateConfig != null && rateConfig.GST_Percent__c != null) ? rateConfig.GST_Percent__c : 0;
        return subtotal + (subtotal * gstPct / 100);
    }

    protected Decimal deductGoodwill(Decimal amountWithGst, Case parentCase) {
        if (parentCase != null && parentCase.Goodwill_Approved__c == true && parentCase.Goodwill_Amount__c != null) {
            amountWithGst -= parentCase.Goodwill_Amount__c;
        }
        return amountWithGst < 0 ? 0 : amountWithGst;
    }
}