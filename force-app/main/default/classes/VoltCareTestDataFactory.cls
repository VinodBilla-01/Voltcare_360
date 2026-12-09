@IsTest
public class VoltCareTestDataFactory {
    public static User createPlatformUser(String aliasSuffix, Id managerId) {
        Profile p = [SELECT Id FROM Profile WHERE UserLicense.Name = 'Salesforce Platform' LIMIT 1];
        String uniqueKey = aliasSuffix + String.valueOf(Crypto.getRandomInteger()).replace('-', '').left(6);
        User u = new User(
            FirstName = 'Test',
            LastName = 'Tech_' + aliasSuffix,
            Alias = uniqueKey.left(8),
            Email = uniqueKey + '@voltcare360.test',
            Username = uniqueKey + '@voltcare360.test',
            CommunityNickname = uniqueKey,
            ProfileId = p.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ManagerId = managerId
        );
        insert u;

        List<PermissionSet> techPS = [
            SELECT Id FROM PermissionSet
            WHERE Name LIKE '%Technician%' AND IsOwnedByProfile = false
            LIMIT 1
        ];
        if (!techPS.isEmpty()) {
            insert new PermissionSetAssignment(AssigneeId = u.Id, PermissionSetId = techPS[0].Id);
        }
        return u;
    }

    public static Service_Center__c createServiceCenter(String name, String state, String country, Id managerId) {
        Service_Center__c sc = new Service_Center__c(
            Name = name,
            State__c = state,
            Country__c = country,
            Manager__c = managerId
        );
        insert sc;
        return sc;
    }

    public static Account createAccount(String name, Boolean amcActive) {
        Account acc = new Account(
            Name = name,
            BillingState = 'Telangana',
            BillingCountry = 'India',
            AMC_Active__c = amcActive
        );
        insert acc;
        return acc;
    }

    public static Spare_Part__c createSparePart(String name, Decimal stock, Decimal price) {
        String code = 'PC-' + String.valueOf(Math.abs(Crypto.getRandomInteger())).left(6);
        Spare_Part__c sp = new Spare_Part__c(
            Name = name,
            Part_Code__c = code,
            Stock_Quantity__c = stock,
            Reorder_Level__c = 5,
            Unit_Price__c = price
        );
        insert sp;
        return sp;
    }
}