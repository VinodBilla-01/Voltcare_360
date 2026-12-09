@IsTest
private class ServiceChargeCalculatorTest {
    @TestSetup
    static void setupData() {
        Account stdAcc = VoltCareTestDataFactory.createAccount('Standard Customer', false);
        Account amcAcc = VoltCareTestDataFactory.createAccount('AMC Customer', true);

        Case warrantyCase = new Case(Subject = 'Warranty Repair', Status = 'New', Origin = 'Phone', AccountId = stdAcc.Id, Billable__c = false);
        Case stdCase = new Case(Subject = 'Standard Repair', Status = 'New', Origin = 'Phone', AccountId = stdAcc.Id, Billable__c = true);
        Case amcCase = new Case(Subject = 'AMC Repair', Status = 'New', Origin = 'Phone', AccountId = amcAcc.Id, Billable__c = true);
        Case goodwillCase = new Case(Subject = 'Goodwill Repair', Status = 'New', Origin = 'Phone', AccountId = stdAcc.Id, Billable__c = true, Goodwill_Approved__c = true, Goodwill_Amount__c = 2000);
        insert new List<Case>{ warrantyCase, stdCase, amcCase, goodwillCase };

        // Enforce Billable__c = false on warrantyCase after before-create flow runs
        warrantyCase.Billable__c = false;
        update warrantyCase;

        Spare_Part__c part = VoltCareTestDataFactory.createSparePart('Compressor', 50, 1000);

        List<Service_Visit__c> visits = new List<Service_Visit__c>{
            new Service_Visit__c(Case__c = warrantyCase.Id, Scheduled_Date_Time__c = Datetime.now().addDays(1), Status__c = 'Scheduled'),
            new Service_Visit__c(Case__c = stdCase.Id, Scheduled_Date_Time__c = Datetime.now().addDays(1), Status__c = 'Scheduled'),
            new Service_Visit__c(Case__c = amcCase.Id, Scheduled_Date_Time__c = Datetime.now().addDays(1), Status__c = 'Scheduled'),
            new Service_Visit__c(Case__c = goodwillCase.Id, Scheduled_Date_Time__c = Datetime.now().addDays(1), Status__c = 'Scheduled')
        };
        insert visits;

        insert new List<Part_Usage__c>{
            new Part_Usage__c(Service_Visit__c = visits[0].Id, Spare_Part__c = part.Id, Quantity__c = 1),
            new Part_Usage__c(Service_Visit__c = visits[1].Id, Spare_Part__c = part.Id, Quantity__c = 1),
            new Part_Usage__c(Service_Visit__c = visits[2].Id, Spare_Part__c = part.Id, Quantity__c = 1),
            new Part_Usage__c(Service_Visit__c = visits[3].Id, Spare_Part__c = part.Id, Quantity__c = 1)
        };
    }

    @IsTest
    static void testAllCalculatorVariants() {
        List<Service_Visit__c> visits = [
            SELECT Id, Status__c, Service_Charge__c, Case__r.Subject
            FROM Service_Visit__c
            ORDER BY Case__r.Subject ASC
        ];
        Test.startTest();
        for (Service_Visit__c v : visits) {
            v.Status__c = 'Completed';
        }
        update visits;
        Test.stopTest();

        Map<String, Decimal> chargeBySubject = new Map<String, Decimal>();
        for (Service_Visit__c v : [SELECT Service_Charge__c, Case__r.Subject FROM Service_Visit__c]) {
            chargeBySubject.put(v.Case__r.Subject, v.Service_Charge__c);
        }

        Assert.areEqual(0, chargeBySubject.get('Warranty Repair'), 'Warranty visit should charge 0');
        Assert.areEqual(1768.82, chargeBySubject.get('Standard Repair'), 'Standard visit: (499 + 1000) * 1.18 = 1768.82');
        Assert.areEqual(944.00, chargeBySubject.get('AMC Repair'), 'AMC visit: (1000 * 0.80) * 1.18 = 944.00');
        Assert.areEqual(0, chargeBySubject.get('Goodwill Repair'), 'Goodwill of 2000 exceeds 1768.82 so charge floors at 0');
    }
}