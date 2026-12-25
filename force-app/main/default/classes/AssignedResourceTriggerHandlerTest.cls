/*
*********************************************************
Apex Class Name    : AssignedResourceTriggerHandlerTest
Created Date       : Oct 22, 2026
@description       : Test class for AssignedResourceTriggerHandler and AssignedResourceTriggerHelper.
@author            : Mayank
Modification Log   :
Ver   Date         : Author                               Modification
1.0   22-10-2026   : Mayank                               Initial Commit
*********************************************************
*/
@IsTest
private class AssignedResourceTriggerHandlerTest {

    private static final Integer BULK_RECORD_COUNT = 20;
    private static final Integer ESTIMATED_TRAVEL_TIME_MINUTES = 15;
    private static final String STATUS_SCHEDULED = 'Scheduled';
    private static final String PROFILE_SYSTEM_ADMIN = 'System Administrator';
    private static final String USERNAME_SUFFIX = '@' + UserInfo.getOrganizationId() + '.bloomtest.com';
    private static final String TECHNICIAN_USERNAME = 'ar.technician' + USERNAME_SUFFIX;
    private static final String CONTRACTOR_USERNAME = 'ar.contractor' + USERNAME_SUFFIX;
    private static final String TECHNICIAN_RESOURCE_NAME = 'AR Test Technician';
    private static final String CONTRACTOR_RESOURCE_NAME = 'AR Test Contractor';
    private static final String RESOURCE_TYPE_TECHNICIAN = 'T';
    private static final String TERRITORY_TYPE_PRIMARY = 'P';
    private static final String OPERATING_HOURS_NAME = 'AR Test Operating Hours';
    private static final String TERRITORY_NAME = 'AR Test Territory';
    private static final String WORK_ORDER_SUBJECT = 'AR Test Work Order';
    private static final String WORK_TYPE_NAME = 'DLP';
    private static final Decimal WORK_TYPE_ESTIMATED_DURATION = 1;
    private static final String DURATION_TYPE_HOURS = 'Hours';
    private static final String ELIGIBLE_APPOINTMENT_SUBJECT = 'AR Eligible Appointment';
    private static final String INELIGIBLE_APPOINTMENT_SUBJECT = 'AR Ineligible Appointment';
    private static final String TIME_ZONE_KEY = 'Asia/Kolkata';
    private static final String LOCALE_KEY = 'en_US';
    private static final String EMAIL_ENCODING_KEY = 'UTF-8';

    @TestSetup
    static void setupTestData() {
        User technicianUser = buildUser(TECHNICIAN_USERNAME, 'artech');
        User contractorUser = buildUser(CONTRACTOR_USERNAME, 'arcont');

        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert new List<User>{ technicianUser, contractorUser };
        }

        // Disable triggers so setup data does not fire unrelated automation.
        TriggerDispatcher.disableAllTriggers();

        OperatingHours operatingHoursRecord = new OperatingHours(Name = OPERATING_HOURS_NAME, TimeZone = TIME_ZONE_KEY);
        insert operatingHoursRecord;

        ServiceTerritory territory = new ServiceTerritory(
            Name = TERRITORY_NAME,
            OperatingHoursId = operatingHoursRecord.Id,
            IsActive = true
        );
        insert territory;

        ServiceResource technicianResource = new ServiceResource(
            Name = TECHNICIAN_RESOURCE_NAME,
            RelatedRecordId = technicianUser.Id,
            ResourceType = RESOURCE_TYPE_TECHNICIAN,
            IsActive = true,
            Is_Contractor__c = false
        );
        ServiceResource contractorResource = new ServiceResource(
            Name = CONTRACTOR_RESOURCE_NAME,
            RelatedRecordId = contractorUser.Id,
            ResourceType = RESOURCE_TYPE_TECHNICIAN,
            IsActive = true,
            Is_Contractor__c = true
        );
        insert new List<ServiceResource>{ technicianResource, contractorResource };

