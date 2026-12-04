@IsTest
private class RecurringOrderControllerTest {
    @IsTest
    static void getUpcomingDeliveriesReturnsEmptyWithoutContact() {
        Test.startTest();
        List<RecurringOrderController.RecurringOrderGroup> groups =
            RecurringOrderController.getUpcomingDeliveries();
        Test.stopTest();
        System.assertNotEquals(null, groups, 'Should return a list');
        System.assertEquals(0, groups.size(), 'No buyer contact => no groups');
    }

    @IsTest
    static void buildMatchKeyIsStable() {
        String key = RecurringOrderController.buildMatchKey(47, 189);
        System.assertEquals(
            RecurringOrderController.buildMatchKey(47.0, 189.00),
            key,
            'Qty/price key should be stable across decimal scale'
        );
        System.assertEquals(
            '0.000000|0.000000',
            RecurringOrderController.buildMatchKey(null, null),
            'Nulls become zero'
        );
    }

    @IsTest
    static void getUpcomingDeliveriesResolvesProductNamesViaOverride() {
        Account acct = new Account(Name = 'Recurring Name Test Account');
        insert acct;

        Recurring_Contract__c contract = new Recurring_Contract__c(
            Buyer_Account__c = acct.Id,
            Contract_Start_Date__c = Date.today(),
            Contract_End_Date__c = Date.today().addYears(1),
            Contract_Status__c = 'Active',
            Frequency__c = 'Quarterly',
            Last_Order_Date__c = Date.today(),
            Next_Order_Date__c = Date.today()
        );
        insert contract;

        Recurring_Contract_Line_Item__c line = new Recurring_Contract_Line_Item__c(
            Recurring_Contract__c = contract.Id,
            Quantity__c = 47,
            Contract_Price__c = 189,
            Next_Delivery_Date__c = Date.today().addDays(30)
        );
        insert line;

        // Re-query so relationship fields are populated like production.
        List<Recurring_Contract_Line_Item__c> loaded = [
            SELECT Id, Next_Delivery_Date__c, Quantity__c, Contract_Price__c,
                   Recurring_Contract__c,
                   Recurring_Contract__r.Frequency__c,
                   Recurring_Contract__r.Contract_Status__c
            FROM Recurring_Contract_Line_Item__c
            WHERE Id = :line.Id
        ];

        RecurringOrderController.accountIdOverride = acct.Id;
        RecurringOrderController.itemsOverride = loaded;
        RecurringOrderController.productNameByKeyOverride = new Map<String, String>{
            RecurringOrderController.buildMatchKey(47, 189) => 'Samsung 23L Grill Microwave Oven'
        };

        Test.startTest();
        List<RecurringOrderController.RecurringOrderGroup> groups =
            RecurringOrderController.getUpcomingDeliveries();
        Test.stopTest();

        System.assertEquals(1, groups.size(), 'One contract group');
        System.assertEquals('Quarterly', groups[0].frequency);
        System.assertEquals(1, groups[0].lineItems.size(), 'One line');
        System.assertEquals(
            'Samsung 23L Grill Microwave Oven',
            groups[0].lineItems[0].productName,
            'Name should resolve from qty/price match'
        );
    }

    @IsTest
    static void getUpcomingDeliveriesHitsLiveQueryPaths() {
        Account acct = new Account(Name = 'Recurring Query Path Account');
        insert acct;

        RecurringOrderController.accountIdOverride = acct.Id;
        // Leave itemsOverride / productNameByKeyOverride null so query paths run.
        Test.startTest();
        List<RecurringOrderController.RecurringOrderGroup> groups =
            RecurringOrderController.getUpcomingDeliveries();
        Test.stopTest();
        System.assertEquals(0, groups.size(), 'No contracts for this account');
    }

    @IsTest
    static void getUpcomingDeliveriesUnknownWhenNoMatch() {
        Account acct = new Account(Name = 'Recurring Unknown Test Account');
        insert acct;

        Recurring_Contract__c contract = new Recurring_Contract__c(
            Buyer_Account__c = acct.Id,
            Contract_Start_Date__c = Date.today(),
            Contract_End_Date__c = Date.today().addYears(1),
            Contract_Status__c = 'Active',
            Frequency__c = 'Monthly',
            Last_Order_Date__c = Date.today(),
            Next_Order_Date__c = Date.today()
        );
        insert contract;

        Recurring_Contract_Line_Item__c line = new Recurring_Contract_Line_Item__c(
            Recurring_Contract__c = contract.Id,
            Quantity__c = 3,
            Contract_Price__c = 99,
            Next_Delivery_Date__c = Date.today().addDays(7)
        );
        insert line;

        List<Recurring_Contract_Line_Item__c> loaded = [
            SELECT Id, Next_Delivery_Date__c, Quantity__c, Contract_Price__c,
                   Recurring_Contract__c,
                   Recurring_Contract__r.Frequency__c,
                   Recurring_Contract__r.Contract_Status__c
            FROM Recurring_Contract_Line_Item__c
            WHERE Id = :line.Id
        ];

        RecurringOrderController.accountIdOverride = acct.Id;
        RecurringOrderController.itemsOverride = loaded;
        RecurringOrderController.productNameByKeyOverride = new Map<String, String>();

        Test.startTest();
        List<RecurringOrderController.RecurringOrderGroup> groups =
            RecurringOrderController.getUpcomingDeliveries();
        Test.stopTest();

        System.assertEquals(1, groups.size());
        System.assertEquals('Unknown Product', groups[0].lineItems[0].productName);
    }
}