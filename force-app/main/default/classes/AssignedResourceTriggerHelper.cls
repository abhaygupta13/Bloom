/*
*********************************************************
Apex Class Name    : AssignedResourceTriggerHelper 
Created Date       : Oct 22, 2026
@description       : This class is handling multipal methods of AssignedResource trigger.
@author            : Abhay Gupta
Modification Log   :
Ver   Date         : Author                               Modification
1.0  22-10-2026   : Abhay Gupta                           Initial Commit
*********************************************************
*/
public class AssignedResourceTriggerHelper {
    private static String NONE = 'None';
    private static String SCHEDULED = 'Scheduled';
    private static String DISPATCHED = 'Dispatched';
    private static String NOT_CHECKED_IN = 'Not Checked-In';
    private static String IN_PROGRESS = 'In Progress';
    private static List<String> toUpdateSAStatusList = new List<String>{ SCHEDULED, DISPATCHED, NOT_CHECKED_IN, IN_PROGRESS, NONE };
    
    public static void updateStatusAndOwnerIdOnWOAndSA(List<AssignedResource> newList, Map<Id, AssignedResource> oldMap) {
        ServiceAppointmentService objServiceAppointmentService = ServiceAppointmentService.getInstance();
        List<ServiceAppointment> serviceAppointmentsToUpdate = new List<ServiceAppointment>();
        List<WorkOrder> workOrdersToUpdate = new List<WorkOrder>();
        Set<Id> serviceResourceIds = new Set<Id>();
        Map<Id, Set<Id>> appointmentResourceMap = new Map<Id, Set<Id>>();
        
        for(AssignedResource ar: newList) {
            if(ar.ServiceAppointmentId != null && ar.ServiceResourceId != null && (oldMap == null || ar.ServiceResourceId != oldMap.get(ar.Id).ServiceResourceId)) {
                serviceResourceIds.add(ar.ServiceResourceId);
                if(!appointmentResourceMap.containsKey(ar.ServiceAppointmentId)) {
                	appointmentResourceMap.put(ar.ServiceAppointmentId, new Set<Id>());
                }
                appointmentResourceMap.get(ar.ServiceAppointmentId).add(ar.ServiceResourceId);
            }
        }
        
        if(!serviceResourceIds.isEmpty()) {
            Map<Id, ServiceResource> serviceResourceMap = new Map<Id, ServiceResource>(ServiceResourceService.getInstance().getServiceResourceByIds(serviceResourceIds));
            Map<Id, Id> appointmentOwnerMap = new Map<Id, Id>();
            
            for(Id appointmentId : appointmentResourceMap.keySet()) {
                Set<Id> serviceResourcesIds = appointmentResourceMap.get(appointmentId);
                
                for(Id srId: serviceResourcesIds) {
                    ServiceResource sr = serviceResourceMap.get(srId);
                    if (sr != null && !sr.Is_Contractor__c && sr.RelatedRecordId != null) {
                        appointmentOwnerMap.put(appointmentId, sr.RelatedRecordId);
                        continue;
                    }
                }
            }
            
            for (ServiceAppointment sa : objServiceAppointmentService.getServiceAppointmentsByIds(appointmentOwnerMap.keySet())) {
                Id ownerId = appointmentOwnerMap.get(sa.Id);
                if(ownerId != null && toUpdateSAStatusList.contains(sa.Status)) { 
                    serviceAppointmentsToUpdate.add(new ServiceAppointment(Id = sa.Id, ownerId = ownerId));
                
                    if(sa.ParentRecordId != null) {
                        workOrdersToUpdate.add(new WorkOrder(Id = sa.ParentRecordId, OwnerId = ownerId, Status = SCHEDULED));
                    }
                }
            }
            objServiceAppointmentService.updateServiceAppointmentsWithoutTrigger(serviceAppointmentsToUpdate);
            WorkOrderService.getInstance().updateWorkOrdersWithoutTrigger(workOrdersToUpdate);
    	}
    }
}