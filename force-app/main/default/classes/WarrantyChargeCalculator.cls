public class WarrantyChargeCalculator extends ServiceChargeCalculator {
    protected override Decimal calculateBase(Service_Visit__c visit, Case parentCase) {
        return 0;
    }
}