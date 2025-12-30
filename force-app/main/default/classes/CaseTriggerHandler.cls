public class CaseTriggerHandler {
    public static void handle(
        List<Case> newCases, 
        Map<Id, Case> oldCases){
            if(Trigger.isBefore && Trigger.isInsert){
                CaseService.applyPolicy(newCases);
            }
        }
}