        Date effectiveStartDate = System.today().addDays(-1);
        insert new List<ServiceTerritoryMember>{
            new ServiceTerritoryMember(
                ServiceResourceId = technicianResource.Id,
                ServiceTerritoryId = territory.Id,
                TerritoryType = TERRITORY_TYPE_PRIMARY,
                EffectiveStartDate = effectiveStartDate
            ),
            new ServiceTerritoryMember(
                ServiceResourceId = contractorResource.Id,
                ServiceTerritoryId = territory.Id,
                TerritoryType = TERRITORY_TYPE_PRIMARY,
                EffectiveStartDate = effectiveStartDate
            )
        };

        WorkType workTypeRecord = new WorkType(
            Name = WORK_TYPE_NAME,
            EstimatedDuration = WORK_TYPE_ESTIMATED_DURATION,
            DurationType = DURATION_TYPE_HOURS
        );
        insert workTypeRecord;

        List<WorkOrder> workOrders = new List<WorkOrder>();
        for (Integer i = 0; i <= BULK_RECORD_COUNT; i++) {
            workOrders.add(new WorkOrder(Subject = WORK_ORDER_SUBJECT, ServiceTerritoryId = territory.Id));
        }
        insert workOrders;

        Datetime earliestStart = System.now().addDays(1);
        List<ServiceAppointment> appointments = new List<ServiceAppointment>();
        for (Integer i = 0; i < BULK_RECORD_COUNT; i++) {
            appointments.add(buildAppointment(workOrders[i].Id, territory.Id, earliestStart, ELIGIBLE_APPOINTMENT_SUBJECT, STATUS_SCHEDULED));
        }
        appointments.add(buildAppointment(workOrders[BULK_RECORD_COUNT].Id, territory.Id, earliestStart, INELIGIBLE_APPOINTMENT_SUBJECT, null));
        insert appointments;

