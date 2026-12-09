Group qGroup = [SELECT Id FROM Group WHERE DeveloperName = 'Quality_Team' LIMIT 1];
List<User> uList = [SELECT Id FROM User WHERE IsActive = true AND UserType = 'Standard' ORDER BY CreatedDate ASC LIMIT 2];
Id userAId = uList.size() > 1 ? uList[1].Id : uList[0].Id;

if ([SELECT COUNT() FROM GroupMember WHERE GroupId = :qGroup.Id AND UserOrGroupId = :userAId] == 0) {
    insert new GroupMember(GroupId = qGroup.Id, UserOrGroupId = userAId);
}
System.debug('GroupMember verified for User: ' + userAId);