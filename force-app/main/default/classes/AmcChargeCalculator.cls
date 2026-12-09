public class AmcChargeCalculator extends ServiceChargeCalculator {
    protected override Decimal calculateBase(Service_Visit__c visit, Case parentCase) {
        Decimal partsCost = getPartsCost(visit);
        Decimal discountPct = (rateConfig != null && rateConfig.AMC_Discount_Percent__c != null) ? rateConfig.AMC_Discount_Percent__c : 0;
        return partsCost - (partsCost * discountPct / 100);
    }
}