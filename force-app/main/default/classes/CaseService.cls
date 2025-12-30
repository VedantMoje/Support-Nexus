/**
 * @description  Applies support policy rules and ownership to cases based on support tier and case reason(product family)
 * @author       Vedant Moje
 * @since        28/12/2025
 */
public class CaseService {
    public static void applyPolicy(List<Case> newCases) {
        //Initialization
        String accountTier;
        String productFamily;
        Id productId;
        List<Case> caseList = new List<Case>();
        Map<String,Id> queuesMap = new Map<String,Id>();
        Map<String,String> queueMetadataMap = new Map<String,String>();
        Map<String,Map<String,List<Support_Policy__c>>> supportPolicyMap = new Map<String,Map<String,List<Support_Policy__c>>>();
        List<Support_Policy__c> fallbackQueue = new List<Support_Policy__c>();
        Set<Id> accountIdSet = new set<Id>();
        set<Id> installedProductIDSet = new Set<Id>();
        
        for(Case c:newCases){
            if(c.accountId  != null && c.Installed_Product__c != null){
                accountIdSet.add(c.AccountId);
                installedProductIDSet.add(c.Installed_Product__c);
            }
            else{
                c.addError('Account or Installed Product Missing');
            }
        }
        
        //Query Support Policies
        List<Support_Policy__c> policyList = [Select id,Name,Priority__c,Resolution_Time_In_Minutes__c,Response_Time_In_Minutes__c,Severity__c,Product_Family__c,Support_Tier__c,Active__c,Fallback__c from Support_Policy__c];
        for (Support_Policy__c policy : policyList) {     
            If(policy.Fallback__c == True){
                fallbackQueue.add(policy);
            }
            else{
                if (!supportPolicyMap.containsKey(policy.Support_Tier__c)) {
                    supportPolicyMap.put(policy.Support_Tier__c, new Map<String, List<Support_Policy__c>>());
                }
                Map<String, List<Support_Policy__c>> innerMap = supportPolicyMap.get(policy.Support_Tier__c);
                if (!innerMap.containsKey(policy.Product_Family__c)) {
                    innerMap.put(policy.Product_Family__c, new List<Support_Policy__c>());
                }
                innerMap.get(policy.Product_Family__c).add(policy);
            }
            
        }
        
        //Query Custom Metadata
        List<Support_Policy_Queues__mdt> policyQueueMetadata = [Select Support_Policy_Name__c,Queue_Name__c from Support_Policy_Queues__mdt];
        If(!policyQueueMetadata.isEmpty()){
            for(Support_Policy_Queues__mdt mdt: policyQueueMetadata){
            	queueMetadataMap.put(mdt.Support_Policy_Name__c,mdt.Queue_Name__c);
        	}
        }
        
         //Query Queues
        List<Group> queueList = [SELECT Id,Name FROM Group WHERE Type = 'Queue'];
        If(!queueList.isEmpty()){
            For(Group q: queueList){
            	queuesMap.put(q.Name, q.id);
        	}
        }
        
        //Query Installed Product, Account and actual Product related to Case
        Map<Id,Account> accountMap = new Map<Id,Account>([Select Id,Support_Tier__c from account where Id =:accountIdSet]);
        Map<Id,Installed_Product__c> installedProductMap = new Map<Id,Installed_Product__c>([Select id, Status__c,Product__c from Installed_Product__c where status__c = 'Active' and Id =:installedProductIDSet]);
        Map<Id,Product2> productMap = new Map<Id,Product2>([Select id, Family from Product2]);
        
        For(Case currCase: newCases){
            If(installedProductMap.containsKey(currCase.Installed_Product__c)){
                if(accountMap.containsKey(currCase.accountId)){
                    if(accountMap.get(currCase.AccountId).Support_Tier__c != null){
                        accountTier = accountMap.get(currCase.AccountId).Support_Tier__c;
                    }
                    else{
                        currCase.addError('Account does not have support tier');
                    }
                }
                If(installedProductMap.get(currCase.Installed_Product__c).Product__c != null){
                     productId = installedProductMap.get(currCase.Installed_Product__c).Product__c;
                }
                else{
                        currCase.addError('Product field is not populated on installed product record');
                    }
                If(productMap.containsKey(productId)){
                    Product2 prod = productMap.get(productId);
                    If(prod.Family == ''){
                        productFamily = prod.Family;
                    }
                    else{
                        currCase.addError('Product does not have a family');
                    }
                    If(supportPolicyMap.containsKey(accountTier)){
                        If(supportPolicyMap.get(accountTier).containsKey(productFamily) && !supportPolicyMap.get(accountTier).get(productFamily).isEmpty()){
                            Support_Policy__c policy = supportPolicyMap.get(accountTier).get(productFamily)[0];
                            populateCaseFields(currCase,queueMetadataMap,queuesMap, policy);
                        }
                        else {
                            // No product family match - use fallback
                            Support_Policy__c policy = fallbackQueue[0];
                            populateCaseFields(currCase,queueMetadataMap,queuesMap,policy);
                        }
                    }
                    Else{
                        Support_Policy__c policy = fallbackQueue[0];
                        populateCaseFields(currCase,queueMetadataMap,queuesMap,policy);
                    }
                }
            }
        }
            
    }
    
    //Method to populate case Fields
    public static void populateCaseFields(Case currentCase,Map<String,String> queueMetadataMap,Map<String,Id> queuesMap,Support_Policy__c policy ){
        Id queueId;
        if(queueMetadataMap.containsKey(policy.Name)){
            String queueName = queueMetadataMap.get(policy.Name);
            if(queuesMap.containsKey(queueName)){
                queueId = queuesMap.get(queueName);
                currentCase.OwnerId = queueId;
            }
        }
        Integer responseTime = Integer.valueOf(policy.Response_Time_In_Minutes__c);
        Integer resolutionTime  = Integer.valueOf(policy.Resolution_Time_In_Minutes__c);
        currentCase.Applied_Policy__c = policy.Id;
        currentCase.SLA_Response_Deadline__c =System.now().addMinutes(responseTime);
        currentCase.SLA_Resolution_Deadline__c = System.now().addMinutes(resolutionTime);
        currentCase.Priority = policy.Priority__c;
        currentCase.Severity__c = policy.Severity__c;
    }
}