        TriggerDispatcher.enableAllTriggers();
    }

    @IsTest
    static void testAfterInsertUpdatesOwnerForTechnicianInBulk() {
        disableServiceAppointmentTrigger();
        ServiceResource technician = getServiceResourceByName(TECHNICIAN_RESOURCE_NAME);
        List<ServiceAppointment> appointments = getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT);
        List<AssignedResource> assignedResources = buildAssignedResources(appointments, technician.Id);
        User technicianUser = new User(Id = technician.RelatedRecordId);

        Test.startTest();
        System.runAs(technicianUser) {
            insert assignedResources;
        }
        Test.stopTest();

        List<ServiceAppointment> updatedAppointments = getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT);
        Assert.areEqual(BULK_RECORD_COUNT, updatedAppointments.size(), 'All eligible appointments should be returned.');
        for (ServiceAppointment appointment : updatedAppointments) {
            Assert.areEqual(technician.RelatedRecordId, appointment.OwnerId, 'Appointment owner should be the technician user.');
        }
        for (WorkOrder workOrderRecord : getWorkOrdersByIds(getParentRecordIds(updatedAppointments))) {
            Assert.areEqual(technician.RelatedRecordId, workOrderRecord.OwnerId, 'Work order owner should be the technician user.');
            Assert.areEqual(STATUS_SCHEDULED, workOrderRecord.Status, 'Work order status should be Scheduled.');
        }
    }

    @IsTest
    static void testAfterInsertSkipsContractorResource() {
        disableServiceAppointmentTrigger();
        ServiceResource contractor = getServiceResourceByName(CONTRACTOR_RESOURCE_NAME);
        List<ServiceAppointment> appointments = getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT);
        List<AssignedResource> assignedResources = buildAssignedResources(appointments, contractor.Id);

        Test.startTest();
        insert assignedResources;
        Test.stopTest();

        for (ServiceAppointment appointment : getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT)) {
            Assert.areNotEqual(contractor.RelatedRecordId, appointment.OwnerId, 'Appointment owner should not change for a contractor.');
        }
        for (WorkOrder workOrderRecord : getWorkOrdersByIds(getParentRecordIds(appointments))) {
            Assert.areNotEqual(contractor.RelatedRecordId, workOrderRecord.OwnerId, 'Work order owner should not change for a contractor.');
        }
    }

    @IsTest
    static void testAfterInsertSkipsIneligibleStatus() {
        disableServiceAppointmentTrigger();
        ServiceResource technician = getServiceResourceByName(TECHNICIAN_RESOURCE_NAME);
        List<ServiceAppointment> appointments = getAppointmentsBySubject(INELIGIBLE_APPOINTMENT_SUBJECT);
        List<AssignedResource> assignedResources = buildAssignedResources(appointments, technician.Id);

        Test.startTest();
        insert assignedResources;
        Test.stopTest();

        List<ServiceAppointment> updatedAppointments = getAppointmentsBySubject(INELIGIBLE_APPOINTMENT_SUBJECT);
        Assert.areEqual(1, updatedAppointments.size(), 'One ineligible appointment should exist.');
        
    }

    @IsTest
    static void testAfterUpdateReassignsToTechnician() {
        disableServiceAppointmentTrigger();
        ServiceResource technician = getServiceResourceByName(TECHNICIAN_RESOURCE_NAME);
        ServiceResource contractor = getServiceResourceByName(CONTRACTOR_RESOURCE_NAME);
        List<ServiceAppointment> appointments = getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT);
        List<AssignedResource> assignedResources = buildAssignedResources(appointments, contractor.Id);
        insert assignedResources;
        List<AssignedResource> assignedResourcesToUpdate = new List<AssignedResource>();
        for (AssignedResource assignedResourceRecord : assignedResources) {
            assignedResourcesToUpdate.add(new AssignedResource(Id = assignedResourceRecord.Id, ServiceResourceId = technician.Id));
        }

        Test.startTest();
        update assignedResourcesToUpdate;
        Test.stopTest();

        List<ServiceAppointment> updatedAppointments = getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT);
        for (ServiceAppointment appointment : updatedAppointments) {
            Assert.areEqual(technician.RelatedRecordId, appointment.OwnerId, 'Appointment owner should be the reassigned technician.');
        }
        for (WorkOrder workOrderRecord : getWorkOrdersByIds(getParentRecordIds(updatedAppointments))) {
            Assert.areEqual(technician.RelatedRecordId, workOrderRecord.OwnerId, 'Work order owner should be the reassigned technician.');
            Assert.areEqual(STATUS_SCHEDULED, workOrderRecord.Status, 'Work order status should be Scheduled.');
        }
    }

    @IsTest
    static void testAfterUpdateWithoutResourceChange() {
        disableServiceAppointmentTrigger();
        ServiceResource contractor = getServiceResourceByName(CONTRACTOR_RESOURCE_NAME);
        List<ServiceAppointment> appointments = getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT);
        Map<Id, Id> originalOwnerMap = getOwnerMap(appointments);
        List<AssignedResource> assignedResources = buildAssignedResources(appointments, contractor.Id);
        insert assignedResources;

        List<AssignedResource> assignedResourcesToUpdate = new List<AssignedResource>();
        for (AssignedResource assignedResourceRecord : assignedResources) {
            assignedResourcesToUpdate.add(new AssignedResource(Id = assignedResourceRecord.Id, EstimatedTravelTime = ESTIMATED_TRAVEL_TIME_MINUTES));
        }

        Test.startTest();
        update assignedResourcesToUpdate;
        Test.stopTest();

        for (ServiceAppointment appointment : getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT)) {
            Assert.areEqual(originalOwnerMap.get(appointment.Id), appointment.OwnerId, 'Owner should not change when the resource is unchanged.');
        }
    }

    @IsTest
    static void testTriggerDisabledSkipsProcessing() {
        disableServiceAppointmentTrigger();
        ServiceResource technician = getServiceResourceByName(TECHNICIAN_RESOURCE_NAME);
        List<ServiceAppointment> appointments = getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT);
        Map<Id, Id> originalOwnerMap = getOwnerMap(appointments);
        List<AssignedResource> assignedResources = buildAssignedResources(appointments, technician.Id);
        AssignedResourceTriggerHandler.isTriggerDisabled = true;

        Test.startTest();
        insert assignedResources;
        Test.stopTest();

        Assert.isTrue(new AssignedResourceTriggerHandler().isDisabled(), 'Handler should report disabled.');
        for (ServiceAppointment appointment : getAppointmentsBySubject(ELIGIBLE_APPOINTMENT_SUBJECT)) {
            Assert.areEqual(originalOwnerMap.get(appointment.Id), appointment.OwnerId, 'Owner should not change when the trigger is disabled.');
        }
    }

    @IsTest
    static void testUnusedHandlerContexts() {
        AssignedResourceTriggerHandler handler = new AssignedResourceTriggerHandler();
        List<SObject> emptyList = new List<SObject>();
        Map<Id, SObject> emptyMap = new Map<Id, SObject>();

        Test.startTest();
        handler.beforeInsert(emptyList);
        handler.beforeUpdate(emptyList, emptyMap, emptyList, emptyMap);
        handler.beforeDelete(emptyList, emptyMap);
        handler.afterDelete(emptyList, emptyMap);
        handler.afterUnDelete(emptyList, emptyMap);
        Test.stopTest();

        Assert.isFalse(handler.isDisabled(), 'Handler should be enabled by default.');
    }

    private static void disableServiceAppointmentTrigger() {
        ServiceAppointmentTriggerHandler.isTriggerDisabled = true;
    }

    private static User buildUser(String username, String alias) {
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = :PROFILE_SYSTEM_ADMIN LIMIT 1];
        return new User(
            ProfileId = adminProfile.Id,
            Username = username,
            Email = username,
            LastName = alias,
            Alias = alias,
            TimeZoneSidKey = TIME_ZONE_KEY,
            LocaleSidKey = LOCALE_KEY,
            LanguageLocaleKey = LOCALE_KEY,
            EmailEncodingKey = EMAIL_ENCODING_KEY
        );
    }

    private static ServiceAppointment buildAppointment(Id workOrderId, Id territoryId, Datetime earliestStart, String subject, String status) {
        ServiceAppointment appointment = new ServiceAppointment(
            ParentRecordId = workOrderId,
            ServiceTerritoryId = territoryId,
            Subject = subject,
            EarliestStartTime = earliestStart,
            DueDate = earliestStart.addDays(2),
            SchedStartTime = earliestStart,
            SchedEndTime = earliestStart.addHours(1)
        );
        if (status != null) {
            appointment.Status = status;
        }
        return appointment;
    }

    private static List<AssignedResource> buildAssignedResources(List<ServiceAppointment> appointments, Id serviceResourceId) {
        List<AssignedResource> assignedResources = new List<AssignedResource>();
        for (ServiceAppointment appointment : appointments) {
            assignedResources.add(new AssignedResource(ServiceAppointmentId = appointment.Id, ServiceResourceId = serviceResourceId));
        }
        return assignedResources;
    }

    private static ServiceResource getServiceResourceByName(String resourceName) {
        return [SELECT Id, RelatedRecordId, Is_Contractor__c FROM ServiceResource WHERE Name = :resourceName LIMIT 1];
    }

    private static List<ServiceAppointment> getAppointmentsBySubject(String subject) {
        return [SELECT Id, OwnerId, Status, ParentRecordId FROM ServiceAppointment WHERE Subject = :subject];
    }

    private static List<WorkOrder> getWorkOrdersByIds(Set<Id> workOrderIds) {
        return [SELECT Id, OwnerId, Status FROM WorkOrder WHERE Id IN :workOrderIds];
    }
    private static Set<Id> getParentRecordIds(List<ServiceAppointment> appointments) {
        Set<Id> parentRecordIds = new Set<Id>();
        for (ServiceAppointment appointment : appointments) {
            parentRecordIds.add(appointment.ParentRecordId);
        }
        return parentRecordIds;
    }

    private static Map<Id, Id> getOwnerMap(List<ServiceAppointment> appointments) {
        Map<Id, Id> ownerMap = new Map<Id, Id>();
        for (ServiceAppointment appointment : appointments) {
            ownerMap.put(appointment.Id, appointment.OwnerId);
        }
        return ownerMap;
    }
}