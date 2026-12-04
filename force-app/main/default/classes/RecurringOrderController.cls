public with sharing class RecurringOrderController {

    // Test seams: always null in production; only tests set them.
    @TestVisible
    private static Id accountIdOverride;
    @TestVisible
    private static List<Recurring_Contract_Line_Item__c> itemsOverride;
    @TestVisible
    private static Map<String, String> productNameByKeyOverride;

    public class LineItemView {
        @AuraEnabled public String id;
        @AuraEnabled public String productName;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Decimal price;
        @AuraEnabled public Date nextDelivery;
    }

    public class RecurringOrderGroup {
        @AuraEnabled public String contractId;
        @AuraEnabled public String frequency;
        @AuraEnabled public String status;
        @AuraEnabled public List<LineItemView> lineItems;
    }

    @AuraEnabled(cacheable=true)
    public static List<RecurringOrderGroup> getUpcomingDeliveries() {
        Id accountId = resolveBuyerAccountId();
        if (accountId == null) {
            return new List<RecurringOrderGroup>();
        }

        Map<String, String> productNameByKey = resolveProductNames(accountId);
        List<Recurring_Contract_Line_Item__c> items = loadLineItems(accountId);

        Map<Id, RecurringOrderGroup> groups = new Map<Id, RecurringOrderGroup>();
        List<Id> orderedContractIds = new List<Id>();

        for (Recurring_Contract_Line_Item__c item : items) {
            Id contractId = item.Recurring_Contract__c;
            if (!groups.containsKey(contractId)) {
                RecurringOrderGroup g = new RecurringOrderGroup();
                g.contractId = contractId;
                g.frequency = item.Recurring_Contract__r != null
                    ? item.Recurring_Contract__r.Frequency__c
                    : null;
                g.status = item.Recurring_Contract__r != null
                    ? item.Recurring_Contract__r.Contract_Status__c
                    : null;
                g.lineItems = new List<LineItemView>();
                groups.put(contractId, g);
                orderedContractIds.add(contractId);
            }

            LineItemView row = new LineItemView();
            row.id = item.Id;
            row.quantity = item.Quantity__c;
            row.price = item.Contract_Price__c;
            row.nextDelivery = item.Next_Delivery_Date__c;
            String matchedName = productNameByKey.get(
                buildMatchKey(item.Quantity__c, item.Contract_Price__c)
            );
            row.productName = String.isBlank(matchedName) ? 'Unknown Product' : matchedName;
            groups.get(contractId).lineItems.add(row);
        }

        List<RecurringOrderGroup> result = new List<RecurringOrderGroup>();
        for (Id cId : orderedContractIds) {
            result.add(groups.get(cId));
        }
        return result;
    }

    private static Id resolveBuyerAccountId() {
        if (accountIdOverride != null) {
            return accountIdOverride;
        }

        Id currentUserId = UserInfo.getUserId();
        List<User> users = [
            SELECT ContactId
            FROM User
            WHERE Id = :currentUserId
            LIMIT 1
        ];
        if (users.isEmpty() || users[0].ContactId == null) {
            return null;
        }

        Id contId = users[0].ContactId;
        List<Contact> contacts = [
            SELECT AccountId
            FROM Contact
            WHERE Id = :contId
            LIMIT 1
        ];
        if (contacts.isEmpty() || contacts[0].AccountId == null) {
            return null;
        }
        return contacts[0].AccountId;
    }

    private static Map<String, String> resolveProductNames(Id accountId) {
        if (productNameByKeyOverride != null) {
            return productNameByKeyOverride;
        }

        Map<String, String> productNameByKey = new Map<String, String>();
        // Product__c is a ghost field in this org. Match qty+price to order products.
        // SYSTEM_MODE: buyer profiles often lack OrderItem FLS; AccountId filter keeps scope.
        for (OrderItem oi : [
            SELECT Quantity, UnitPrice, Product2.Name
            FROM OrderItem
            WHERE Order.AccountId = :accountId
              AND Product2.Name != null
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
            LIMIT 500
        ]) {
            String key = buildMatchKey(oi.Quantity, oi.UnitPrice);
            if (!productNameByKey.containsKey(key)) {
                productNameByKey.put(key, oi.Product2.Name);
            }
        }
        return productNameByKey;
    }

    private static List<Recurring_Contract_Line_Item__c> loadLineItems(Id accountId) {
        if (itemsOverride != null) {
            return itemsOverride;
        }

        return [
            SELECT Id, Next_Delivery_Date__c, Quantity__c, Contract_Price__c,
                   Recurring_Contract__c,
                   Recurring_Contract__r.Frequency__c,
                   Recurring_Contract__r.Contract_Status__c
            FROM Recurring_Contract_Line_Item__c
            WHERE Recurring_Contract__r.Buyer_Account__c = :accountId
              AND Recurring_Contract__r.Contract_Status__c = 'Active'
            WITH USER_MODE
            ORDER BY Next_Delivery_Date__c ASC
        ];
    }

    @TestVisible
    private static String buildMatchKey(Decimal quantity, Decimal unitPrice) {
        Decimal qty = quantity == null ? 0 : quantity;
        Decimal price = unitPrice == null ? 0 : unitPrice;
        return String.valueOf(qty.setScale(6)) + '|' + String.valueOf(price.setScale(6));
    }
}