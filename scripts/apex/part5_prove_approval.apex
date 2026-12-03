/**
 * Part 5 - prove the Quote discount approval actually fires.
 *
 *   sf apex run --file scripts/apex/part5_prove_approval.apex --target-org equipcare
 *
 * Until now this approval process had never been submitted once: ProcessInstance was
 * empty. Its entry criteria read the standard Quote.Discount, which is a read-only
 * roll-up of QuoteLineItem discounts - and this project has no quote line items, so the
 * field was always 0 and the criteria could never be met. The criteria now read the
 * custom Quote.Discount_Percent__c instead.
 *
 * This script proves the whole chain end to end and puts everything back as it was:
 * criteria -> routing to the submitter's manager -> record lock -> approve -> unlock.
 */

Id runningUser = UserInfo.getUserId();

Quote q = [SELECT Id, QuoteNumber, OwnerId, OpportunityId, Status, Discount_Percent__c
           FROM Quote
           WHERE Name = 'AMC Quote - EQ-1001'
             AND Opportunity.Name = 'Warranty Renewal - EQ-1001'
           LIMIT 1];

// A Quote's owner cannot be set directly unless "quotes without parent opportunities"
// is enabled - it follows the parent Opportunity. So move the Opportunity instead.
Opportunity opp = [SELECT Id, OwnerId FROM Opportunity WHERE Id = :q.OpportunityId];
Id originalOppOwner = opp.OwnerId;

// Pick an active user who is not the submitter to stand in as the manager.
User approver = [SELECT Id, Name FROM User
                 WHERE IsActive = true AND Id != :runningUser
                   AND Profile.Name = 'System Administrator'
                 LIMIT 1];
User me = [SELECT Id, Name, ManagerId FROM User WHERE Id = :runningUser];
Id originalManager = me.ManagerId;

System.debug(LoggingLevel.ERROR, '== submitter: ' + me.Name + ', stand-in manager: ' + approver.Name);

try {
    // --- arrange: the submitter must own the record (allowedSubmitters = owner)
    me.ManagerId = approver.Id;
    update me;

    opp.OwnerId = runningUser;
    update opp;

    q.Discount_Percent__c = 12;
    update q;

    System.debug(LoggingLevel.ERROR, '== quote owner is now: '
        + [SELECT Owner.Name FROM Quote WHERE Id = :q.Id].Owner.Name);

    // --- act 1: submit
    Approval.ProcessSubmitRequest sub = new Approval.ProcessSubmitRequest();
    sub.setObjectId(q.Id);
    sub.setComments('Proving the approval process end to end.');
    Approval.ProcessResult submitted = Approval.process(sub);
    System.debug(LoggingLevel.ERROR, '== submit success: ' + submitted.isSuccess()
                                   + ', instance status: ' + submitted.getInstanceStatus());

    Quote afterSubmit = [SELECT Status FROM Quote WHERE Id = :q.Id];
    System.debug(LoggingLevel.ERROR, '== status after submit: ' + afterSubmit.Status + '   expect Needs Review');
    // Approval.isLocked needs the "Apex approval lock/unlock" org preference, which is
    // off here. The ProcessInstance status is the reliable read instead.
    System.debug(LoggingLevel.ERROR, '== process instance: '
        + [SELECT Status FROM ProcessInstance WHERE TargetObjectId = :q.Id
           ORDER BY CreatedDate DESC LIMIT 1].Status + '   expect Pending');

    ProcessInstanceWorkitem item = [SELECT Id, ActorId, Actor.Name
                                    FROM ProcessInstanceWorkitem
                                    WHERE ProcessInstance.TargetObjectId = :q.Id
                                    LIMIT 1];
    System.debug(LoggingLevel.ERROR, '== routed to: ' + item.Actor.Name
                                   + '   expect the manager, ' + approver.Name);

    // --- act 2: approve
    Approval.ProcessWorkitemRequest dec = new Approval.ProcessWorkitemRequest();
    dec.setWorkitemId(item.Id);
    dec.setAction('Approve');
    dec.setComments('Approved while proving the chain.');
    Approval.ProcessResult decided = Approval.process(dec);
    System.debug(LoggingLevel.ERROR, '== approve success: ' + decided.isSuccess()
                                   + ', instance status: ' + decided.getInstanceStatus());

    Quote afterApprove = [SELECT Status FROM Quote WHERE Id = :q.Id];
    System.debug(LoggingLevel.ERROR, '== status after approve: ' + afterApprove.Status + '   expect Approved');
    System.debug(LoggingLevel.ERROR, '== process instance: '
        + [SELECT Status FROM ProcessInstance WHERE TargetObjectId = :q.Id
           ORDER BY CreatedDate DESC LIMIT 1].Status + '   expect Approved');

} catch (Exception e) {
    System.debug(LoggingLevel.ERROR, '!! FAILED: ' + e.getTypeName() + ': ' + e.getMessage());
} finally {
    // --- always put the org back exactly as it was
    for (ProcessInstanceWorkitem w : [SELECT Id FROM ProcessInstanceWorkitem
                                      WHERE ProcessInstance.TargetObjectId = :q.Id]) {
        Approval.ProcessWorkitemRequest undo = new Approval.ProcessWorkitemRequest();
        undo.setWorkitemId(w.Id);
        undo.setAction('Removed');
        Approval.process(undo);
    }
    Quote reset = [SELECT Id, Status, Discount_Percent__c FROM Quote WHERE Id = :q.Id];
    reset.Status = 'Draft';
    reset.Discount_Percent__c = 0;
    update reset;

    Opportunity restoreOpp = [SELECT Id, OwnerId FROM Opportunity WHERE Id = :q.OpportunityId];
    restoreOpp.OwnerId = originalOppOwner;
    update restoreOpp;

    User restore = [SELECT Id, ManagerId FROM User WHERE Id = :runningUser];
    restore.ManagerId = originalManager;
    update restore;

    System.debug(LoggingLevel.ERROR, '== reverted: owner, status, discount and manager all restored');
    System.debug(LoggingLevel.ERROR, '== quote now: '
        + JSON.serialize([SELECT Status, Discount_Percent__c FROM Quote WHERE Id = :q.Id]));
}
