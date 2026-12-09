public class ServiceChargeCalculatorFactory {
    public static IServiceChargeCalculator getCalculator(Case c, Account a) {
        if (c != null && c.Billable__c == false && c.Goodwill_Approved__c != true) {
            return new WarrantyChargeCalculator();
        }
        if (a != null && a.AMC_Active__c == true) {
            return new AmcChargeCalculator();
        }
        return new StandardChargeCalculator();
    }
}