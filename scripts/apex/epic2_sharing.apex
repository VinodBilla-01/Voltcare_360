Group qGroup = [SELECT Id FROM Group WHERE DeveloperName = 'Quality_Team' LIMIT 1];
List<User> uList = [SELECT Id FROM User WHERE IsActive = true AND UserType = 'Standard' ORDER BY CreatedDate ASC LIMIT 2];
Id userAId = uList.size() > 1 ? uList[1].Id : uList[0].Id;

if ([SELECT COUNT() FROM GroupMember WHERE GroupId = :qGroup.Id AND UserOrGroupId = :userAId] == 0) {
    insert new GroupMember(GroupId = qGroup.Id, UserOrGroupId = userAId);
}

List<Case> texasCases = [SELECT Id FROM Case WHERE Account.BillingState = 'Texas' LIMIT 1];
if (texasCases.isEmpty()) {
    List<Account> txAccts = [SELECT Id FROM Account WHERE BillingState = 'Texas' LIMIT 1];
    Case c = new Case(
        Subject = 'Texas Overflow Audit Case',
        Status = 'New',
        Origin = 'Phone',
        Priority = 'Medium',
        AccountId = txAccts.isEmpty() ? null : txAccts[0].Id
    );
    insert c;
    texasCases.add(c);
}

CaseShare cs = new CaseShare(
    CaseId = texasCases[0].Id,
    UserOrGroupId = userAId,
    CaseAccessLevel = 'Read',
    RowCause = Schema.CaseShare.RowCause.Manual
);
Database.insert(cs, false);
System.debug('Manual Share applied to Case Id: ' + texasCases[0].Id + ' for User Id: ' + userAId);