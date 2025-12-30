/**
 * @description  Test class for CaseService Class
 * @author       Vedant Moje
 * @since        30/12/2025
 */
@isTest
public class CaseServiceTest {
    @TestSetup
    static void setup() {
        // Create queue
        List<Group> groupToInsert = new List<Group>();
        Group testQueue = new Group(Name='Test Queue', Type='Queue');
        Group testFallbackGroup = new Group(Name='Fallback Queue', type='Queue');
        groupToInsert.add(testFallbackGroup);
        groupToInsert.add(testQueue);
        insert groupToInsert;

        // Link queue to Case object
        List<QueueSobject> queuesSobj = new List<QueueSobject>();
        QueueSobject queueSobject = new QueueSobject(
            QueueId = testQueue.Id,
            SobjectType = 'Case'
        );
        queuesSobj.add(queueSobject);
        QueueSobject queueSobject2 = new QueueSobject(
            QueueId = testFallbackGroup.Id,
            SobjectType = 'Case'
        );
        queuesSobj.add(queueSobject2);
        insert queuesSobj;
        
    }
    
	@isTest
    public static void applyPolicyTest(){
        
        //Insert Accounts
        Account testAccount1 = new Account(Name = 'Acc1', Support_Tier__c = 'Gold');
        Account testAccount2 = new Account(Name = 'Acc2',Support_Tier__c = 'Silver');
        Account testAccount3 = new Account(Name = 'Acc3',Support_Tier__c = 'Gold');
        Account testAccount4 = new Account(Name = 'Acc3',Support_Tier__c = 'Gold');
        List<Account> accList = new List<Account>();
        accList.add(testAccount1);
        accList.add(testAccount2);
        accList.add(testAccount3);
        accList.add(testAccount4);
        insert accList; 
        
        //Insert Product
        Product2 testProduct = new Product2(Name = 'Prod1',Family = 'Software');
        insert testProduct;
        Product2 testProductHardware = new Product2(Name = 'Prod3', Family = 'Hardware');
		insert testProductHardware;
        Product2 testProductFamily = new Product2(Name = 'Prod4', Family = '');
		insert testProductFamily;
        
      	//Insert Installed Product
      	List<Installed_Product__c> installProd = new List<Installed_Product__c>();
        Installed_Product__c testInstalledProduct = new Installed_Product__c(Account__c = testAccount1.id,status__c = 'Active', Product__c = testProduct.Id);
        installProd.add(testInstalledProduct);
        Installed_Product__c testInstalledProduct2 = new Installed_Product__c(Account__c = testAccount2.id,status__c = 'Active', Product__c = testProduct.Id);
        installProd.add(testInstalledProduct2);
        Installed_Product__c testInstalledProduct3 = new Installed_Product__c(Account__c = testAccount3.id,status__c = 'Active',Product__c = testProductHardware.Id);
        installProd.add(testInstalledProduct3);
        Installed_Product__c testInstalledProduct4 = new Installed_Product__c(Account__c = testAccount4.id,status__c = 'Inactive',Product__c = testProductFamily.Id);
        installProd.add(testInstalledProduct4);
        insert installProd;
        
        //Insert Support Policies
        List<Support_Policy__c> policies = new List<Support_Policy__c>();
        Support_Policy__c testActivePolicy = new Support_Policy__c(
        	Name = 'Test',
        	Priority__c = 'Critical',
            Resolution_Time_In_Minutes__c = 300.00,
            Response_Time_In_Minutes__c = 200.00,
            Severity__c = '1',
            Product_Family__c = 'Software',
            Support_Tier__c = 'Gold',
            Active__c = True
        );
        policies.add(testActivePolicy); 
        Support_Policy__c testFallbackPolicy = new Support_Policy__c(
        	Name = 'Fallback Policy',
        	Priority__c = 'High',
            Resolution_Time_In_Minutes__c = 300.00,
            Response_Time_In_Minutes__c = 200.00,
            Severity__c = '1',
            Product_Family__c = 'Hardware',
            Support_Tier__c = 'Basic',
            Fallback__c = True
        );
        policies.add(testFallbackPolicy); 
        insert policies;
     
        List<Support_Policy_Queues__mdt> testList = [Select id,Support_Policy_Name__c,Queue_Name__c from Support_Policy_Queues__mdt];
        
        //Insert Cases
        List<Case> caseList = new List<Case>();
        Case currentCase1 = new Case(AccountId = testAccount1.Id,Installed_Product__c = testInstalledProduct.Id);
        Case currentCase2 = new Case(AccountId = testAccount2.Id,Installed_Product__c = testInstalledProduct2.Id);
        Case currentCase3 = new Case(AccountId = testAccount3.Id,Installed_Product__c = testInstalledProduct3.Id);
        Case currentCase4 = new Case(AccountId = testAccount4.Id,Installed_Product__c = testInstalledProduct4.Id);
		caseList.add(currentCase3);
        caseList.add(currentCase1);
        CaseList.add(currentCase2);
        insert caseList;
        
        //Start Tests
        Test.startTest();
        	CaseService.applyPolicy(caseList);
        Test.stopTest();
        
        //Assertions
        List<Case> caseList1 = [SELECT AccountId,SLA_Response_Deadline__c,SLA_Resolution_Deadline__c,Applied_Policy__c, Severity__c, Priority,Owner.Id FROM Case];
        Map<Id,Group> queueMap = new Map<Id,Group>([Select id from Group where Type = 'Queue']);
        for(Case c: caseList1){
            If(c.AccountId == testAccount1.id){
                System.assertEquals(testActivePolicy.Id, C.Applied_Policy__c);
                System.assertEquals(testActivePolicy.Severity__c,c.Severity__c);
                System.assertEquals(testActivePolicy.Priority__c, c.Priority);
                System.assertNotEquals(null, c.SLA_Response_Deadline__c);
   				System.assertNotEquals(null, c.SLA_Resolution_Deadline__c);
                If(queueMap.containsKey(c.OwnerId)){
                    System.assertEquals(queueMap.get(c.OwnerId).Id,c.OwnerId);
                }
            }
            Else If(c.AccountId == testAccount2.id || c.AccountId == testAccount3.Id){
                System.assertEquals(testFallbackPolicy.Id, C.Applied_Policy__c);
                System.assertEquals(testFallbackPolicy.Severity__c,c.Severity__c);
                System.assertEquals(testFallbackPolicy.Priority__c, c.Priority);
                System.assertNotEquals(null, c.SLA_Response_Deadline__c);
   				System.assertNotEquals(null, c.SLA_Resolution_Deadline__c);
                If(queueMap.containsKey(c.OwnerId)){
                    System.assertEquals(queueMap.get(c.OwnerId).Id,c.OwnerId);
                }
            }
        } 
    }
    
}