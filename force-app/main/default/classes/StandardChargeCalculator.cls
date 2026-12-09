public class StandardChargeCalculator extends ServiceChargeCalculator {
    protected override Decimal calculateBase(Service_Visit__c visit, Case parentCase) {
        Decimal visitFee = (rateConfig != null && rateConfig.Visit_Fee__c != null) ? rateConfig.Visit_Fee__c : 0;
        return visitFee + getPartsCost(visit);
    }
}