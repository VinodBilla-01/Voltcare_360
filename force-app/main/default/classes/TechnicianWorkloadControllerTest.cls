@IsTest
private class TechnicianWorkloadControllerTest {
    @TestSetup
    static void setupUsers() {
        VoltCareTestDataFactory.createPlatformUser('w1', UserInfo.getUserId());
        VoltCareTestDataFactory.createPlatformUser('w2', UserInfo.getUserId());
    }

    private static String getNonAvailableStatus() {
        for (Schema.PicklistEntry pe : Technician__c.Status__c.getDescribe().getPicklistValues()) {
            if (pe.isActive() && pe.getValue() != 'Available') {
                return pe.getValue();
            }
        }
        return 'Available';
    }

    @IsTest
    static void testGetBoardDataAndReassign() {
        List<User> techUsers = [SELECT Id FROM User WHERE LastName LIKE 'Tech_w%' ORDER BY LastName ASC];
        Service_Center__c sc = VoltCareTestDataFactory.createServiceCenter('Banjara Hills Hub', 'Telangana', 'India', UserInfo.getUserId());
        Account acc = VoltCareTestDataFactory.createAccount('LWC Customer', false);

        String nonAvailableStatus = getNonAvailableStatus();

        Technician__c tech1 = new Technician__c(
            Name = 'Ravi Kumar',
            Service_Center__c = sc.Id,
            Skills__c = 'Air Conditioner;Refrigerator',
            Status__c = 'Available',
            Employee_ID__c = 'EMP-101',
            User__c = techUsers[0].Id
        );
        Technician__c tech2 = new Technician__c(
            Name = 'Suresh Reddy',
            Service_Center__c = sc.Id,
            Skills__c = 'Air Conditioner;Washing Machine',
            Status__c = nonAvailableStatus,
            Employee_ID__c = 'EMP-102',
            User__c = techUsers[1].Id
        );
        insert new List<Technician__c>{ tech1, tech2 };

        Case acCase = new Case(
            Subject = 'Cooling Issue',
            Status = 'New',
            Origin = 'Phone',
            AccountId = acc.Id,
            Service_Center__c = sc.Id,
            Product_Category__c = 'Air Conditioner'
        );
        Case wmCase = new Case(
            Subject = 'Drum Issue',
            Status = 'New',
            Origin = 'Phone',
            AccountId = acc.Id,
            Service_Center__c = sc.Id,
            Product_Category__c = 'Washing Machine'
        );
        insert new List<Case>{ acCase, wmCase };

        acCase.Service_Center__c = sc.Id;
        wmCase.Service_Center__c = sc.Id;
        update new List<Case>{ acCase, wmCase };

        Service_Visit__c assignedVisit = new Service_Visit__c(
            Case__c = acCase.Id,
            Scheduled_Date_Time__c = Datetime.now().addHours(4),
            Status__c = 'Scheduled'
        );
        Service_Visit__c unassignedVisit = new Service_Visit__c(
            Case__c = wmCase.Id,
            Scheduled_Date_Time__c = Datetime.now().addHours(6),
            Status__c = 'Scheduled'
        );
        insert new List<Service_Visit__c>{ assignedVisit, unassignedVisit };

        Test.startTest();
        TechnicianWorkloadController.BoardData board = TechnicianWorkloadController.getWorkloadBoardData();
        Assert.areEqual(2, board.technicians.size(), 'Should return 2 technicians');
        Assert.areEqual(1, board.availableTechnicians, 'Should count 1 available technician');
        Assert.areEqual(2, board.totalOpenVisits, 'Should count 2 open service visits');
        Assert.areEqual(1, board.unassignedVisits.size(), 'Washing machine visit should be unassigned');

        // Reassign unassigned visit to available technician (tech1)
        TechnicianWorkloadController.reassignVisit(unassignedVisit.Id, tech1.Id);
        Service_Visit__c updatedVisit = [SELECT Technician__c, OwnerId FROM Service_Visit__c WHERE Id = :unassignedVisit.Id];
        Assert.areEqual(tech1.Id, updatedVisit.Technician__c, 'Visit should now be assigned to Ravi Kumar');
        Assert.areEqual(techUsers[0].Id, updatedVisit.OwnerId, 'Visit OwnerId should update to Ravi Kumar linked User');

        // Verify null input throws AuraHandledException
        try {
            TechnicianWorkloadController.reassignVisit(null, tech1.Id);
            Assert.fail('Expected AuraHandledException when visitId is null');
        } catch (AuraHandledException e) {
            Assert.isNotNull(e.getMessage(), 'Exception message should be populated');
        }

        // Verify assigning to unavailable technician surfaces validation rule message
        Id fakeTechId = (Id)(Technician__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001AAA');
        try { TechnicianWorkloadController.reassignVisit(unassignedVisit.Id, fakeTechId); Assert.fail('Expected error'); } catch (AuraHandledException e) { Assert.isNotNull(e.getMessage()); }
        Id fakeVisitId = (Id)(Service_Visit__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001AAA');
        try { TechnicianWorkloadController.reassignVisit(fakeVisitId, tech1.Id); Assert.fail('Expected error'); } catch (AuraHandledException e) { Assert.isNotNull(e.getMessage()); }
        if (nonAvailableStatus != 'Available') {
            try {
                TechnicianWorkloadController.reassignVisit(unassignedVisit.Id, tech2.Id);
                Assert.fail('Expected AuraHandledException when assigning unavailable technician');
            } catch (AuraHandledException e) {
                Assert.isNotNull(e.getMessage(), 'Validation rule error should be wrapped in AuraHandledException');
            }
        }
        Test.stopTest();
    }
}