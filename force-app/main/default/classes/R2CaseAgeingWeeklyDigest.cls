public with sharing class R2CaseAgeingWeeklyDigest implements Schedulable {
    public void execute(SchedulableContext sc) {
        List<Report> reps = [SELECT Id, Name FROM Report WHERE DeveloperName = 'R2_Case_Ageing_Matrix' LIMIT 1];
        if (reps.isEmpty()) return;

        Reports.ReportResults results = Reports.ReportManager.runReport(reps[0].Id, true);
        Reports.ReportFactWithDetails factDetails = (Reports.ReportFactWithDetails) results.getFactMap().get('T!T');
        Decimal totalOpen = (factDetails != null && !factDetails.getAggregates().isEmpty())
            ? (Decimal) factDetails.getAggregates()[0].getValue() : 0;

        Set<Id> userIds = new Set<Id>();
        for (GroupMember gm : [SELECT UserOrGroupId FROM GroupMember WHERE Group.DeveloperName = 'Center_Managers']) {
            if (String.valueOf(gm.UserOrGroupId).startsWith('005')) {
                userIds.add(gm.UserOrGroupId);
            }
        }
        if (userIds.isEmpty()) userIds.add(UserInfo.getUserId());

        List<String> toAddresses = new List<String>();
        for (User u : [SELECT Email FROM User WHERE Id IN :userIds AND IsActive = true]) {
            toAddresses.add(u.Email);
        }

        if (!toAddresses.isEmpty()) {
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(toAddresses);
            mail.setSubject('VoltCare Weekly Digest: R2 Case Ageing Matrix (' + Date.today().format() + ')');
            mail.setPlainTextBody(
                'Hello Center Managers,\n\n' +
                'Your weekly R2 Case Ageing Matrix report has executed.\n' +
                'Total Open Cases Tracked Across Ageing Buckets: ' + totalOpen + '\n\n' +
                'View full report in Salesforce: ' + URL.getOrgDomainUrl().toExternalForm() + '/' + reps[0].Id
            );
            if (!Test.isRunningTest()) {
                Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
            }
        }
    }
}