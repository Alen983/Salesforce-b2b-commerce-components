@IsTest
private class DealerCreditControllerTest {

    private static Account buildAccount(String name, Decimal creditLimit, Decimal usedCredit) {
        Account account = new Account(
            Name = name,
            Purchase_Order_Credit_Limit__c = creditLimit,
            Purchase_Order_Used_Credit__c = usedCredit
        );
        insert account;
        return account;
    }

    // Original behaviour kept: no linked Contact on the user, so fall back to the email match.
    @IsTest
    static void findsAccountThroughEmailFallback() {
        Account dealer = buildAccount('Email Match Dealer', 5000, 1000);
        insert new Contact(
            LastName = 'Buyer',
            Email = UserInfo.getUserEmail(),
            AccountId = dealer.Id
        );

        Test.startTest();
        Account result = DealerCreditController.getDealerCredit();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Email fallback should still find the account');
        System.assertEquals(dealer.Id, result.Id);
        System.assertEquals(5000, result.Purchase_Order_Credit_Limit__c);
        System.assertEquals(1000, result.Purchase_Order_Used_Credit__c);
    }

    // The bug that was fixed: the user's own Contact has NO email, nothing matches by email.
    @IsTest
    static void findsAccountWhenContactHasNoEmail() {
        Account dealer = buildAccount('Own Dealer', 5000, 0);
        insert new Contact(LastName = 'Buyer Without Email', AccountId = dealer.Id);
        DealerCreditController.contactAccountIdOverride = dealer.Id;

        Test.startTest();
        Account result = DealerCreditController.getDealerCredit();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Account must be found without any email match');
        System.assertEquals(dealer.Id, result.Id);
        System.assertEquals(5000, result.Purchase_Order_Credit_Limit__c);
    }

    // The user's own Contact wins over a different Contact that happens to share the email.
    @IsTest
    static void usersOwnContactWinsOverEmailMatch() {
        Account ownAccount = buildAccount('Own Dealer', 5000, 0);
        Account otherAccount = buildAccount('Other Dealer', 100, 0);
        insert new Contact(
            LastName = 'Someone Else',
            Email = UserInfo.getUserEmail(),
            AccountId = otherAccount.Id
        );
        DealerCreditController.contactAccountIdOverride = ownAccount.Id;

        Test.startTest();
        Account result = DealerCreditController.getDealerCredit();
        Test.stopTest();

        System.assertEquals(ownAccount.Id, result.Id, 'The user\'s own Contact account must be used');
        System.assertEquals(5000, result.Purchase_Order_Credit_Limit__c);
    }

    // Nothing can be found: same as before, the method returns null.
    @IsTest
    static void returnsNullWhenNoAccountCanBeFound() {
        buildAccount('Unrelated Dealer', 5000, 0);

        Test.startTest();
        Account result = DealerCreditController.getDealerCredit();
        Test.stopTest();

        System.assertEquals(null, result, 'No linked contact and no email match should return null');
    }

    @IsTest
    static void findDealerAccountIdReturnsNullWithoutAnyContact() {
        System.assertEquals(null, DealerCreditController.findDealerAccountId());
    }
}