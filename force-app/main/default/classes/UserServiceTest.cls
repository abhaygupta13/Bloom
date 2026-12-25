/*
* @Author : Jayprakash Bharti
* @CreatedDate : 7th AUG 2024
* @Description : 
*/
/*****************************************************************************************************
* Version       Author      Date             Comment       
* 1.0           Jayprakash  20AUG2024        Test  GIS Integration Implementation
*****************************************************************************************************/
@isTest
private class UserServiceTest {

    @isTest static void TestMethod1(){
        Profile profileDetail = [SELECT Id FROM Profile WHERE Name='CRM Operations'];
        String orgId = UserInfo.getOrganizationId();
        String dateString = String.valueof(Datetime.now()).replace(' ','').replace(':','').replace('-','');
        Integer randomInt = Integer.valueOf(math.rint(math.random()*1000000));
        String uniqueName = orgId + dateString + randomInt;
        User userRecord = new User(Alias = 'Zaki', Email='Zakial@gmail.com', 
                                   EmailEncodingKey='UTF-8', LastName='Zaki Al Bakri', LanguageLocaleKey='en_US', 
                                   LocaleSidKey='en_US', ProfileId = profileDetail.id, 
                                   TimeZoneSidKey='Asia/Dubai', UserName= uniqueName+'@mail.com');
        insert userRecord;
        User userRecord2 = new User(Alias = 'Zaki2', Email='Zakial2@gmail.com', 
                                    EmailEncodingKey='UTF-8', LastName='Zaki A2l Bakri', LanguageLocaleKey='en_US', 
                                    LocaleSidKey='en_US', ProfileId = profileDetail.id, 
                                    TimeZoneSidKey='Asia/Dubai', UserName= uniqueName+'3232'+'@mail.com');
        insert userRecord2;
        Set<Id> userIds = new Set<Id>{userRecord.Id, userRecord2.Id};
        Set<String> salesManagerEmailSet = new Set<String>{uniqueName+'@mail.com',uniqueName+'3232'+'@mail.com'};
        
        Test.startTest();
		UserService objUserService = UserService.getInstance();
		objUserService.hasBypassEmail();
		objUserService.hasBypassIntegration();
		objUserService.hasBypassTrigger();
		objUserService.getUsersByIds(userIds);
		objUserService.getUsersAndManagerDetailsByUserIds(userIds);
		objUserService.getUsersByEmails(salesManagerEmailSet);
        objUserService.getUsersByEmail('Zaki Al Bakri');
        objUserService.getUsersByTitles(new list<String>{'Salesforce Manager'});
		objUserService.getUsersById(userRecord.Id);
        objUserService.getActiveUsersWithEmailByIds(new set<id>{userRecord.Id});
		objUserService.getUserIdByUserName(userRecord.Username);

		Test.stopTest();
    }

    @isTest static void testQueueMemberEmailsAndUserLookups(){
        Profile profileDetail = [SELECT Id FROM Profile WHERE Name='CRM Operations'];
        String uniqueName = UserInfo.getOrganizationId() + String.valueOf(Datetime.now().getTime());
        User queueMember = new User(Alias = 'qmem', Email='queuemember@test.com',
                                    EmailEncodingKey='UTF-8', LastName='Queue Member', LanguageLocaleKey='en_US',
                                    LocaleSidKey='en_US', ProfileId = profileDetail.Id,
                                    TimeZoneSidKey='Asia/Dubai', UserName= 'qm' + uniqueName + '@mail.com');
        insert queueMember;
        Group testQueue = new Group(Name = 'Test Member Queue', Type = 'Queue');
        Group publicGroup = new Group(Name = 'Test Member Group', Type = 'Regular');
        insert new List<Group>{ testQueue, publicGroup };
        insert new List<GroupMember>{
            new GroupMember(GroupId = testQueue.Id, UserOrGroupId = queueMember.Id),
            new GroupMember(GroupId = testQueue.Id, UserOrGroupId = publicGroup.Id)
        };

        Test.startTest();
        UserService objUserService = UserService.getInstance();
        Map<Id, Set<String>> emailsByQueueId = objUserService.getQueueMemberEmailsByQueueIds(new Set<Id>{ testQueue.Id });
        List<User> usersByUsername = objUserService.getUsersByNameOrUsername(new Set<String>{ queueMember.Username });
        List<User> usersForBlankNames = objUserService.getUsersByNameOrUsername(new Set<String>());
        List<User> usersForBlankIds = objUserService.getActiveUsersWithEmailByIds(new Set<Id>());
        Map<Id, User> activeUsers = objUserService.getActiveUsersByIds(new Set<Id>{ queueMember.Id });
        Test.stopTest();

        System.assert(emailsByQueueId.get(testQueue.Id).contains('queuemember@test.com'), 'Queue member email should be returned');
        System.assertEquals(1, emailsByQueueId.get(testQueue.Id).size(), 'Only user members should be returned');
        System.assertEquals(1, usersByUsername.size(), 'User should be found by username');
        System.assert(usersForBlankNames.isEmpty(), 'No users expected for blank names');
        System.assert(usersForBlankIds.isEmpty(), 'No users expected for blank ids');
        System.assert(activeUsers.containsKey(queueMember.Id), 'Active user should be returned');
    }

    @isTest static void testGetHeadOfSalesUser(){
        Profile profileDetail = [SELECT Id FROM Profile WHERE Name='Executive Director Sales CRM & Leasing'];
        String uniqueName = UserInfo.getOrganizationId() + String.valueOf(Datetime.now().getTime());
        insert new User(Alias = 'hos', Email='headofsales@test.com',
                        EmailEncodingKey='UTF-8', LastName='Head Of Sales', LanguageLocaleKey='en_US',
                        LocaleSidKey='en_US', ProfileId = profileDetail.Id,
                        TimeZoneSidKey='Asia/Dubai', UserName= 'hos' + uniqueName + '@mail.com');

        Test.startTest();
        User headOfSales = UserService.getInstance().getHeadOfSalesUser();
        Test.stopTest();

        System.assertNotEquals(null, headOfSales, 'Head of Sales user should be returned');
    }
}