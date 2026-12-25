/*
* @Author : Biswajeet Samal
* @CreatedDate : 7th AUG 2024
* @Description : Async Trigger framework dispatcher
---------------------------------------------------------------------------------------------------
Version       Author        Date             Comment                                                                       
1.0           Biswajeet     07AUG2024        Initial draft 
2.0           Abhay Gupta   15OCT2026        Checking ByPass Trigger Permission for the Async Trigger Commit User
---------------------------------------------------------------------------------------------------
*/
public class AsyncTriggerDispatcher {
    
    //Use this variable to disable all async triggers from transaction
    public static Boolean isAllAsyncTriggersDisabled = false;
    
    public static void disableAllAsyncTriggers() {
        isAllAsyncTriggersDisabled = true;
    }
    
    public static void enableAllAsyncTriggers() {
        isAllAsyncTriggersDisabled = false;
    }
    
    /*                                                  
    * @description: It will invoke the appropriate methods on the handler depending on the trigger context
    * @param: ITriggerHandler handler                                                       
    * @return: void null
    */
    public static void run(IAsyncTriggerHandler handler) {
        //Get the trigger bypass custom permission
        Boolean bypassAsyncTrigger = FeatureManagement.checkPermission('BypassAsyncTrigger');
        if(bypassAsyncTrigger) {
            return;
        }
        
        //Check if the trigger is disabled by user from Apex
        if(handler.IsDisabled()) {
            return;
        }
        
        //Check if the all triggers are disabled from the transaction
        if(isAllAsyncTriggersDisabled) {
            return;
        }
        
        //Change event triggers run as Automated Process user, so check bypass permission on the commit user (user who submitted the Change Event)
        List<SObject> eventsToProcess = getEventsWithoutBypassPermission(Trigger.new);
        if(!eventsToProcess.isEmpty()) {
            handler.changeEventCapture(eventsToProcess);
        }
    }
    
    private static List<SObject> getEventsWithoutBypassPermission(List<SObject> changeEvents) {
        MetadataService objMetadataService = MetadataService.getInstance();
        List<SObject> eventsToProcess = new List<SObject>();
        Set<Id> commitUserIds = new Set<Id>();
        Set<Id> bypassUserIds = new Set<Id>();
        
        for (SObject changeEvent : changeEvents){
            commitUserIds.add(((EventBus.ChangeEventHeader) changeEvent.get('ChangeEventHeader')).commitUser);
        }
        
        if(!commitUserIds.isEmpty()) {
            Id bypassPermissionId = objMetadataService.getAppSettingTextValue('ByPassAsyncTriggerPermissionId');
            if(bypassPermissionId != null) {
                for(PermissionSetAssignment psa : UserService.getInstance().getPSAByAssigneedIdAndEntityId(commitUserIds, bypassPermissionId)) {
                    bypassUserIds.add(psa.AssigneeId);
                }
            }
        }
        
        for(SObject changeEvent : changeEvents) {
            Id commitUserId = ((EventBus.ChangeEventHeader) changeEvent.get('ChangeEventHeader')).commitUser;
            if(!bypassUserIds.contains(commitUserId)) {
                eventsToProcess.add(changeEvent);
            }
        }
        return eventsToProcess;
    }
}