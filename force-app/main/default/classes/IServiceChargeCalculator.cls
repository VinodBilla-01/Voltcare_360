public interface IServiceChargeCalculator {
    Decimal calculate(Service_Visit__c visit, Case parentCase);
}