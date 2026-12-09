@IsTest
private class PartUsageTriggerTest {
    @TestSetup
    static void setupData() {
        Account acc = VoltCareTestDataFactory.createAccount('Trigger Acc', false);
        Case c = new Case(Subject = 'Trigger Case', Status = 'New', Origin = 'Phone', AccountId = acc.Id);
        insert c;
        Service_Visit__c visit = new Service_Visit__c(Case__c = c.Id, Scheduled_Date_Time__c = Datetime.now().addDays(1), Status__c = 'Scheduled');
        insert visit;
        VoltCareTestDataFactory.createSparePart('Fan Motor', 250, 500);
    }

    @IsTest
    static void testPositiveUpdateDeleteUndeleteAndNegativeStock() {
        Service_Visit__c visit = [SELECT Id FROM Service_Visit__c LIMIT 1];
        Spare_Part__c part = [SELECT Id, Stock_Quantity__c FROM Spare_Part__c LIMIT 1];

        Test.startTest();
        Part_Usage__c pu = new Part_Usage__c(Service_Visit__c = visit.Id, Spare_Part__c = part.Id, Quantity__c = 10);
        insert pu;
        Assert.areEqual(240, [SELECT Stock_Quantity__c FROM Spare_Part__c WHERE Id = :part.Id].Stock_Quantity__c, 'Stock should decrease by 10 on insert');

        pu.Quantity__c = 15;
        update pu;
        Assert.areEqual(235, [SELECT Stock_Quantity__c FROM Spare_Part__c WHERE Id = :part.Id].Stock_Quantity__c, 'Stock should adjust by -5 on update');

        delete pu;
        Assert.areEqual(250, [SELECT Stock_Quantity__c FROM Spare_Part__c WHERE Id = :part.Id].Stock_Quantity__c, 'Stock should restore to 250 on delete');

        undelete pu;
        Assert.areEqual(235, [SELECT Stock_Quantity__c FROM Spare_Part__c WHERE Id = :part.Id].Stock_Quantity__c, 'Stock should deduct 15 again on undelete');

        try {
            insert new Part_Usage__c(Service_Visit__c = visit.Id, Spare_Part__c = part.Id, Quantity__c = 500);
            Assert.fail('Expected DmlException when requesting more than available stock');
        } catch (DmlException e) {
            Assert.isTrue(e.getMessage().contains('Only 235 units of in stock.'), 'Expected stock error message');
        }
        Test.stopTest();
    }

    @IsTest
    static void testBulk200PartUsages() {
        Service_Visit__c visit = [SELECT Id FROM Service_Visit__c LIMIT 1];
        Spare_Part__c part = [SELECT Id FROM Spare_Part__c LIMIT 1];

        List<Part_Usage__c> bulkUsages = new List<Part_Usage__c>();
        for (Integer i = 0; i < 200; i++) {
            bulkUsages.add(new Part_Usage__c(Service_Visit__c = visit.Id, Spare_Part__c = part.Id, Quantity__c = 1));
        }

        Test.startTest();
        insert bulkUsages;
        Test.stopTest();

        Assert.areEqual(50, [SELECT Stock_Quantity__c FROM Spare_Part__c WHERE Id = :part.Id].Stock_Quantity__c, '200 bulk records should reduce stock from 250 to 50');
    }
}