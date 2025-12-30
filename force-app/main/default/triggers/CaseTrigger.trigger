trigger CaseTrigger on Case (before insert, before Update) {
    CaseTriggerHandler.handle(Trigger.new, Trigger.oldMap);
}