List<Case> bulkCases = new List<Case>();
for (Integer i = 1; i <= 200; i++) {
    bulkCases.add(new Case(
        Subject = 'Bulk Test Case ' + i,
        Status = 'New',
        Origin = 'Phone',
        Priority = 'Low'
    ));
}
insert bulkCases;
System.debug('Inserted 200 bulk Cases cleanly. Deleting test records now...');
delete bulkCases;
System.debug('Deleted all 200 bulk test Cases cleanly.');