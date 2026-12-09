@IsTest
private class TechnicianAssignmentServiceTest {
    @TestSetup
    static void setupUsers() {
        VoltCareTestDataFactory.createPlatformUser('t1', UserInfo.getUserId());
        VoltCareTestDataFactory.createPlatformUser('t2', UserInfo.getUserId());
    }

    @IsTest
    static void testSkillWorkloadTieBreakAndNoMatch() {
        List<User> techUsers = [SELECT Id FROM User WHERE LastName LIKE 'Tech_t%' ORDER BY LastName ASC];
        User techUser1 = techUsers[0];
        User techUser2 = techUsers[1];

        Service_Center__c sc = VoltCareTestDataFactory.createServiceCenter('Hyderabad Center', 'Telangana', 'India', UserInfo.getUserId());
        Account acc = VoltCareTestDataFactory.createAccount('Assign Acc', false);

        Technician__c techA = new Technician__c(Name = 'Tech A', Service_Center__c = sc.Id, Skills__c = 'Air Conditioner', Status__c = 'Available', Employee_ID__c = 'EMP-001', User__c = techUser1.Id);
        Technician__c techB = new Technician__c(Name = 'Tech B', Service_Center__c = sc.Id, Skills__c = 'Air Conditioner', Status__c = 'Available', Employee_ID__c = 'EMP-002', User__c = techUser2.Id);
        insert new List<Technician__c>{ techA, techB };

        Case acCase1 = new Case(Subject = 'AC Case 1', Status = 'New', Origin = 'Phone', AccountId = acc.Id, Service_Center__c = sc.Id, Product_Category__c = 'Air Conditioner');
        Case acCase2 = new Case(Subject = 'AC Case 2', Status = 'New', Origin = 'Phone', AccountId = acc.Id, Service_Center__c = sc.Id, Product_Category__c = 'Air Conditioner');
        Case wmCase = new Case(Subject = 'WM Case', Status = 'New', Origin = 'Phone', AccountId = acc.Id, Service_Center__c = sc.Id, Product_Category__c = 'Washing Machine');
        insert new List<Case>{ acCase1, acCase2, wmCase };

        Test.startTest();
        Service_Visit__c v1 = new Service_Visit__c(Case__c = acCase1.Id, Scheduled_Date_Time__c = Datetime.now().addDays(1), Status__c = 'Scheduled');
        insert v1;
        Service_Visit__c v1After = [SELECT Technician__c, OwnerId FROM Service_Visit__c WHERE Id = :v1.Id];
        Assert.areEqual(techA.Id, v1After.Technician__c, 'Tie should go to lowest Employee ID (EMP-001)');
        Assert.areEqual(techUser1.Id, v1After.OwnerId, 'Visit OwnerId should become Technician linked User');

        Service_Visit__c v2 = new Service_Visit__c(Case__c = acCase2.Id, Scheduled_Date_Time__c = Datetime.now().addDays(1), Status__c = 'Scheduled');
        insert v2;
        Service_Visit__c v2After = [SELECT Technician__c, OwnerId FROM Service_Visit__c WHERE Id = :v2.Id];
        Assert.areEqual(techB.Id, v2After.Technician__c, 'Second visit should balance workload to Tech B');
        Assert.areEqual(techUser2.Id, v2After.OwnerId, 'Second visit OwnerId should become Tech B User');

        Service_Visit__c vNoMatch = new Service_Visit__c(Case__c = wmCase.Id, Scheduled_Date_Time__c = Datetime.now().addDays(1), Status__c = 'Scheduled');
        insert vNoMatch;
        Assert.isNull([SELECT Technician__c FROM Service_Visit__c WHERE Id = :vNoMatch.Id].Technician__c, 'No matching skill should leave visit unassigned');
        Assert.areEqual(1, [SELECT COUNT() FROM Task WHERE WhatId = :wmCase.Id], 'Center Manager should receive a Task on the Case when no technician matches');

        System.runAs(techUser1) {
            Assert.areEqual(1, [SELECT COUNT() FROM Service_Visit__c WHERE OwnerId = :techUser1.Id], 'Platform-licensed technician user should see assigned visit');
        }
        Test.stopTest();
    }
}